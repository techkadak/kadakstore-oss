import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/logic/featured_logic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/featured_app_card.dart';
import '../../core/widgets/glass_surface.dart';
import 'owner_admin_config.dart';
import 'owner_admin_service.dart';

enum _PromoGate { loading, locked, owner }

/// Featured app + custom headline admin (v3.15.0).
///
/// Gate bilkul Owner Admin Panel jaisa: verified owner Gmail
/// match na ho toh screen locked, koi form nahi dikhta. Gate
/// kamzor nahi kiya gaya.
///
/// Sach wala scope (backend deploy nahi hua):
///  * Link daalo -> naam/icon/tagline parse (GitHub/Play/web,
///    og:title/og:image scrape) -> preview -> din set karo.
///  * Local save = sirf is phone ke home par dikhega.
///  * Sab users ke liye: catalog format export/share karke
///    website catalog.json mein featured/headline daalo — app
///    website se padh kar khud dikha dega, untilDate ke baad
///    apne aap hat jayega.
class OwnerPromoScreen extends ConsumerStatefulWidget {
  const OwnerPromoScreen({super.key});

  @override
  ConsumerState<OwnerPromoScreen> createState() => _OwnerPromoScreenState();
}

class _OwnerPromoScreenState extends ConsumerState<OwnerPromoScreen> {
  final _service = OwnerAdminService();
  _PromoGate _gate = _PromoGate.loading;
  String _lockReason = '';

  final _link = TextEditingController();
  final _name = TextEditingController();
  final _iconUrl = TextEditingController();
  final _tagline = TextEditingController();
  final _headlineText = TextEditingController();
  int _featuredDays = 7;
  int _headlineDays = 7;
  bool _fetching = false;
  String? _fetchNote;

  @override
  void initState() {
    super.initState();
    _checkGate();
  }

  @override
  void dispose() {
    _link.dispose();
    _name.dispose();
    _iconUrl.dispose();
    _tagline.dispose();
    _headlineText.dispose();
    super.dispose();
  }

  Future<void> _checkGate() async {
    if (OwnerAdminConfig.isPlaceholder) {
      if (mounted) {
        setState(() {
          _gate = _PromoGate.locked;
          _lockReason = 'Owner Gmail abhi set nahi hai — panel band hai.';
        });
      }
      return;
    }
    final gate = await _service.ownerGate();
    if (!mounted) return;
    if (!gate.ready) {
      setState(() {
        _gate = _PromoGate.locked;
        _lockReason = 'Firebase config nahi mili, owner verify nahi ho paya.';
      });
      return;
    }
    if (!gate.isOwner) {
      setState(() {
        _gate = _PromoGate.locked;
        _lockReason = 'Yeh screen sirf verified owner Gmail ke liye hai.';
      });
      return;
    }
    setState(() => _gate = _PromoGate.owner);
    // Pehle se local save hai toh form mein bhar do.
    final promo = ref.read(ownerPromoProvider);
    final featured = promo.featured;
    if (featured != null) {
      _link.text = featured.link;
      _name.text = featured.name;
      _iconUrl.text = featured.iconUrl ?? '';
      _tagline.text = featured.tagline ?? '';
    }
    if (promo.headline != null) _headlineText.text = promo.headline!.text;
  }

  FeaturedApp? get _draftFeatured {
    final name = _name.text.trim();
    final link = _link.text.trim();
    if (name.isEmpty || link.isEmpty) return null;
    return FeaturedApp(
      slug: parseAdminLink(link).slugGuess,
      name: name,
      iconUrl: _iconUrl.text.trim().isEmpty ? null : _iconUrl.text.trim(),
      link: link.startsWith('http') ? link : 'https://$link',
      tagline: _tagline.text.trim().isEmpty ? null : _tagline.text.trim(),
      untilDate: untilDateForDays(DateTime.now(), _featuredDays),
    );
  }

  CatalogHeadline? get _draftHeadline {
    final text = _headlineText.text.trim();
    if (text.isEmpty) return null;
    return CatalogHeadline(
      text: text,
      untilDate: untilDateForDays(DateTime.now(), _headlineDays),
    );
  }

  /// Link se naam/icon/detail laane ki koshish: pehle bina
  /// network parse, phir page ka og:title/og:image scrape.
  /// Fail ho toh manual fields hi raasta hain — jhootha detail
  /// kabhi nahi banta.
  Future<void> _fetchDetail() async {
    final raw = _link.text.trim();
    if (raw.isEmpty) return;
    final url = raw.startsWith('http') ? raw : 'https://$raw';
    final info = parseAdminLink(url);
    setState(() {
      _fetching = true;
      _fetchNote = null;
      if (_name.text.trim().isEmpty) _name.text = info.nameGuess;
    });
    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          responseType: ResponseType.plain,
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/120 Mobile Safari/537.36',
          },
        ),
      );
      final res = await dio.get<String>(url);
      final html = res.data ?? '';
      final og = parseOpenGraph(html, baseUrl: url);
      if (!mounted) return;
      setState(() {
        if (og.title != null) {
          // Play/GitHub title mein suffix hota hai — pehla hissa naam.
          _name.text = og.title!.split(RegExp(r'\s+[-–—|:]\s+')).first.trim();
        }
        if (og.imageUrl != null && info.kind != 'github') {
          // GitHub og:image repo ka social card hai, app icon
          // nahi — woh icon nahi banega.
          _iconUrl.text = og.imageUrl!;
        }
        if (og.description != null && _tagline.text.trim().isEmpty) {
          final desc = og.description!;
          _tagline.text = desc.length > 90 ? '${desc.substring(0, 90)}…' : desc;
        }
        _fetchNote = og.title == null
            ? 'Page se detail nahi mili — naam/icon haath se bhar do.'
            : 'Detail mil gayi (${info.kind}) — preview check kar lo.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _fetchNote =
            'Link khul nahi paya — naam/icon haath se bhar do, '
            'preview phir bhi banega.';
      });
    } finally {
      if (mounted) setState(() => _fetching = false);
    }
  }

  Future<void> _saveLocal() async {
    await ref.read(ownerPromoProvider.notifier).saveFeatured(_draftFeatured);
    await ref.read(ownerPromoProvider.notifier).saveHeadline(_draftHeadline);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Local save ho gaya — sirf is phone ke home par dikhega. '
          'Sab users ke liye export karke website catalog update karo.',
        ),
      ),
    );
  }

  Future<void> _clearLocal() async {
    await ref.read(ownerPromoProvider.notifier).saveFeatured(null);
    await ref.read(ownerPromoProvider.notifier).saveHeadline(null);
    if (!mounted) return;
    setState(() {
      _link.clear();
      _name.clear();
      _iconUrl.clear();
      _tagline.clear();
      _headlineText.clear();
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Local promo hata diya.')));
  }

  String get _exportJson => promoCatalogExportJson(
    featured: _draftFeatured,
    headline: _draftHeadline,
  );

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('Featured + Headline 👑')),
      body: switch (_gate) {
        _PromoGate.loading => const Center(child: CircularProgressIndicator()),
        _PromoGate.locked => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: KadakSurface(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_rounded, size: 48, color: tokens.glowColor),
                  const SizedBox(height: 14),
                  Text(
                    'Yeh panel sirf owner ke liye hai',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _lockReason,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
        _PromoGate.owner => _form(context, tokens),
      },
    );
  }

  Widget _daysChips(int value, ValueChanged<int> onChanged) {
    return Wrap(
      spacing: 8,
      children: [
        for (final days in [1, 3, 7, 15, 30])
          ChoiceChip(
            label: Text('$days din'),
            selected: value == days,
            onSelected: (_) => setState(() => onChanged(days)),
          ),
      ],
    );
  }

  Widget _form(BuildContext context, KadakDesignTokens tokens) {
    final draft = _draftFeatured;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KadakSurface(
          padding: const EdgeInsets.all(14),
          borderColor: tokens.warning.withValues(alpha: 0.5),
          child: Text(
            'Sach wala scope: backend deploy nahi hua. Local save '
            'sirf is phone par dikhega. Sab users ke liye neeche '
            'wala export website ke catalog.json mein daalo — app '
            'website se padh kar home top par dikha dega, din '
            'khatm hote hi apne aap hat jayega.',
            style: TextStyle(color: tokens.textSecondary, fontSize: 12.5),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          '👑 Featured App (sponsored)',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _link,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'App link (Play Store / GitHub / website)',
            hintText: 'https://play.google.com/store/apps/details?id=...',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: _fetching ? null : _fetchDetail,
          icon: _fetching
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_fix_high_rounded),
          label: const Text('Link se naam/icon lao'),
        ),
        if (_fetchNote != null) ...[
          const SizedBox(height: 6),
          Text(
            _fetchNote!,
            style: TextStyle(color: tokens.textSecondary, fontSize: 12),
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: _name,
          decoration: const InputDecoration(
            labelText: 'App naam',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _iconUrl,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Icon URL (official)',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _tagline,
          decoration: const InputDecoration(
            labelText: 'Tagline (Hinglish, chhoti si)',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Text(
          'Kitne din top par rahe?',
          style: TextStyle(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        _daysChips(_featuredDays, (d) => _featuredDays = d),
        if (draft != null) ...[
          const SizedBox(height: 14),
          Text(
            'Preview — home par aisa dikhega (until ${draft.untilDate}):',
            style: TextStyle(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          FeaturedAppCard(featured: draft, onTap: () {}),
        ],
        const SizedBox(height: 24),
        Text(
          '📢 Custom Headline (ticker)',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _headlineText,
          decoration: const InputDecoration(
            labelText: 'Headline text',
            hintText: '🔥 Aaj ka dhamaka: ...',
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Text(
          'Kitne din ticker mein rahe?',
          style: TextStyle(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        _daysChips(_headlineDays, (d) => _headlineDays = d),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _saveLocal,
          icon: const Icon(Icons.save_rounded),
          label: const Text('Local save karo (sirf is phone par)'),
        ),
        const SizedBox(height: 10),
        Text(
          'Website catalog.json ke liye export:',
          style: TextStyle(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        KadakSurface(
          padding: const EdgeInsets.all(12),
          child: SelectableText(
            _exportJson,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: _exportJson));
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Export copy ho gaya.')),
                  );
                },
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copy'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Share.share(
                  _exportJson,
                  subject: 'KadakStore catalog featured/headline',
                ),
                icon: const Icon(Icons.share_rounded),
                label: const Text('Share'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: _clearLocal,
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Local promo hatao'),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
