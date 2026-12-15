import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/features/calender/domain/entities/calender_event.dart';
import 'package:app/features/calender/presentation/widgets/calender_competition_card.dart';
import 'package:app/features/calender/presentation/widgets/calender_legend.dart';
import 'package:app/features/calender/presentation/widgets/competition_calender.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _focusedDay;
  late DateTime _selectedDay;

  String _selectedCategory = 'All';
  CompetitionFormat? _selectedFormat;
  bool _savedOnly = false;

  @override
  void initState() {
    super.initState();

    final today = DateTime.now();

    _focusedDay = today;
    _selectedDay = today;
  }

  List<String> _deriveCategories(List<Competition> competitions) => [
    'All',
    ...{for (final c in competitions) c.category},
  ];

  int get _activeFilterCount =>
      (_selectedCategory != 'All' ? 1 : 0) +
      (_selectedFormat != null ? 1 : 0) +
      (_savedOnly ? 1 : 0);

  void _resetFilters() {
    setState(() {
      _selectedCategory = 'All';
      _selectedFormat = null;
      _savedOnly = false;
    });
  }

  List<Competition> _getFilteredCompetitions(
    List<Competition> competitions,
    Set<String> bookmarkedIds,
  ) {
    return competitions.where((competition) {
      if (_selectedCategory != 'All' &&
          competition.category != _selectedCategory) {
        return false;
      }
      if (_selectedFormat != null && competition.format != _selectedFormat) {
        return false;
      }
      if (_savedOnly && !bookmarkedIds.contains(competition.id)) {
        return false;
      }
      return true;
    }).toList();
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

  List<CalendarEvent> _buildCalendarEvents(List<Competition> competitions) {
    return competitions.map((competition) {
      return CalendarEvent(
        id: competition.id,
        title: competition.title,
        category: competition.category,
        date: competition.deadline,
        type: CalendarEventType.deadline,
      );
    }).toList();
  }

  List<Competition> _getSelectedCompetitions(List<Competition> competitions) {
    return competitions.where((competition) {
      return _isSameDay(competition.deadline, _selectedDay);
    }).toList();
  }

  String _formatLabel(CompetitionFormat format) {
    return switch (format) {
      CompetitionFormat.online => 'Online',
      CompetitionFormat.hybrid => 'Hybrid',
      CompetitionFormat.offline => 'Offline',
    };
  }

  Future<void> _openFilterSheet(List<String> categories) async {
    String tempCategory = _selectedCategory;
    CompetitionFormat? tempFormat = _selectedFormat;
    bool tempSavedOnly = _savedOnly;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD9DCE2),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppStrings.t(ref.read(appLocaleProvider), 'calendar.filter_title'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF20232B),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              tempCategory = 'All';
                              tempFormat = null;
                              tempSavedOnly = false;
                            });
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFE31837),
                          ),
                          child: Text(
                            AppStrings.t(ref.read(appLocaleProvider), 'calendar.reset'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      AppStrings.t(ref.read(appLocaleProvider), 'calendar.category'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF20232B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((category) {
                        final selected = tempCategory == category;
                        return _buildFilterChip(
                          label: category,
                          selected: selected,
                          onTap: () =>
                              setModalState(() => tempCategory = category),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppStrings.t(ref.read(appLocaleProvider), 'calendar.format'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF20232B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFilterChip(
                          label: AppStrings.t(ref.read(appLocaleProvider), 'calendar.all_formats'),
                          selected: tempFormat == null,
                          onTap: () => setModalState(() => tempFormat = null),
                        ),
                        ...CompetitionFormat.values.map((format) {
                          return _buildFilterChip(
                            label: _formatLabel(format),
                            selected: tempFormat == format,
                            onTap: () =>
                                setModalState(() => tempFormat = format),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: const Color(0xFFE31837),
                      title: Text(
                        AppStrings.t(ref.read(appLocaleProvider), 'calendar.saved_only'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF20232B),
                        ),
                      ),
                      subtitle: Text(
                        AppStrings.t(ref.read(appLocaleProvider), 'calendar.saved_only_desc'),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF858991),
                        ),
                      ),
                      value: tempSavedOnly,
                      onChanged: (value) =>
                          setModalState(() => tempSavedOnly = value),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _selectedCategory = tempCategory;
                            _selectedFormat = tempFormat;
                            _savedOnly = tempSavedOnly;
                          });
                          Navigator.pop(sheetContext);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE31837),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          AppStrings.t(ref.read(appLocaleProvider), 'calendar.apply'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final exploreState = ref.watch(exploreControllerProvider);
    final competitions = exploreState.competitions;
    final categories = _deriveCategories(competitions);

    final filteredCompetitions = _getFilteredCompetitions(
      competitions,
      exploreState.bookmarkedIds,
    );
    final calendarEvents = _buildCalendarEvents(filteredCompetitions);
    final selectedCompetitions = _getSelectedCompetitions(filteredCompetitions);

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
                  _buildHeader(context, categories),

                  const SizedBox(height: 16),

                  _buildQuickFilterBar(categories),

                  const SizedBox(height: 16),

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

                  const SizedBox(height: 24),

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
                          context.push(
                            '/my-competitions/${Uri.encodeComponent(competition.id)}',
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
  Widget _buildHeader(BuildContext context, List<String> categories) {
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
        Expanded(
          child: Text(
            AppStrings.t(ref.watch(appLocaleProvider), 'calendar.title'),
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Color(0xFF20232B),
            ),
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: _activeFilterCount > 0
                  ? const Color(0xFFFFE8ED)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: () => _openFilterSheet(categories),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _activeFilterCount > 0
                          ? const Color(0xFFE31837)
                          : const Color(0xFFEDEEF0),
                    ),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: _activeFilterCount > 0
                        ? const Color(0xFFE31837)
                        : const Color(0xFF20232B),
                  ),
                ),
              ),
            ),
            if (_activeFilterCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE31837),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$_activeFilterCount',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickFilterBar(List<String> categories) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ...categories.map((category) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _buildFilterChip(
                label: category,
                selected: _selectedCategory == category,
                onTap: () => setState(() => _selectedCategory = category),
              ),
            );
          }),
          if (_selectedFormat != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _buildFilterChip(
                label: _formatLabel(_selectedFormat!),
                selected: true,
                onTap: () => setState(() => _selectedFormat = null),
                trailingIcon: Icons.close_rounded,
              ),
            ),
          if (_savedOnly)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _buildFilterChip(
                label: 'Saved',
                selected: true,
                onTap: () => setState(() => _savedOnly = false),
                trailingIcon: Icons.close_rounded,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? trailingIcon,
  }) {
    return Material(
      color: selected ? const Color(0xFFE31837) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? const Color(0xFFE31837)
                  : const Color(0xFFEDEEF0),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : const Color(0xFF4B505C),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 14, color: Colors.white),
              ],
            ],
          ),
        ),
      ),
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
              Text(
                AppStrings.t(ref.watch(appLocaleProvider), 'calendar.schedule'),
                style: const TextStyle(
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
            '$eventCount ${AppStrings.t(ref.watch(appLocaleProvider), 'calendar.events')}',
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
    final hasFilters = _activeFilterCount > 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEEF0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.event_available_rounded,
            size: 42,
            color: Color(0xFFB7BBC3),
          ),
          const SizedBox(height: 12),
          Text(
            hasFilters
                ? AppStrings.t(ref.watch(appLocaleProvider), 'calendar.empty_filtered_title')
                : AppStrings.t(ref.watch(appLocaleProvider), 'calendar.empty_title'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF20232B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters
                ? AppStrings.t(ref.watch(appLocaleProvider), 'calendar.empty_filtered_desc')
                : AppStrings.t(ref.watch(appLocaleProvider), 'calendar.empty_desc'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Color(0xFF858991)),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: _resetFilters,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFE31837),
                side: const BorderSide(color: Color(0xFFE31837)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                AppStrings.t(ref.watch(appLocaleProvider), 'calendar.reset_btn'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
