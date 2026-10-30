import 'package:flutter/material.dart';

class IconCustom extends StatelessWidget {
  const IconCustom({
    super.key,
    required this.icon,
    required this.onPress,
    required this.bgCOlor,
  });

  final String icon;
  final Color bgCOlor;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Material(
        color: bgCOlor,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPress,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Image.asset(icon, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
