import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/my_competitions/domain/competition_participation.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/team_finder/domain/team_post.dart';
import 'package:app/features/team_finder/presentation/providers/team_finder_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MyCompetitionTeamCard extends ConsumerWidget {
  const MyCompetitionTeamCard({
    super.key,
    required this.team,
    required this.isLeader,
    required this.onCopyCode,
    this.onOpenRecruitment,
    this.onViewIncoming,
  });

  final TeamPost team;
  final bool isLeader;
  final VoidCallback onCopyCode;
  final VoidCallback? onOpenRecruitment;
  final VoidCallback? onViewIncoming;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLocaleProvider);
    final members = team.members;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_rounded, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  team.teamName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isLeader
                      ? const Color(0xFFFFE8ED)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isLeader
                      ? AppStrings.t(lang, 'team.leader')
                      : AppStrings.t(lang, 'team.member'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isLeader
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (team.inviteCode.isNotEmpty) ...[
            InkWell(
              onTap: onCopyCode,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Text(
                      '${AppStrings.t(lang, 'team.invite_code')}: ',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      team.inviteCode,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      AppStrings.t(lang, 'team.copy'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            '${AppStrings.t(lang, 'team.members')} (${team.currentMembers}/${team.maxMembers})',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          if (members.isEmpty)
            Text(
              '• ${team.leaderName} (Leader)',
              style: const TextStyle(fontSize: 13, color: AppColors.ink),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in members)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (m.isLeader) ...[
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: Color(0xFFD97706),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          m.memberName,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          if (isLeader && !team.isFull) ...[
            const SizedBox(height: 12),
            if (!team.isRecruiting && onOpenRecruitment != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onOpenRecruitment,
                  icon: const Icon(Icons.person_search_rounded, size: 17),
                  label: Text(AppStrings.t(lang, 'team.find_members')),
                ),
              )
            else if (team.isRecruiting && onViewIncoming != null)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onViewIncoming,
                  icon: const Icon(Icons.inbox_rounded, size: 17),
                  label: Text(AppStrings.t(lang, 'team.recruiting_active')),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class TeamRegistrationSheet extends ConsumerStatefulWidget {
  const TeamRegistrationSheet({
    super.key,
    required this.participation,
    required this.maxTeamMembers,
  });

  final CompetitionParticipation participation;
  final int maxTeamMembers;

  @override
  ConsumerState<TeamRegistrationSheet> createState() =>
      _TeamRegistrationSheetState();
}

class _TeamRegistrationSheetState extends ConsumerState<TeamRegistrationSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _createFormKey = GlobalKey<FormState>();
  final _joinFormKey = GlobalKey<FormState>();
  final _teamNameCtrl = TextEditingController();
  final _rolesCtrl = TextEditingController(text: 'UI/UX Designer, Developer');
  final _descCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  bool _publishToTeamFinder = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _teamNameCtrl.dispose();
    _rolesCtrl.dispose();
    _descCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleCreateTeam() async {
    if (!_createFormKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final roles = _rolesCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final effectiveRoles = roles.isEmpty ? ['Team Member'] : roles;
      final desc = _descCtrl.text.trim().isNotEmpty
          ? _descCtrl.text.trim()
          : 'Looking for teammates for ${widget.participation.title}.';

      final created = await ref.read(teamFinderProvider.notifier).createTeam(
        competitionId: widget.participation.competitionId,
        teamName: _teamNameCtrl.text,
        competitionTitle: widget.participation.title,
        category: widget.participation.category ?? 'General',
        description: desc,
        neededRoles: effectiveRoles,
        maxMembers: widget.maxTeamMembers,
        isRecruiting: widget.maxTeamMembers > 1 && _publishToTeamFinder,
      );

      await ref
          .read(myCompetitionsControllerProvider.notifier)
          .addParticipation(
            widget.participation.copyWith(
              status: ParticipationStatus.preparing,
            ),
          );

      if (mounted) {
        Navigator.pop(
          context,
          'Team "${created.teamName}" created! Invite Code: ${created.inviteCode}',
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _handleJoinByCode() async {
    if (!_joinFormKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final result = await ref
          .read(teamFinderProvider.notifier)
          .joinTeamByCode(_codeCtrl.text);

      await ref
          .read(myCompetitionsControllerProvider.notifier)
          .addParticipation(
            widget.participation.copyWith(
              status: ParticipationStatus.preparing,
            ),
          );
      ref.invalidate(
        mySubmissionForCompetitionProvider(widget.participation.competitionId),
      );

      final joinedName = result['team_name']?.toString() ?? 'the team';
      if (mounted) {
        Navigator.pop(context, 'Joined team "$joinedName" successfully!');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLocaleProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              AppStrings.t(lang, 'team.register_title'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.participation.title} · Max ${widget.maxTeamMembers} ${AppStrings.t(lang, 'team.members').toLowerCase()}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              onTap: (_) => setState(() => _error = null),
              tabs: [
                Tab(text: AppStrings.t(lang, 'team.create_tab')),
                Tab(text: AppStrings.t(lang, 'team.join_tab')),
              ],
            ),
            const SizedBox(height: 14),
            AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) {
                if (_tabController.index == 0) {
                  return Form(
                    key: _createFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _teamNameCtrl,
                          decoration: InputDecoration(
                            labelText: AppStrings.t(lang, 'team.name_label'),
                            hintText: 'e.g. Tim Garuda Telkom',
                            border: const OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final t = v?.trim() ?? '';
                            if (t.isEmpty) return 'Team name is required';
                            if (t.length > 60) return 'Max 60 characters';
                            return null;
                          },
                        ),
                        if (widget.maxTeamMembers > 1) ...[
                          const SizedBox(height: 10),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _publishToTeamFinder,
                            activeThumbColor: AppColors.primary,
                            title: Text(
                              AppStrings.t(lang, 'team.also_post'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              AppStrings.t(lang, 'team.also_post_sub'),
                              style: const TextStyle(fontSize: 12),
                            ),
                            onChanged: _submitting
                                ? null
                                : (v) => setState(
                                    () => _publishToTeamFinder = v,
                                  ),
                          ),
                          if (_publishToTeamFinder) ...[
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _rolesCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Needed Roles (comma separated)',
                                hintText: 'UI/UX Designer, Backend Dev',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: _descCtrl,
                              maxLines: 2,
                              maxLength: 300,
                              decoration: const InputDecoration(
                                labelText: 'Short Team Description',
                                hintText: 'Describe your idea or target role...',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _submitting ? null : _handleCreateTeam,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(46),
                          ),
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  AppStrings.t(lang, 'team.create_btn'),
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                        ),
                      ],
                    ),
                  );
                }

                return Form(
                  key: _joinFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[a-zA-Z0-9]'),
                          ),
                        ],
                        decoration: InputDecoration(
                          labelText: AppStrings.t(lang, 'team.code_label'),
                          hintText: 'e.g. A1B2C3',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => (v?.trim().isEmpty ?? true)
                            ? 'Enter the invite code from your team leader'
                            : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _submitting ? null : _handleJoinByCode,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                AppStrings.t(lang, 'team.join_btn'),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class PublishRecruitmentSheet extends ConsumerStatefulWidget {
  const PublishRecruitmentSheet({super.key, required this.team});

  final TeamPost team;

  @override
  ConsumerState<PublishRecruitmentSheet> createState() =>
      _PublishRecruitmentSheetState();
}

class _PublishRecruitmentSheetState
    extends ConsumerState<PublishRecruitmentSheet> {
  late final TextEditingController _rolesCtrl;
  late final TextEditingController _descCtrl;
  final _formKey = GlobalKey<FormState>();
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _rolesCtrl = TextEditingController(
      text: widget.team.neededRoles.isNotEmpty
          ? widget.team.neededRoles.join(', ')
          : 'UI/UX Designer, Developer',
    );
    _descCtrl = TextEditingController(text: widget.team.description);
  }

  @override
  void dispose() {
    _rolesCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final roles = _rolesCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      await ref.read(teamFinderProvider.notifier).publishRecruitment(
        teamId: widget.team.id,
        description: _descCtrl.text,
        neededRoles: roles.isEmpty ? ['Team Member'] : roles,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLocaleProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.t(lang, 'team.publish_title'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.team.teamName} (${widget.team.currentMembers}/${widget.team.maxMembers} ${AppStrings.t(lang, 'team.members').toLowerCase()})',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _rolesCtrl,
              decoration: InputDecoration(
                labelText: AppStrings.t(lang, 'team.needed_roles'),
                border: const OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v?.trim().isEmpty ?? true) ? 'Enter at least 1 role' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              maxLength: 300,
              decoration: InputDecoration(
                labelText: AppStrings.t(lang, 'team.short_desc'),
                border: const OutlineInputBorder(),
              ),
              validator: (v) => (v?.trim().isEmpty ?? true)
                  ? 'Enter a short description'
                  : null,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _submitting ? null : _publish,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(46),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      AppStrings.t(lang, 'team.publish_btn'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
