import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/utils/my_competitions_formatters.dart';
import 'package:flutter/material.dart';

/// Summarizes a single competition participation (PRD §7.6).
class CompetitionCard extends StatelessWidget {
  const CompetitionCard({
    super.key,
    required this.participation,
    required this.onTap,
    required this.onUpdateStatus,
    required this.onToggleBookmark,
  });

  final CompetitionParticipation participation;
  final VoidCallback onTap;
  final VoidCallback onUpdateStatus;

  /// Called when the user taps the bookmark button.
  ///
  /// PRD v1.0 §9.8 explicitly allows the change to be stored in local state
  /// for the initial implementation ("perubahan dapat disimpan pada state
  /// lokal"); syncing with the API follows once the endpoint exists (PRD v1.0
  /// §13.2 Update Bookmark).
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final mode = participation.mode;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Poster(posterUrl: participation.posterUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _StatusBadge(status: participation.status),
                        const Spacer(),
                        IconButton(
                          onPressed: onToggleBookmark,
                          tooltip: 'Bookmark',
                          icon: Icon(
                            participation.isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: participation.isBookmarked
                                ? AppColors.primary
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      participation.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _MetaRow(
                      icon: Icons.calendar_today_rounded,
                      text: formatCompetitionDateRange(
                        participation.startDate,
                        participation.endDate,
                      ),
                    ),
                    if (mode != null) ...[
                      const SizedBox(height: 4),
                      _MetaRow(
                        icon: switch (mode) {
                          CompetitionMode.online => Icons.wifi_rounded,
                          CompetitionMode.offline => Icons.location_on_rounded,
                          CompetitionMode.hybrid => Icons.sync_alt_rounded,
                        },
                        text: mode.label,
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: onUpdateStatus,
                        child: const Text('Update Status'),
                      ),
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

/// Competition poster with a layout-safe placeholder when the url is missing
/// or empty or the image fails to load (PRD §7.6.A, §9.3/§14.5).
class _Poster extends StatelessWidget {
  const _Poster({required this.posterUrl});

  final String? posterUrl;

  @override
  Widget build(BuildContext context) {
    final url = posterUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 64,
        height: 64,
        child: url == null || url.isEmpty
            ? const _PosterPlaceholder()
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const _PosterPlaceholder(),
                loadingBuilder: (context, child, loadingProgress) =>
                    loadingProgress == null
                    ? child
                    : const _PosterPlaceholder(),
              ),
      ),
    );
  }
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.surfaceSecondary,
      child: Center(
        child: Icon(
          Icons.emoji_events_outlined,
          color: AppColors.muted,
          size: 28,
        ),
      ),
    );
  }
}

/// Status pill for the card (PRD §7.6.B/§11.2).
///
/// The color mapping is PROVISIONAL: it reuses the existing semantic tokens
/// until the final per-status palette is confirmed by the design/Update
/// Status PRD.
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final ParticipationStatus status;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = switch (status) {
      ParticipationStatus.planned => (AppColors.info, AppColors.infoLight),
      ParticipationStatus.preparing => (
        AppColors.warning,
        AppColors.warningLight,
      ),
      ParticipationStatus.registered => (
        AppColors.primary,
        AppColors.primaryLight,
      ),
      ParticipationStatus.completed => (
        AppColors.success,
        AppColors.successLight,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

/// Small trailing icon row used for the date and mode lines.
class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.muted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
