import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/data/repositories/competition_repository.dart';
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ExploreController controller;

  setUp(() {
    controller = ExploreController(const CompetitionRepository());
  });

  tearDown(() => controller.dispose());

  test('search matches titles, categories, descriptions, and keywords', () {
    controller.setQuery('  MACHINE LEARNING  ');
    expect(controller.state.visibleCompetitions, hasLength(1));
    expect(controller.state.visibleCompetitions.single.id, 'data-science-2026');

    controller.setQuery('international');
    expect(
      controller.state.visibleCompetitions.single.id,
      'app-innovation-2026',
    );

    controller.setQuery('   ');
    expect(controller.state.visibleCompetitions, hasLength(4));
  });

  test('category and format filters combine and reset cleanly', () {
    controller.setCategory('Programming');
    controller.setFilters(
      const CompetitionFilters(formats: {CompetitionFormat.hybrid}),
    );
    expect(controller.state.visibleCompetitions, hasLength(1));
    expect(
      controller.state.visibleCompetitions.single.id,
      'app-innovation-2026',
    );

    controller.clearFilters();
    expect(controller.state.category, 'All');
    expect(controller.state.filters.isActive, isFalse);
    expect(controller.state.visibleCompetitions, hasLength(4));
  });

  test('deadline sorting toggles and bookmark state toggles independently', () {
    final earliest = controller.state.visibleCompetitions.first.id;
    expect(earliest, 'ui-ux-2026');

    controller.toggleSort();
    expect(controller.state.visibleCompetitions.first.id, 'business-case-2026');

    controller.toggleBookmark('data-science-2026');
    expect(controller.state.bookmarkedIds, {'data-science-2026'});
    controller.toggleBookmark('data-science-2026');
    expect(controller.state.bookmarkedIds, isEmpty);
  });

  test('deadline status is derived from each competition deadline', () {
    final today = DateTime.now();
    final todayDeadline = Competition(
      id: 'today',
      title: 'Today',
      category: 'Programming',
      description: '',
      keywords: const [],
      deadline: DateTime(today.year, today.month, today.day),
      format: CompetitionFormat.online,
    );
    final pastDeadline = Competition(
      id: 'past',
      title: 'Past',
      category: 'Programming',
      description: '',
      keywords: const [],
      deadline: DateTime(today.year, today.month, today.day - 1),
      format: CompetitionFormat.online,
    );

    expect(todayDeadline.deadlineStatus, DeadlineStatus.closingSoon);
    expect(pastDeadline.deadlineStatus, DeadlineStatus.closed);
  });
}
