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

class TeamMember {
  const TeamMember({
    required this.id,
    required this.userId,
    required this.memberName,
    required this.role,
  });

  final String id;
  final String userId;
  final String memberName;
  final String role;

  bool get isLeader => role == 'leader';

  factory TeamMember.fromMap(Map<String, dynamic> map) {
    return TeamMember(
      id: (map['id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      memberName: (map['member_name'] ?? 'Student').toString(),
      role: (map['role'] ?? 'member').toString(),
    );
  }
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
    this.competitionId,
    this.inviteCode = '',
    this.isRecruiting = true,
    this.members = const [],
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
  final String? competitionId;
  final String inviteCode;
  final bool isRecruiting;
  final List<TeamMember> members;

  bool get isFull => status != 'open' || currentMembers >= maxMembers;

  bool hasMember(String? userId) {
    if (userId == null) return false;
    if (leaderId == userId) return true;
    return members.any((m) => m.userId == userId);
  }

  factory TeamPost.fromMap(Map<String, dynamic> map) {
    final rawRoles = map['needed_roles'];
    final roles = rawRoles is List
        ? rawRoles.whereType<String>().toList(growable: false)
        : const <String>[];
    final rawMembers = map['team_members'];
    final members = rawMembers is List
        ? rawMembers
              .whereType<Map<String, dynamic>>()
              .map(TeamMember.fromMap)
              .toList(growable: false)
        : const <TeamMember>[];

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
      competitionId: map['competition_id'] as String?,
      inviteCode: (map['invite_code'] as String?) ?? '',
      isRecruiting: map['is_recruiting'] != false,
      members: members,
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
    this.whatsappNumber = '',
    this.applicantUniversity = 'Telkom University',
    this.applicantBio = '',
    this.applicantInterests = const [],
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
  final String whatsappNumber;
  final String applicantUniversity;
  final String applicantBio;
  final List<String> applicantInterests;

  factory TeamJoinRequest.fromMap(Map<String, dynamic> map) {
    final rawSkills = map['applicant_skills'];
    final rawInterests = map['applicant_interests'];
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
      whatsappNumber: (map['whatsapp_number'] as String?) ?? '',
      applicantUniversity:
          (map['applicant_university'] as String?) ?? 'Telkom University',
      applicantBio: (map['applicant_bio'] as String?) ?? '',
      applicantInterests: rawInterests is List
          ? rawInterests.whereType<String>().toList(growable: false)
          : const <String>[],
    );
  }
}
