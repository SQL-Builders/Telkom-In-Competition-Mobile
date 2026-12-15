import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Light, minimal splash screen with a single one-shot entrance animation.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;

  late final AnimationController _intro;
  late final CurvedAnimation _logoIn;
  late final CurvedAnimation _titleIn;
  late final CurvedAnimation _badgeIn;
  late final CurvedAnimation _subtitleIn;
  late final CurvedAnimation _glowIn;
  late final CurvedAnimation _captionIn;
  late final Animation<double> _logoScale;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _glowScale;
  late final Animation<double> _glowOpacity;

  bool _reducedMotionApplied = false;

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _logoIn = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.3333, curve: Curves.easeOutCubic),
    );
    _titleIn = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.25, 0.5833, curve: Curves.easeOutCubic),
    );
    _badgeIn = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.50, 0.6667, curve: Curves.easeOutCubic),
    );
    _subtitleIn = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.60, 0.75, curve: Curves.easeOutCubic),
    );
    _glowIn = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
    );
    _captionIn = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
    );

    _logoScale = Tween<double>(begin: 0.82, end: 1.0).animate(_logoIn);
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(_titleIn);
    _glowScale = Tween<double>(begin: 1.06, end: 1.0).animate(_glowIn);
    _glowOpacity = Tween<double>(begin: 0.70, end: 1.0).animate(_glowIn);

    _intro.forward();

    _timer = Timer(const Duration(milliseconds: 4500), () {
      if (!mounted) return;
      context.go(
        AuthSessionService.instance.hasActiveSession ? '/home' : '/onboarding',
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_reducedMotionApplied) return;
    _reducedMotionApplied = true;

    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _intro.value = 1.0;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _logoIn.dispose();
    _titleIn.dispose();
    _badgeIn.dispose();
    _subtitleIn.dispose();
    _glowIn.dispose();
    _captionIn.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _SplashBackground(),
          FadeTransition(
            opacity: _glowOpacity,
            child: ScaleTransition(
              scale: _glowScale,
              child: const _SplashGlow(),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final shortestSide = constraints.biggest.shortestSide;
                final logoDiameter = (shortestSide * 0.30)
                    .clamp(96.0, 124.0)
                    .toDouble();
                final titleSize = (shortestSide * 0.068)
                    .clamp(22.0, 28.0)
                    .toDouble();

                return Column(
                  children: [
                    const Spacer(flex: 4),
                    FadeTransition(
                      opacity: _logoIn,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: _LogoMark(diameter: logoDiameter),
                      ),
                    ),
                    const SizedBox(height: 30),
                    FadeTransition(
                      opacity: _titleIn,
                      child: SlideTransition(
                        position: _titleSlide,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Telkom-In-Competition',
                              maxLines: 1,
                              style: TextStyle(
                                color: AppColors.ink,
                                fontSize: titleSize,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                height: 1.1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeTransition(
                      opacity: _badgeIn,
                      child: const _CampusBadge(),
                    ),
                    const SizedBox(height: 12),
                    FadeTransition(
                      opacity: _subtitleIn,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          'Competition Management Platform',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(flex: 5),
                    FadeTransition(
                      opacity: _captionIn,
                      child: const Padding(
                        padding: EdgeInsets.only(bottom: 26),
                        child: Text(
                          'Memuat data kompetisi · v1.0.0',
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFFFF6F9),
            AppColors.primaryLight,
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
    );
  }
}

class _SplashGlow extends StatelessWidget {
  const _SplashGlow();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -110,
            right: -90,
            child: _GlowBlob(size: 340, color: Color(0x17E31837)),
          ),
          Positioned(
            left: -120,
            bottom: -100,
            child: _GlowBlob(size: 320, color: Color(0x12E31837)),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark({required this.diameter});

  final double diameter;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x33E31837),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Image.asset(
        'assets/images/splash_emblem.png',
        width: diameter * 0.56,
        filterQuality: FilterQuality.high,
        semanticLabel: 'Telkom In Competition',
      ),
    );
  }
}

class _CampusBadge extends StatelessWidget {
  const _CampusBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Telkom University',
        style: TextStyle(
          color: AppColors.textOnPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
