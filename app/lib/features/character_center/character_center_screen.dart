import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/character/character_engine.dart';
import '../../core/character/character_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/anime_character_hero.dart';
import '../../core/widgets/glass_surface.dart';

/// Character Center (KadakStore v2.6 Phase A): daily featured anime
/// hero, full 7-variant gallery with preview + pin-to-select, and the
/// auto-rotate toggle. Selection persists via [characterProvider].
class CharacterCenterScreen extends ConsumerStatefulWidget {
  const CharacterCenterScreen({super.key});

  @override
  ConsumerState<CharacterCenterScreen> createState() =>
      _CharacterCenterScreenState();
}

class _CharacterCenterScreenState extends ConsumerState<CharacterCenterScreen> {
  CharacterVariantId? _preview;
  bool _celebrate = false;

  Future<void> _select(CharacterVariantId variant) async {
    HapticFeedback.mediumImpact();
    await ref.read(characterProvider.notifier).select(variant);
    if (!mounted) return;
    setState(() => _celebrate = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${variant.displayName} set ho gaya! '
          'Auto-rotate band — yehi hero dikhega.',
        ),
      ),
    );
    // Reset so the next selection fires a fresh burst.
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 1300), () {
        if (mounted) setState(() => _celebrate = false);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final state = ref.watch(characterProvider);
    final preset = ref.watch(settingsProvider.select((p) => p.theme.preset));
    final colorTheme = ref.watch(
      settingsProvider.select((p) => p.theme.premiumColorTheme),
    );
    final themeStyle = CharacterEngine.styleForTheme(preset);
    final daily = state.dailyVariant();
    final current = state.currentVariant();
    final preview = _preview ?? current;
    final isPinned =
        !state.preferences.autoRotate &&
        state.preferences.pinnedOverride == preview;

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Character Center')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Daily featured banner.
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            borderColor: daily.primary.withValues(alpha: 0.40),
            child: Row(
              children: [
                Icon(Icons.today_rounded, color: daily.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Aaj ka character: ${daily.displayName} '
                    '(${daily.dayLabel})',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                if (state.preferences.autoRotate)
                  Chip(
                    label: const Text('AUTO'),
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(color: daily.primary.withValues(alpha: 0.5)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Preview hero.
          Center(
            child: AnimeCharacterHero(
              variant: preview,
              size: 240,
              themeStyle: themeStyle,
              celebrate: _celebrate,
              showNamePlate: true,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              preview.tagline,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              '${colorTheme.label} theme style: ${themeStyle.styleLabel}',
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.textSecondary, fontSize: 12),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: isPinned ? null : () => _select(preview),
            icon: Icon(
              isPinned ? Icons.check_circle_rounded : Icons.push_pin_rounded,
            ),
            label: Text(
              isPinned
                  ? 'Yehi character laga hai'
                  : '${preview.displayName} ko lagao',
            ),
          ),
          const SizedBox(height: 18),

          // Auto-rotate toggle.
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: SwitchListTile(
              secondary: Icon(Icons.autorenew_rounded, color: tokens.textSecondary),
              title: const Text('Daily Auto-Rotate'),
              subtitle: const Text(
                'Har din naya character — Mon se Sun tak full squad',
              ),
              value: state.preferences.autoRotate,
              onChanged: (value) {
                HapticFeedback.selectionClick();
                ref.read(characterProvider.notifier).setAutoRotate(value);
              },
            ),
          ),
          const SizedBox(height: 22),

          Text(
            'Poora Squad — 7 Din, 7 Style',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            'Card tap karke preview dekho, phir upar se lagao.',
            style: TextStyle(color: tokens.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 640 ? 3 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: CharacterEngine.weeklyOrder.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, index) {
                  final variant = CharacterEngine.weeklyOrder[index];
                  return _CharacterCard(
                    variant: variant,
                    isDaily: variant == daily,
                    isCurrent: variant == current,
                    isPreview: variant == preview,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _preview = variant);
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({
    required this.variant,
    required this.isDaily,
    required this.isCurrent,
    required this.isPreview,
    required this.onTap,
  });

  final CharacterVariantId variant;
  final bool isDaily;
  final bool isCurrent;
  final bool isPreview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final borderColor = isPreview
        ? variant.primary
        : tokens.border.withValues(alpha: 0.6);
    return Semantics(
      button: true,
      selected: isPreview,
      label:
          '${variant.displayName}, ${variant.dayLabel}'
          '${isDaily ? ', aaj ka character' : ''}'
          '${isCurrent ? ', abhi laga hai' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: tokens.motionDuration(220),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: isPreview ? 2 : 1),
            boxShadow: isPreview
                ? [
                    BoxShadow(
                      color: variant.primary.withValues(alpha: 0.22),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  variant.assetPath,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      CharacterFallbackAvatar(variant: variant),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 22, 10, 9),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.85),
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          variant.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          variant.dayLabel,
                          style: TextStyle(
                            color: variant.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isDaily || isCurrent)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: variant.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isCurrent && !isDaily ? 'LAGA HAI' : 'AAJ KA',
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                if (isCurrent)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: variant.primary,
                      size: 22,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
