enum JoinRequestStatus {
  pending,
  accepted,
  rejected,
  cancelled;

  static JoinRequestStatus fromWire(String? value) {
    return switch (value) {
      'accepted' => JoinRequestStatus.accepted,
      'rejected' => JoinRequestStatus.rejected,
      'cancelled' => JoinRequestStatus.cancelled,
      _ => JoinRequestStatus.pending,
    };
  }

  String get label => switch (this) {
    JoinRequestStatus.pending => 'Pending',
    JoinRequestStatus.accepted => 'Accepted',
    JoinRequestStatus.rejected => 'Declined',
    JoinRequestStatus.cancelled => 'Cancelled',
  };
}

class TeamPost {
  const TeamPost({
    required this.id,
    required this.leaderId,
    required this.teamName,
    required this.competitionTitle,
    required this.category,
    required this.leaderName,
    required this.description,
    required this.neededRoles,
    required this.currentMembers,
    required this.maxMembers,
    this.status = 'open',
  });

  final String id;
  final String leaderId;
  final String teamName;
  final String competitionTitle;
  final String category;
  final String leaderName;
  final String description;
  final List<String> neededRoles;
  final int currentMembers;
  final int maxMembers;
  final String status;

  bool get isFull => status != 'open' || currentMembers >= maxMembers;

  factory TeamPost.fromMap(Map<String, dynamic> map) {
    final rawRoles = map['needed_roles'];
    final roles = rawRoles is List
        ? rawRoles.whereType<String>().toList(growable: false)
        : const <String>[];

    return TeamPost(
      id: map['id'] as String,
      leaderId: (map['leader_id'] as String?) ?? '',
      leaderName: (map['leader_name'] as String?) ?? 'Student',
      teamName: (map['team_name'] as String?) ?? '',
      competitionTitle: (map['competition_title'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'General',
      description: (map['description'] as String?) ?? '',
      neededRoles: roles,
      currentMembers: (map['current_members'] as num?)?.toInt() ?? 1,
      maxMembers: (map['max_members'] as num?)?.toInt() ?? 4,
      status: (map['status'] as String?) ?? 'open',
    );
  }
}

class TeamJoinRequest {
  const TeamJoinRequest({
    required this.id,
    required this.teamId,
    required this.applicantId,
    required this.applicantName,
    required this.applicantMajor,
    required this.applicantSkills,
    required this.appliedRole,
    required this.message,
    required this.portfolioLinks,
    required this.status,
    required this.reviewerNote,
    required this.createdAt,
  });

  final String id;
  final String teamId;
  final String applicantId;
  final String applicantName;
  final String applicantMajor;
  final List<String> applicantSkills;
  final String appliedRole;
  final String message;
  final List<String> portfolioLinks;
  final JoinRequestStatus status;
  final String reviewerNote;
  final DateTime createdAt;

  factory TeamJoinRequest.fromMap(Map<String, dynamic> map) {
    final rawSkills = map['applicant_skills'];
    final rawLinks = map['portfolio_links'];
    final createdRaw = map['created_at'] as String?;

    return TeamJoinRequest(
      id: map['id'] as String,
      teamId: map['team_id'] as String,
      applicantId: (map['applicant_id'] as String?) ?? '',
      applicantName: (map['applicant_name'] as String?) ?? 'Student',
      applicantMajor: (map['applicant_major'] as String?) ?? '',
      applicantSkills: rawSkills is List
          ? rawSkills.whereType<String>().toList(growable: false)
          : const <String>[],
      appliedRole: (map['applied_role'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      portfolioLinks: rawLinks is List
          ? rawLinks.whereType<String>().toList(growable: false)
          : const <String>[],
      status: JoinRequestStatus.fromWire(map['status'] as String?),
      reviewerNote: (map['reviewer_note'] as String?) ?? '',
      createdAt: createdRaw != null
          ? DateTime.parse(createdRaw).toLocal()
          : DateTime.now(),
    );
  }
}
