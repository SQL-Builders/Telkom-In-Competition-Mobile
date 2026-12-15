import 'dart:convert';

import 'package:app/core/config/api_config.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:http/http.dart' as http;

import '../models/competition.dart';

class CompetitionRepository {
  const CompetitionRepository();

  /// Synchronous fallback list used for initial state & widget tests.
  List<Competition> getCompetitions() => _demoCompetitions;

  /// Fetches live non-draft competitions from PostgREST `/rest/competitions`.
  Future<List<Competition>> fetchCompetitions() async {
    if (!AuthSessionService.instance.isInitialized) return _demoCompetitions;

    final uri = ApiConfig.restUri('/competitions', {
      'select': '*',
      'status': 'neq.draft',
      'order': 'deadline.asc',
    });

    final http.Response response;
    if (AuthSessionService.instance.hasActiveSession) {
      response = await AuthSessionService.instance.authorizedRequest(
        method: 'GET',
        uri: uri,
      );
    } else {
      response = await http.get(uri, headers: {'Accept': 'application/json'});
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to load competitions (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(_fromRow)
        .toList(growable: false);
  }

  static Competition _fromRow(Map<String, dynamic> row) {
    final rawDeadline =
        row['registration_deadline'] ?? row['deadline'] ?? row['created_at'];
    final parsedDeadline =
        DateTime.tryParse(rawDeadline?.toString() ?? '')?.toLocal() ??
        DateTime.now().add(const Duration(days: 14));

    final rawFormat = (row['format'] ?? 'online').toString().toLowerCase();
    final format = switch (rawFormat) {
      'offline' => CompetitionFormat.offline,
      'hybrid' => CompetitionFormat.hybrid,
      _ => CompetitionFormat.online,
    };

    final keywords = (row['keywords'] is List)
        ? (row['keywords'] as List).map((e) => e.toString()).toList()
        : const <String>[];

    return Competition(
      id: (row['id'] ?? '').toString(),
      title: (row['title'] ?? '').toString(),
      category: (row['category'] ?? 'General').toString(),
      description: (row['description'] ?? '').toString(),
      keywords: keywords,
      deadline: parsedDeadline,
      format: format,
      posterUrl: row['poster_url']?.toString(),
      maxTeamMembers: (row['max_team_members'] is num)
          ? (row['max_team_members'] as num).toInt().clamp(1, 20)
          : 3,
    );
  }
}

final _demoCompetitions = <Competition>[
  Competition(
    id: 'ui-ux-2026',
    title: 'National UI/UX Design Challenge 2026',
    category: 'UI/UX Design',
    description: 'Design thoughtful digital experiences and present your ideas to a panel of industry experts.',
    keywords: ['design', 'product', 'user experience', 'creative'],
    deadline: DateTime(2026, 3, 28),
    format: CompetitionFormat.online,
  ),
  Competition(
    id: 'app-innovation-2026',
    title: 'International App Innovation Awards',
    category: 'Programming',
    description: 'Build an innovative mobile application with a team of creative problem solvers.',
    keywords: ['app', 'mobile', 'development', 'technology'],
    deadline: DateTime(2026, 4, 4),
    format: CompetitionFormat.hybrid,
  ),
  Competition(
    id: 'app-innovation-2026',
    title: 'International App Innovation Awards',
    category: 'Programming',
    description: 'Build an innovative mobile application with a team of creative problem solvers.',
    keywords: ['app', 'mobile', 'development', 'technology'],
    deadline: DateTime(2026, 11, 4),
    format: CompetitionFormat.hybrid,
  ),
  Competition(
    id: 'data-science-2026',
    title: 'National Data Science Competition',
    category: 'Data Science',
    description: 'Turn real-world data into useful insights through analytics and machine learning.',
    keywords: ['analytics', 'machine learning', 'AI', 'data'],
    deadline: DateTime(2026, 4, 15),
    format: CompetitionFormat.online,
  ),
  Competition(
    id: 'data-science-2026',
    title: 'National Data Science Competition',
    category: 'Data Science',
    description: 'Turn real-world data into useful insights through analytics and machine learning.',
    keywords: ['analytics', 'machine learning', 'AI', 'data'],
    deadline: DateTime(2026, 11, 4),
    format: CompetitionFormat.online,
  ),
  Competition(
    id: 'data-science-2026',
    title: 'National Data Science Competition',
    category: 'Data Science',
    description: 'Turn real-world data into useful insights through analytics and machine learning.',
    keywords: ['analytics', 'machine learning', 'AI', 'data'],
    deadline: DateTime(2026, 11, 14),
    format: CompetitionFormat.online,
  ),
  Competition(
    id: 'business-case-2026',
    title: 'Young Business Case Competition',
    category: 'Business',
    description: 'Solve a business challenge and pitch a practical strategy to industry judges.',
    keywords: ['strategy', 'startup', 'entrepreneurship', 'case study'],
    deadline: DateTime(2026, 4, 21),
    format: CompetitionFormat.offline,
  ),
  Competition(
    id: 'business-case-2026',
    title: 'Young Business Case Competition',
    category: 'Business',
    description: 'Solve a business challenge and pitch a practical strategy to industry judges.',
    keywords: ['strategy', 'startup', 'entrepreneurship', 'case study'],
    deadline: DateTime(2026, 11, 1),
    format: CompetitionFormat.offline,
  ),
  Competition(
    id: 'ui-ux-2026',
    title: 'Young Business Case Competition',
    category: 'Business',
    description: 'Solve a business challenge and pitch a practical strategy to industry judges.',
    keywords: ['strategy', 'startup', 'entrepreneurship', 'case study'],
    deadline: DateTime(2026, 11, 21),
    format: CompetitionFormat.offline,
  ),
];
