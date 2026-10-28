/// Preview of a recruiting team shown in the "Find Your Team" section.
///
/// Prototype dummy data for a future feature; no backend flow exists yet.
class TeamPreview {
  /// Creates a team preview.
  const TeamPreview({
    required this.name,
    required this.leaderName,
    required this.description,
    this.skills = const [],
    required this.memberCount,
    required this.maxMembers,
    this.needs,
  });

  /// Team name, e.g. 'Team Aurora'.
  final String name;

  /// Name of the team leader, e.g. 'Nadia A.'.
  final String leaderName;

  /// Short description of the team and what it is building.
  final String description;

  /// Skills the team already has, e.g. ['Flutter', 'User Research'].
  final List<String> skills;

  /// Current number of members.
  final int memberCount;

  /// Maximum number of members the team accepts.
  final int maxMembers;

  /// Role the team is looking for, e.g. 'Flutter Developer'; `null` when the
  /// team has no open role.
  final String? needs;

  /// Whether the team has reached its member limit (renders as 'Full').
  bool get isFull => memberCount >= maxMembers;
}
