import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/my_competitions/presentation/widgets/competition_information_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_disclaimer.dart';
import 'package:app/features/my_competitions/presentation/widgets/status_selection_card.dart';
import 'package:app/features/my_competitions/presentation/widgets/update_status_bottom_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Full-screen "Update Status" flow for one competition participation.
///
/// Replaces the provisional bottom sheet: the participation is pushed in as
/// the navigation extra and shown together with every selectable status.
/// Leaving the screen without saving (back/cancel) discards the selection and
/// never auto-saves (Update Status spec §3); the screen persists through the
/// controller before popping with the new status, and Save is disabled while
/// the selection is unchanged (Update Status spec §13, Default State).
class UpdateStatusScreen extends ConsumerStatefulWidget {
  const UpdateStatusScreen({super.key, this.participation});

  /// Participation whose status is being updated.
  ///
  /// `null` when the screen is opened directly by URL without the navigation
  /// extra; the screen then shows a defensive "not found" state.
  final CompetitionParticipation? participation;

  @override
  ConsumerState<UpdateStatusScreen> createState() => _UpdateStatusScreenState();
}

class _UpdateStatusScreenState extends ConsumerState<UpdateStatusScreen> {
  ParticipationStatus? _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.participation?.status;
  }

  /// Whether the selection differs from the persisted status.
  bool get _hasChanges => _selected != widget.participation!.status;

  /// Whether Save Changes may run: a real change is pending and no save is in
  /// flight (Update Status spec §13, Default State).
  bool get _canSave => _hasChanges && !_saving;

  @override
  Widget build(BuildContext context) {
    final participation = widget.participation;

    if (participation == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          centerTitle: true,
          leading: const BackButton(),
          title: const Text('Update Status'),
        ),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.emoji_events_outlined,
                size: 48,
                color: AppColors.muted,
              ),
              SizedBox(height: 12),
              Text(
                'Competition not found.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      // Block system back while a save is in flight; the flow must finish and
      // pop with the persisted result itself.
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          centerTitle: true,
          title: const Text('Update Status'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CompetitionInformationCard(participation: participation),
                const SizedBox(height: 24),
                const Text(
                  'Choose a status',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                RadioGroup<ParticipationStatus>(
                  groupValue: _selected,
                  onChanged: (value) {
                    if (!_saving && value != null) {
                      setState(() => _selected = value);
                    }
                  },
                  child: Column(
                    children: [
                      for (final status in ParticipationStatus.values) ...[
                        if (status != ParticipationStatus.values.first)
                          const SizedBox(height: 12),
                        StatusSelectionCard(
                          status: status,
                          selected: status == _selected,
                          onSelected: _saving
                              ? null
                              : () => setState(() => _selected = status),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const StatusDisclaimer(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: UpdateStatusBottomActions(
          onCancel: _saving ? null : _cancel,
          onSave: _canSave ? _saveChanges : null,
          saving: _saving,
        ),
      ),
    );
  }

  /// Persists the selected status, then pops with it so the caller can
  /// confirm; on failure the selection is kept so the user can retry.
  Future<void> _saveChanges() async {
    if (_saving) {
      return; // re-entry guard; the Save button is disabled as well
    }
    final selected = _selected;
    if (selected == null) {
      return; // defensive: Save is disabled until a status is selected
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(myCompetitionsControllerProvider.notifier)
          .updateStatus(widget.participation!.id, selected);
      if (!mounted) {
        return;
      }
      context.pop(selected);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not update status. Please try again.'),
        ),
      );
    }
  }

  /// Leaves the screen without saving, discarding any selection (Update
  /// Status spec §3: the flow never auto-saves).
  void _cancel() {
    if (_saving) {
      return;
    }
    context.pop();
  }
}
