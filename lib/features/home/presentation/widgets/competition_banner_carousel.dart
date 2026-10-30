import 'dart:async';

import 'package:flutter/material.dart';

class CompetitionBannerCarousel extends StatefulWidget {
  const CompetitionBannerCarousel({super.key});

  @override
  State<CompetitionBannerCarousel> createState() =>
      _CompetitionBannerCarouselState();
}

class _CompetitionBannerCarouselState extends State<CompetitionBannerCarousel> {
  late final PageController _pageController;
  Timer? _timer;

  int _currentIndex = 0;
  List<bool> _isBookmarked = [false, false, false];

  final List<Map<String, dynamic>> _banners = [
    {'img': 'assets/images/CompetitionCard1.png'},
    {'img': 'assets/images/CompetitionCard2.png'},
    {'img': 'assets/images/CompetitionCard3.png'},
  ];

  @override
  void initState() {
    super.initState();

    _pageController = PageController();

    _isBookmarked = List.generate(_banners.length, (index) => false);

    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_pageController.hasClients) return;

      final nextIndex = (_currentIndex + 1) % _banners.length;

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
              final banner = _banners[index];

              return Stack(
                children: [
                  Image.asset(
                    banner['img'] as String,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  ),

                  Positioned(
                    right: 35,
                    top: 5,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _isBookmarked[index] = !_isBookmarked[index];
                        });
                      },
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _isBookmarked[index] == false
                            ? Icon(Icons.bookmark_border)
                            : Icon(Icons.bookmark),
                      ),
                    ),
                  ),

                  Positioned(
                    right: 35,
                    bottom: 25,
                    child: Container(
                      padding: EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Icon(Icons.keyboard_arrow_right_sharp),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 5),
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
