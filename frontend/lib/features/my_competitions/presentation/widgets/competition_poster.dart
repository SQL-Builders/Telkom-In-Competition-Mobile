import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Competition poster with a layout-safe placeholder when the url is missing
/// or empty, or the image fails to load (PRD §7.6.A, §9.3/§14.5).
///
/// Extracted from the shared `CompetitionCard`
/// (`explore/presentation/widgets/competition_card.dart`) so the Update Status
/// information card can render exactly the same poster before the status list.
/// The optional [width], [height] and [borderRadius] additionally let the
/// Competition Detail screen render it as a wide banner with its own corner
/// radius.
class CompetitionPoster extends StatelessWidget {
  const CompetitionPoster({
    super.key,
    required this.posterUrl,
    this.size = 64,
    this.width,
    this.height,
    this.borderRadius = 10,
  });

  /// Poster/thumbnail URL; `null` or an empty string shows the placeholder.
  final String? posterUrl;

  /// Width and height of the (square) poster.
  final double size;

  /// Optional explicit width; falls back to [size] when `null`.
  final double? width;

  /// Optional explicit height; also drives the size of the placeholder icon
  /// and falls back to [size] when `null`.
  final double? height;

  /// Corner radius of the poster; `10` by default (card thumbnail).
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = posterUrl;
    final placeholderSize = height ?? size;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width ?? size,
        height: height ?? size,
        child: url == null || url.isEmpty
            ? _PosterPlaceholder(size: placeholderSize)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _PosterPlaceholder(size: placeholderSize),
                loadingBuilder: (context, child, loadingProgress) =>
                    loadingProgress == null
                    ? child
                    : _PosterPlaceholder(size: placeholderSize),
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
