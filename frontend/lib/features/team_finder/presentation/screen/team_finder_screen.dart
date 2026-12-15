import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/team_post.dart';
import '../providers/team_finder_provider.dart';

class TeamFinderScreen extends ConsumerStatefulWidget {
  const TeamFinderScreen({super.key, this.initialQuery, this.initialTab});

  final String? initialQuery;
  final String? initialTab;

  @override
  ConsumerState<TeamFinderScreen> createState() => _TeamFinderScreenState();
}

class _TeamFinderScreenState extends ConsumerState<TeamFinderScreen>
    with SingleTickerProviderStateMixin {
  static const _categories = <String>[
    'All',
    'UI/UX Design',
    'Programming',
    'Data Science',
    'Business',
  ];

  late final TabController _tabController;
  late final TextEditingController _searchController;
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    final initialIndex = switch (widget.initialTab) {
      'incoming' => 1,
      'mine' => 2,
      _ => 0,
    };
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: initialIndex,
    );
    _searchController = TextEditingController(text: widget.initialQuery ?? '');
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<TeamPost> _filterTeams(List<TeamPost> teams) {
    final q = _searchController.text.trim().toLowerCase();
    return teams.where((team) {
      if (_selectedCategory != 'All' && team.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return team.teamName.toLowerCase().contains(q) ||
          team.competitionTitle.toLowerCase().contains(q) ||
          team.category.toLowerCase().contains(q) ||
          team.neededRoles.any((r) => r.toLowerCase().contains(q));
    }).toList(growable: false);
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _openCreateTeamSheet() {
    final lang = ref.read(appLocaleProvider);
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final compCtrl = TextEditingController(text: widget.initialQuery ?? '');
    final rolesCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var selectedCategory = 'Programming';
    var maxMembers = 3;
    var submitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.t(lang, 'tf.create_post'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    maxLength: 60,
                    decoration: const InputDecoration(
                      labelText: 'Team name',
                      hintText: 'e.g. Garuda Innovators',
                      counterText: '',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Team name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: compCtrl,
                    maxLength: 160,
                    decoration: const InputDecoration(
                      labelText: 'Competition',
                      hintText: 'e.g. National UI/UX Design Challenge 2026',
                      counterText: '',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Competition name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedCategory,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          items: _categories
                              .where((c) => c != 'All')
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setSheetState(() => selectedCategory = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<int>(
                          initialValue: maxMembers,
                          decoration: const InputDecoration(
                            labelText: 'Max size',
                          ),
                          items: const [2, 3, 4, 5]
                              .map(
                                (n) => DropdownMenuItem(
                                  value: n,
                                  child: Text('$n members'),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setSheetState(() => maxMembers = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: rolesCtrl,
                    maxLength: 120,
                    decoration: const InputDecoration(
                      labelText: 'Needed roles (comma separated)',
                      hintText: 'e.g. Flutter Dev, UI Designer',
                      counterText: '',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter at least one role'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 3,
                    maxLength: 400,
                    decoration: const InputDecoration(
                      labelText: 'Short description',
                      hintText: 'Describe your idea and what teammates you need',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Description is required'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            final roles = rolesCtrl.text
                                .split(',')
                                .map((r) => r.trim())
                                .where((r) => r.isNotEmpty)
                                .take(8)
                                .toList(growable: false);
                            if (roles.isEmpty) return;

                            setSheetState(() => submitting = true);
                            try {
                              await ref
                                  .read(teamFinderProvider.notifier)
                                  .createTeam(
                                    teamName: nameCtrl.text,
                                    competitionTitle: compCtrl.text,
                                    category: selectedCategory,
                                    description: descCtrl.text,
                                    neededRoles: roles,
                                    maxMembers: maxMembers,
                                  );
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                              _showSnack('Team post published!');
                            } on ApiException catch (e) {
                              _showSnack(e.message);
                            } catch (_) {
                              _showSnack('Failed to publish team post.');
                            } finally {
                              if (sheetContext.mounted) {
                                setSheetState(() => submitting = false);
                              }
                            }
                          },
                    child: submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(AppStrings.t(lang, 'tf.publish_post')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      compCtrl.dispose();
      rolesCtrl.dispose();
      descCtrl.dispose();
    });
  }

  void _openApplySheet(TeamPost team) {
    final lang = ref.read(appLocaleProvider);
    final formKey = GlobalKey<FormState>();
    final msgCtrl = TextEditingController();
    final waCtrl = TextEditingController();
    final linkCtrl = TextEditingController();
    var selectedRole = team.neededRoles.isNotEmpty
        ? team.neededRoles.first
        : 'Team Member';
    final links = <String>[];
    String? linkError;
    var submitting = false;

    void addLink(StateSetter setSheetState) {
      final raw = linkCtrl.text.trim();
      if (raw.isEmpty) return;
      if (links.length >= 3) {
        setSheetState(() => linkError = 'Maximum 3 portfolio links allowed.');
        return;
      }
      final uri = Uri.tryParse(raw);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        setSheetState(
          () => linkError = 'Link must start with https:// (e.g. GitHub/Figma).',
        );
        return;
      }
      if (!links.contains(raw)) {
        setSheetState(() {
          links.add(raw);
          linkCtrl.clear();
          linkError = null;
        });
      }
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Join ${team.teamName}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your profile name, major, and skills will be shared with ${team.leaderName}.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (team.neededRoles.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'Role you are applying for',
                      ),
                      items: team.neededRoles
                          .map(
                            (r) => DropdownMenuItem(value: r, child: Text(r)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setSheetState(() => selectedRole = v);
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: msgCtrl,
                    maxLines: 3,
                    maxLength: 300,
                    decoration: const InputDecoration(
                      labelText: 'Why are you a great fit?',
                      hintText:
                          'Share relevant projects, competition experience, or skills...',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Please write a short introduction'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: waCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: AppStrings.t(lang, 'tf.wa_label'),
                      hintText: AppStrings.t(lang, 'tf.wa_hint'),
                      prefixIcon: const Icon(Icons.chat_outlined, size: 20),
                    ),
                    validator: (v) {
                      final clean = (v ?? '').replaceAll(RegExp(r'[\s\-]+'), '');
                      if (clean.isEmpty) return null;
                      if (!RegExp(r'^\+?[0-9]{8,16}$').hasMatch(clean)) {
                        return 'Enter a valid WhatsApp number (8-16 digits)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: linkCtrl,
                          keyboardType: TextInputType.url,
                          decoration: InputDecoration(
                            labelText: 'Portfolio / GitHub / Figma link (optional)',
                            hintText: 'https://github.com/username',
                            errorText: linkError,
                          ),
                          onSubmitted: (_) => addLink(setSheetState),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: OutlinedButton(
                          onPressed: () => addLink(setSheetState),
                          child: const Text('Add'),
                        ),
                      ),
                    ],
                  ),
                  if (links.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final link in links)
                          InputChip(
                            label: Text(
                              link,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            onDeleted: () => setSheetState(
                              () => links.remove(link),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            if (linkCtrl.text.trim().isNotEmpty) {
                              addLink(setSheetState);
                              if (linkError != null) return;
                            }
                            setSheetState(() => submitting = true);
                            try {
                              await ref
                                  .read(teamFinderProvider.notifier)
                                  .submitJoinRequest(
                                    teamId: team.id,
                                    appliedRole: selectedRole,
                                    message: msgCtrl.text,
                                    whatsappNumber: waCtrl.text,
                                    portfolioLinks: links,
                                  );
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                              _showSnack(
                                'Request sent to ${team.leaderName}! You will be notified when reviewed.',
                              );
                            } on ApiException catch (e) {
                              _showSnack(e.message);
                            } catch (_) {
                              _showSnack('Failed to submit join request.');
                            } finally {
                              if (sheetContext.mounted) {
                                setSheetState(() => submitting = false);
                              }
                            }
                          },
                    child: submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(AppStrings.t(lang, 'tf.send_request')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      msgCtrl.dispose();
      waCtrl.dispose();
      linkCtrl.dispose();
    });
  }

  void _openApplicantProfileSheet(TeamJoinRequest request, String teamName) {
    final lang = ref.read(appLocaleProvider);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: const Color(0xFFFFE8ED),
                    child: Text(
                      request.applicantName.isNotEmpty
                          ? request.applicantName[0].toUpperCase()
                          : 'S',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.applicantName,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          request.applicantMajor.isNotEmpty
                              ? '${request.applicantMajor} · ${request.applicantUniversity}'
                              : request.applicantUniversity,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (request.applicantBio.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  request.applicantBio,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.ink,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                'Applying to $teamName as ${request.appliedRole}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  request.message,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.ink,
                    height: 1.45,
                  ),
                ),
              ),
              if (request.whatsappNumber.isNotEmpty) ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(text: request.whatsappNumber),
                    );
                    _showSnack('WhatsApp copied: ${request.whatsappNumber}');
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.chat_rounded,
                          size: 18,
                          color: Color(0xFF15803D),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'WhatsApp: ${request.whatsappNumber}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.copy_rounded,
                          size: 16,
                          color: Color(0xFF15803D),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (request.applicantSkills.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'Skills',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final skill in request.applicantSkills)
                      Chip(
                        label: Text(skill, style: const TextStyle(fontSize: 12)),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
              if (request.applicantInterests.isNotEmpty) ...[
                const SizedBox(height: 10),
                const Text(
                  'Interests',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final item in request.applicantInterests)
                      Chip(
                        label: Text(item, style: const TextStyle(fontSize: 12)),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ],
              if (request.portfolioLinks.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Portfolio Links',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                for (final url in request.portfolioLinks)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.link_rounded,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    title: Text(
                      url,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    trailing: const Icon(Icons.copy_rounded, size: 16),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: url));
                      _showSnack('Link copied: $url');
                    },
                  ),
              ],
              if (request.status == JoinRequestStatus.pending) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _openReviewDialog(request, accept: false);
                        },
                        child: Text(AppStrings.t(lang, 'tf.decline')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _openReviewDialog(request, accept: true);
                        },
                        child: Text(AppStrings.t(lang, 'tf.accept')),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openReviewDialog(
    TeamJoinRequest request, {
    required bool accept,
  }) async {
    final noteCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(accept ? 'Accept Applicant?' : 'Decline Request?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              accept
                  ? '${request.applicantName} will be accepted as ${request.appliedRole} and notified.'
                  : '${request.applicantName} will be notified that their request was declined.',
              style: const TextStyle(fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Optional note for applicant',
                hintText: 'e.g. Welcome! Let us chat on Discord...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(accept ? 'Accept' : 'Decline'),
          ),
        ],
      ),
    );
    final note = noteCtrl.text;
    noteCtrl.dispose();

    if (confirmed != true) return;
    try {
      await ref.read(teamFinderProvider.notifier).reviewJoinRequest(
        requestId: request.id,
        accept: accept,
        note: note,
      );
      _showSnack(
        accept
            ? 'Accepted ${request.applicantName}!'
            : 'Declined ${request.applicantName}.',
      );
    } on ApiException catch (e) {
      _showSnack(e.message);
    } catch (_) {
      _showSnack('Failed to process join request.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLocaleProvider);
    final asyncData = ref.watch(teamFinderProvider);
    final pendingIncoming = asyncData.valueOrNull?.pendingIncomingCount ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: true,
        title: Text(
          AppStrings.t(lang, 'tf.title'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _openCreateTeamSheet,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(
              AppStrings.t(lang, 'tf.create'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 6),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
          tabs: [
            Tab(text: AppStrings.t(lang, 'tf.discover')),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppStrings.t(lang, 'tf.incoming')),
                  if (pendingIncoming > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$pendingIncoming',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(text: AppStrings.t(lang, 'tf.my_requests')),
          ],
        ),
      ),
      body: asyncData.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 42, color: AppColors.muted),
                const SizedBox(height: 10),
                const Text(
                  'Failed to load Team Finder.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      ref.read(teamFinderProvider.notifier).refresh(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (data) => TabBarView(
          controller: _tabController,
          children: [
            _buildDiscoverTab(data),
            _buildIncomingTab(data),
            _buildMyRequestsTab(data),
          ],
        ),
      ),
    );
  }

  Widget _buildDiscoverTab(TeamFinderData data) {
    final lang = ref.watch(appLocaleProvider);
    final teams = _filterTeams(data.recruitingTeams);
    final currentUid = data.currentUserId;

    return Column(
      children: [
        Container(
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: AppStrings.t(lang, 'tf.search_hint'),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final selected = cat == _selectedCategory;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat),
                      selectedColor: AppColors.primaryLight,
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.primaryDark
                            : AppColors.textSecondary,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.read(teamFinderProvider.notifier).refresh(),
            child: teams.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 80),
                      const Icon(
                        Icons.groups_outlined,
                        size: 48,
                        color: AppColors.muted,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppStrings.t(lang, 'tf.no_teams'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        AppStrings.t(lang, 'tf.no_teams_desc'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: FilledButton.icon(
                          onPressed: _openCreateTeamSheet,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(AppStrings.t(lang, 'tf.create_post')),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: teams.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final team = teams[index];
                      final isLeader =
                          currentUid != null && team.leaderId == currentUid;
                      final existingRequest = data.myRequestForTeam(team.id);
                      return _TeamCard(
                        team: team,
                        isLeader: isLeader,
                        existingRequest: existingRequest,
                        onRequestJoin: () => _openApplySheet(team),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildIncomingTab(TeamFinderData data) {
    final lang = ref.watch(appLocaleProvider);
    final incoming = data.incomingRequests;
    final teamsById = data.teamsById;

    return RefreshIndicator(
      onRefresh: () => ref.read(teamFinderProvider.notifier).refresh(),
      child: incoming.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 100),
                const Icon(Icons.inbox_outlined, size: 48, color: AppColors.muted),
                const SizedBox(height: 12),
                Text(
                  AppStrings.t(lang, 'tf.no_incoming'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    AppStrings.t(lang, 'tf.no_incoming_desc'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: incoming.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final req = incoming[index];
                final team = teamsById[req.teamId];
                return _IncomingRequestCard(
                  request: req,
                  teamName: team?.teamName ?? 'Your Team',
                  onViewProfile: () =>
                      _openApplicantProfileSheet(req, team?.teamName ?? 'Your Team'),
                  onCopyLink: (url) {
                    Clipboard.setData(ClipboardData(text: url));
                    _showSnack('Link copied: $url');
                  },
                  onCopyWhatsApp: (wa) {
                    Clipboard.setData(ClipboardData(text: wa));
                    _showSnack('WhatsApp copied: $wa');
                  },
                  onAccept: () => _openReviewDialog(req, accept: true),
                  onDecline: () => _openReviewDialog(req, accept: false),
                );
              },
            ),
    );
  }

  Widget _buildMyRequestsTab(TeamFinderData data) {
    final lang = ref.watch(appLocaleProvider);
    final mine = data.myRequests;
    final teamsById = data.teamsById;

    return RefreshIndicator(
      onRefresh: () => ref.read(teamFinderProvider.notifier).refresh(),
      child: mine.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 100),
                const Icon(Icons.send_outlined, size: 48, color: AppColors.muted),
                const SizedBox(height: 12),
                Text(
                  AppStrings.t(lang, 'tf.no_requests'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.t(lang, 'tf.no_requests_desc'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: mine.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final req = mine[index];
                final team = teamsById[req.teamId];
                return _MyRequestCard(
                  request: req,
                  teamName: team?.teamName ?? 'Team',
                  competitionTitle: team?.competitionTitle ?? '',
                  onCancel: req.status == JoinRequestStatus.pending
                      ? () async {
                          try {
                            await ref
                                .read(teamFinderProvider.notifier)
                                .cancelJoinRequest(req.id);
                            _showSnack('Join request cancelled.');
                          } on ApiException catch (e) {
                            _showSnack(e.message);
                          } catch (_) {
                            _showSnack('Failed to cancel request.');
                          }
                        }
                      : null,
                );
              },
            ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({
    required this.team,
    required this.isLeader,
    required this.existingRequest,
    required this.onRequestJoin,
  });

  final TeamPost team;
  final bool isLeader;
  final TeamJoinRequest? existingRequest;
  final VoidCallback onRequestJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  team.teamName,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  '${team.currentMembers}/${team.maxMembers} members',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${team.competitionTitle} · ${team.category}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            team.description,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final role in team.neededRoles)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFFAD1D9)),
                  ),
                  child: Text(
                    role,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: AppColors.muted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  isLeader ? 'Lead: You' : 'Lead: ${team.leaderName}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (isLeader)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Text(
                    'Your Team',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              else if (existingRequest != null &&
                  existingRequest!.status != JoinRequestStatus.cancelled)
                _StatusBadge(status: existingRequest!.status)
              else
                FilledButton(
                  onPressed: team.isFull ? null : onRequestJoin,
                  child: Text(team.isFull ? 'Team Full' : 'Request to Join'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IncomingRequestCard extends StatelessWidget {
  const _IncomingRequestCard({
    required this.request,
    required this.teamName,
    required this.onViewProfile,
    required this.onCopyLink,
    required this.onCopyWhatsApp,
    required this.onAccept,
    required this.onDecline,
  });

  final TeamJoinRequest request;
  final String teamName;
  final VoidCallback onViewProfile;
  final ValueChanged<String> onCopyLink;
  final ValueChanged<String> onCopyWhatsApp;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.applicantName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    if (request.applicantMajor.isNotEmpty)
                      Text(
                        request.applicantMajor,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              _StatusBadge(status: request.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$teamName · Role: ${request.appliedRole}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            request.message,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppColors.ink,
            ),
          ),
          if (request.applicantSkills.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final skill in request.applicantSkills.take(6))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      skill,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (request.portfolioLinks.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final url in request.portfolioLinks)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: InkWell(
                  onTap: () => onCopyLink(url),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.link_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.copy_rounded,
                        size: 14,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ),
          ],
          if (request.whatsappNumber.isNotEmpty) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () => onCopyWhatsApp(request.whatsappNumber),
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  const Icon(
                    Icons.chat_rounded,
                    size: 15,
                    color: Color(0xFF15803D),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'WhatsApp: ${request.whatsappNumber}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.copy_rounded,
                    size: 14,
                    color: Color(0xFF15803D),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Consumer(
            builder: (context, ref, _) {
              final lang = ref.watch(appLocaleProvider);
              return Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onViewProfile,
                  icon: const Icon(Icons.person_search_rounded, size: 16),
                  label: Text(AppStrings.t(lang, 'tf.view_profile')),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.primary,
                  ),
                ),
              );
            },
          ),
          if (request.status == JoinRequestStatus.pending) ...[
            const SizedBox(height: 14),
            Consumer(
              builder: (context, ref, _) {
                final lang = ref.watch(appLocaleProvider);
                return Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onDecline,
                        child: Text(AppStrings.t(lang, 'tf.decline')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: onAccept,
                        child: Text(AppStrings.t(lang, 'tf.accept')),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _MyRequestCard extends StatelessWidget {
  const _MyRequestCard({
    required this.request,
    required this.teamName,
    required this.competitionTitle,
    this.onCancel,
  });

  final TeamJoinRequest request;
  final String teamName;
  final String competitionTitle;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  teamName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              _StatusBadge(status: request.status),
            ],
          ),
          if (competitionTitle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              '$competitionTitle · ${request.appliedRole}',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            request.message,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          if (request.reviewerNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Leader note: ${request.reviewerNote}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
          if (onCancel != null) ...[
            const SizedBox(height: 10),
            Consumer(
              builder: (context, ref, _) {
                final lang = ref.watch(appLocaleProvider);
                return Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onCancel,
                    child: Text(AppStrings.t(lang, 'tf.cancel_request')),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final JoinRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      JoinRequestStatus.accepted => (
        const Color(0xFFE8F7EE),
        const Color(0xFF15803D),
      ),
      JoinRequestStatus.rejected => (
        const Color(0xFFFEECEE),
        AppColors.error,
      ),
      JoinRequestStatus.cancelled => (
        AppColors.background,
        AppColors.textSecondary,
      ),
      JoinRequestStatus.pending => (
        const Color(0xFFFFF7E6),
        const Color(0xFFB45309),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
