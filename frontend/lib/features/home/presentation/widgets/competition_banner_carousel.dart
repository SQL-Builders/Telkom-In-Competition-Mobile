import 'dart:async';

import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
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

  static const int _bannerCount = 3;

  bool _isBookmarked(String participationId, bool fallback) {
    final participations =
        ref.watch(myCompetitionsControllerProvider).valueOrNull;
    if (participations == null) return fallback;
    for (final p in participations) {
      if (p.id == participationId) return p.isBookmarked;
    }
    return fallback;
  }

  Future<void> _toggleBookmark(String participationId) async {
    try {
      await ref
          .read(myCompetitionsControllerProvider.notifier)
          .toggleBookmark(participationId);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update bookmark. Please try again.'),
        ),
      );
    }
  }

  List<Widget> get _banners => [
    CompetitionCard(
      organization: 'Telkom-In-Competition',
      category: 'UI/UX Design',
      title: 'National UI/UX Design Challenge 2026',
      deadline: '28 Mar 2026',
      mode: 'Online',
      isBookmarked: _isBookmarked('participation-1', false),
      onBookmarkTap: () => _toggleBookmark('participation-1'),
      onTap: () => context.push('/my-competitions/competition-1'),
    ),

    CompetitionCard(
      organization: 'Google Developer Student Clubs',
      category: 'Mobile Development',
      title: 'National Mobile App Innovation Challenge 2026',
      deadline: '15 Apr 2026',
      mode: 'Hybrid',
      isBookmarked: _isBookmarked('participation-2', true),
      gradientColors: const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
      onBookmarkTap: () => _toggleBookmark('participation-2'),
      onTap: () => context.push('/my-competitions/competition-2'),
    ),

    CompetitionCard(
      organization: 'Indonesian Young Entrepreneur',
      category: 'Business Plan',
      title: 'National Startup Business Plan Competition 2026',
      deadline: '30 Apr 2026',
      mode: 'Offline',
      isBookmarked: _isBookmarked('participation-3', false),
      gradientColors: const [Color(0xFF0D9488), Color(0xFF065F46)],
      onBookmarkTap: () => _toggleBookmark('participation-3'),
      onTap: () => context.push('/my-competitions/competition-3'),
    ),
  ];

  @override
  void initState() {
    super.initState();

    _pageController = PageController();

    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_pageController.hasClients) return;

      final nextIndex = (_currentIndex + 1) % _bannerCount;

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
    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _banners.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: _banners[index],
              );
            },
          ),
        ),

        const SizedBox(height: 8),

        // Page Indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (index) {
            final isActive = index == _currentIndex;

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
