import 'dart:async';

import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/competition_card.dart';

class CompetitionBannerCarousel extends ConsumerStatefulWidget {
  const CompetitionBannerCarousel({super.key});

  @override
  ConsumerState<CompetitionBannerCarousel> createState() =>
      _CompetitionBannerCarouselState();
}

class _CompetitionBannerCarouselState
    extends ConsumerState<CompetitionBannerCarousel> {
  late final PageController _pageController;
  Timer? _timer;

  int _currentIndex = 0;

  static const _gradients = <List<Color>>[
    [Color(0xFFE31837), Color(0xFFB3122B)],
    [Color(0xFF2563EB), Color(0xFF1D4ED8)],
    [Color(0xFF0D9488), Color(0xFF065F46)],
    [Color(0xFF7C3AED), Color(0xFF5B21B6)],
  ];

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final d = date.day.toString().padLeft(2, '0');
    return '$d ${months[date.month - 1]} ${date.year}';
  }

  String _formatMode(CompetitionFormat format) => switch (format) {
    CompetitionFormat.online => 'Online',
    CompetitionFormat.hybrid => 'Hybrid',
    CompetitionFormat.offline => 'Offline',
  };

  List<Widget> _buildBanners(ExploreState exploreState) {
    final items = exploreState.competitions.take(5).toList(growable: false);
    if (items.isEmpty) {
      return [
        CompetitionCard(
          organization: 'Telkom-In-Competition',
          category: 'Competition',
          title: 'Loading upcoming competitions...',
          deadline: 'Soon',
          mode: 'Online',
          isBookmarked: false,
          onBookmarkTap: () {},
          onTap: () {},
        ),
      ];
    }

    return List.generate(items.length, (index) {
      final comp = items[index];
      final gradient = _gradients[index % _gradients.length];
      return CompetitionCard(
        organization: 'Telkom-In-Competition',
        category: comp.category,
        title: comp.title,
        deadline: _formatDate(comp.deadline),
        mode: _formatMode(comp.format),
        gradientColors: gradient,
        isBookmarked: exploreState.bookmarkedIds.contains(comp.id),
        onBookmarkTap: () => ref
            .read(exploreControllerProvider.notifier)
            .toggleBookmark(comp.id),
        onTap: () =>
            context.push('/my-competitions/${Uri.encodeComponent(comp.id)}'),
      );
    });
  }

  @override
  void initState() {
    super.initState();

    _pageController = PageController();

    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final count = ref.read(exploreControllerProvider).competitions.take(5).length;
      if (count <= 1) return;

      final nextIndex = (_currentIndex + 1) % count;

      _pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final exploreState = ref.watch(exploreControllerProvider);
    final banners = _buildBanners(exploreState);
    final safeIndex = _currentIndex >= banners.length ? 0 : _currentIndex;

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _pageController,
            itemCount: banners.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: banners[index],
              );
            },
          ),
        ),

        const SizedBox(height: 8),

        // Page Indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(banners.length, (index) {
            final isActive = index == safeIndex;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: isActive ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: isActive
                    ? const Color(0xFFEC1747)
                    : const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(10),
              ),
            );
          }),
        ),
      ],
    );
  }
}
