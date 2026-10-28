import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Gradient header of the Competition Detail screen (spec §5).
///
/// The red gradient covers the status-bar area because the header owns the
/// top safe-area inset itself; the content sits below it. The action row
/// holds the back button, the centered application name, and the bookmark
/// button. The two translucent white circles are purely decorative and
/// ignored by hit testing, and the title wraps over multiple lines instead of
/// overflowing (spec §15).
class CompetitionDetailHeader extends StatelessWidget {
  const CompetitionDetailHeader({
    super.key,
    required this.title,
    this.category,
    this.year,
    required this.isBookmarked,
    required this.onBack,
    required this.onBookmarkToggle,
  });

  /// Competition title; wraps over multiple lines when long.
  final String title;

  /// Category shown in the small uppercase line; hidden when null/empty.
  final String? category;

  /// Competition year shown right-aligned; hidden when null.
  final int? year;

  /// Whether the competition is bookmarked (filled vs outlined icon).
  final bool isBookmarked;

  /// Called when the back button is tapped.
  final VoidCallback onBack;

  /// Called when the bookmark button is tapped.
  final VoidCallback onBookmarkToggle;

  @override
  Widget build(BuildContext context) {
    final category = this.category;
    final year = this.year;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -50,
            right: -40,
            child: IgnorePointer(child: _DecorativeCircle(size: 150)),
          ),
          const Positioned(
            bottom: 28,
            right: 48,
            child: IgnorePointer(child: _DecorativeCircle(size: 70)),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Semantics(
                        button: true,
                        label: 'Back',
                        child: _HeaderActionButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: onBack,
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'Telkom-In-Competition',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textOnPrimary.withValues(
                                alpha: 0.9,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: isBookmarked
                            ? 'Remove bookmark'
                            : 'Add bookmark',
                        child: _HeaderActionButton(
                          icon: isBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          onTap: onBookmarkToggle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (category != null && category.isNotEmpty) ...[
                    Text(
                      category.toUpperCase(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: AppColors.textOnPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textOnPrimary,
                      height: 1.2,
                    ),
                  ),
                  if (year != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '$year',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textOnPrimary.withValues(
                            alpha: 0.85,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular translucent header action (back / bookmark).
class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.textOnPrimary.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.textOnPrimary, size: 20),
      ),
    );
  }
}

/// Translucent white circle used as header decoration.
class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.textOnPrimary.withValues(alpha: 0.10),
        shape: BoxShape.circle,
      ),
    );
  }
}
