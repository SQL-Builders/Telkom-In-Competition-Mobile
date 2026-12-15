import 'package:app/features/calender/domain/entities/calender_event.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

class CompetitionCalendar extends StatelessWidget {
  const CompetitionCalendar({
    super.key,
    required this.focusedDay,
    required this.selectedDay,
    required this.events,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  final DateTime focusedDay;
  final DateTime selectedDay;
  final List<CalendarEvent> events;

  final Function(DateTime selectedDay, DateTime focusedDay) onDaySelected;

  final ValueChanged<DateTime> onPageChanged;

  static const Color primaryColor = Color(0xFFE31837);

  List<CalendarEvent> _getEventsForDay(DateTime day) {
    return events.where((event) => isSameDay(event.date, day)).toList();
  }

  Color _getEventColor(CalendarEventType type) {
    switch (type) {
      case CalendarEventType.deadline:
        return const Color(0xFFE31837);
      case CalendarEventType.competitionStart:
        return const Color(0xFF3985E8);
      case CalendarEventType.ongoing:
        return const Color(0xFF24A56A);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEDEEF0)),
      ),
      child: TableCalendar<CalendarEvent>(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2035, 12, 31),
        focusedDay: focusedDay,
        selectedDayPredicate: (day) {
          return isSameDay(selectedDay, day);
        },
        eventLoader: _getEventsForDay,
        onDaySelected: onDaySelected,
        onPageChanged: onPageChanged,

        calendarFormat: CalendarFormat.month,
        availableCalendarFormats: const {CalendarFormat.month: 'Month'},
        availableGestures: AvailableGestures.horizontalSwipe,

        rowHeight: 48,
        daysOfWeekHeight: 38,

        headerStyle: const HeaderStyle(
          titleCentered: true,
          formatButtonVisible: false,
          leftChevronVisible: true,
          rightChevronVisible: true,
          titleTextStyle: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF20232B),
          ),
          leftChevronIcon: Icon(
            Icons.chevron_left_rounded,
            color: Color(0xFF20232B),
          ),
          rightChevronIcon: Icon(
            Icons.chevron_right_rounded,
            color: Color(0xFF20232B),
          ),
          headerPadding: EdgeInsets.symmetric(vertical: 12),
        ),

        daysOfWeekStyle: const DaysOfWeekStyle(
          weekdayStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF8A8D96),
          ),
          weekendStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF8A8D96),
          ),
        ),

        calendarStyle: const CalendarStyle(
          outsideDaysVisible: false,
          isTodayHighlighted: true,
          cellMargin: EdgeInsets.all(4),
          selectedDecoration: BoxDecoration(
            color: primaryColor,
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            color: Color(0xFFFFE8ED),
            shape: BoxShape.circle,
          ),
          selectedTextStyle: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
          todayTextStyle: TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.w700,
          ),
          defaultTextStyle: TextStyle(color: Color(0xFF20232B), fontSize: 13),
          weekendTextStyle: TextStyle(color: Color(0xFF20232B), fontSize: 13),
          outsideTextStyle: TextStyle(color: Color(0xFFCACDD2)),
        ),

        calendarBuilders: CalendarBuilders(
          markerBuilder: (context, day, dayEvents) {
            if (dayEvents.isEmpty) {
              return null;
            }

            final uniqueTypes = dayEvents
                .map((event) => event.type)
                .toSet()
                .take(3)
                .toList();

            return Positioned(
              bottom: 4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: uniqueTypes.map((type) {
                  return Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: _getEventColor(type),
                      shape: BoxShape.circle,
                    ),
                  );
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }
}
