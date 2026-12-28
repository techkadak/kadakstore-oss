// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/logic/app_icon_logic.dart';

class CompareAppsScreen extends ConsumerStatefulWidget {
  final String? initialLeftId;
  const CompareAppsScreen({super.key, this.initialLeftId});

  @override
  ConsumerState<CompareAppsScreen> createState() => _CompareAppsScreenState();
}

class _CompareAppsScreenState extends ConsumerState<CompareAppsScreen> {
  String? _leftId;
  String? _rightId;

  @override
  void initState() {
    super.initState();
    _leftId = widget.initialLeftId;
  }

  Future<StoreApp?> _pickApp(
    BuildContext context,
    List<StoreApp> apps,
    String? excludeId,
  ) async {
    return showModalBottomSheet<StoreApp>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final filtered = apps.where((a) => a.id != excludeId).toList();
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          builder: (_, ctrl) => ListView.builder(
            controller: ctrl,
            padding: const EdgeInsets.all(16),
            itemCount: filtered.length + 1,
            itemBuilder: (_, idx) {
              if (idx == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Select Open-Source App to Compare',
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              }
              final app = filtered[idx - 1];
              return ListTile(
                key: ValueKey('compare-pick-${app.id}'),
                leading: AppIconAvatar(
                  imageUrl: app.iconUrl,
                  fallbackUrls: appIconFallbackUrls(app),
                  name: app.name,
                  size: 42,
                ),
                title: Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${app.category} • ★ ${formatCompactCount(app.stars)}',
                ),
                onTap: () => Navigator.pop(ctx, app),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final apps = ref.watch(catalogProvider.select((c) => c.allKnownApps));
    final tokens = context.tokens;

    final left =
        apps.where((a) => a.id == _leftId).firstOrNull ??
        (apps.isNotEmpty ? apps.first : null);
    final right =
        apps.where((a) => a.id == _rightId).firstOrNull ??
        (apps.length > 1
            ? apps.firstWhere((a) => a.id != left?.id, orElse: () => apps[1])
            : null);

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Side-by-Side Compare')),
      body: left == null || right == null
          ? const Center(child: Text('Load catalog apps first to compare.'))
          : ListView(
              padding: EdgeInsets.fromLTRB(
                (MediaQuery.sizeOf(context).width - 860).clamp(
                      32.0,
                      double.infinity,
                    ) /
                    2,
                8,
                (MediaQuery.sizeOf(context).width - 860).clamp(
                      32.0,
                      double.infinity,
                    ) /
                    2,
                40,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _AppPickerHeader(
                        app: left,
                        onPick: () async {
                          final chosen = await _pickApp(
                            context,
                            apps,
                            right.id,
                          );
                          if (chosen != null) {
                            setState(() => _leftId = chosen.id);
                          }
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: tokens.secondary.withValues(
                          alpha: 0.18,
                        ),
                        child: Text(
                          'VS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: tokens.secondary,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _AppPickerHeader(
                        app: right,
                        onPick: () async {
                          final chosen = await _pickApp(context, apps, left.id);
                          if (chosen != null) {
                            setState(() => _rightId = chosen.id);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                KadakSurface(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _CompareRow(
                        label: 'GitHub Stars',
                        leftVal: formatCompactCount(left.stars),
                        rightVal: formatCompactCount(right.stars),
                        leftWins: left.stars > right.stars,
                        rightWins: right.stars > left.stars,
                      ),
                      _CompareRow(
                        label: 'Latest Version',
                        leftVal: left.latestVersion != null
                            ? 'v${left.latestVersion}'
                            : 'Source',
                        rightVal: right.latestVersion != null
                            ? 'v${right.latestVersion}'
                            : 'Source',
                      ),
                      _CompareRow(
                        label: 'APK Size',
                        leftVal: left.apkSizeBytes > 0
                            ? formatBytes(left.apkSizeBytes)
                            : 'N/A',
                        rightVal: right.apkSizeBytes > 0
                            ? formatBytes(right.apkSizeBytes)
                            : 'N/A',
                        leftWins:
                            left.apkSizeBytes > 0 &&
                            (right.apkSizeBytes <= 0 ||
                                left.apkSizeBytes < right.apkSizeBytes),
                        rightWins:
                            right.apkSizeBytes > 0 &&
                            (left.apkSizeBytes <= 0 ||
                                right.apkSizeBytes < left.apkSizeBytes),
                      ),
                      _CompareRow(
                        label: 'License',
                        leftVal: left.license ?? 'OSS',
                        rightVal: right.license ?? 'OSS',
                      ),
                      _CompareRow(
                        label: 'Direct APK',
                        leftVal: left.downloadAvailable ? 'Yes ✓' : 'Repo Only',
                        rightVal: right.downloadAvailable
                            ? 'Yes ✓'
                            : 'Repo Only',
                        leftWins:
                            left.downloadAvailable && !right.downloadAvailable,
                        rightWins:
                            right.downloadAvailable && !left.downloadAvailable,
                      ),
                      _CompareRow(
                        label: 'Play Store',
                        leftVal: left.playStoreUrl != null
                            ? 'Listed ✓'
                            : 'GitHub Exclusive',
                        rightVal: right.playStoreUrl != null
                            ? 'Listed ✓'
                            : 'GitHub Exclusive',
                      ),
                      _CompareRow(
                        label: 'Min Android API',
                        leftVal: left.minSdk != null
                            ? 'API ${left.minSdk}+'
                            : 'Universal',
                        rightVal: right.minSdk != null
                            ? 'API ${right.minSdk}+'
                            : 'Universal',
                      ),
                      _CompareRow(
                        label: 'Permissions',
                        leftVal: '${left.permissions.length} declared',
                        rightVal: '${right.permissions.length} declared',
                        leftWins:
                            left.permissions.length < right.permissions.length,
                        rightWins:
                            right.permissions.length < left.permissions.length,
                        isLast: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () =>
                            context.push('/app/${left.id}', extra: left),
                        child: Text(
                          'Open ${left.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () =>
                            context.push('/app/${right.id}', extra: right),
                        child: Text(
                          'Open ${right.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _AppPickerHeader extends StatelessWidget {
  final StoreApp app;
  final VoidCallback onPick;
  const _AppPickerHeader({required this.app, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return KadakSurface(
      padding: const EdgeInsets.all(12),
      onTap: onPick,
      child: Column(
        children: [
          AppIconAvatar(
            imageUrl: app.iconUrl,
            fallbackUrls: appIconFallbackUrls(app),
            name: app.name,
            size: 52,
          ),
          const SizedBox(height: 8),
          Text(
            app.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          Text(
            'Tap to switch',
            style: TextStyle(
              fontSize: 11,
              color: context.tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  final String label;
  final String leftVal;
  final String rightVal;
  final bool leftWins;
  final bool rightWins;
  final bool isLast;

  const _CompareRow({
    required this.label,
    required this.leftVal,
    required this.rightVal,
    this.leftWins = false,
    this.rightWins = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: isLast
          ? null
          : BoxDecoration(
              border: Border(
                bottom: BorderSide(color: tokens.border.withValues(alpha: 0.4)),
              ),
            ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              leftVal,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: leftWins ? FontWeight.w800 : FontWeight.w600,
                color: leftWins ? tokens.success : tokens.textPrimary,
                fontSize: 12.5,
              ),
            ),
          ),
          SizedBox(
            width: 108,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              rightVal,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: rightWins ? FontWeight.w800 : FontWeight.w600,
                color: rightWins ? tokens.success : tokens.textPrimary,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
