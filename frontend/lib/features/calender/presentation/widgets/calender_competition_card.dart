import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:flutter/material.dart';

class CalendarCompetitionCard extends StatelessWidget {
  const CalendarCompetitionCard({
    super.key,
    required this.competition,
    required this.isBookmarked,
    required this.onBookmark,
    required this.onTap,
  });

  final Competition competition;
  final bool isBookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Poster
              SizedBox(
                width: 112,
                height: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _CompetitionPoster(competition: competition),
                ),
              ),

              const SizedBox(width: 12),

              // Competition Information
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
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
                          ),
                        ),

                        const Spacer(),

                        // Bookmark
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

                    // Title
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

                    // Deadline and Format
                    Wrap(
                      spacing: 12,
                      runSpacing: 5,
                      children: [
                        _MetaItem(
                          icon: Icons.calendar_today_outlined,
                          label: MaterialLocalizations.of(context)
                              .formatMediumDate(competition.deadline),
                        ),
                        _MetaItem(
                          icon: competition.format == CompetitionFormat.offline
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
        ),
      ),
    );
  }
}

// Competition Poster
class _CompetitionPoster extends StatelessWidget {
  const _CompetitionPoster({required this.competition});

  final Competition competition;

  @override
  Widget build(BuildContext context) {
    final url = competition.posterUrl;

    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return _FallbackPoster(competition: competition);
        },
      );
    }

    return _FallbackPoster(competition: competition);
  }
}

// Fallback Poster
class _FallbackPoster extends StatelessWidget {
  const _FallbackPoster({required this.competition});

  final Competition competition;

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
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.emoji_events_rounded, color: Colors.white, size: 12),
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
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.muted),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }
}

extension CalendarCompetitionFormatLabel on CompetitionFormat {
  String get label => switch (this) {
    CompetitionFormat.online => 'Online',
    CompetitionFormat.hybrid => 'Hybrid',
    CompetitionFormat.offline => 'Offline',
  };
}
