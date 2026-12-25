import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/effects/kadak_loader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/animations/kadak_motion_tokens.dart';

/// Kadak Member Card data. This is an app membership card only —
/// the number is an app-generated member ID, not a payment card number.
class KadakMemberCardData {
  final String name;
  final String memberId; // e.g. TK-8F3K-92QX
  final String cardNumber; // e.g. 5310 2408 8F3K 92QX style groups
  final bool isGuest;
  final DateTime issuedAt;

  const KadakMemberCardData({
    required this.name,
    required this.memberId,
    required this.cardNumber,
    required this.isGuest,
    required this.issuedAt,
  });

  String get validThru {
    final v = DateTime(issuedAt.year + 5, issuedAt.month);
    return '${v.month.toString().padLeft(2, '0')}/${(v.year % 100).toString().padLeft(2, '0')}';
  }

  String get issuedLabel =>
      '${issuedAt.month.toString().padLeft(2, '0')}/${(issuedAt.year % 100).toString().padLeft(2, '0')}';
}

class MemberCardController extends StateNotifier<KadakMemberCardData?> {
  MemberCardController() : super(null) {
    _load();
  }

  static const _kName = 'kadak_member_name';
  static const _kId = 'kadak_member_id';
  static const _kNumber = 'kadak_member_number';
  static const _kGuest = 'kadak_member_guest';
  static const _kIssued = 'kadak_member_issued_ms';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_kId);
    if (id == null) return;
    state = KadakMemberCardData(
      name: prefs.getString(_kName) ?? 'Guest',
      memberId: id,
      cardNumber: prefs.getString(_kNumber) ?? '',
      isGuest: prefs.getBool(_kGuest) ?? true,
      issuedAt: DateTime.fromMillisecondsSinceEpoch(
        prefs.getInt(_kIssued) ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  String _randomCode(int len, math.Random r) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(len, (_) => chars[r.nextInt(chars.length)]).join();
  }

  /// Creates the card if missing; updates name/type if the user signs in
  /// later, keeping the same member ID and number forever.
  Future<KadakMemberCardData> ensureCard({
    required String name,
    required bool isGuest,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanName = name.trim().isEmpty ? 'Guest' : name.trim();
    final existing = state;
    if (existing != null) {
      final updated = KadakMemberCardData(
        name: isGuest && existing.name != 'Guest' ? existing.name : cleanName,
        memberId: existing.memberId,
        cardNumber: existing.cardNumber,
        isGuest: isGuest && existing.isGuest,
        issuedAt: existing.issuedAt,
      );
      state = updated;
      await prefs.setString(_kName, updated.name);
      await prefs.setBool(_kGuest, updated.isGuest);
      return updated;
    }
    final r = math.Random.secure();
    final code = _randomCode(8, r);
    final memberId = 'TK-${code.substring(0, 4)}-${code.substring(4)}';
    final digits = List.generate(8, (_) => r.nextInt(10)).join();
    final cardNumber =
        '5310 ${digits.substring(0, 4)} ${code.substring(0, 4)} ${code.substring(4)}';
    final data = KadakMemberCardData(
      name: cleanName,
      memberId: memberId,
      cardNumber: cardNumber,
      isGuest: isGuest,
      issuedAt: DateTime.now(),
    );
    state = data;
    await prefs.setString(_kName, data.name);
    await prefs.setString(_kId, data.memberId);
    await prefs.setString(_kNumber, data.cardNumber);
    await prefs.setBool(_kGuest, data.isGuest);
    await prefs.setInt(_kIssued, data.issuedAt.millisecondsSinceEpoch);
    return data;
  }

  Future<void> rename(String name) async {
    final existing = state;
    if (existing == null || name.trim().isEmpty) return;
    state = KadakMemberCardData(
      name: name.trim(),
      memberId: existing.memberId,
      cardNumber: existing.cardNumber,
      isGuest: existing.isGuest,
      issuedAt: existing.issuedAt,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kName, name.trim());
  }
}

final memberCardProvider =
    StateNotifierProvider<MemberCardController, KadakMemberCardData?>(
      (ref) => MemberCardController(),
    );

/// Real-card style 3D member card. Drag to tilt/rotate in 3D with a moving
/// light shine; flip reveals the back (strip, member ID, barcode).
class KadakMemberCard3D extends StatefulWidget {
  final KadakMemberCardData data;
  final bool interactive;
  const KadakMemberCard3D({
    super.key,
    required this.data,
    this.interactive = true,
  });

  @override
  State<KadakMemberCard3D> createState() => _KadakMemberCard3DState();
}

class _KadakMemberCard3DState extends State<KadakMemberCard3D>
    with SingleTickerProviderStateMixin {
  double _rotX = 0;
  double _rotY = 0;
  AnimationController? _settleInstance;
  AnimationController get _settle => _settleInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  double _fromX = 0;
  double _fromY = 0;

  @override
  void dispose() {
    _settleInstance?.dispose();
    super.dispose();
  }

  void _springBack() {
    _fromX = _rotX;
    // Settle to nearest flat face (front or back).
    final turns = (_rotY / (2 * math.pi)).round();
    _fromY = _rotY;
    final targetY = turns * 2 * math.pi;
    _settle
      ..reset()
      ..addListener(_tick)
      ..forward().whenComplete(() => _settle.removeListener(_tick));
    _targetY = targetY;
  }

  double _targetY = 0;
  void _tick() {
    final t = Curves.elasticOut.transform(_settle.value);
    setState(() {
      _rotX = _fromX * (1 - t);
      _rotY = _fromY + (_targetY - _fromY) * t;
    });
  }

  void flip() {
    HapticFeedback.mediumImpact();
    setState(() => _rotY += math.pi);
    _fromX = _rotX;
    _fromY = _rotY - math.pi;
    _targetY = _rotY;
    _settle
      ..reset()
      ..addListener(_tick)
      ..forward().whenComplete(() => _settle.removeListener(_tick));
  }

  @override
  Widget build(BuildContext context) {
    final reduced = KadakMotion.isReducedMotion(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 340.0;
        final height = width / 1.586; // real card ratio
        final showBack = math.cos(_rotY) < 0;
        Widget face = showBack ? _back(context) : _front(context);
        if (showBack) {
          face = Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()..rotateY(math.pi),
            child: face,
          );
        }
        return GestureDetector(
          onPanUpdate: widget.interactive && !reduced
              ? (d) => setState(() {
                  _rotY += d.delta.dx * 0.012;
                  _rotX = (_rotX - d.delta.dy * 0.008).clamp(-0.7, 0.7);
                })
              : null,
          onPanEnd: widget.interactive && !reduced
              ? (_) => _springBack()
              : null,
          onDoubleTap: widget.interactive ? flip : null,
          child: SizedBox(
            width: width,
            height: height,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(_rotX)
                ..rotateY(_rotY),
              child: face,
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _decoration() => BoxDecoration(
    borderRadius: BorderRadius.circular(20),
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFF101408),
        Color(0xFF1D2B05),
        Color(0xFF050505),
        Color(0xFF16240A),
      ],
      stops: [0, 0.35, 0.7, 1],
    ),
    border: Border.all(
      color: const Color(0xFFB6FF00).withValues(alpha: 0.40),
      width: 1.1,
    ),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFFB6FF00).withValues(alpha: 0.15),
        blurRadius: 28,
        offset: Offset(-_rotY * 14, 14),
      ),
      const BoxShadow(
        color: Colors.black54,
        blurRadius: 18,
        offset: Offset(0, 10),
      ),
    ],
  );

  Widget _shine() {
    final shift = (_rotY % (2 * math.pi)) / (2 * math.pi);
    return Positioned.fill(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1.5 + shift * 3, -1),
              end: Alignment(-0.5 + shift * 3, 1),
              colors: [
                Colors.transparent,
                Colors.white.withValues(alpha: 0.08),
                Colors.transparent,
              ],
              stops: const [0.35, 0.5, 0.65],
            ),
          ),
        ),
      ),
    );
  }

  Widget _front(BuildContext context) {
    final d = widget.data;
    return Container(
      decoration: _decoration(),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Icon(
              Icons.bolt_rounded,
              size: 170,
              color: const Color(0xFFB6FF00).withValues(alpha: 0.10),
            ),
          ),
          _shine(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB6FF00),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.bolt_rounded,
                        color: Colors.black,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TECH KADAK',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                            letterSpacing: 1.6,
                          ),
                        ),
                        Text(
                          'MEMBER CARD',
                          style: TextStyle(
                            color: Color(0xFFB6FF00),
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                            letterSpacing: 3,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Icon(
                      Icons.contactless_rounded,
                      color: Colors.white.withValues(alpha: 0.85),
                      size: 26,
                    ),
                  ],
                ),
                const Spacer(),
                // Chip
                Container(
                  width: 46,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(7),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFF4D35E),
                        Color(0xFFD9A62E),
                        Color(0xFFF7E08A),
                      ],
                    ),
                    border: Border.all(color: Colors.black26),
                  ),
                  child: CustomPaint(painter: _ChipPainter()),
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    d.cardNumber,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.2,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CARD HOLDER',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 8,
                              letterSpacing: 2,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              d.name.toUpperCase(),
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'MEMBER ID',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 8,
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          d.memberId,
                          style: const TextStyle(
                            color: Color(0xFFB6FF00),
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'VALID THRU',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 8,
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          d.validThru,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB6FF00).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: const Color(0xFFB6FF00).withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        d.isGuest ? 'GUEST MEMBER' : 'KADAK MEMBER',
                        style: const TextStyle(
                          color: Color(0xFFB6FF00),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Membership card • Not a payment card',
                      style: TextStyle(color: Colors.white38, fontSize: 8.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _back(BuildContext context) {
    final d = widget.data;
    return Container(
      decoration: _decoration(),
      child: Stack(
        children: [
          _shine(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 22),
              Container(height: 42, color: Colors.black),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            alignment: Alignment.centerLeft,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              d.name,
                              style: const TextStyle(
                                color: Colors.black87,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'ID ${d.memberId}',
                          style: const TextStyle(
                            color: Color(0xFFB6FF00),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 52,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: CustomPaint(
                        painter: _BarcodePainter(d.memberId),
                        size: const Size(double.infinity, 36),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Member since ${d.issuedLabel} • techkadak • Ye card sirf KadakStore membership ke liye hai.',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.black38
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      p,
    );
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      p,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width * 0.42,
        height: size.height * 0.52,
      ),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BarcodePainter extends CustomPainter {
  final String seed;
  _BarcodePainter(this.seed);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.black;
    var x = 0.0;
    var i = 0;
    while (x < size.width) {
      final code = seed.codeUnitAt(i % seed.length) + i * 7;
      final w = 1.0 + (code % 4);
      if (code % 3 != 0) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), p);
      }
      x += w + 1.6;
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      oldDelegate.seed != seed;
}

/// Full-screen 3D preview: drag to rotate, double-tap / button to flip,
/// edit name. Opened by tapping the card in the profile/ID section.
class MemberCardPreviewScreen extends ConsumerStatefulWidget {
  const MemberCardPreviewScreen({super.key});
  @override
  ConsumerState<MemberCardPreviewScreen> createState() =>
      _MemberCardPreviewScreenState();
}

class _MemberCardPreviewScreenState
    extends ConsumerState<MemberCardPreviewScreen> {
  final _cardKey = GlobalKey<_KadakMemberCard3DState>();

  Future<void> _editName(KadakMemberCardData data) async {
    final ctrl = TextEditingController(text: data.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Card par naam'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Tumhara naam'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await ref.read(memberCardProvider.notifier).rename(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(memberCardProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mera Kadak Card')),
      body: data == null
          ? const Center(child: KadakLoader(size: 36))
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  KadakMemberCard3D(key: _cardKey, data: data),
                  const SizedBox(height: 22),
                  const Text(
                    'Card ko drag karke 3D mein ghumao • Double-tap se flip',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _cardKey.currentState?.flip(),
                        icon: const Icon(Icons.flip_rounded),
                        label: const Text('Flip karo'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _editName(data),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('Naam badlo'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: data.memberId));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Member ID copy ho gayi'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded),
                        label: const Text('ID copy'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ListTile(
                    leading: const Icon(Icons.badge_rounded),
                    title: Text(data.name),
                    subtitle: Text(
                      '${data.memberId} • ${data.isGuest ? 'Guest Member' : 'Kadak Member'} • Member since ${data.issuedLabel}',
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Asks a guest for the name to print on the card (skippable → "Guest").
Future<String?> askGuestCardName(BuildContext context) async {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Tumhara Kadak Card 🎴'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Guest ke roop mein bhi tumhe ek TECH KADAK member card milega. Card par kaunsa naam likhoon?',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Tumhara naam',
              hintText: 'Khali chhoda toh Guest likhega',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, ''),
          child: const Text('Guest hi rakho'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: const Text('Card banao'),
        ),
      ],
    ),
  );
}
