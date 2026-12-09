class TeamPost {
  const TeamPost({
    required this.id,
    required this.teamName,
    required this.competitionTitle,
    required this.category,
    required this.leaderName,
    required this.description,
    required this.neededRoles,
    required this.currentMembers,
    required this.maxMembers,
    this.isRequested = false,
  });

  final String id;
  final String teamName;
  final String competitionTitle;
  final String category;
  final String leaderName;
  final String description;
  final List<String> neededRoles;
  final int currentMembers;
  final int maxMembers;
  final bool isRequested;

  bool get isFull => currentMembers >= maxMembers;

  TeamPost copyWith({
    bool? isRequested,
    int? currentMembers,
  }) {
    return TeamPost(
      id: id,
      teamName: teamName,
      competitionTitle: competitionTitle,
      category: category,
      leaderName: leaderName,
      description: description,
      neededRoles: neededRoles,
      currentMembers: currentMembers ?? this.currentMembers,
      maxMembers: maxMembers,
      isRequested: isRequested ?? this.isRequested,
    );
  }
}
