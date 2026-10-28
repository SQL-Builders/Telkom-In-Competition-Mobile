import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Square competition poster with a layout-safe placeholder when the url is
/// missing or empty, or the image fails to load (PRD §7.6.A, §9.3/§14.5).
///
/// Extracted from `CompetitionCard` so the Update Status information card can
/// render exactly the same poster before the status list.
class CompetitionPoster extends StatelessWidget {
  const CompetitionPoster({super.key, required this.posterUrl, this.size = 64});

  /// Poster/thumbnail URL; `null` or an empty string shows the placeholder.
  final String? posterUrl;

  /// Width and height of the (square) poster.
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = posterUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: url == null || url.isEmpty
            ? _PosterPlaceholder(size: size)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _PosterPlaceholder(size: size),
                loadingBuilder: (context, child, loadingProgress) =>
                    loadingProgress == null
                    ? child
                    : _PosterPlaceholder(size: size),
              ),
      ),
    );
  }
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceSecondary,
      child: Center(
        child: Icon(
          Icons.emoji_events_outlined,
          color: AppColors.muted,
          size: (size * 0.44).roundToDouble(),
        ),
      ),
    );
  }
}
