import 'package:app/features/profile/presentation/providers/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/team_post.dart';

class TeamFinderController extends Notifier<List<TeamPost>> {
  @override
  List<TeamPost> build() {
    ref.watch(authRevisionProvider);
    return _seedTeams;
  }

  void toggleRequestJoin(String teamId) {
    state = List<TeamPost>.unmodifiable(
      state.map((team) {
        if (team.id != teamId || team.isFull) return team;
        return team.copyWith(isRequested: !team.isRequested);
      }),
    );
  }

  void createTeam({
    required String teamName,
    required String competitionTitle,
    required String category,
    required String description,
    required List<String> neededRoles,
    required int maxMembers,
  }) {
    final leaderName = ref.read(profileProvider).name;
    final post = TeamPost(
      id: 'team-${DateTime.now().millisecondsSinceEpoch}',
      teamName: teamName.trim(),
      competitionTitle: competitionTitle.trim(),
      category: category,
      leaderName: leaderName,
      description: description.trim(),
      neededRoles: List<String>.unmodifiable(neededRoles),
      currentMembers: 1,
      maxMembers: maxMembers,
    );
    state = List<TeamPost>.unmodifiable([post, ...state]);
  }
}

final teamFinderProvider =
    NotifierProvider<TeamFinderController, List<TeamPost>>(
      TeamFinderController.new,
    );

const List<TeamPost> _seedTeams = [
  TeamPost(
    id: 'team-1',
    teamName: 'PixelCraft Telkom',
    competitionTitle: 'National UI/UX Design Challenge 2026',
    category: 'UI/UX Design',
    leaderName: 'Nadia Putri',
    description:
        'Building an accessible campus mobility prototype. Looking for a researcher and visual designer.',
    neededRoles: ['UX Researcher', 'Figma Designer'],
    currentMembers: 2,
    maxMembers: 4,
  ),
  TeamPost(
    id: 'team-2',
    teamName: 'ByteForge Squad',
    competitionTitle: 'International App Innovation Awards',
    category: 'Programming',
    leaderName: 'Raka Pratama',
    description:
        'Developing a Flutter + Rust sustainability tracker app. Need backend and mobile contributors.',
    neededRoles: ['Flutter Dev', 'Backend Dev'],
    currentMembers: 2,
    maxMembers: 3,
  ),
  TeamPost(
    id: 'team-3',
    teamName: 'DataPulse Lab',
    competitionTitle: 'National Data Science Competition',
    category: 'Data Science',
    leaderName: 'Fajar Nugroho',
    description:
        'Focused on tabular forecasting and feature engineering with Python & PyTorch.',
    neededRoles: ['ML Engineer', 'Data Viz'],
    currentMembers: 1,
    maxMembers: 3,
  ),
  TeamPost(
    id: 'team-4',
    teamName: 'VentureSpark',
    competitionTitle: 'Young Business Case Competition',
    category: 'Business',
    leaderName: 'Alya Salsabila',
    description:
        'Preparing a fintech go-to-market deck and financial projection model.',
    neededRoles: ['Finance Analyst', 'Pitch Presenter'],
    currentMembers: 3,
    maxMembers: 4,
  ),
];
