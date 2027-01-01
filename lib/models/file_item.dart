enum MediaKind {
  all,
  videos,
  photos,
  documents,
  audio,
  archives,
  other,
}

enum SortMode {
  newest,
  nameAsc,
  sizeDesc,
  kind,
}

extension SortModeLabel on SortMode {
  String get label {
    switch (this) {
      case SortMode.newest:
        return 'Newest';
      case SortMode.nameAsc:
        return 'Name (A-Z)';
      case SortMode.sizeDesc:
        return 'Largest';
      case SortMode.kind:
        return 'File Type';
    }
  }
}

extension MediaKindMeta on MediaKind {
  String get label {
    switch (this) {
      case MediaKind.all:
        return 'All Files';
      case MediaKind.videos:
        return 'Videos';
      case MediaKind.photos:
        return 'Photos';
      case MediaKind.documents:
        return 'Documents';
      case MediaKind.audio:
        return 'Audio';
      case MediaKind.archives:
        return 'ZIP & Archives';
      case MediaKind.other:
        return 'Other';
    }
  }

  String get subtitle {
    switch (this) {
      case MediaKind.all:
        return 'Everything in your offline index';
      case MediaKind.videos:
        return 'MP4, MKV, MOV, WEBM • Resume & queue';
      case MediaKind.photos:
        return 'JPG, PNG, WEBP, HEIC • Camera & DCIM';
      case MediaKind.documents:
        return 'PDF, DOCX, XLSX, TXT, MD';
      case MediaKind.audio:
        return 'MP3, WAV, M4A, FLAC, OGG';
      case MediaKind.archives:
        return 'ZIP, RAR, 7Z, TAR, GZ';
      case MediaKind.other:
        return 'APKs, backups, and other files';
    }
  }

  String get defaultFolder {
    switch (this) {
      case MediaKind.all:
        return 'Downloads';
      case MediaKind.videos:
        return 'Camera';
      case MediaKind.photos:
        return 'DCIM';
      case MediaKind.documents:
        return 'Documents';
      case MediaKind.audio:
        return 'Music';
      case MediaKind.archives:
        return 'Archives';
      case MediaKind.other:
        return 'Downloads';
    }
  }

  static MediaKind fromName(String? value) {
    for (final kind in MediaKind.values) {
      if (kind.name == value && kind != MediaKind.all) {
        return kind;
      }
    }
    return MediaKind.other;
  }

  static MediaKind fromExtension(String ext) {
    final normalized = ext.toLowerCase().replaceFirst('.', '').trim();
    const videoExts = {'mp4', 'mkv', 'mov', 'avi', 'webm', 'm4v', '3gp', 'flv'};
    const photoExts = {
      'jpg',
      'jpeg',
      'png',
      'webp',
      'gif',
      'bmp',
      'heic',
      'heif',
      'svg',
    };
    const docExts = {
      'pdf',
      'doc',
      'docx',
      'xls',
      'xlsx',
      'ppt',
      'pptx',
      'txt',
      'md',
      'csv',
      'rtf',
      'json',
    };
    const audioExts = {'mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg', 'opus'};
    const archiveExts = {'zip', 'rar', '7z', 'tar', 'gz', 'bz2', 'xz'};

    if (videoExts.contains(normalized)) return MediaKind.videos;
    if (photoExts.contains(normalized)) return MediaKind.photos;
    if (docExts.contains(normalized)) return MediaKind.documents;
    if (audioExts.contains(normalized)) return MediaKind.audio;
    if (archiveExts.contains(normalized)) return MediaKind.archives;
    return MediaKind.other;
  }
}

class FileNote {
  final String id;
  final String timestampLabel;
  final String text;
  final int createdAtMs;

  const FileNote({
    required this.id,
    required this.timestampLabel,
    required this.text,
    required this.createdAtMs,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'timestampLabel': timestampLabel,
        'text': text,
        'createdAtMs': createdAtMs,
      };

  static FileNote fromJson(Map<String, Object?> map) {
    return FileNote(
      id: (map['id'] as String?) ?? '',
      timestampLabel: (map['timestampLabel'] as String?) ?? '00:00',
      text: (map['text'] as String?) ?? '',
      createdAtMs: (map['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class ActivityEntry {
  final String id;
  final String title;
  final String detail;
  final int createdAtMs;

  const ActivityEntry({
    required this.id,
    required this.title,
    required this.detail,
    required this.createdAtMs,
  });

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'detail': detail,
        'createdAtMs': createdAtMs,
      };

  static ActivityEntry fromJson(Map<String, Object?> map) {
    return ActivityEntry(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      detail: (map['detail'] as String?) ?? '',
      createdAtMs: (map['createdAtMs'] as num?)?.toInt() ?? 0,
    );
  }
}

class ImportedFileData {
  final String name;
  final String path;
  final String extension;
  final int sizeBytes;

  const ImportedFileData({
    required this.name,
    required this.path,
    required this.extension,
    required this.sizeBytes,
  });
}

class FileItem {
  final String id;
  final String name;
  final String path;
  final String folder;
  final String extension;
  final MediaKind kind;
  final int sizeBytes;
  final int addedAtMs;
  final bool isFavorite;
  final double progress;
  final List<FileNote> notes;

  const FileItem({
    required this.id,
    required this.name,
    required this.path,
    required this.folder,
    required this.extension,
    required this.kind,
    required this.sizeBytes,
    required this.addedAtMs,
    this.isFavorite = false,
    this.progress = 0.0,
    this.notes = const [],
  });

  bool get supportsResume =>
      kind == MediaKind.videos || kind == MediaKind.audio;

  String get formattedSize => formatBytes(sizeBytes);

  FileItem copyWith({
    String? name,
    String? folder,
    bool? isFavorite,
    double? progress,
    List<FileNote>? notes,
  }) {
    return FileItem(
      id: id,
      name: name ?? this.name,
      path: path,
      folder: folder ?? this.folder,
      extension: extension,
      kind: kind,
      sizeBytes: sizeBytes,
      addedAtMs: addedAtMs,
      isFavorite: isFavorite ?? this.isFavorite,
      progress: progress ?? this.progress,
      notes: notes ?? this.notes,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'path': path,
        'folder': folder,
        'extension': extension,
        'kind': kind.name,
        'sizeBytes': sizeBytes,
        'addedAtMs': addedAtMs,
        'isFavorite': isFavorite,
        'progress': progress,
        'notes': notes.map((n) => n.toJson()).toList(),
      };

  static FileItem fromJson(Map<String, Object?> map) {
    final rawNotes = map['notes'];
    final notesList = <FileNote>[];
    if (rawNotes is List) {
      for (final entry in rawNotes) {
        if (entry is Map) {
          notesList.add(FileNote.fromJson(entry.cast<String, Object?>()));
        }
      }
    }
    final ext = ((map['extension'] as String?) ?? '').toLowerCase();
    return FileItem(
      id: (map['id'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'Untitled',
      path: (map['path'] as String?) ?? '',
      folder: (map['folder'] as String?) ?? 'Downloads',
      extension: ext,
      kind: MediaKindMeta.fromName(map['kind'] as String?),
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      addedAtMs: (map['addedAtMs'] as num?)?.toInt() ?? 0,
      isFavorite: (map['isFavorite'] as bool?) ?? false,
      progress: ((map['progress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
      notes: notesList,
    );
  }
}

String formatBytes(int bytes) {
  if (bytes <= 0) return '0 MB';
  const kb = 1024;
  const mb = kb * 1024;
  const gb = mb * 1024;
  if (bytes >= gb) {
    return '${(bytes / gb).toStringAsFixed(2)} GB';
  }
  if (bytes >= mb) {
    return '${(bytes / mb).toStringAsFixed(1)} MB';
  }
  if (bytes >= kb) {
    return '${(bytes / kb).toStringAsFixed(0)} KB';
  }
  return '$bytes B';
}
