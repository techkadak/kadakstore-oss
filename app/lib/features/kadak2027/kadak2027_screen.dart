import 'dart:io';
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/app_icon_avatar.dart';
import 'kadak2027_logic.dart';

/// KadakStore 2027 top-5 (Rohit ka order 2026-12-30):
/// Hinglish AI search + voice, App of the Day + Roz ke 5,
/// Share Card + Collections, Safety label + Phone-Fit badge,
/// Wishlist + Update Manager. Rang/radius theme tokens se aate
/// hain, isliye 8 themes mein section theme ke hisaab se
/// badalta hai. Flutter Templates check kiya tha
/// (search/voice_search, ecommerce/wishlist_page sabse paas) —
/// Rohit ka layout tay tha, template add nahi kiya, pattern liya.

void _openApp(BuildContext context, StoreApp app) =>
    context.push('/app/${app.id}', extra: app);

bool _dailyScheduled = false;

/// App of the Day ka naam widget/notification ke liye rakho aur
/// roz subah 9 baje wala notification schedule karo (ek baar).
Future<void> _scheduleDailyApp(StoreApp appOfDay) async {
  if (_dailyScheduled) return;
  _dailyScheduled = true;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kadak2027_app_of_day', appOfDay.name);
    await const MethodChannel(
      'com.techkadak.kadakstore/platform',
    ).invokeMethod('kadak2027ScheduleDaily');
  } catch (_) {
    // Native hissa na mile toh home section phir bhi chalega.
  }
}

Future<void> _download(
  BuildContext context,
  WidgetRef ref,
  StoreApp app,
) async {
  final started = await ref
      .read(downloadManagerProvider.notifier)
      .enqueueAppDownload(app);
  if (started && context.mounted) context.go('/downloads');
}

/// Home par dikhne wala chhota section: App of the Day +
/// Roz ke 5 ki jhalak, tap par poori 2027 screen.
class Kadak2027HomeSection extends ConsumerWidget {
  const Kadak2027HomeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apps = ref.watch(catalogProvider.select((c) => c.allKnownApps));
    final pack = dailyPack(apps);
    if (pack.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final today = pack.first;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scheduleDailyApp(today),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: tokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: tokens.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aaj ka App + Roz ke 5',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/kadak2027'),
                  child: const Text('Saare 2027 features'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _AppRow(app: today, badge: '🏆 App of the Day'),
            const SizedBox(height: 10),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: pack.skip(1).length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) {
                  final app = pack.skip(1).elementAt(i);
                  return GestureDetector(
                    onTap: () => _openApp(context, app),
                    child: SizedBox(
                      width: 72,
                      child: Column(
                        children: [
                          AppIconAvatar(
                            imageUrl: app.iconUrl,
                            name: app.name,
                            size: 52,
                            emoji: app.emoji,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            app.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ek app ki patti: real icon, naam, tagline, safety + phone-fit
/// badge, wishlist dil aur download button.
class _AppRow extends ConsumerWidget {
  final StoreApp app;
  final String? badge;
  const _AppRow({required this.app, this.badge});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final favoriteIds = ref.watch(
      catalogProvider.select((c) => c.favoriteIds),
    );
    final deviceSdk = ref.watch(catalogProvider.select((c) => c.deviceSdk));
    final safety = safetyInfo(app);
    final fit = phoneFitInfo(app, deviceSdk: deviceSdk);
    final isFav = favoriteIds.contains(app.id);

    return InkWell(
      onTap: () => _openApp(context, app),
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIconAvatar(
              imageUrl: app.iconUrl,
              name: app.name,
              size: 52,
              emoji: app.emoji,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (badge != null)
                    Text(
                      badge!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: tokens.accent,
                      ),
                    ),
                  Text(
                    app.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  if (app.tagline.isNotEmpty)
                    Text(
                      app.tagline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _BadgeChip(label: safety.label),
                      _BadgeChip(label: fit.label),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: isFav ? 'Wishlist se hatao' : 'Wishlist mein daalo',
              onPressed: () =>
                  ref.read(catalogProvider.notifier).toggleFavorite(app.id),
              icon: Icon(
                isFav ? Icons.favorite : Icons.favorite_border,
                color: isFav ? tokens.danger : tokens.textSecondary,
              ),
            ),
            IconButton(
              tooltip: 'Download',
              onPressed: () => _download(context, ref, app),
              icon: Icon(Icons.download_rounded, color: tokens.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;
  const _BadgeChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, color: tokens.textSecondary),
      ),
    );
  }
}

class Kadak2027Screen extends ConsumerStatefulWidget {
  const Kadak2027Screen({super.key});

  @override
  ConsumerState<Kadak2027Screen> createState() => _Kadak2027ScreenState();
}

class _Kadak2027ScreenState extends ConsumerState<Kadak2027Screen> {
  final _queryCtrl = TextEditingController();
  final _speech = SpeechToText();
  final _shareKey = GlobalKey();
  bool _listening = false;
  String _query = '';
  String? _selectedPackId;

  @override
  void dispose() {
    _queryCtrl.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (s) {
        if ((s == 'done' || s == 'notListening') && mounted) {
          setState(() => _listening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Mic nahi chala — permission de do, ya likh ke dhundho.',
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() => _listening = true);
    await _speech.listen(
      // ignore: deprecated_member_use
      localeId: 'hi_IN',
      onResult: (res) {
        _queryCtrl.text = res.recognizedWords;
        setState(() => _query = res.recognizedWords);
        if (res.finalResult && mounted) {
          setState(() => _listening = false);
        }
      },
    );
  }

  Future<void> _shareCard(String title, List<StoreApp> apps) async {
    final text = shareCardText(title, apps);
    try {
      final boundary =
          _shareKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        if (bytes != null) {
          final tmp = await getTemporaryDirectory();
          final file = File(p.join(tmp.path, 'kadakstore_share_card.png'));
          await file.writeAsBytes(bytes.buffer.asUint8List());
          await Share.shareXFiles([XFile(file.path)], text: text);
          return;
        }
      }
    } catch (_) {
      // Image na bane toh text share hamesha chalega.
    }
    await Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final catalog = ref.watch(catalogProvider);
    final apps = catalog.allKnownApps;
    final pack = dailyPack(apps);
    final collections = kadakCollections(apps);
    final wishlist = wishlistApps(apps, catalog.favoriteIds);
    final updates = catalog.appsWithUpdates;
    final results = _query.trim().isEmpty
        ? const <StoreApp>[]
        : hinglishSearch(apps, _query);
    final selectedPack = collections
        .where((c) => c.id == _selectedPackId)
        .firstOrNull;
    final shareApps = (selectedPack?.apps ?? wishlist).take(5).toList();
    final shareTitle = selectedPack?.title ?? 'Meri 5 apps list';

    return Scaffold(
      appBar: AppBar(title: const Text('2027 Features')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // 1. Hinglish AI Search + Voice
          _SectionTitle(
            icon: Icons.search,
            title: 'Hinglish mein dhundho',
            subtitle: 'Bolo ya likho — "camera wala app", "video downloader"',
          ),
          TextField(
            controller: _queryCtrl,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Kaun sa app chahiye?',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: 'Bol ke dhundho',
                onPressed: _toggleVoice,
                icon: Icon(
                  _listening ? Icons.mic : Icons.mic_none,
                  color: _listening ? tokens.danger : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final chip in hinglishSearchChips)
                ActionChip(
                  label: Text(chip),
                  onPressed: () {
                    _queryCtrl.text = chip;
                    setState(() => _query = chip);
                  },
                ),
            ],
          ),
          if (_query.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            if (results.isEmpty)
              Text(
                'Ye wala app catalog mein nahi mila. '
                'Jhootha naam nahi bolungi — kuch aur dhundho.',
                style: TextStyle(color: tokens.textSecondary),
              )
            else
              for (final app in results.take(10)) _AppRow(app: app),
          ],

          // 2. App of the Day + Roz ke 5
          if (pack.isNotEmpty) ...[
            const SizedBox(height: 24),
            _SectionTitle(
              icon: Icons.wb_sunny_outlined,
              title: 'App of the Day + Roz ke 5',
              subtitle: 'Roz subah naya pack, notification ke saath',
            ),
            _AppRow(app: pack.first, badge: '🏆 App of the Day'),
            for (final app in pack.skip(1)) _AppRow(app: app),
          ],

          // 3. Collections + Share Card
          if (collections.isNotEmpty) ...[
            const SizedBox(height: 24),
            _SectionTitle(
              icon: Icons.collections_bookmark_outlined,
              title: 'Collections',
              subtitle: 'Ek tap mein poora pack, dost ko share bhi karo',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final c in collections)
                  ChoiceChip(
                    label: Text(c.title),
                    selected: _selectedPackId == c.id,
                    onSelected: (sel) =>
                        setState(() => _selectedPackId = sel ? c.id : null),
                  ),
              ],
            ),
            if (selectedPack != null) ...[
              const SizedBox(height: 6),
              Text(
                selectedPack.subtitle,
                style: TextStyle(color: tokens.textSecondary),
              ),
              for (final app in selectedPack.apps) _AppRow(app: app),
            ],
          ],
          if (shareApps.isNotEmpty) ...[
            const SizedBox(height: 16),
            RepaintBoundary(
              key: _shareKey,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [tokens.primary, tokens.secondary],
                  ),
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🔥 $shareTitle',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: tokens.onAccent,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'KadakStore se meri pasand — free open-source apps',
                      style: TextStyle(color: tokens.onAccent),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < shareApps.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            AppIconAvatar(
                              imageUrl: shareApps[i].iconUrl,
                              name: shareApps[i].name,
                              size: 40,
                              emoji: shareApps[i].emoji,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${i + 1}. ${shareApps[i].name}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: tokens.onAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      '🌐 techkadak.co.in',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: tokens.onAccent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => _shareCard(shareTitle, shareApps),
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('Share Card bhejo'),
            ),
          ],

          // 5. Wishlist + Update Manager
          const SizedBox(height: 24),
          _SectionTitle(
            icon: Icons.favorite_border,
            title: 'Meri Wishlist',
            subtitle: wishlist.isEmpty
                ? 'Dil dabaa ke pasand wala app yahan save karo'
                : '${wishlist.length} app save hain',
          ),
          for (final app in wishlist) _AppRow(app: app),

          const SizedBox(height: 24),
          _SectionTitle(
            icon: Icons.system_update_alt,
            title: 'Update Manager',
            subtitle: updates.isEmpty
                ? 'Sab apps up-to-date hain'
                : '${updates.length} app ka naya version aa gaya hai',
          ),
          if (updates.isNotEmpty) ...[
            FilledButton.icon(
              onPressed: () async {
                await ref
                    .read(downloadManagerProvider.notifier)
                    .enqueueManyApps(updates);
                if (context.mounted) context.go('/downloads');
              },
              icon: const Icon(Icons.download_rounded, size: 18),
              label: const Text('Saare update kar do'),
            ),
            const SizedBox(height: 8),
            for (final app in updates)
              _AppRow(app: app, badge: 'Naya version v${app.latestVersion}'),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tokens.accent, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
