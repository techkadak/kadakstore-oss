import 'dart:typed_data';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cleaner_models.dart';
import '../providers/cleaner_provider.dart';
import 'cleaner_theme.dart';

class CleanerThumbnailBox extends ConsumerStatefulWidget {
  final CleanerFileItem item;
  final double size;
  final double radius;

  const CleanerThumbnailBox({
    super.key,
    required this.item,
    this.size = 54,
    this.radius = 14,
  });

  @override
  ConsumerState<CleanerThumbnailBox> createState() =>
      _CleanerThumbnailBoxState();
}

class _CleanerThumbnailBoxState extends ConsumerState<CleanerThumbnailBox> {
  Future<Uint8List?>? _thumbFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CleanerThumbnailBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.uri != widget.item.uri) {
      _load();
    }
  }

  void _load() {
    if (widget.item.isVisualMedia && widget.item.uri.isNotEmpty) {
      _thumbFuture = ref
          .read(cleanerPlatformProvider)
          .getThumbnail(
            widget.item.uri,
            maxPx: (widget.size * 2.5).round().clamp(128, 360),
          );
    } else {
      _thumbFuture = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (icon, accent) = _iconForItem(widget.item);
    final placeholder = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.25),
            accent.withValues(alpha: 0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, color: accent, size: widget.size * 0.46),
    );

    if (_thumbFuture == null) return placeholder;

    return FutureBuilder<Uint8List?>(
      future: _thumbFuture,
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes == null || bytes.isEmpty) return placeholder;
        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.radius),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => placeholder,
                ),
                if (widget.item.category == 'video')
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  (IconData, Color) _iconForItem(CleanerFileItem f) => switch (f.category) {
    'image' => (Icons.image_rounded, context.cleanerPalette.cyan),
    'video' => (Icons.videocam_rounded, context.cleanerPalette.purple),
    'audio' => (Icons.audiotrack_rounded, context.cleanerPalette.indigo),
    'document' => (
      Icons.description_rounded,
      context.cleanerPalette.electricBlue,
    ),
    'apk' => (Icons.android_rounded, context.cleanerPalette.mint),
    'folder' => (Icons.folder_open_rounded, context.cleanerPalette.amber),
    'download' => (
      Icons.download_for_offline_rounded,
      context.cleanerPalette.cyan,
    ),
    _ => (Icons.cleaning_services_rounded, context.cleanerPalette.coral),
  };
}

class CleanerSelectableFileTile extends ConsumerWidget {
  final CleanerFileItem item;
  final bool selected;
  final VoidCallback onToggle;

  const CleanerSelectableFileTile({
    super.key,
    required this.item,
    required this.selected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CleanerGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        borderRadius: 18,
        glowColor: selected
            ? context.cleanerPalette.cyan
            : context.cleanerPalette.electricBlue,
        onTap: onToggle,
        child: Row(
          children: [
            CleanerThumbnailBox(item: item, size: 50, radius: 13),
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
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        item.isFolder
                            ? 'Empty folder'
                            : formatCleanerBytes(item.sizeBytes),
                        style: TextStyle(
                          color: context.cleanerPalette.cyan,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (item.modifiedMillis > 0)
                        Text(
                          '• ${formatCleanerDate(item.modifiedMillis)}',
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(fontSize: 11),
                        ),
                      if (item.tag != null && item.tag!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.cleanerPalette.purple.withValues(
                              alpha: 0.16,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.tag!,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: context.cleanerPalette.purple,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (item.bucketName.isNotEmpty ||
                      (item.path?.isNotEmpty ?? false))
                    Text(
                      item.path ?? item.bucketName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(fontSize: 10.5),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Inspect / Open',
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              onPressed: () => showCleanerFilePreviewSheet(context, ref, item),
            ),
            Checkbox(
              value: selected,
              activeColor: context.cleanerPalette.cyan,
              checkColor: Colors.black,
              onChanged: (_) => onToggle(),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showCleanerFilePreviewSheet(
  BuildContext context,
  WidgetRef ref,
  CleanerFileItem item,
) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CleanerThumbnailBox(item: item, size: 84, radius: 18),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatCleanerBytes(item.sizeBytes)} • ${formatCleanerDate(item.modifiedMillis)}',
                          style: TextStyle(
                            color: context.cleanerPalette.cyan,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        if (item.resolutionLabel.isNotEmpty)
                          Text(
                            'Resolution: ${item.resolutionLabel}',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (item.bucketName.isNotEmpty)
                Text(
                  'Folder / Bucket: ${item.bucketName}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              if (item.path != null && item.path!.isNotEmpty)
                Text(
                  'Location: ${item.path}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              if (item.hash != null)
                Text(
                  'SHA-256: ${item.hash!.substring(0, 16)}...',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Close'),
                    ),
                  ),
                  if (!item.isFolder) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: CleanerGradientButton(
                        label: 'Open File',
                        icon: Icons.open_in_new_rounded,
                        onPressed: () async {
                          await ref
                              .read(cleanerPlatformProvider)
                              .openFileInSystem(
                                item.uri,
                                mimeType: item.mimeType,
                              );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
