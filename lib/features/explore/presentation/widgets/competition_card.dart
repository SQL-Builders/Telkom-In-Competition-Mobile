import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:flutter/material.dart';

/// Card that presents an explore [Competition] in list layouts.
///
/// Reused by other features that need an optional status badge, footer or
/// date label on top of the standard card content.
class CompetitionCard extends StatelessWidget {
  const CompetitionCard({
    super.key,
    required this.competition,
    this.isBookmarked = false,
    this.onBookmark,
    this.onTap,
    this.statusBadge,
    this.footer,
    this.dateLabel,
    this.showFormatMeta = true,
    this.showPosterYear = true,
  });

  /// Competition rendered by the card.
  final Competition competition;

  /// Whether the competition is bookmarked.
  final bool isBookmarked;

  /// Toggles the bookmark; when `null` the bookmark button is hidden.
  final VoidCallback? onBookmark;

  /// Invoked when the card is tapped.
  final VoidCallback? onTap;

  /// Optional badge placed after the category chip; `null` renders nothing.
  final Widget? statusBadge;

  /// Optional full-width content below the main row; `null` renders nothing.
  final Widget? footer;

  /// Overrides the first meta item text (the deadline date) when non-null.
  final String? dateLabel;

  /// Whether the second meta item (the format/mode row) is rendered.
  ///
  /// Defaults to `true`; surfaces that show mode information through their own
  /// widgets can pass `false` to omit it.
  final bool showFormatMeta;

  /// Whether the gradient fallback poster renders the deadline year.
  ///
  /// Defaults to `true`. Callers whose [competition.deadline] is a fabricated
  /// placeholder (for example a synthetic date used only to satisfy the
  /// non-null `deadline` contract) must pass `false` so the placeholder year
  /// is never shown.
  final bool showPosterYear;

  @override
  Widget build(BuildContext context) {
    final categoryChip = competition.category.isEmpty
        ? null
        : DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              child: Text(
                competition.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080F172A),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 112,
                    height: 150,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: _CompetitionPoster(
                        competition: competition,
                        showYear: showPosterYear,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (statusBadge == null) ...[
                              if (categoryChip != null)
                                Flexible(child: categoryChip),
                              const Spacer(),
                            ] else ...[
                              // Natural-width children that wrap onto a
                              // second run when the category chip and the
                              // badge do not fit side by side, so neither
                              // label is starved nor overflows the row.
                              Expanded(
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [?categoryChip, ?statusBadge],
                                ),
                              ),
                            ],
                            if (onBookmark != null)
                              SizedBox(
                                width: 34,
                                height: 34,
                                child: IconButton(
                                  tooltip: isBookmarked
                                      ? 'Remove bookmark'
                                      : 'Bookmark',
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  onPressed: onBookmark,
                                  style: IconButton.styleFrom(
                                    backgroundColor: isBookmarked
                                        ? AppColors.primaryLight
                                        : Colors.transparent,
                                    foregroundColor: isBookmarked
                                        ? AppColors.primary
                                        : AppColors.ink,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: Icon(
                                    isBookmarked
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    size: 19,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          competition.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 14,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 5,
                          children: [
                            _MetaItem(
                              icon: Icons.calendar_today_outlined,
                              label:
                                  dateLabel ??
                                  MaterialLocalizations.of(context)
                                      .formatMediumDate(competition.deadline),
                            ),
                            if (showFormatMeta)
                              _MetaItem(
                                icon:
                                    competition.format ==
                                        CompetitionFormat.offline
                                    ? Icons.location_on_outlined
                                    : Icons.language_rounded,
                                label: competition.format.label,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: footer!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompetitionPoster extends StatelessWidget {
  const _CompetitionPoster({required this.competition, required this.showYear});

  final Competition competition;
  final bool showYear;

  @override
  Widget build(BuildContext context) {
    final url = competition.posterUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            _FallbackPoster(competition: competition, showYear: showYear),
      );
    }
    return _FallbackPoster(competition: competition, showYear: showYear);
  }
}

class _FallbackPoster extends StatelessWidget {
  const _FallbackPoster({required this.competition, required this.showYear});

  final Competition competition;
  final bool showYear;

  @override
  Widget build(BuildContext context) {
    final colors = switch (competition.category) {
      'UI/UX Design' => const [Color(0xFFF02C52), Color(0xFFB9082F)],
      'Programming' => const [Color(0xFF45464D), Color(0xFF202127)],
      'Data Science' => const [Color(0xFFEE4868), Color(0xFFC30B37)],
      _ => const [Color(0xFF45464D), Color(0xFF202127)],
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    color: Colors.white,
                    size: 12,
                  ),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Telkom-In-Competition',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                competition.category.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFDADAE0),
                  fontSize: 7,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                competition.title,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1.12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (showYear) ...[
                const SizedBox(height: 5),
                Text(
                  '${competition.deadline.year}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Color(0xFFDADAE0),
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: AppColors.muted),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ),
    ],
  );
}

/// Human-readable label for an explore [CompetitionFormat].
extension CompetitionFormatLabel on CompetitionFormat {
  String get label => switch (this) {
    CompetitionFormat.online => 'Online',
    CompetitionFormat.hybrid => 'Hybrid',
    CompetitionFormat.offline => 'Offline',
  };
}
