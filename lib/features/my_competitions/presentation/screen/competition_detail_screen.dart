import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// TEMPORARY placeholder for the Competition Detail screen (PRD §5.2/§16).
///
/// Competition Detail is out of scope for the My Competitions PRD; this
/// screen only proves the navigation from a competition card and will be
/// replaced by the dedicated detail screen in a later iteration.
class CompetitionDetailScreen extends StatelessWidget {
  const CompetitionDetailScreen({super.key, required this.competitionId});

  /// Identifier of the competition to display.
  final String competitionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Competition Detail'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.emoji_events_outlined,
                size: 48,
                color: AppColors.muted,
              ),
              const SizedBox(height: 12),
              Text(
                'Competition ID: $competitionId',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Full competition detail is coming soon.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
