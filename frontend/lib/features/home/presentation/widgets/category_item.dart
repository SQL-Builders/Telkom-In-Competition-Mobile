import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/icon_custom.dart';
import 'package:flutter/material.dart';

class CategoryItem extends StatelessWidget {
  const CategoryItem({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> category = [
      {
        'title': 'UI/UX\nDesign',
        'icon': 'assets/icons/uiux-icon.png',
        'bgColor': AppColors.primary,
      },
      {
        'title': 'Programming',
        'icon': 'assets/icons/programing-icon.png',
        'bgColor': AppColors.muted.withAlpha(30),
      },
      {
        'title': 'Business',
        'icon': 'assets/icons/business-icon.png',
        'bgColor': AppColors.muted.withAlpha(30),
      },
      {
        'title': 'Data\nScience',
        'icon': 'assets/icons/dataScience-icon.png',
        'bgColor': AppColors.primary,
      },
    ];

    return Container(
      height: 130,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.forest.withAlpha(35),
            offset: const Offset(0, 3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: category.map((item) {
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                IconCustom(
                  icon: item['icon'] as String,
                  bgCOlor: item['bgColor'] as Color,
                  onPress: () {},
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    item['title'] as String,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, height: 1.2),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
