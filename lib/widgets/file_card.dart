import 'package:material_ui/material_ui.dart';

import '../models/file_item.dart';

IconData iconForKind(MediaKind kind) {
  switch (kind) {
    case MediaKind.all:
      return Icons.folder_copy_outlined;
    case MediaKind.videos:
      return Icons.videocam_outlined;
    case MediaKind.photos:
      return Icons.photo_library_outlined;
    case MediaKind.documents:
      return Icons.description_outlined;
    case MediaKind.audio:
      return Icons.audiotrack_outlined;
    case MediaKind.archives:
      return Icons.folder_zip_outlined;
    case MediaKind.other:
      return Icons.insert_drive_file_outlined;
  }
}

class FileCard extends StatelessWidget {
  const FileCard({
    super.key,
    required this.item,
    required this.isQueued,
    required this.roundness,
    required this.onTap,
    required this.onToggleQueue,
    required this.onToggleFavorite,
  });

  final FileItem item;
  final bool isQueued;
  final double roundness;
  final VoidCallback onTap;
  final VoidCallback onToggleQueue;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final extBadge = item.extension.isEmpty ? 'FILE' : item.extension.toUpperCase();

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(roundness),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular((roundness - 4).clamp(8, 22)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(iconForKind(item.kind), color: cs.primary, size: 22),
                    Text(
                      extBadge.length > 4 ? extBadge.substring(0, 4) : extBadge,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.folder} • ${item.formattedSize}${item.notes.isNotEmpty ? ' • ${item.notes.length} note${item.notes.length == 1 ? '' : 's'}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    if (item.supportsResume && item.progress > 0) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: item.progress,
                          minHeight: 5,
                          backgroundColor: cs.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: item.isFavorite ? 'Remove favorite' : 'Favorite',
                onPressed: onToggleFavorite,
                icon: Icon(
                  item.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: item.isFavorite ? cs.error : cs.onSurfaceVariant,
                  size: 20,
                ),
              ),
              IconButton(
                tooltip: isQueued ? 'Remove from queue' : 'Add to queue',
                onPressed: onToggleQueue,
                style: IconButton.styleFrom(
                  backgroundColor:
                      isQueued ? cs.primary : cs.surfaceContainerHighest,
                  foregroundColor:
                      isQueued ? cs.onPrimary : cs.onSurfaceVariant,
                ),
                icon: Icon(
                  isQueued
                      ? Icons.playlist_add_check_rounded
                      : Icons.playlist_add_rounded,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
