import 'package:app/app/theme/app_theme.dart';
import 'package:app/core/config/api_config.dart';
import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';
import 'package:flutter/material.dart';

class AuthPageBackground extends StatelessWidget {
  const AuthPageBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned(
          top: -48,
          right: -48,
          child: SizedBox(width: 160, height: 150, child: _PinkBlob()),
        ),
        child,
      ],
    );
  }
}

class _PinkBlob extends StatelessWidget {
  const _PinkBlob();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFFFCECEF),
      borderRadius: BorderRadius.circular(70),
    ),
  );
}

class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key});
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/BrandLogo.png',
    width: 205,
    height: 44,
    alignment: Alignment.centerLeft,
    fit: BoxFit.contain,
  );
}

class AuthInput extends StatelessWidget {
  const AuthInput({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.suffixIcon,
    this.validator,
    this.textInputAction,
    this.onFieldSubmitted,
  });
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;
  final void Function(String)? onFieldSubmitted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        textInputAction: textInputAction,
        onFieldSubmitted: onFieldSubmitted,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, size: 19),
          suffixIcon: suffixIcon,
          fillColor: Colors.white,
        ),
      ),
    ],
  );
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => Container(
    height: 49,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      gradient: onPressed == null
          ? null
          : const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
      color: onPressed == null ? AppColors.border : null,
      boxShadow: onPressed == null
          ? null
          : [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: .22),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ),
    ),
  );
}

class AuthTurnstileField extends StatelessWidget {
  const AuthTurnstileField({
    super.key,
    required this.controller,
    required this.onTokenReceived,
    required this.onTokenExpired,
  });

  final TurnstileController controller;
  final ValueChanged<String> onTokenReceived;
  final VoidCallback onTokenExpired;

  static bool get isEnabled => ApiConfig.turnstileSiteKey.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    if (!isEnabled) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Center(
        child: CloudflareTurnstile(
          siteKey: ApiConfig.turnstileSiteKey.trim(),
          baseUrl: ApiConfig.turnstileBaseUrl.trim(),
          controller: controller,
          options: TurnstileOptions(
            size: TurnstileSize.normal,
            theme: TurnstileTheme.light,
            refreshExpired: TurnstileRefreshExpired.auto,
          ),
          onTokenReceived: onTokenReceived,
          onTokenExpired: onTokenExpired,
          onError: (_) => onTokenExpired(),
        ),
      ),
    );
  }
}

class AuthFooterNote extends StatelessWidget {
  const AuthFooterNote({super.key});
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.lock_outline, size: 15, color: AppColors.muted),
      SizedBox(width: 6),
      Text(
        'Secure access for registered participants',
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    ],
  );
}
