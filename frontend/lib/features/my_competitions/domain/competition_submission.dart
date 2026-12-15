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

    return CompetitionSubmission(
      id: (map['id'] ?? '').toString(),
      competitionId: (map['competition_id'] ?? '').toString(),
      teamName: (map['team_name'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      stage: (map['stage'] ?? 'University').toString(),
      status: status,
      proposalUrl: map['proposal_url']?.toString(),
      score: parsedScore,
      feedback: (map['feedback'] ?? '').toString(),
      submittedAt: DateTime.tryParse(
        (map['submitted_at'] ?? '').toString(),
      )?.toLocal(),
    );
  }
}
