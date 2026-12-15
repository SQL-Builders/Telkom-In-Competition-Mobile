enum SubmissionStatus { pending, approved, revision, rejected }

extension SubmissionStatusX on SubmissionStatus {
  String get label => switch (this) {
    SubmissionStatus.pending => 'Pending Review',
    SubmissionStatus.approved => 'Approved',
    SubmissionStatus.revision => 'Needs Revision',
    SubmissionStatus.rejected => 'Rejected',
  };
}

class CompetitionSubmission {
  const CompetitionSubmission({
    required this.id,
    required this.competitionId,
    required this.teamName,
    required this.title,
    required this.stage,
    required this.status,
    this.proposalUrl,
    this.extraLinks = const [],
    this.repositoryUrl,
    this.figmaUrl,
    this.demoVideoUrl,
    this.teamMembers = const [],
    this.score,
    this.feedback = '',
    this.submittedAt,
  });

  final String id;
  final String competitionId;
  final String teamName;
  final String title;
  final String stage;
  final SubmissionStatus status;
  final String? proposalUrl;
  final List<String> extraLinks;
  final String? repositoryUrl;
  final String? figmaUrl;
  final String? demoVideoUrl;
  final List<String> teamMembers;
  final double? score;
  final String feedback;
  final DateTime? submittedAt;

  factory CompetitionSubmission.fromMap(Map<String, dynamic> map) {
    final rawStatus = (map['status'] ?? 'pending').toString().toLowerCase();
    final status = switch (rawStatus) {
      'approved' => SubmissionStatus.approved,
      'revision' => SubmissionStatus.revision,
      'rejected' => SubmissionStatus.rejected,
      _ => SubmissionStatus.pending,
    };

    final rawScore = map['score'];
    double? parsedScore;
    if (rawScore is num) {
      parsedScore = rawScore.toDouble();
    } else if (rawScore != null) {
      parsedScore = double.tryParse(rawScore.toString());
    }

    final rawMembers = map['team_members'];
    final members = rawMembers is List
        ? rawMembers
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    final rawExtraLinks = map['extra_links'];
    final extraLinks = rawExtraLinks is List
        ? rawExtraLinks
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    final rawFeedback = (map['feedback'] ?? '').toString().trim();

    return CompetitionSubmission(
      id: (map['id'] ?? '').toString(),
      competitionId: (map['competition_id'] ?? '').toString(),
      teamName: (map['team_name'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      stage: (map['stage'] ?? 'Kampus Bandung').toString(),
      status: status,
      proposalUrl: map['proposal_url']?.toString(),
      extraLinks: extraLinks,
      repositoryUrl: map['repository_url']?.toString(),
      figmaUrl: map['figma_url']?.toString(),
      demoVideoUrl: map['demo_video_url']?.toString(),
      teamMembers: members,
      score: parsedScore,
      feedback: rawFeedback == '[object Object]' ? '' : rawFeedback,
      submittedAt: DateTime.tryParse(
        (map['submitted_at'] ?? '').toString(),
      )?.toLocal(),
    );
  }
}
