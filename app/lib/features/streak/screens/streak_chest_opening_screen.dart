import 'dart:async';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/animations/kadak_motion_tokens.dart';
import '../models/streak_models.dart';
import '../models/streak_sound_models.dart';
import '../providers/streak_provider.dart';
import '../services/streak_sound_manager.dart';
import '../widgets/kadak_mascot_widget.dart';
import '../widgets/streak_fire_and_rings.dart';

class _ChestRewardCardData {
  final Color bgStart;
  final Color bgEnd;
  final Color cardColor;
  final IconData icon;
  final String badgeText;
  final String headline;
  final String detail;

  const _ChestRewardCardData({
    required this.bgStart,
    required this.bgEnd,
    required this.cardColor,
    required this.icon,
    required this.badgeText,
    required this.headline,
    required this.detail,
  });
}

class StreakChestOpeningScreen extends ConsumerStatefulWidget {
  final StreakRewardChest chest;

  const StreakChestOpeningScreen({
    super.key,
    required this.chest,
  });

  @override
  ConsumerState<StreakChestOpeningScreen> createState() => _StreakChestOpeningScreenState();
}

class _StreakChestOpeningScreenState extends ConsumerState<StreakChestOpeningScreen>
    with TickerProviderStateMixin {
  late final AnimationController _idleCtrl;
  late final AnimationController _openCtrl;
  late final StreakSoundManager _sound;
  Timer? _shakeTimer;

  bool _isOpened = false;
  bool _claiming = false;
  int _cardIndex = -1; // -1 = chest stage, 0..N = revealed reward cards
  List<_ChestRewardCardData> _cards = const [];

  @override
  void initState() {
    super.initState();
    _sound = ref.read(streakSoundProvider.notifier);
    _idleCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    _openCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));
    _cards = _buildCards(widget.chest);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sound.play(StreakSoundId.chestAppear, bypassCooldown: true);
      _sound.startBgm(StreakSoundId.bgmTreasureChest);
      _shakeTimer = Timer.periodic(const Duration(milliseconds: 1600), (_) {
        if (mounted && !_isOpened && TickerMode.valuesOf(context).enabled) {
          _sound.play(StreakSoundId.chestShake);
        }
      });
    });
  }

  List<_ChestRewardCardData> _buildCards(StreakRewardChest c) {
    final list = <_ChestRewardCardData>[
      _ChestRewardCardData(
        bgStart: const Color(0xFF0E141C),
        bgEnd: const Color(0xFF111D2C),
        cardColor: const Color(0xFF1DB5F0),
        icon: Icons.track_changes_rounded,
        badgeText: '+${c.bonusXp}',
        headline: '+${c.bonusXp} Bonus Learning XP',
        detail: 'Added straight to your Tech Kadak XP & Level progress!',
      ),
    ];
    if (c.grants2xBoost) {
      list.add(
        const _ChestRewardCardData(
          bgStart: Color(0xFF5B1AE6),
          bgEnd: Color(0xFF3E0F9E),
          cardColor: Color(0xFFB36CFF),
          icon: Icons.science_rounded,
          badgeText: '2x',
          headline: '2x XP Boost Active!',
          detail: 'Earn double XP on lessons & quizzes for the next 20 minutes.',
        ),
      );
    }
    if (c.grantsFreezes > 0) {
      list.add(
        _ChestRewardCardData(
          bgStart: const Color(0xFF075985),
          bgEnd: const Color(0xFF0C4A6E),
          cardColor: const Color(0xFF38BDF8),
          icon: Icons.ac_unit_rounded,
          badgeText: '+${c.grantsFreezes}',
          headline: 'Streak Freeze Shield +${c.grantsFreezes}',
          detail: 'Safeguards your streak if an emergency ever causes a 1-day gap.',
        ),
      );
    }
    if (c.unlockedCosmeticLabel != null) {
      list.add(
        _ChestRewardCardData(
          bgStart: const Color(0xFF065F46),
          bgEnd: const Color(0xFF064E3B),
          cardColor: const Color(0xFF34D399),
          icon: Icons.auto_awesome_rounded,
          badgeText: 'NEW',
          headline: c.unlockedCosmeticLabel!,
          detail: 'Unlocked permanently — equip anytime in Streak Settings.',
        ),
      );
    }
    return list;
  }

  Future<void> _tapToOpenChest() async {
    if (_isOpened || _claiming) return;
    _shakeTimer?.cancel();
    _shakeTimer = null;
    setState(() {
      _isOpened = true;
      _claiming = true;
    });
    _sound.playChestOpeningSequence(
      screenToken: this,
      rarity: widget.chest.rarity,
      chestId: widget.chest.id,
    );
    await _openCtrl.forward();
    await ref.read(streakProvider.notifier).openTreasureChest(widget.chest.id);
    if (!mounted) return;
    setState(() {
      _claiming = false;
      _cardIndex = 0;
    });
  }

  void _advanceCard() {
    _sound.play(StreakSoundId.rewardCollected, bypassCooldown: true);
    if (_cardIndex + 1 < _cards.length) {
      setState(() => _cardIndex++);
      _sound.play(StreakSoundId.uiCardSelect);
    } else {
      _sound.play(StreakSoundId.uiPopupClose);
      Navigator.of(context).pop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_idleCtrl, context);
  }

  @override
  void dispose() {
    _shakeTimer?.cancel();
    _sound.cancelScreenSequences(this, stopBgmToo: true, stopSfxToo: true);
    _idleCtrl.dispose();
    _openCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeCard = (_cardIndex >= 0 && _cardIndex < _cards.length) ? _cards[_cardIndex] : null;
    final st = ref.watch(streakProvider);

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: activeCard != null
                ? [activeCard.bgStart, activeCard.bgEnd]
                : [const Color(0xFFFF7A00), const Color(0xFFEA580C)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              if (_isOpened)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _idleCtrl,
                      builder: (_, _) => CustomPaint(
                        painter: StreakConfettiPainter(progress: _idleCtrl.value),
                      ),
                    ),
                  ),
                ),
              LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 42).clamp(0.0, double.infinity),
                    ),
                    child: IntrinsicHeight(
                      child: activeCard == null
                          ? _buildChestStage()
                          : _buildRewardRevealStage(activeCard, st.profile),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChestStage() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tapToOpenChest,
      child: Column(
        children: [
          Row(
            children: [
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ],
          ),
          const Spacer(),
          Text(
            widget.chest.rarity.label.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.chest.title,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 22),
          AnimatedBuilder(
            animation: Listenable.merge([_idleCtrl, _openCtrl]),
            builder: (_, _) {
              final shake = _isOpened ? 0.0 : _idleCtrl.value;
              final openF = Curves.elasticOut.transform(_openCtrl.value).clamp(0.0, 1.0);
              return Column(
                children: [
                  StreakTreasureChestVisual(
                    accentColor: widget.chest.rarity.color,
                    openFraction: openF,
                    shakePhase: shake,
                    size: 220,
                  ),
                  if (_isOpened)
                    Transform.translate(
                      offset: Offset(0, -openF * 48),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001)
                          ..rotateY((1 - openF) * math.pi),
                        child: Container(
                          width: 90,
                          height: 115,
                          decoration: BoxDecoration(
                            color: const Color(0xFF4ADE80),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 42),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const Spacer(),
          Text(
            _isOpened ? 'Unlocking rewards...' : 'Tap anywhere to open!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildRewardRevealStage(_ChestRewardCardData card, StreakUserProfile profile) {
    final hasNext = _cardIndex + 1 < _cards.length;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Reward ${_cardIndex + 1} of ${_cards.length}',
              style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                widget.chest.rarity.label.toUpperCase(),
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
        const Spacer(),
        TweenAnimationBuilder<double>(
          key: ValueKey('card_$_cardIndex'),
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutBack,
          builder: (_, val, child) => Transform.scale(scale: 0.72 + 0.28 * val, child: child),
          child: Container(
            width: 175,
            height: 215,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [card.cardColor, card.cardColor.withValues(alpha: 0.75)],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.65), width: 3),
              boxShadow: [
                BoxShadow(
                  color: card.cardColor.withValues(alpha: 0.48),
                  blurRadius: 34,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      card.badgeText,
                      style: TextStyle(
                        color: card.bgEnd,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Icon(card.icon, color: Colors.white, size: 78),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          card.headline,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        Text(
          card.detail,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14),
        ),
        const SizedBox(height: 16),
        KadakMascotWidget(
          variant: profile.mascotVariant,
          animState: KadakMascotAnimState.treasureChestCelebration,
          skinId: profile.activeSkin,
          size: 92,
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: card.bgStart,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            onPressed: _advanceCard,
            child: Text(
              hasNext ? 'NEXT REWARD' : 'COLLECT & CONTINUE',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}
