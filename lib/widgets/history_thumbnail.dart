import 'package:flutter/material.dart';

import '../core/design_tokens.dart';
import '../core/history_store.dart';

/// Thumbnail for a finished entry: network artwork decoded at display
/// size (2x for sharpness), or a kind icon when there is no artwork.
/// Hero wrapping is the caller's job so each screen owns its tag source.
class HistoryThumbnail extends StatelessWidget {
  const HistoryThumbnail({super.key, required this.entry, this.size = 48});

  final HistoryEntry entry;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = Icon(
      entry.kind == HistoryKind.audio ? Icons.music_note : Icons.movie_outlined,
      color: theme.colorScheme.primary,
      size: size * 0.5,
    );
    final url = entry.thumbnailUrl;
    if (url == null || url.isEmpty) {
      // Match the image branch's footprint: a rounded tonal tile so a
      // missing artwork never shrinks the leading column.
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(TalosRadius.thumbnail),
        ),
        child: icon,
      );
    }
    final cache = (size * 2).round();
    return ClipRRect(
      borderRadius: BorderRadius.circular(TalosRadius.thumbnail),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          cacheWidth: cache,
          cacheHeight: cache,
          gaplessPlayback: true,
          filterQuality: FilterQuality.low,
          errorBuilder: (_, _, _) => icon,
        ),
      ),
    );
  }
}
