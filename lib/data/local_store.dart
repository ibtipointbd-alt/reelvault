import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/file_item.dart';
import '../theme/app_theme.dart';
import 'vault_storage.dart';

class LocalStore extends ChangeNotifier {
  LocalStore({VaultStorage? storage})
      : _storage = storage ?? PrefsVaultStorage();

  static const String _stateKey = 'reelvault_state_v1';
  static const List<String> defaultFolders = [
    'All Folders',
    'Camera',
    'DCIM',
    'Downloads',
    'Documents',
    'Music',
    'Archives',
    'Favorites',
  ];

  final VaultStorage _storage;
  final List<FileItem> _files = [];
  final List<String> _queueIds = [];
  final List<String> _customFolders = [];
  final List<ActivityEntry> _activities = [];

  int _idCounter = 0;
  bool _loaded = false;

  MediaKind selectedKind = MediaKind.all;
  String selectedFolder = 'All Folders';
  String searchQuery = '';
  SortMode sortMode = SortMode.newest;

  BrandPreset preset = BrandPreset.forestGreen;
  bool isDark = false;
  double roundness = 18;

  bool get isLoaded => _loaded;

  List<MediaKind> get kinds => MediaKind.values;

  List<String> get folders => [...defaultFolders, ..._customFolders];

  List<String> get customFolders => List.unmodifiable(_customFolders);

  List<String> get movableFolders =>
      folders.where((f) => f != 'All Folders' && f != 'Favorites').toList();

  List<ActivityEntry> get activities => List.unmodifiable(_activities);

  List<FileItem> get allFiles => List.unmodifiable(_files);

  List<FileItem> get files {
    final q = searchQuery.trim().toLowerCase();
    final filtered = _files.where((item) {
      final matchKind =
          selectedKind == MediaKind.all || item.kind == selectedKind;
      final matchFolder = selectedFolder == 'All Folders'
          ? true
          : selectedFolder == 'Favorites'
              ? item.isFavorite
              : item.folder == selectedFolder;
      final matchQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.extension.toLowerCase().contains(q) ||
          item.folder.toLowerCase().contains(q);
      return matchKind && matchFolder && matchQuery;
    }).toList();

    switch (sortMode) {
      case SortMode.newest:
        filtered.sort((a, b) => b.addedAtMs.compareTo(a.addedAtMs));
      case SortMode.nameAsc:
        filtered
            .sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case SortMode.sizeDesc:
        filtered.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
      case SortMode.kind:
        filtered.sort((a, b) {
          final kindCmp = a.kind.label.compareTo(b.kind.label);
          if (kindCmp != 0) return kindCmp;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
    }
    return filtered;
  }

  List<FileItem> get queue {
    final byId = {for (final item in _files) item.id: item};
    return _queueIds
        .map((id) => byId[id])
        .whereType<FileItem>()
        .toList();
  }

  FileItem? get continueWatchingItem {
    final candidates = _files
        .where((item) => item.supportsResume && item.progress > 0 && item.progress < 1)
        .toList()
      ..sort((a, b) => b.addedAtMs.compareTo(a.addedAtMs));
    return candidates.isEmpty ? null : candidates.first;
  }

  int get totalBytes => _files.fold<int>(0, (sum, item) => sum + item.sizeBytes);

  int get queueTotalBytes =>
      queue.fold<int>(0, (sum, item) => sum + item.sizeBytes);

  int countByKind(MediaKind kind) {
    if (kind == MediaKind.all) return _files.length;
    return _files.where((item) => item.kind == kind).length;
  }

  int bytesByKind(MediaKind kind) {
    if (kind == MediaKind.all) return totalBytes;
    return _files
        .where((item) => item.kind == kind)
        .fold<int>(0, (sum, item) => sum + item.sizeBytes);
  }

  bool isQueued(String id) => _queueIds.contains(id);

  Future<void> load() async {
    try {
      final raw = await _storage.readString(_stateKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          _applySnapshot(decoded.cast<String, Object?>(), replaceAll: true);
        }
      }
    } catch (_) {
      // Ignore corrupt local snapshot and start cleanly with zero demo data.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  void setKind(MediaKind kind) {
    if (selectedKind == kind) return;
    selectedKind = kind;
    notifyListeners();
  }

  void setFolder(String folder) {
    if (selectedFolder == folder) return;
    selectedFolder = folder;
    notifyListeners();
  }

  void setSearch(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void setSortMode(SortMode mode) {
    sortMode = mode;
    notifyListeners();
  }

  void setPreset(BrandPreset next) {
    preset = next;
    _logActivity('Theme updated', 'Switched preset to ${next.label}.');
    notifyListeners();
    _persist();
  }

  void toggleDark(bool value) {
    isDark = value;
    notifyListeners();
    _persist();
  }

  void setRoundness(double value) {
    roundness = value.clamp(8.0, 28.0);
    notifyListeners();
    _persist();
  }

  int importFiles(List<ImportedFileData> incoming) {
    var addedCount = 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final data in incoming) {
      final cleanName = data.name.trim().isEmpty ? 'Untitled' : data.name.trim();
      final ext = _extractExtension(cleanName, data.extension);
      final kind = MediaKindMeta.fromExtension(ext);
      final alreadyExists = _files.any(
        (existing) =>
            existing.name.toLowerCase() == cleanName.toLowerCase() &&
            existing.sizeBytes == data.sizeBytes &&
            existing.path == data.path,
      );
      if (alreadyExists) continue;

      final targetFolder =
          (selectedFolder != 'All Folders' && selectedFolder != 'Favorites')
              ? selectedFolder
              : kind.defaultFolder;

      _files.add(
        FileItem(
          id: _nextId('f'),
          name: cleanName,
          path: data.path,
          folder: targetFolder,
          extension: ext,
          kind: kind,
          sizeBytes: data.sizeBytes < 0 ? 0 : data.sizeBytes,
          addedAtMs: now + addedCount,
        ),
      );
      addedCount++;
    }

    if (addedCount > 0) {
      _logActivity(
        'Imported $addedCount ${addedCount == 1 ? 'file' : 'files'}',
        'Indexed locally for offline browsing.',
      );
      notifyListeners();
      _persist();
    }
    return addedCount;
  }

  void toggleFavorite(String id) {
    final idx = _files.indexWhere((item) => item.id == id);
    if (idx < 0) return;
    final current = _files[idx];
    _files[idx] = current.copyWith(isFavorite: !current.isFavorite);
    notifyListeners();
    _persist();
  }

  void toggleQueue(String id) {
    if (_queueIds.contains(id)) {
      _queueIds.remove(id);
    } else {
      final exists = _files.any((item) => item.id == id);
      if (exists) {
        _queueIds.add(id);
      }
    }
    notifyListeners();
    _persist();
  }

  void moveQueueItem(int index, int delta) {
    final target = index + delta;
    if (index < 0 || index >= _queueIds.length) return;
    if (target < 0 || target >= _queueIds.length) return;
    final moved = _queueIds.removeAt(index);
    _queueIds.insert(target, moved);
    notifyListeners();
    _persist();
  }

  void clearQueue() {
    if (_queueIds.isEmpty) return;
    _queueIds.clear();
    _logActivity('Queue cleared', 'Removed all items from Play & Task Queue.');
    notifyListeners();
    _persist();
  }

  void renameFile(String id, String newName) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final idx = _files.indexWhere((item) => item.id == id);
    if (idx < 0) return;
    final prev = _files[idx];
    _files[idx] = prev.copyWith(name: trimmed);
    _logActivity('File renamed', '${prev.name} -> $trimmed');
    notifyListeners();
    _persist();
  }

  void moveFileToFolder(String id, String folder) {
    final idx = _files.indexWhere((item) => item.id == id);
    if (idx < 0) return;
    final prev = _files[idx];
    _files[idx] = prev.copyWith(folder: folder);
    _logActivity('Moved to $folder', prev.name);
    notifyListeners();
    _persist();
  }

  void setFileProgress(String id, double value) {
    final idx = _files.indexWhere((item) => item.id == id);
    if (idx < 0) return;
    _files[idx] = _files[idx].copyWith(progress: value.clamp(0.0, 1.0));
    notifyListeners();
    _persist();
  }

  void addNote(String fileId, String timestampLabel, String text) {
    final body = text.trim();
    if (body.isEmpty) return;
    final idx = _files.indexWhere((item) => item.id == fileId);
    if (idx < 0) return;
    final current = _files[idx];
    final label =
        timestampLabel.trim().isEmpty ? '00:00' : timestampLabel.trim();
    final updatedNotes = [
      FileNote(
        id: _nextId('n'),
        timestampLabel: label,
        text: body,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
      ...current.notes,
    ];
    _files[idx] = current.copyWith(notes: updatedNotes);
    _logActivity('Note added', '${current.name} [$label]');
    notifyListeners();
    _persist();
  }

  void removeNote(String fileId, String noteId) {
    final idx = _files.indexWhere((item) => item.id == fileId);
    if (idx < 0) return;
    final current = _files[idx];
    final updatedNotes =
        current.notes.where((note) => note.id != noteId).toList();
    _files[idx] = current.copyWith(notes: updatedNotes);
    notifyListeners();
    _persist();
  }

  void removeFile(String id) {
    final idx = _files.indexWhere((item) => item.id == id);
    if (idx < 0) return;
    final removed = _files.removeAt(idx);
    _queueIds.remove(id);
    _logActivity('Removed from index', removed.name);
    notifyListeners();
    _persist();
  }

  bool addCustomFolder(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) return false;
    final exists = folders.any((f) => f.toLowerCase() == name.toLowerCase());
    if (exists) return false;
    _customFolders.add(name);
    _logActivity('Folder created', name);
    notifyListeners();
    _persist();
    return true;
  }

  void deleteCustomFolder(String name) {
    if (!_customFolders.contains(name)) return;
    _customFolders.remove(name);
    for (var i = 0; i < _files.length; i++) {
      if (_files[i].folder == name) {
        _files[i] = _files[i].copyWith(folder: _files[i].kind.defaultFolder);
      }
    }
    if (selectedFolder == name) {
      selectedFolder = 'All Folders';
    }
    _logActivity('Folder removed', name);
    notifyListeners();
    _persist();
  }

  void clearAllData({bool resetAppearance = false}) {
    _files.clear();
    _queueIds.clear();
    _customFolders.clear();
    _activities.clear();
    selectedKind = MediaKind.all;
    selectedFolder = 'All Folders';
    searchQuery = '';
    sortMode = SortMode.newest;
    if (resetAppearance) {
      preset = BrandPreset.forestGreen;
      isDark = false;
      roundness = 18;
    }
    _logActivity(
      'Index reset',
      resetAppearance
          ? 'Cleared local index and restored default appearance.'
          : 'Cleared local index. Appearance kept.',
    );
    notifyListeners();
    _persist();
  }

  String exportJson() {
    return const JsonEncoder.withIndent('  ').convert(_toSnapshot());
  }

  String? importJson(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) {
        return 'Invalid backup format: expected a JSON object.';
      }
      _applySnapshot(decoded.cast<String, Object?>(), replaceAll: true);
      _logActivity('Backup restored', 'Loaded ${_files.length} indexed items.');
      notifyListeners();
      _persist();
      return null;
    } catch (_) {
      return 'Could not parse backup JSON file.';
    }
  }

  Map<String, Object?> _toSnapshot() => {
        'schemaVersion': 1,
        'preset': preset.name,
        'isDark': isDark,
        'roundness': roundness,
        'customFolders': _customFolders,
        'queueIds': _queueIds,
        'files': _files.map((item) => item.toJson()).toList(),
        'activities': _activities.map((entry) => entry.toJson()).toList(),
      };

  void _applySnapshot(Map<String, Object?> map, {required bool replaceAll}) {
    if (replaceAll) {
      _files.clear();
      _queueIds.clear();
      _customFolders.clear();
      _activities.clear();
    }

    preset = BrandPresetMeta.fromName(map['preset'] as String?);
    isDark = (map['isDark'] as bool?) ?? false;
    roundness = ((map['roundness'] as num?)?.toDouble() ?? 18.0).clamp(8.0, 28.0);

    final rawFolders = map['customFolders'];
    if (rawFolders is List) {
      for (final item in rawFolders) {
        if (item is String &&
            item.trim().isNotEmpty &&
            !defaultFolders.contains(item)) {
          _customFolders.add(item);
        }
      }
    }

    final rawFiles = map['files'];
    if (rawFiles is List) {
      for (final entry in rawFiles) {
        if (entry is Map) {
          final parsed = FileItem.fromJson(entry.cast<String, Object?>());
          if (parsed.id.isNotEmpty) {
            _files.add(parsed);
          }
        }
      }
    }

    final validIds = _files.map((f) => f.id).toSet();
    final rawQueue = map['queueIds'];
    if (rawQueue is List) {
      for (final id in rawQueue) {
        if (id is String && validIds.contains(id) && !_queueIds.contains(id)) {
          _queueIds.add(id);
        }
      }
    }

    final rawActivities = map['activities'];
    if (rawActivities is List) {
      for (final entry in rawActivities) {
        if (entry is Map) {
          _activities.add(ActivityEntry.fromJson(entry.cast<String, Object?>()));
        }
      }
    }
  }

  void _logActivity(String title, String detail) {
    _activities.insert(
      0,
      ActivityEntry(
        id: _nextId('a'),
        title: title,
        detail: detail,
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    if (_activities.length > 40) {
      _activities.removeRange(40, _activities.length);
    }
  }

  String _nextId(String prefix) {
    _idCounter++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  String _extractExtension(String name, String providedExt) {
    final cleaned = providedExt.trim().toLowerCase().replaceFirst('.', '');
    if (cleaned.isNotEmpty) return cleaned;
    final dot = name.lastIndexOf('.');
    if (dot > 0 && dot < name.length - 1) {
      return name.substring(dot + 1).toLowerCase();
    }
    return '';
  }

  void _persist() {
    final payload = jsonEncode(_toSnapshot());
    _storage.writeString(_stateKey, payload);
  }
}
