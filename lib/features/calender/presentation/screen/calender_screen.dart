import 'package:app/features/calender/domain/entities/calender_event.dart';
import 'package:app/features/calender/presentation/widgets/calender_competition_card.dart';
import 'package:app/features/calender/presentation/widgets/calender_legend.dart';
import 'package:app/features/calender/presentation/widgets/competition_calender.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/data/repositories/competition_repository.dart';
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedDay;
  late DateTime _selectedDay;

  final CompetitionRepository _repository = const CompetitionRepository();

  late final List<Competition> _competitions;

  @override
  void initState() {
    super.initState();

    _competitions = _repository.getCompetitions();

    final today = DateTime.now();

    _focusedDay = today;
    _selectedDay = today;
  }

  bool _isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() {
      _selectedDay = selectedDay;
      _focusedDay = focusedDay;
    });
  }

  List<CalendarEvent> _buildCalendarEvents() {
    return _competitions.map((competition) {
      return CalendarEvent(
        id: competition.id,
        title: competition.title,
        category: competition.category,
        date: competition.deadline,
        type: CalendarEventType.deadline,
      );
    }).toList();
  }

  List<Competition> _getSelectedCompetitions() {
    return _competitions.where((competition) {
      return _isSameDay(competition.deadline, _selectedDay);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final exploreState = ref.watch(exploreControllerProvider);

    final calendarEvents = _buildCalendarEvents();
    final selectedCompetitions = _getSelectedCompetitions();

    final formattedDate = MaterialLocalizations.of(context)
        .formatMediumDate(_selectedDay);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Main content
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildHeader(context),

                  const SizedBox(height: 24),

                  CompetitionCalendar(
                    focusedDay: _focusedDay,
                    selectedDay: _selectedDay,
                    events: calendarEvents,
                    onDaySelected: _onDaySelected,
                    onPageChanged: (focusedDay) {
                      _focusedDay = focusedDay;
                    },
                  ),

                  const SizedBox(height: 20),

                  const CalendarLegend(),

                  const SizedBox(height: 28),

                  _buildScheduleHeader(
                    formattedDate,
                    selectedCompetitions.length,
                  ),

                  const SizedBox(height: 14),
                ]),
              ),
            ),

            // Empty State or Competition Cards
            if (selectedCompetitions.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                sliver: SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final competition = selectedCompetitions[index];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: CalendarCompetitionCard(
                        competition: competition,
                        isBookmarked: exploreState.bookmarkedIds.contains(
                          competition.id,
                        ),
                        onBookmark: () {
                          ref
                              .read(exploreControllerProvider.notifier)
                              .toggleBookmark(competition.id);
                        },
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Competition details will be available soon.',
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }, childCount: selectedCompetitions.length),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Header
  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEDEEF0)),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 17,
                color: Color(0xFF20232B),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Competition Calendar',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Color(0xFF20232B),
            ),
          ),
        ),
      ],
    );
  }

  // Schedule Header
  Widget _buildScheduleHeader(String formattedDate, int eventCount) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Competition Schedule',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF20232B),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                formattedDate,
                style: const TextStyle(fontSize: 12, color: Color(0xFF858991)),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE8ED),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$eventCount Events',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFFE31837),
            ),
          ),
        ),
      ],
    );
  }

  // Empty State
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEEF0)),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.event_available_rounded,
            size: 42,
            color: Color(0xFFB7BBC3),
          ),
          SizedBox(height: 12),
          Text(
            'No competitions scheduled',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF20232B),
            ),
          ),
          SizedBox(height: 6),
          Text(
            'There are no deadlines on this date.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF858991)),
          ),
        ],
      ),
    );
  }
}
