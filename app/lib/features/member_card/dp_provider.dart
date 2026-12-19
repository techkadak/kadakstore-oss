import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Custom display picture (DP). Stored locally in the app documents
/// folder and shown everywhere the avatar appears (home, profile,
/// member card). It is local to this device — there is no cloud DP
/// sync in the app backend yet.
class DpController extends StateNotifier<String?> {
  DpController() : super(null) {
    _load();
  }

  static const _kPath = 'kadak_dp_path';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_kPath);
    if (path != null && await File(path).exists()) {
      state = path;
    }
  }

  /// Picks from gallery, copies into app storage (survives cache clears),
  /// persists the path. Returns true when a DP was set.
  Future<bool> pickFromGallery() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 88,
    );
    if (picked == null) return false;
    final dir = await getApplicationDocumentsDirectory();
    final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
    final dest = File(p.join(dir.path, 'kadak_dp$ext'));
    await File(picked.path).copy(dest.path);
    // Bust image cache so the new DP shows immediately everywhere.
    await FileImage(dest).evict();
    state = dest.path;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPath, dest.path);
    return true;
  }

  Future<void> remove() async {
    final path = state;
    state = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPath);
    if (path != null) {
      try {
        await File(path).delete();
      } catch (_) {}
    }
  }
}

final dpProvider =
    StateNotifierProvider<DpController, String?>((ref) => DpController());

/// Avatar that prefers the custom DP, then the account avatar URL,
/// then a person icon. Circle-cropped everywhere.
class KadakAvatar extends ConsumerWidget {
  final double radius;
  final String? avatarUrl;
  final Color? backgroundColor;
  final Color? iconColor;
  const KadakAvatar({
    super.key,
    this.radius = 18,
    this.avatarUrl,
    this.backgroundColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dpPath = ref.watch(dpProvider);
    ImageProvider? image;
    if (dpPath != null) {
      image = FileImage(File(dpPath));
    } else if (avatarUrl != null) {
      image = NetworkImage(avatarUrl!);
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      backgroundImage: image,
      child: image == null
          ? Icon(Icons.person_rounded, size: radius, color: iconColor)
          : null,
    );
  }
}

/// DP picker sheet: preview (circle crop), gallery pick, remove.
Future<void> showDpPicker(BuildContext context, WidgetRef ref) async {
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final dpPath = ref.watch(dpProvider);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Meri DP',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              KadakAvatar(radius: 52),
              const SizedBox(height: 8),
              const Text('DP is phone par save rahegi, app mein har jagah dikhegi.',
                  textAlign: TextAlign.center),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () async {
                  final ok =
                      await ref.read(dpProvider.notifier).pickFromGallery();
                  if (ok && ctx.mounted) Navigator.pop(ctx);
                },
                icon: const Icon(Icons.photo_library_rounded),
                label: const Text('Gallery se photo chuno'),
              ),
              if (dpPath != null)
                TextButton.icon(
                  onPressed: () async {
                    await ref.read(dpProvider.notifier).remove();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('DP hatao'),
                ),
            ],
          ),
        );
      },
    ),
  );
}
