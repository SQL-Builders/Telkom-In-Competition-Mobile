import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Gradient header of the Competition Detail screen (spec §5), compact
/// revision matching the DETAIL LOMBA reference.
///
/// The red gradient covers the status-bar area because the header owns the
/// top safe-area inset itself; the content sits below it. The action row
/// holds the back button, the left-aligned application name, and the
/// bookmark button; both actions are rounded-square translucent buttons. The
/// decorative layers are a filled circle and a stroked ring, both ignored by
/// hit testing, and the title wraps over multiple lines instead of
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
          Positioned(
            top: -70,
            right: -70,
            child: IgnorePointer(
              child: _DecorativeCircle(
                size: 210,
                color: AppColors.textOnPrimary.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: -110,
            child: IgnorePointer(
              child: _DecorativeCircle(
                size: 190,
                color: Colors.transparent,
                border: Border.all(
                  color: AppColors.textOnPrimary.withValues(alpha: 0.16),
                  width: 1.5,
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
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
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Telkom-In-Competition',
                          textAlign: TextAlign.left,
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
                  const SizedBox(height: 24),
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
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textOnPrimary,
                      height: 1.15,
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

/// Rounded-square translucent header action (back / bookmark).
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
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: AppColors.textOnPrimary, size: 20),
      ),
    );
  }
}

/// Translucent header decoration: a filled circle when [color] is set, or a
/// stroked ring when [border] is set.
class _DecorativeCircle extends StatelessWidget {
  const _DecorativeCircle({required this.size, this.color, this.border});

  final double size;
  final Color? color;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        border: border,
        shape: BoxShape.circle,
      ),
    );
  }
}
