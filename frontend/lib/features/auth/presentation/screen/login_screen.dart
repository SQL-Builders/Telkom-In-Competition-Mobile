import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _turnstileController = TurnstileController();
  String? _turnstileToken;
  bool _remember = false, _hide = true, _loading = false;
  @override
  void dispose() {
    _turnstileController.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading || !_form.currentState!.validate()) return;
    if (AuthTurnstileField.isEnabled &&
        (_turnstileToken == null || _turnstileToken!.isEmpty)) {
      _message('Please complete the security verification.');
      return;
    }

    setState(() => _loading = true);
    try {
      final session = await AuthSessionService.instance.login(
        email: _email.text.trim(),
        password: _password.text,
        rememberMe: _remember,
        turnstileToken: _turnstileToken,
      );
      if (!mounted) return;
      if (!session.profileCompleted) {
        context.go('/complete-profile');
      } else {
        context.go('/home');
      }
    } on ApiException catch (e) {
      _turnstileToken = null;
      _turnstileController.refreshToken();
      if (!mounted) return;
      if (e.statusCode == 403 && e.message == 'EMAIL_NOT_VERIFIED') {
        final email = _email.text.trim();
        try {
          final res = await AuthSessionService.instance.resendOtp(email: email);
          if (!mounted) return;
          context.go(
            '/verify-otp',
            extra: {'email': email, 'devOtp': res.devOtp},
          );
        } catch (_) {
          if (!mounted) return;
          context.go('/verify-otp', extra: {'email': email});
        }
        return;
      }
      _message(e.message);
    } catch (_) {
      if (mounted) _message('Failed to sign in. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
                const SizedBox(height: 38),
                const Text(
                  'Welcome Back',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sign in to continue your competition journey.',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 30),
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
                const SizedBox(height: 18),
                AuthInput(
                  label: 'Password',
                  hint: 'Enter your password',
                  icon: Icons.lock_outline,
                  controller: _password,
                  obscureText: _hide,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _login(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _hide = !_hide),
                    icon: Icon(
                      _hide
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 19,
                    ),
                  ),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Password is required' : null,
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Checkbox(
                      value: _remember,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                      activeColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                    ),
                    const Text(
                      'Remember me',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.go('/reset-password'),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 36),
                      ),
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                AuthTurnstileField(
                  controller: _turnstileController,
                  onTokenReceived: (token) => _turnstileToken = token,
                  onTokenExpired: () => _turnstileToken = null,
                ),
                AuthPrimaryButton(
                  label: 'Login',
                  loading: _loading,
                  onPressed: _loading ? null : _login,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'New to Telkom-In-Competition?',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go('/register'),
                      child: const Text(
                        'Create account',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 82),
                const AuthFooterNote(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
