import 'package:app/core/l10n/app_locale_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TitleAndSubtitle extends ConsumerWidget {
  const TitleAndSubtitle({
    super.key,
    required this.title,
    this.subTitle,
    required this.onPress,
    this.desc,
    this.showDesc = false,
  });

  final String title;
  final String? desc;
  final String? subTitle;
  final VoidCallback onPress;
  final bool showDesc;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLocaleProvider);
    return Row(
      crossAxisAlignment: showDesc
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Expanded(
          child: showDesc && desc != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF20232B),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      desc!,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                )
              : Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF20232B),
                  ),
                ),
        ),
        TextButton(
          onPressed: onPress,
          child: Text(subTitle ?? AppStrings.t(lang, 'home.see_all')),
        ),
      ],
    );
  }
}
