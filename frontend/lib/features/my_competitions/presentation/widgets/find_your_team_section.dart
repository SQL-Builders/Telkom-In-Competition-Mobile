import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/features/my_competitions/domain/team_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Find Your Team section of the Competition Detail screen.
class FindYourTeamSection extends ConsumerWidget {
  const FindYourTeamSection({
    super.key,
    required this.teams,
    required this.onActionTap,
  });

  /// Team previews rendered as cards; an empty list shows the empty state.
  final List<TeamPreview> teams;

  /// Called when any action button is tapped; the screen decides how to
  /// handle navigation or feedback.
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLocaleProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.t(lang, 'fyt.title'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppStrings.t(lang, 'fyt.subtitle'),
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onActionTap,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(AppStrings.t(lang, 'fyt.find_teammates')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: onActionTap,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(AppStrings.t(lang, 'fyt.create_team')),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (teams.isEmpty)
          Text(
            AppStrings.t(lang, 'fyt.empty'),
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          )
        else
          for (var index = 0; index < teams.length; index++) ...[
            if (index > 0) const SizedBox(height: 10),
            _TeamPreviewCard(
              team: teams[index],
              lang: lang,
              onActionTap: onActionTap,
            ),
          ],
      ],
    );
  }
}

class _TeamPreviewCard extends StatelessWidget {
  const _TeamPreviewCard({
    required this.team,
    required this.lang,
    required this.onActionTap,
  });

  final TeamPreview team;
  final AppLanguage lang;
  final VoidCallback onActionTap;

  @override
  Widget build(BuildContext context) {
    final needs = team.needs;
    final isFull = team.isFull;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${AppStrings.t(lang, 'fyt.led_by')} ${team.leaderName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isFull
                      ? AppColors.surfaceSecondary
                      : AppColors.successLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isFull
                      ? AppStrings.t(lang, 'fyt.full')
                      : AppStrings.t(lang, 'fyt.open'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isFull ? AppColors.textSecondary : AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            team.description,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          if (team.skills.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in team.skills)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      skill,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Text(
            '${team.memberCount}/${team.maxMembers} ${AppStrings.t(lang, 'team.members').toLowerCase()}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          if (!isFull && needs != null) ...[
            const SizedBox(height: 4),
            Text(
              '${AppStrings.t(lang, 'fyt.needs')}: $needs',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ] else if (isFull) ...[
            const SizedBox(height: 4),
            Text(
              AppStrings.t(lang, 'fyt.complete'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onActionTap,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: Text(AppStrings.t(lang, 'fyt.view_team')),
                ),
              ),
              const SizedBox(width: 10),
              if (isFull)
                const Expanded(child: SizedBox.shrink())
              else
                Expanded(
                  child: FilledButton(
                    onPressed: onActionTap,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(AppStrings.t(lang, 'fyt.request_join')),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
