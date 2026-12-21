// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../logic/phase6_logic.dart';
import '../theme/kadak_theme.dart';
import 'glass_surface.dart';

/// Phase 6 shared empty/error screen hissa: premium theme tokens,
/// sach wali wajah aur asal recovery action. Offline, no search
/// results, download fail, release na mile, permission deny, empty
/// bookmarks/downloads — sab yahi andaaz use karte hain taaki koi
/// screen khaali blank ya bina raaste ke na rahe.
class KadakEmptyState extends StatelessWidget {
  final KadakEmptyKind kind;

  /// Asal error/query naam — ho toh wajah mein dikhta hai.
  final String? detail;

  /// Recovery action. Null ho toh button nahi dikhta (jhootha
  /// button kabhi nahi), par copy mein action label ho toh caller
  /// ko asal callback dena chahiye.
  final VoidCallback? onAction;

  /// Dusra raasta (jaise "Apps Dekho"), ho toh.
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// Chhoti jagah (sheet/list ke andar) ke liye compact roop.
  final bool compact;

  /// Screen ki apni asal copy ho toh woh; warna kind ki copy.
  final String? titleOverride;
  final String? reasonOverride;
  final String? actionLabelOverride;

  const KadakEmptyState({
    super.key,
    required this.kind,
    this.detail,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.compact = false,
    this.titleOverride,
    this.reasonOverride,
    this.actionLabelOverride,
  });

  IconData get _icon => switch (kind) {
    KadakEmptyKind.offline => Icons.wifi_off_rounded,
    KadakEmptyKind.noSearchResults => Icons.search_off_rounded,
    KadakEmptyKind.downloadFailed => Icons.cloud_off_rounded,
    KadakEmptyKind.releaseNotFound => Icons.inventory_2_outlined,
    KadakEmptyKind.permissionDenied => Icons.lock_outline_rounded,
    KadakEmptyKind.emptyBookmarks => Icons.bookmark_border_rounded,
    KadakEmptyKind.emptyDownloads => Icons.download_outlined,
    KadakEmptyKind.emptySection => Icons.inbox_outlined,
  };

  bool get _isError => switch (kind) {
    KadakEmptyKind.offline ||
    KadakEmptyKind.downloadFailed ||
    KadakEmptyKind.releaseNotFound ||
    KadakEmptyKind.permissionDenied => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final base = kadakEmptyCopy(kind, detail: detail);
    final copy = KadakEmptyCopy(
      title: titleOverride ?? base.title,
      reason: reasonOverride ?? base.reason,
      actionLabel: actionLabelOverride ?? base.actionLabel,
    );
    final accent = _isError ? tokens.warning : tokens.primary;
    final iconSize = compact ? 30.0 : 40.0;
    final ringSize = compact ? 64.0 : 88.0;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: KadakSurface(
            padding: EdgeInsets.all(compact ? 18 : 26),
            borderColor: accent.withValues(alpha: 0.45),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: ringSize,
                  height: ringSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        accent.withValues(alpha: 0.28),
                        tokens.secondary.withValues(alpha: 0.20),
                      ],
                    ),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.65),
                      width: 1.6,
                    ),
                    boxShadow: tokens.useGlow
                        ? [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.40),
                              blurRadius: 22,
                              offset: const Offset(0, 8),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(_icon, size: iconSize, color: accent),
                ),
                SizedBox(height: compact ? 12 : 16),
                Text(
                  copy.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  copy.reason,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.45,
                  ),
                ),
                if (copy.actionLabel != null && onAction != null) ...[
                  SizedBox(height: compact ? 14 : 18),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [tokens.primary, tokens.secondary],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: tokens.useGlow
                          ? [
                              BoxShadow(
                                color: tokens.primary.withValues(alpha: 0.45),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : null,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: onAction,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 13,
                          ),
                          child: Text(
                            copy.actionLabel!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (secondaryLabel != null && onSecondary != null) ...[
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: onSecondary,
                    child: Text(secondaryLabel!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
