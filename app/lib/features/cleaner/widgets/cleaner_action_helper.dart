// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/cleaner_models.dart';
import '../providers/cleaner_provider.dart';
import 'cleaner_theme.dart';

Future<void> runConfirmedCleanup(
  BuildContext context,
  WidgetRef ref, {
  required List<CleanerFileItem> items,
  required String actionTitle,
}) async {
  if (items.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Select at least one item to clean.')),
    );
    return;
  }

  final confirmed = await showConfirmCleanModal(
    context,
    items: items,
    actionTitle: actionTitle,
  );
  if (!confirmed || !context.mounted) return;

  final router = GoRouter.of(context);
  router.push('/cleaner/cleaning');

  await ref.read(cleanerProvider.notifier).executeCleanup(
        items: items,
        title: actionTitle,
      );

  router.pushReplacement('/cleaner/complete');
}
