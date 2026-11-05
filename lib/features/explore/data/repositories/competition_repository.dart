import '../models/competition.dart';

/// Replace this fixture source with the competition API when it is available.
class CompetitionRepository {
  const CompetitionRepository();

  List<Competition> getCompetitions() => _demoCompetitions;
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
