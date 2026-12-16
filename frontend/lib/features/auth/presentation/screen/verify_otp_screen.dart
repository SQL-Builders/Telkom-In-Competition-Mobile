import 'dart:async';

import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class VerifyOtpScreen extends ConsumerStatefulWidget {
  const VerifyOtpScreen({
    super.key,
    required this.email,
    this.devOtp,
  });

  final String email;
  final String? devOtp;

  @override
  ConsumerState<VerifyOtpScreen> createState() => _VerifyOtpScreenState();
}

class _VerifyOtpScreenState extends ConsumerState<VerifyOtpScreen> {
  final _codeCtrl = TextEditingController();
  final _codeFocus = FocusNode();
  Timer? _cooldownTimer;
  int _cooldownSeconds = 60;
  bool _verifying = false;
  bool _resending = false;
  String? _activeDevOtp;
  String? _codeError;

  @override
  void initState() {
    super.initState();
    _activeDevOtp = widget.devOtp;
    _codeFocus.addListener(_onFocusChange);
    _startCooldown();
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _codeFocus.removeListener(_onFocusChange);
    _codeFocus.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  void _showMessage(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _verify() async {
    if (_verifying) return;
    final code = _codeCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _codeError = 'Enter the 6-digit verification code');
      _codeFocus.requestFocus();
      return;
    }

    setState(() {
      _verifying = true;
      _codeError = null;
    });
    try {
      final session = await AuthSessionService.instance.verifyOtp(
        email: widget.email,
        code: code,
      );
      if (!mounted) return;
      if (!session.profileCompleted) {
        context.go('/complete-profile');
      } else {
        context.go('/home');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _codeError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _codeError = 'Failed to verify code. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    if (_resending || _cooldownSeconds > 0) return;
    setState(() {
      _resending = true;
      _codeError = null;
    });
    try {
      final res = await AuthSessionService.instance.resendOtp(
        email: widget.email,
      );
      if (!mounted) return;
      setState(() => _activeDevOtp = res.devOtp);
      _startCooldown();
      _showMessage(res.message);
    } on ApiException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('Failed to resend verification code.');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Widget _buildOtpBoxes() {
    final code = _codeCtrl.text;
    final hasFocus = _codeFocus.hasFocus;

    return GestureDetector(
      onTap: () => _codeFocus.requestFocus(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Invisible backing input preserves native paste, autofill & backspace.
          SizedBox(
            height: 56,
            child: Opacity(
              opacity: 0.0,
              child: TextField(
                controller: _codeCtrl,
                focusNode: _codeFocus,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                enableInteractiveSelection: false,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (val) {
                  setState(() {
                    if (_codeError != null) _codeError = null;
                  });
                  if (val.length == 6) {
                    _codeFocus.unfocus();
                  }
                },
                onSubmitted: (_) => _verify(),
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Row(
              children: List.generate(6, (index) {
                final char = index < code.length ? code[index] : '';
                final isFilled = char.isNotEmpty;
                final isActive =
                    hasFocus &&
                    (index == code.length ||
                        (code.length == 6 && index == 5));
                final hasErr = _codeError != null;

                final borderColor = hasErr
                    ? AppColors.error
                    : isActive
                        ? AppColors.primary
                        : isFilled
                            ? AppColors.ink.withValues(alpha: 0.25)
                            : AppColors.border;

                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    height: 56,
                    margin: EdgeInsets.only(right: index < 5 ? 8 : 0),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isFilled || isActive
                          ? Colors.white
                          : const Color(0xFFF8F9FB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: borderColor,
                        width: isActive || hasErr ? 1.8 : 1.1,
                      ),
                      boxShadow: isActive
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      char,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(appLocaleProvider);
    final isComplete = _codeCtrl.text.trim().length == 6;

    return Scaffold(
      backgroundColor: Colors.white,
      body: AuthPageBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthBrand(),
                const SizedBox(height: 36),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F3),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.mark_email_read_outlined,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppStrings.t(lang, 'otp.title'),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                    children: [
                      TextSpan(text: '${AppStrings.t(lang, 'otp.subtitle')} '),
                      TextSpan(
                        text: widget.email,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                if (kDebugMode &&
                    _activeDevOtp != null &&
                    _activeDevOtp!.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.developer_mode_rounded,
                          size: 18,
                          color: Color(0xFFB45309),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Dev Mode OTP: $_activeDevOtp',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _codeCtrl.text = _activeDevOtp!;
                              _codeError = null;
                            });
                          },
                          child: const Text('Use'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                Text(
                  AppStrings.t(lang, 'otp.code_label'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                _buildOtpBoxes(),
                if (_codeError != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _codeError!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 26),
                FilledButton(
                  onPressed: (_verifying || !isComplete) ? null : _verify,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor:
                        AppColors.primary.withValues(alpha: 0.45),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _verifying
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          AppStrings.t(lang, 'otp.verify_btn'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppStrings.t(lang, 'otp.didnt_receive'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed:
                          (_cooldownSeconds > 0 || _resending) ? null : _resend,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        _cooldownSeconds > 0
                            ? '${AppStrings.t(lang, 'otp.resend_wait')} ${_cooldownSeconds}s'
                            : AppStrings.t(lang, 'otp.resend_btn'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _cooldownSeconds > 0
                              ? AppColors.muted
                              : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    onPressed: () => context.go('/login'),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    label: Text(
                      AppStrings.t(lang, 'otp.back_login'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
