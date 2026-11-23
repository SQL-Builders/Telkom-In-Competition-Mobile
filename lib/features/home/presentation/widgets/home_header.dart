import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUnread = ref.watch(hasUnreadNotificationsProvider);

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.person_outline, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good afternoon,',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              SizedBox(height: 2),
              Text(
                'Mahasiswa!',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.primary.withAlpha(20),
            borderRadius: BorderRadius.circular(10),
          ),
          child: IconButton(
            onPressed: () => context.push('/bookmarks'),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.bookmark,
              color: AppColors.primary,
              size: 22,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: BoxBorder.all(color: AppColors.textSecondary.withAlpha(50)),
          ),
          child: Stack(
            children: [
              if (hasUnread)
                Positioned(
                  top: 6,
                  right: 8,
                  child: Container(
                    key: const ValueKey('home_notifications_unread_dot'),
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              IconButton(
                onPressed: () => context.push('/notifications'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.forest,
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
