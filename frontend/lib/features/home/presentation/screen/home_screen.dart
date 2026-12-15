import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/features/explore/data/models/competition.dart';
import 'package:app/features/explore/presentation/controller/explore_controller.dart';
import 'package:app/features/home/presentation/widgets/blob_clipper.dart';
import 'package:app/features/home/presentation/widgets/category_item.dart';
import 'package:app/features/home/presentation/widgets/competition_banner_carousel.dart';
import 'package:app/features/home/presentation/widgets/home_header.dart';
import 'package:app/features/home/presentation/widgets/recommended_card.dart';
import 'package:app/features/my_competitions/presentation/providers/my_competitions_providers.dart';
import 'package:app/features/notifications/presentation/providers/notification_providers.dart';
import 'package:app/shared/widgets/skeleton_shimmer.dart';
import 'package:app/shared/widgets/text_field_custom.dart';
import 'package:app/shared/widgets/title_subtitle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  final FocusNode _searchFocusNode = FocusNode();

  bool _isSearchMode = false;
  bool _showSuggestions = true;
  String _searchQuery = '';

  String _assetForCategory(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('ui') || lower.contains('ux') || lower.contains('design')) {
      return 'assets/images/recommended_uiux.jpg';
    }
    if (lower.contains('data') || lower.contains('ai') || lower.contains('ml')) {
      return 'assets/images/recommended_datascience.jpg';
    }
    if (lower.contains('business') || lower.contains('marketing')) {
      return 'assets/images/recommended_business.jpg';
    }
    return 'assets/images/recommended_innovation.jpg';
  }

  String _formatDeadline(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final d = date.day.toString().padLeft(2, '0');
    return '$d ${months[date.month - 1]} ${date.year}';
  }

  List<Map<String, String>> _mapToRecommendedCards(
    List<Competition> competitions,
  ) {
    if (competitions.isEmpty) return _fallbackRecommendedCompetitions;
    return competitions
        .map(
          (c) => {
            'id': c.id,
            'image': _assetForCategory(c.category),
            'title': c.title,
            'category': c.category,
            'deadline': _formatDeadline(c.deadline),
          },
        )
        .toList(growable: false);
  }

  final List<Map<String, String>> _fallbackRecommendedCompetitions = [
    {
      'id': 'competition-3',
      'image': 'assets/images/recommended_innovation.jpg',
      'title': 'National Innovation Competition',
      'category': 'Innovation',
      'deadline': '28 Mar 2027',
    },
    {
      'id': 'competition-1',
      'image': 'assets/images/recommended_uiux.jpg',
      'title': 'National UI/UX Design Challenge',
      'category': 'UI/UX Design',
      'deadline': '04 Apr 2027',
    },
    {
      'id': 'competition-4',
      'image': 'assets/images/recommended_datascience.jpg',
      'title': 'National Data Science Challenge',
      'category': 'Data Science',
      'deadline': '15 Apr 2027',
    },
    {
      'id': 'competition-2',
      'image': 'assets/images/recommended_business.jpg',
      'title': 'Business Plan Competition',
      'category': 'Business',
      'deadline': '20 Apr 2027',
    },
  ];

  final List<String> _searchRecommendations = [
    'Hackathon Indonesia',
    'UI/UX Design Competition',
    'Flutter Developer Competition',
    'Business Plan Competition',
    'Mobile App Development',
    'Web Development Competition',
  ];

  @override
  void initState() {
    super.initState();

    _searchFocusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (!mounted) return;

    if (_searchFocusNode.hasFocus && !_isSearchMode) {
      setState(() {
        _isSearchMode = true;
        _showSuggestions = true;
      });
    }
  }

  void _closeSearch() {
    _searchFocusNode.unfocus();
    _searchController.clear();

    setState(() {
      _isSearchMode = false;
      _searchQuery = '';
      _showSuggestions = true;
    });
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_handleFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();

    super.dispose();
  }

  bool _isRefreshing = false;

  Future<void> _refreshHome() async {
    setState(() => _isRefreshing = true);
    try {
      await Future.wait([
        ref.read(exploreControllerProvider.notifier).loadRemote(),
        ref.read(notificationsControllerProvider.notifier).refresh(),
        ref.read(myCompetitionsControllerProvider.notifier).refresh(),
        Future<void>.delayed(const Duration(milliseconds: 350)),
      ]);
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLocaleProvider);
    final exploreState = ref.watch(exploreControllerProvider);
    final recommendedCompetitions = _mapToRecommendedCards(
      exploreState.competitions,
    );
    final query = _searchQuery.trim().toLowerCase();

    final filteredCompetitions = recommendedCompetitions.where((competition) {
      final title = competition['title']!.toLowerCase();
      final category = competition['category']!.toLowerCase();

      if (query.isEmpty) return true;

      return title.contains(query) || category.contains(query);
    }).toList();

    final allSuggestions = <String>{
      ..._searchRecommendations,
      ...recommendedCompetitions.map(
        (competition) => competition['category']!,
      ),
    }.toList();

    final matchingSuggestions = query.isEmpty
        ? <String>[]
        : allSuggestions
              .where((suggestion) => suggestion.toLowerCase().contains(query))
              .take(5)
              .toList();

    return PopScope(
      canPop: !_isSearchMode,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isSearchMode) {
          _closeSearch();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: RefreshIndicator(
          onRefresh: _refreshHome,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              width: double.infinity,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (!_isSearchMode) ...[
                    Positioned(
                      top: 45,
                      right: -105,
                      child: Transform.rotate(
                        angle: -0.18,
                        child: ClipPath(
                          clipper: BackgroundBlobClipper(),
                          child: Container(
                            width: 290,
                            height: 340,
                            color: const Color(0xFFFFF5F7),
                          ),
                        ),
                      ),
                    ),

                    Positioned(
                      top: 65,
                      right: -105,
                      child: Transform.rotate(
                        angle: -0.28,
                        child: ClipPath(
                          clipper: BlobClipper(),
                          child: Container(
                            width: 260,
                            height: 280,
                            color: const Color(0xFFFFEAF0),
                          ),
                        ),
                      ),
                    ),

                    Positioned(
                      top: 95,
                      right: -85,
                      child: Transform.rotate(
                        angle: 0.25,
                        child: ClipPath(
                          clipper: TopBlobClipper(),
                          child: Container(
                            width: 220,
                            height: 215,
                            color: const Color(0xFFFFDDE7).withAlpha(110),
                          ),
                        ),
                      ),
                    ),
                  ],

                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 30,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isSearchMode) ...[
                            Row(
                              children: [
                                IconButton(
                                  onPressed: _closeSearch,
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    size: 19,
                                    color: Color(0xFF20232B),
                                  ),
                                ),

                                Expanded(
                                  child: TextFieldCustom(
                                    prefixIcon: Icons.search,
                                    hintText: 'Cari kompetisi...',
                                    controller: _searchController,
                                    focusNode: _searchFocusNode,
                                    showSufixIcon: false,
                                    onChanged: (value) {
                                      setState(() {
                                        _searchQuery = value;
                                        _showSuggestions = true;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            if (_showSuggestions &&
                                matchingSuggestions.isNotEmpty) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFEAEAEA),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.035,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    for (
                                      int index = 0;
                                      index < matchingSuggestions.length;
                                      index++
                                    ) ...[
                                      InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: () {
                                          final suggestion =
                                              matchingSuggestions[index];

                                          setState(() {
                                            _searchController.text = suggestion;

                                            _searchController.selection =
                                                TextSelection.collapsed(
                                                  offset: suggestion.length,
                                                );

                                            _searchQuery = suggestion;
                                            _showSuggestions = false;
                                          });

                                          _searchFocusNode.unfocus();
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 13,
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.search_rounded,
                                                size: 19,
                                                color: Color(0xFF999999),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  matchingSuggestions[index],
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                    color: Color(0xFF333333),
                                                  ),
                                                ),
                                              ),
                                              const Icon(
                                                Icons.north_west_rounded,
                                                size: 14,
                                                color: Color(0xFFAAAAAA),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                      if (index !=
                                          matchingSuggestions.length - 1)
                                        const Divider(
                                          height: 1,
                                          indent: 16,
                                          endIndent: 16,
                                          color: Color(0xFFF1F1F1),
                                        ),
                                    ],
                                  ],
                                ),
                              ),

                              const SizedBox(height: 20),
                            ],

                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Semua Kompetisi',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF20232B),
                                    ),
                                  ),
                                ),
                                Text(
                                  '${filteredCompetitions.length} kompetisi',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.black45,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            if (filteredCompetitions.isEmpty)
                              SizedBox(
                                width: double.infinity,
                                height: 250,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.search_off_rounded,
                                      size: 45,
                                      color: Colors.black26,
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Kompetisi tidak ditemukan',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF333333),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Coba gunakan kata kunci lainnya.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.black45,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ...filteredCompetitions.map((competition) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0xFFEAEAEA),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          child: Image.asset(
                                            competition['image']!,
                                            width: 72,
                                            height: 72,
                                            fit: BoxFit.cover,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return Container(
                                                    width: 72,
                                                    height: 72,
                                                    color: const Color(
                                                      0xFFFFF0F3,
                                                    ),
                                                    child: const Icon(
                                                      Icons.emoji_events,
                                                      color: Color(0xFFE31837),
                                                      size: 28,
                                                    ),
                                                  );
                                                },
                                          ),
                                        ),

                                        const SizedBox(width: 12),

                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                competition['title']!,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF20232B),
                                                ),
                                              ),

                                              const SizedBox(height: 6),

                                              Text(
                                                competition['category']!,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.black54,
                                                ),
                                              ),

                                              const SizedBox(height: 8),

                                              Row(
                                                children: [
                                                  const Icon(
                                                    Icons.calendar_today,
                                                    size: 12,
                                                    color: Color(0xFFE31837),
                                                  ),
                                                  const SizedBox(width: 5),
                                                  Expanded(
                                                    child: Text(
                                                      'Deadline: ${competition['deadline']}',
                                                      style: const TextStyle(
                                                        fontSize: 10,
                                                        color: Colors.black54,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),

                                        const Icon(
                                          Icons.chevron_right_rounded,
                                          color: Colors.black38,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                          ]
                          // ORIGINAL HOME PAGE
                          else ...[
                            HomeHeader(),

                            const SizedBox(height: 24),

                            Text(
                              AppStrings.t(lang, 'home.hero'),
                              style: const TextStyle(
                                fontSize: 28,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF20232B),
                              ),
                            ),

                            const SizedBox(height: 10),

                            Text(
                              AppStrings.t(lang, 'home.subtitle'),
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: Colors.black54,
                              ),
                            ),

                            const SizedBox(height: 20),

                            TextFieldCustom(
                              prefixIcon: Icons.search,
                              hintText: AppStrings.t(lang, 'home.search_hint'),
                              sufixIcon: Icons.tune,
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              onChanged: (value) {
                                setState(() {
                                  _searchQuery = value;
                                });
                              },
                            ),

                            const SizedBox(height: 20),

                            TitleAndSubtitle(
                              title: AppStrings.t(lang, 'home.featured'),
                              onPress: () {
                                context.push('/calendar');
                              },
                            ),

                            const SizedBox(height: 12),

                            CompetitionBannerCarousel(),

                            const SizedBox(height: 12),

                            TitleAndSubtitle(
                              title: lang == AppLanguage.id
                                  ? 'Jelajah Kategori'
                                  : 'Explore by Category',
                              onPress: () {
                                context.go('/explore');
                              },
                            ),

                            const SizedBox(height: 12),

                            CategoryItem(),

                            const SizedBox(height: 12),

                            TitleAndSubtitle(
                              title: AppStrings.t(lang, 'home.recommended'),
                              showDesc: true,
                              desc: lang == AppLanguage.id
                                  ? 'Peluang menarik untuk diikuti'
                                  : 'Opportunities worth exploring',
                              onPress: () {
                                context.go('/explore');
                              },
                            ),

                            const SizedBox(height: 12),

                            if (_isRefreshing)
                              SkeletonShimmer(
                                child: GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: 4,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 0.68,
                                      ),
                                  itemBuilder: (_, _) => Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SkeletonBox(
                                          height: 110,
                                          borderRadius: 10,
                                        ),
                                        SizedBox(height: 10),
                                        SkeletonBox(height: 14, width: 110),
                                        SizedBox(height: 6),
                                        SkeletonBox(height: 12, width: 80),
                                        Spacer(),
                                        SkeletonBox(height: 12, width: 90),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else
                              GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: recommendedCompetitions.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 0.68,
                                  ),
                              itemBuilder: (context, index) {
                                final competition =
                                    recommendedCompetitions[index];

                                return RecommendedCard(
                                  image: competition['image']!,
                                  title: competition['title']!,
                                  category: competition['category']!,
                                  deadline: competition['deadline']!,
                                  onTap: () => context.push(
                                    '/my-competitions/${Uri.encodeComponent(competition['id']!)}',
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
