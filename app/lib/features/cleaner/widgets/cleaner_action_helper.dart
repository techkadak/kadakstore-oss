// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/cleaner_models.dart';
import '../providers/cleaner_provider.dart';
import 'cleaner_theme.dart';

/// Single entry point for every cleaner deletion: dedupe, mandatory
/// preview + confirm (with system-trash option where possible), then
/// execute. No screen deletes user files without this confirmation.
Future<void> runConfirmedCleanup(
  BuildContext context,
  WidgetRef ref, {
  required List<CleanerFileItem> items,
  required String actionTitle,
}) async {
  final seen = <String>{};
  final uniqueItems = [
    for (final item in items)
      if (seen.add(item.id)) item,
  ];
  if (uniqueItems.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Select at least one item to clean.')),
    );
    return;
  }

  final choice = await showConfirmCleanModal(
    context,
    items: uniqueItems,
    actionTitle: actionTitle,
  );
  if (choice == CleanConfirmChoice.cancel || !context.mounted) return;

  final toTrash = choice == CleanConfirmChoice.trash;
  // Trash mode touches only trashable (MediaStore) items; the rest stay
  // exactly as they are, as the confirmation sheet stated.
  final targets = toTrash
      ? uniqueItems.where((i) => i.isTrashable).toList()
      : uniqueItems;
  if (targets.isEmpty) return;

  final router = GoRouter.of(context);
  router.push('/cleaner/cleaning');

  await ref
      .read(cleanerProvider.notifier)
      .executeCleanup(items: targets, title: actionTitle, toTrash: toTrash);

  router.pushReplacement('/cleaner/complete');
}
