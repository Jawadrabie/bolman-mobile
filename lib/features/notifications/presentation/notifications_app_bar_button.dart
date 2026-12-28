import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme.dart';
import 'notifications_cubit.dart';

class NotificationsAppBarButton extends StatelessWidget {
  final VoidCallback onPressed;

  const NotificationsAppBarButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) => BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (c, s) {
          final unread = s.unread;
          return Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                onPressed: onPressed,
                icon: const Icon(Icons.notifications_outlined),
              ),
              if (unread > 0)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 18,
                    height: 18,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      unread > 9 ? '9+' : '$unread',
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}
