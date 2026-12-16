import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _turnstileController = TurnstileController();
  String? _turnstileToken;
  bool _terms = false, _hide = true, _hideConfirm = true, _loading = false;
  @override
  void dispose() {
    _turnstileController.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_loading || !_form.currentState!.validate()) return;
    if (!_terms) {
      _message('Please agree to the Terms and Privacy Policy.');
      return;
    }
    if (AuthTurnstileField.isEnabled &&
        (_turnstileToken == null || _turnstileToken!.isEmpty)) {
      _message('Please complete the security verification.');
      return;
    }

    setState(() => _loading = true);
    try {
      final challenge = await AuthSessionService.instance.register(
        email: _email.text.trim(),
        password: _password.text,
        fullName: _name.text.trim(),
        turnstileToken: _turnstileToken,
      );
      if (!mounted) return;
      context.go(
        '/verify-otp',
        extra: {'email': challenge.email, 'devOtp': challenge.devOtp},
      );
    } on ApiException catch (e) {
      _turnstileToken = null;
      _turnstileController.refreshToken();
      if (mounted) _message(e.message);
    } catch (_) {
      _turnstileToken = null;
      _turnstileController.refreshToken();
      if (mounted) _message('Failed to create account. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _showLegalSheet({required String title, required String body}) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.55,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: AuthPageBackground(
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(25, 58, 25, 24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthBrand(),
                const SizedBox(height: 24),
                const Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Join and start exploring competitions.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 23),
                AuthInput(
                  label: 'Full name',
                  hint: 'e.g. Dimas Pratama',
                  icon: Icons.person_outline,
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final name = v?.trim() ?? '';
                    if (name.isEmpty) return 'Full name is required';
                    if (name.length > 100) {
                      return 'Full name must be 100 characters or fewer';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                AuthInput(
                  label: 'Email address',
                  hint: 'name@student.telkomuniversity.ac.id',
                  icon: Icons.mail_outline,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    final email = v?.trim() ?? '';
                    if (email.isEmpty) return 'Email address is required';
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                AuthInput(
                  label: 'Password',
                  hint: 'Minimum 8 characters',
                  icon: Icons.lock_outline,
                  controller: _password,
                  obscureText: _hide,
                  textInputAction: TextInputAction.next,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _hide = !_hide),
                    icon: Icon(
                      _hide
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 19,
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.length < 8) {
                      return 'Password must be at least 8 characters';
                    }
                    if (v.length > 128) {
                      return 'Password must be 128 characters or fewer';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),
                AuthInput(
                  label: 'Confirm password',
                  hint: 'Repeat your password',
                  icon: Icons.lock_outline,
                  controller: _confirm,
                  obscureText: _hideConfirm,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _register(),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _hideConfirm = !_hideConfirm),
                    icon: Icon(
                      _hideConfirm
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 19,
                    ),
                  ),
                  validator: (v) =>
                      v != _password.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 15),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _terms,
                      onChanged: (v) => setState(() => _terms = v ?? false),
                      activeColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 11),
                        child: Text.rich(
                          TextSpan(
                            text: 'I agree to the ',
                            children: [
                              TextSpan(
                                text: 'Terms',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _showLegalSheet(
                                    title: 'Terms of Service',
                                    body:
                                        'Telkom-In-Competition helps students discover competitions, track participation status, and set deadline reminders. You are responsible for keeping your account credentials secure and verifying official competition rules on the organizer website.',
                                  ),
                              ),
                              const TextSpan(text: ' and '),
                              TextSpan(
                                text: 'Privacy Policy',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _showLegalSheet(
                                    title: 'Privacy Policy',
                                    body:
                                        'We store only your account email, profile information, competition bookmarks, participation status, and notification preferences to deliver app features. Session tokens are encrypted on your device and you may sign out at any time.',
                                  ),
                              ),
                            ],
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AuthTurnstileField(
                  controller: _turnstileController,
                  onTokenReceived: (token) => _turnstileToken = token,
                  onTokenExpired: () => _turnstileToken = null,
                ),
                AuthPrimaryButton(
                  label: 'Create Account',
                  loading: _loading,
                  onPressed: _loading ? null : _register,
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Already have an account? ',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go('/login'),
                      child: const Text(
                        'Login',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
