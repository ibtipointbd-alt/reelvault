import 'package:material_ui/material_ui.dart';

import '../data/local_store.dart';
import '../models/file_item.dart';
import 'file_card.dart';
import 'text_prompt_dialog.dart';

Future<void> showFileActionsSheet({
  required BuildContext context,
  required LocalStore store,
  required String fileId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return _FileActionsContent(store: store, fileId: fileId);
    },
  );
}

class _FileActionsContent extends StatefulWidget {
  const _FileActionsContent({
    required this.store,
    required this.fileId,
  });

  final LocalStore store;
  final String fileId;

  @override
  State<_FileActionsContent> createState() => _FileActionsContentState();
}

class _FileActionsContentState extends State<_FileActionsContent> {
  final TextEditingController _timestampController =
      TextEditingController(text: '00:00');
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _timestampController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  FileItem? _findItem() {
    for (final item in widget.store.allFiles) {
      if (item.id == widget.fileId) return item;
    }
    return null;
  }

  Future<void> _promptRename(FileItem item) async {
    final updated = await showTextPromptDialog(
      context: context,
      title: 'Rename file',
      hintText: 'Enter new file name',
      confirmLabel: 'Save',
      initialValue: item.name,
    );
    if (updated != null && updated.trim().isNotEmpty) {
      widget.store.renameFile(item.id, updated);
    }
  }

  Future<void> _promptMoveFolder(FileItem item) async {
    final target = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Move to folder'),
        children: widget.store.movableFolders
            .map(
              (folder) => SimpleDialogOption(
                onPressed: () => Navigator.of(dialogContext).pop(folder),
                child: Row(
                  children: [
                    Icon(
                      folder == item.folder
                          ? Icons.folder_rounded
                          : Icons.folder_outlined,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(folder),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
    if (target != null) {
      widget.store.moveFileToFolder(item.id, target);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final item = _findItem();
        if (item == null) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text('File was removed from the index.'),
          );
        }

        final cs = Theme.of(context).colorScheme;
        final isQueued = widget.store.isQueued(item.id);
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(iconForKind(item.kind), color: cs.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.kind.label} • ${item.folder} • ${item.formattedSize}',
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (item.path.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        item.path,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        avatar: Icon(
                          item.isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 18,
                          color: item.isFavorite ? cs.error : cs.primary,
                        ),
                        label: Text(item.isFavorite ? 'Favorited' : 'Favorite'),
                        onPressed: () => widget.store.toggleFavorite(item.id),
                      ),
                      ActionChip(
                        avatar: Icon(
                          isQueued
                              ? Icons.playlist_remove_rounded
                              : Icons.playlist_add_rounded,
                          size: 18,
                        ),
                        label: Text(isQueued ? 'In Queue' : 'Add to Queue'),
                        onPressed: () => widget.store.toggleQueue(item.id),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.drive_file_rename_outline, size: 18),
                        label: const Text('Rename'),
                        onPressed: () => _promptRename(item),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.drive_file_move_outlined, size: 18),
                        label: const Text('Move'),
                        onPressed: () => _promptMoveFolder(item),
                      ),
                    ],
                  ),
                  if (item.supportsResume) ...[
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Resume Progress',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '${(item.progress * 100).round()}%',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                    Slider(
                      value: item.progress,
                      onChanged: (value) =>
                          widget.store.setFileProgress(item.id, value),
                    ),
                  ],
                  const Divider(height: 26),
                  const Text(
                    'Personal Notes & Timestamps',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SizedBox(
                        width: 82,
                        child: TextField(
                          controller: _timestampController,
                          decoration: const InputDecoration(
                            labelText: 'Time',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            hintText: 'Add a quick note...',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () {
                          final text = _noteController.text.trim();
                          if (text.isEmpty) return;
                          widget.store.addNote(
                            item.id,
                            _timestampController.text,
                            text,
                          );
                          _noteController.clear();
                        },
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  if (item.notes.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ...item.notes.map(
                      (note) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: cs.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                note.timestampLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: cs.onPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(note.text)),
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () =>
                                  widget.store.removeNote(item.id, note.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.error,
                        side: BorderSide(color: cs.error.withValues(alpha: 0.45)),
                      ),
                      onPressed: () {
                        widget.store.removeFile(item.id);
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Remove from Offline Index'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
