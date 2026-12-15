import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/team_finder_repository.dart';
import '../../domain/team_post.dart';

class TeamFinderData {
  const TeamFinderData({
    required this.teams,
    required this.requests,
  });

  final List<TeamPost> teams;
  final List<TeamJoinRequest> requests;

  static const empty = TeamFinderData(teams: [], requests: []);

  String? get currentUserId => AuthSessionService.instance.currentUserId;

  TeamPost? myTeamForCompetition(String competitionId) {
    final uid = currentUserId;
    if (uid == null) return null;
    for (final t in teams) {
      if (t.competitionId == competitionId && t.hasMember(uid)) return t;
    }
    return null;
  }

  List<TeamPost> get recruitingTeams =>
      teams.where((t) => t.isRecruiting).toList(growable: false);

  Map<String, TeamPost> get teamsById => {
    for (final t in teams) t.id: t,
  };

  List<TeamJoinRequest> get incomingRequests {
    final uid = currentUserId;
    if (uid == null) return const [];
    final myTeamIds = {
      for (final t in teams)
        if (t.leaderId == uid) t.id,
    };
    return requests
        .where((r) => myTeamIds.contains(r.teamId))
        .toList(growable: false);
  }

  int get pendingIncomingCount => incomingRequests
      .where((r) => r.status == JoinRequestStatus.pending)
      .length;

  List<TeamJoinRequest> get myRequests {
    final uid = currentUserId;
    if (uid == null) return const [];
    return requests
        .where((r) => r.applicantId == uid)
        .toList(growable: false);
  }

  TeamJoinRequest? myRequestForTeam(String teamId) {
    final uid = currentUserId;
    if (uid == null) return null;
    for (final r in requests) {
      if (r.teamId == teamId && r.applicantId == uid) return r;
    }
    return null;
  }
}

final teamFinderRepositoryProvider = Provider<TeamFinderRepository>(
  (ref) => TeamFinderRepository(),
);

class TeamFinderController extends AsyncNotifier<TeamFinderData> {
  @override
  Future<TeamFinderData> build() async {
    ref.watch(authRevisionProvider);
    if (!AuthSessionService.instance.hasActiveSession) {
      return TeamFinderData.empty;
    }
    return _fetchAll();
  }

  Future<TeamFinderData> _fetchAll() async {
    final repo = ref.read(teamFinderRepositoryProvider);
    final results = await Future.wait([
      repo.fetchTeams(),
      repo.fetchJoinRequests(),
    ]);
    return TeamFinderData(
      teams: results[0] as List<TeamPost>,
      requests: results[1] as List<TeamJoinRequest>,
    );
  }

  Future<void> refresh() async {
    if (!AuthSessionService.instance.hasActiveSession) {
      state = const AsyncData(TeamFinderData.empty);
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetchAll);
  }

  Future<TeamPost> createTeam({
    String? competitionId,
    required String teamName,
    required String competitionTitle,
    required String category,
    required String description,
    required List<String> neededRoles,
    required int maxMembers,
    bool isRecruiting = true,
  }) async {
    final created = await ref.read(teamFinderRepositoryProvider).createTeam(
      competitionId: competitionId,
      teamName: teamName,
      competitionTitle: competitionTitle,
      category: category,
      description: description,
      neededRoles: neededRoles,
      maxMembers: maxMembers,
      isRecruiting: isRecruiting,
    );
    state = AsyncData(await _fetchAll());
    return created;
  }

  Future<void> publishRecruitment({
    required String teamId,
    required String description,
    required List<String> neededRoles,
  }) async {
    await ref.read(teamFinderRepositoryProvider).publishRecruitment(
      teamId: teamId,
      description: description,
      neededRoles: neededRoles,
    );
    state = AsyncData(await _fetchAll());
  }

  Future<Map<String, dynamic>> joinTeamByCode(String inviteCode) async {
    final result = await ref
        .read(teamFinderRepositoryProvider)
        .joinTeamByCode(inviteCode);
    state = AsyncData(await _fetchAll());
    return result;
  }

  Future<void> submitJoinRequest({
    required String teamId,
    required String appliedRole,
    required String message,
    String whatsappNumber = '',
    required List<String> portfolioLinks,
  }) async {
    await ref.read(teamFinderRepositoryProvider).submitJoinRequest(
      teamId: teamId,
      appliedRole: appliedRole,
      message: message,
      whatsappNumber: whatsappNumber,
      portfolioLinks: portfolioLinks,
    );
    state = AsyncData(await _fetchAll());
  }

  Future<void> cancelJoinRequest(String requestId) async {
    await ref.read(teamFinderRepositoryProvider).cancelJoinRequest(requestId);
    state = AsyncData(await _fetchAll());
  }

  Future<void> reviewJoinRequest({
    required String requestId,
    required bool accept,
    String note = '',
  }) async {
    await ref.read(teamFinderRepositoryProvider).reviewJoinRequest(
      requestId: requestId,
      accept: accept,
      note: note,
    );
    state = AsyncData(await _fetchAll());
  }
}

final teamFinderProvider =
    AsyncNotifierProvider<TeamFinderController, TeamFinderData>(
      TeamFinderController.new,
    );
