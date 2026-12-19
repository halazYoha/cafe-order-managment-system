import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../controllers/auth_controller.dart';
import '../../core/theme/app_colors.dart';

class WorkerShell extends ConsumerWidget {
  const WorkerShell({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return child;
  }
}

Widget buildWorkerLogout(BuildContext context, WidgetRef ref) {
  return IconButton(
    icon: const Icon(Icons.logout),
    tooltip: 'Sign out',
    onPressed: () async {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Sign out'),
          content: const Text('Are you sure?'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
                child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
              child: const Text('Sign out',
                  style: TextStyle(color: AppColors.error)),
            ),
          ],
        ),
      );
      if (ok == true) ref.read(authControllerProvider.notifier).logout();
    },
  );
}
