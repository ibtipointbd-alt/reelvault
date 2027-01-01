import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/local_store.dart';
import '../models/file_item.dart';
import '../theme/app_theme.dart';
import '../widgets/activity_sheet.dart';
import '../widgets/file_actions_sheet.dart';
import '../widgets/file_card.dart';
import '../widgets/text_prompt_dialog.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final LocalStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _tabIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _importLocalFiles() async {
    try {
      final picked = await FilePicker.pickFiles(type: FileType.any);
      if (picked.isEmpty) return;

      final items = <ImportedFileData>[];
      for (final file in picked) {
        final size = file.lengthSync() ?? (await file.length()) ?? 0;
        items.add(
          ImportedFileData(
            name: file.name,
            path: file.path ?? '',
            extension: file.extension ?? '',
            sizeBytes: size,
          ),
        );
      }
      final added = widget.store.importFiles(items);
      _showMessage(
        added > 0
            ? 'Added $added local ${added == 1 ? 'file' : 'files'} to ReelVault.'
            : 'Selected files are already in your index.',
      );
    } catch (_) {
      _showMessage('Unable to open file picker on this device.');
    }
  }

  Future<void> _exportBackup() async {
    try {
      final jsonBytes = Uint8List.fromList(utf8.encode(widget.store.exportJson()));
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Export ReelVault Backup',
        fileName: 'reelvault-backup.json',
        bytes: jsonBytes,
      );
      if (savedUri != null) {
        _showMessage('Offline backup saved.');
      }
    } catch (_) {
      _showMessage('Backup export failed.');
    }
  }

  Future<void> _restoreBackup() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final err = widget.store.importJson(utf8.decode(bytes));
      if (err != null) {
        _showMessage(err);
      } else {
        _showMessage('Backup restored successfully.');
      }
    } catch (_) {
      _showMessage('Could not restore backup file.');
    }
  }

  Future<void> _promptNewFolder() async {
    final name = await showTextPromptDialog(
      context: context,
      title: 'New Folder',
      hintText: 'e.g. Tutorials, Work',
      confirmLabel: 'Create',
    );
    if (name != null && name.trim().isNotEmpty) {
      final created = widget.store.addCustomFolder(name);
      _showMessage(
        created ? 'Created folder "${name.trim()}".' : 'Folder already exists.',
      );
    }
  }

  Future<void> _confirmReset() async {
    var resetAppearance = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Reset Index & Filters?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This clears all indexed file entries, folders, queue items, and notes. Files on device storage are not deleted.',
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: resetAppearance,
                  title: const Text('Also restore default theme'),
                  onChanged: (v) =>
                      setDialogState(() => resetAppearance = v ?? false),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Reset'),
              ),
            ],
          );
        },
      ),
    );
    if (confirmed == true) {
      _searchController.clear();
      widget.store.clearAllData(resetAppearance: resetAppearance);
      if (mounted) {
        setState(() => _tabIndex = 0);
      }
      _showMessage('Offline index reset cleanly.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            IndexedStack(
              index: _tabIndex,
              children: [
                _buildHomeTab(store, cs),
                _buildBrowseTab(store, cs),
                _buildQueueTab(store, cs),
                _buildSettingsTab(store, cs),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                top: false,
                child: _buildBottomNav(store, cs),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(LocalStore store, ColorScheme cs) {
    return Container(
      height: 62,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: cs.onSurface.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _navButton(
            icon: Icons.home_rounded,
            tooltip: 'Home',
            index: 0,
            cs: cs,
          ),
          _navButton(
            icon: Icons.grid_view_rounded,
            tooltip: 'Categories',
            index: 1,
            cs: cs,
          ),
          _navButton(
            icon: Icons.play_arrow_rounded,
            tooltip: 'Queue',
            index: 2,
            cs: cs,
            badgeCount: store.queue.length,
          ),
          _navButton(
            icon: Icons.settings_rounded,
            tooltip: 'Settings',
            index: 3,
            cs: cs,
          ),
        ],
      ),
    );
  }

  Widget _navButton({
    required IconData icon,
    required String tooltip,
    required int index,
    required ColorScheme cs,
    int badgeCount = 0,
  }) {
    final active = _tabIndex == index;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: tooltip,
          onPressed: () => setState(() => _tabIndex = index),
          style: IconButton.styleFrom(
            minimumSize: const Size(46, 46),
            backgroundColor: active ? cs.primary : Colors.transparent,
            foregroundColor: active ? cs.onPrimary : cs.onSurfaceVariant,
          ),
          icon: Icon(icon),
        ),
        if (badgeCount > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: cs.error,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                badgeCount > 99 ? '99+' : '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHomeTab(LocalStore store, ColorScheme cs) {
    final filtered = store.files;
    final resumeItem = store.continueWatchingItem;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
            decoration: BoxDecoration(
              color: cs.primary,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'ReelVault',
                      style: TextStyle(
                        color: cs.onPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => showActivitySheet(
                        context: context,
                        store: store,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Offline • ${formatBytes(store.totalBytes)}',
                          style: TextStyle(
                            color: cs.onPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  onChanged: store.setSearch,
                  decoration: InputDecoration(
                    hintText: 'Search videos, photos, docs, zip...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: store.searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              store.setSearch('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : IconButton(
                            tooltip: 'Import files',
                            onPressed: _importLocalFiles,
                            icon: const Icon(Icons.add_circle_outline_rounded),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: _buildKindStrip(store, cs)),
        SliverToBoxAdapter(child: _buildFolderStrip(store, cs)),
        if (resumeItem != null &&
            store.selectedKind == MediaKind.all &&
            store.searchQuery.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Card(
                color: cs.primary,
                child: InkWell(
                  borderRadius: BorderRadius.circular(store.roundness),
                  onTap: () => showFileActionsSheet(
                    context: context,
                    store: store,
                    fileId: resumeItem.id,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Continue Watching',
                          style: TextStyle(
                            color: cs.onPrimary.withValues(alpha: 0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          resumeItem.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: cs.onPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: resumeItem.progress,
                            minHeight: 6,
                            backgroundColor: Colors.white.withValues(alpha: 0.25),
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (filtered.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(
                children: [
                  Text(
                    '${filtered.length} ${filtered.length == 1 ? 'file' : 'files'}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<SortMode>(
                    initialValue: store.sortMode,
                    onSelected: store.setSortMode,
                    itemBuilder: (_) => SortMode.values
                        .map(
                          (mode) => PopupMenuItem(
                            value: mode,
                            child: Text(mode.label),
                          ),
                        )
                        .toList(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          store.sortMode.label,
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: cs.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (filtered.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 26,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          iconForKind(store.selectedKind),
                          size: 44,
                          color: cs.primary.withValues(alpha: 0.72),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Clean offline library',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          store.searchQuery.trim().isNotEmpty
                              ? 'No matches for "${store.searchQuery.trim()}" in ${store.selectedKind.label} (${store.selectedFolder}).'
                              : '0 items in ${store.selectedKind.label} • ${store.selectedFolder}. Import local files to populate.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            FilledButton.icon(
                              onPressed: _importLocalFiles,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Import Files'),
                            ),
                            OutlinedButton(
                              onPressed: () => setState(() => _tabIndex = 3),
                              child: const Text('Open Theme & Reset'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 108),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = filtered[index];
                return FileCard(
                  item: item,
                  isQueued: store.isQueued(item.id),
                  roundness: store.roundness,
                  onTap: () => showFileActionsSheet(
                    context: context,
                    store: store,
                    fileId: item.id,
                  ),
                  onToggleQueue: () => store.toggleQueue(item.id),
                  onToggleFavorite: () => store.toggleFavorite(item.id),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildKindStrip(LocalStore store, ColorScheme cs) {
    return SizedBox(
      height: 82,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        scrollDirection: Axis.horizontal,
        itemCount: store.kinds.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final kind = store.kinds[i];
          final active = store.selectedKind == kind;
          return Material(
            color: active ? cs.primary : cs.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(store.roundness),
              side: BorderSide(
                color: active
                    ? Colors.transparent
                    : cs.onSurface.withValues(alpha: 0.08),
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(store.roundness),
              onTap: () => store.setKind(kind),
              child: Container(
                constraints: const BoxConstraints(minWidth: 112),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kind.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: active ? cs.onPrimary : cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${store.countByKind(kind)} items',
                      style: TextStyle(
                        fontSize: 11,
                        color: active
                            ? cs.onPrimary.withValues(alpha: 0.8)
                            : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFolderStrip(LocalStore store, ColorScheme cs) {
    final folders = store.folders;
    return SizedBox(
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        scrollDirection: Axis.horizontal,
        itemCount: folders.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          if (i == folders.length) {
            return ActionChip(
              avatar: const Icon(Icons.create_new_folder_outlined, size: 16),
              label: const Text('New'),
              onPressed: _promptNewFolder,
            );
          }
          final folder = folders[i];
          final active = store.selectedFolder == folder;
          return ChoiceChip(
            label: Text(folder),
            selected: active,
            showCheckmark: false,
            selectedColor: cs.primary,
            backgroundColor: cs.surfaceContainerHighest,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: active ? cs.onPrimary : cs.onSurfaceVariant,
            ),
            side: BorderSide.none,
            shape: const StadiumBorder(),
            onSelected: (_) => store.setFolder(folder),
          );
        },
      ),
    );
  }

  Widget _buildBrowseTab(LocalStore store, ColorScheme cs) {
    final browseKinds = MediaKind.values
        .where((kind) => kind != MediaKind.all)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 108),
      children: [
        Row(
          children: [
            const Text(
              'Storage Categories',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: _importLocalFiles,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Import'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...browseKinds.map(
          (kind) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(store.roundness),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconForKind(kind), color: cs.primary),
                ),
                title: Text(
                  kind.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${store.countByKind(kind)} files • ${formatBytes(store.bytesByKind(kind))}\n${kind.subtitle}',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  store.setKind(kind);
                  store.setFolder('All Folders');
                  setState(() => _tabIndex = 0);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQueueTab(LocalStore store, ColorScheme cs) {
    final queue = store.queue;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 108),
      children: [
        Row(
          children: [
            const Text(
              'Play & Task Queue',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            if (queue.isNotEmpty)
              TextButton(
                onPressed: store.clearQueue,
                child: const Text('Clear'),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (queue.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              '${queue.length} queued • ${formatBytes(store.queueTotalBytes)}',
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
            ),
          ),
        if (queue.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 34),
              child: Column(
                children: [
                  Icon(
                    Icons.playlist_play_rounded,
                    size: 48,
                    color: cs.primary.withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Queue is empty',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add offline videos, audio tracks, or archive tasks here once indexed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...List.generate(queue.length, (index) {
            final item = queue[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: Icon(iconForKind(item.kind), color: cs.primary),
                  title: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${item.folder} • ${item.formattedSize}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: index > 0
                            ? () => store.moveQueueItem(index, -1)
                            : null,
                        icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                      ),
                      IconButton(
                        onPressed: index < queue.length - 1
                            ? () => store.moveQueueItem(index, 1)
                            : null,
                        icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                      ),
                      IconButton(
                        onPressed: () => store.toggleQueue(item.id),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ],
                  ),
                  onTap: () => showFileActionsSheet(
                    context: context,
                    store: store,
                    fileId: item.id,
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildSettingsTab(LocalStore store, ColorScheme cs) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 108),
      children: [
        const Text(
          'Theme & Appearance',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Brand Preset',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BrandPreset.values.map((preset) {
                    final selected = store.preset == preset;
                    return ChoiceChip(
                      label: Text(preset.label),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: cs.primary,
                      backgroundColor: cs.surfaceContainerHighest,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: selected ? cs.onPrimary : cs.onSurface,
                      ),
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      onSelected: (_) => store.setPreset(preset),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile(
            title: const Text(
              'Dark Mode',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Switch surface contrast',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
            value: store.isDark,
            onChanged: store.toggleDark,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Corner Roundness',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    Text('${store.roundness.round()}px'),
                  ],
                ),
                Slider(
                  min: 8,
                  max: 28,
                  value: store.roundness,
                  onChanged: store.setRoundness,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Offline Backup & Restore',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Export or restore your file index, folders, notes, and theme settings as a local JSON file.',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _exportBackup,
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Export JSON'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _restoreBackup,
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Import JSON'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (store.customFolders.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Custom Folders',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: store.customFolders
                        .map(
                          (folder) => InputChip(
                            label: Text(folder),
                            onDeleted: () => store.deleteCustomFolder(folder),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB91C1C),
                  foregroundColor: Colors.white,
                ),
                onPressed: _confirmReset,
                child: const Text('Reset Index & Filters'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
