import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/services/auth_session_service.dart';
import 'package:app/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _email = TextEditingController();
  final _token = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _form = GlobalKey<FormState>();

  bool _loading = false;
  bool _confirmStep = false;
  bool _hideNew = true;
  bool _hideConfirm = true;

  @override
  void dispose() {
    _email.dispose();
    _token.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _sendRequest() async {
    if (_loading || !_form.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final msg = await AuthSessionService.instance.forgotPassword(
        email: _email.text.trim(),
      );
      if (!mounted) return;
      _message(msg);
      setState(() => _confirmStep = true);
    } on ApiException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('Failed to send reset link. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmReset() async {
    if (_loading || !_form.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      final msg = await AuthSessionService.instance.resetPassword(
        token: _token.text.trim(),
        newPassword: _newPassword.text,
      );
      if (!mounted) return;
      _message(msg);
      context.go('/login');
    } on ApiException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) _message('Failed to reset password. Please try again.');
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
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: () {
                      if (_confirmStep) {
                        setState(() => _confirmStep = false);
                      } else {
                        context.go('/login');
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.arrow_back, size: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 44),
                Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: .22),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Icon(
                      _confirmStep
                          ? Icons.lock_reset_rounded
                          : Icons.mail_outline,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                Center(
                  child: Text(
                    _confirmStep ? 'Set New Password' : 'Forgot Password?',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    _confirmStep
                        ? 'Enter your reset token and choose a new password.'
                        : 'No worries. Enter your registered email and we’ll\nsend you a reset token.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                if (!_confirmStep) ...[
                  AuthInput(
                    label: 'Email address',
                    hint: 'name@student.telkomuniversity.ac.id',
                    icon: Icons.mail_outline,
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _sendRequest(),
                    validator: (v) {
                      final email = v?.trim() ?? '';
                      if (email.isEmpty) return 'Email address is required';
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(email)) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  AuthPrimaryButton(
                    label: 'Send Reset Token',
                    loading: _loading,
                    onPressed: _loading ? null : _sendRequest,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _confirmStep = true),
                      child: const Text(
                        'Already have a reset token?',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  AuthInput(
                    label: 'Reset token',
                    hint: 'Paste your reset token',
                    icon: Icons.vpn_key_outlined,
                    controller: _token,
                    textInputAction: TextInputAction.next,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Reset token is required'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  AuthInput(
                    label: 'New password',
                    hint: 'Minimum 8 characters',
                    icon: Icons.lock_outline,
                    controller: _newPassword,
                    obscureText: _hideNew,
                    textInputAction: TextInputAction.next,
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _hideNew = !_hideNew),
                      icon: Icon(
                        _hideNew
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
                  const SizedBox(height: 16),
                  AuthInput(
                    label: 'Confirm new password',
                    hint: 'Repeat your new password',
                    icon: Icons.lock_outline,
                    controller: _confirmPassword,
                    obscureText: _hideConfirm,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _confirmReset(),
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
                    validator: (v) => v != _newPassword.text
                        ? 'Passwords do not match'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  AuthPrimaryButton(
                    label: 'Update Password',
                    loading: _loading,
                    onPressed: _loading ? null : _confirmReset,
                  ),
                ],
                const SizedBox(height: 18),
                Center(
                  child: TextButton.icon(
                    onPressed: () => context.go('/login'),
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text(
                      'Back to Login',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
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
