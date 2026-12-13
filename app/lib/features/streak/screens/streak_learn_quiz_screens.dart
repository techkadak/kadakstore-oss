// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/kadak_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../data/streak_curriculum.dart';
import '../models/streak_models.dart';
import '../models/streak_sound_models.dart';
import '../providers/streak_provider.dart';
import '../services/streak_date_engine.dart';
import '../services/streak_sound_manager.dart';
import '../widgets/kadak_mascot_widget.dart';
import 'streak_celebration_screen.dart';

// ---------------------------------------------------------------------------
// Screen 2: Daily Learning (Fresh Daily Catalog + 12 Categories + Reader)
// ---------------------------------------------------------------------------
class StreakDailyLearnScreen extends ConsumerStatefulWidget {
  final DailyLesson? initialLesson;

  const StreakDailyLearnScreen({super.key, this.initialLesson});

  @override
  ConsumerState<StreakDailyLearnScreen> createState() => _StreakDailyLearnScreenState();
}

class _StreakDailyLearnScreenState extends ConsumerState<StreakDailyLearnScreen> {
  DailyLearningCategory? _filterCategory;
  late final StreakSoundManager _sound;

  @override
  void initState() {
    super.initState();
    _sound = ref.read(streakSoundProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sound.startBgm(StreakSoundId.bgmLearningSession);
    });
    if (widget.initialLesson != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LessonReaderScreen(lesson: widget.initialLesson!),
            ),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _sound.stopBgm();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final p = st.profile;
    final ctrl = ref.read(streakProvider.notifier);
    final isHi = p.languageMode == StreakLanguageMode.hinglish;
    final tokens = context.tokens;

    final filtered = _filterCategory == null
        ? StreakCurriculum.lessons
        : StreakCurriculum.lessons.where((l) => l.category == _filterCategory).toList();

    return KadakGradientScaffold(
      appBar: AppBar(
        title: const Text('Daily Learning'),
        actions: [
          TextButton.icon(
            onPressed: () => ctrl.updateSettings(
              p.copyWith(
                languageMode: isHi ? StreakLanguageMode.english : StreakLanguageMode.hinglish,
              ),
            ),
            icon: const Icon(Icons.translate_rounded, size: 17),
            label: Text(p.languageMode.label),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: const Text('All Topics'),
                    selected: _filterCategory == null,
                    onSelected: (_) {
                      _sound.play(StreakSoundId.uiTabSwitch);
                      setState(() => _filterCategory = null);
                    },
                  ),
                ),
                for (final cat in DailyLearningCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: Icon(cat.icon, size: 15, color: cat.color),
                      label: Text(cat.label),
                      selected: _filterCategory == cat,
                      onSelected: (_) {
                        _sound.play(StreakSoundId.uiTabSwitch);
                        setState(() => _filterCategory = cat);
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final lesson = filtered[index];
                final done = p.completedLessonIds.contains(lesson.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: KadakSurface(
                    padding: const EdgeInsets.all(14),
                    onTap: () {
                      _sound.play(StreakSoundId.uiCardSelect);
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => LessonReaderScreen(lesson: lesson)),
                      );
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: lesson.category.color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(lesson.category.icon, color: lesson.category.color, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${lesson.category.label} • ${lesson.readMinutes} min read',
                                    style: TextStyle(color: lesson.category.color, fontSize: 11, fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    isHi ? lesson.titleHi : lesson.titleEn,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              done ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                              color: done ? const Color(0xFF22C55E) : tokens.primary,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isHi ? lesson.summaryHi : lesson.summaryEn,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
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
    );
  }
}

class LessonReaderScreen extends ConsumerWidget {
  final DailyLesson lesson;

  const LessonReaderScreen({super.key, required this.lesson});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(streakProvider);
    final ctrl = ref.read(streakProvider.notifier);
    final p = st.profile;
    final isHi = p.languageMode == StreakLanguageMode.hinglish;
    final alreadyDone = p.completedLessonIds.contains(lesson.id);
    final steps = isHi ? lesson.stepsHi : lesson.stepsEn;

    return KadakGradientScaffold(
      appBar: AppBar(
        title: Text(lesson.category.label),
        actions: [
          IconButton(
            tooltip: 'Switch Hinglish / English',
            onPressed: () => ctrl.updateSettings(
              p.copyWith(languageMode: isHi ? StreakLanguageMode.english : StreakLanguageMode.hinglish),
            ),
            icon: const Icon(Icons.translate_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 34),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                KadakMascotWidget(
                  variant: p.mascotVariant,
                  animState: alreadyDone ? KadakMascotAnimState.celebrating : KadakMascotAnimState.curious,
                  skinId: p.activeSkin,
                  size: 86,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${lesson.activityType.label} • +${lesson.activityType.baseXp} XP',
                        style: TextStyle(color: lesson.category.color, fontWeight: FontWeight.w800, fontSize: 11.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isHi ? lesson.titleHi : lesson.titleEn,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          KadakSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Lesson Overview', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                const SizedBox(height: 8),
                Text(
                  isHi ? lesson.summaryHi : lesson.summaryEn,
                  style: const TextStyle(height: 1.5, fontSize: 14),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: lesson.category.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lightbulb_rounded, color: lesson.category.color, size: 19),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Key Takeaway: ${isHi ? lesson.takeawayHi : lesson.takeawayEn}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                if (steps.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text('Practical Steps', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 8),
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 11,
                            backgroundColor: lesson.category.color,
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(steps[i], style: const TextStyle(fontSize: 13.5))),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          if (lesson.relatedAppRepo != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                final apps = ref.read(catalogProvider).allKnownApps;
                final match = apps.where((a) => a.fullName.toLowerCase() == lesson.relatedAppRepo!.toLowerCase()).firstOrNull;
                if (match != null) {
                  context.push('/app/${match.id}', extra: match);
                } else {
                  context.push('/search');
                }
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: Text('Explore ${lesson.relatedAppRepo} in KadakStore'),
            ),
          ],
          const SizedBox(height: 14),
          if (lesson.quiz.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => StreakDailyQuizScreen(
                      customQuestions: lesson.quiz,
                      quizId: '${lesson.id}_quiz',
                      quizTitle: isHi ? lesson.titleHi : lesson.titleEn,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.quiz_rounded),
              label: const Text('Attempt Lesson Quick Quiz (+50 XP)'),
            ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () async {
              final sound = ref.read(streakSoundProvider.notifier);
              final outcome = await ctrl.completeQualifyingActivity(
                type: lesson.activityType,
                activityId: lesson.id,
                title: isHi ? lesson.titleHi : lesson.titleEn,
                category: lesson.category.label,
                applyFreezeIfMissedOneDay: st.healthEvaluation().canUseFreezeToRecover,
              );
              if (!context.mounted) return;
              if (outcome.alreadyCompletedActivity) {
                sound.play(StreakSoundId.uiError);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Already completed previously! Try a fresh lesson or quiz for XP.')),
                );
                return;
              }
              sound.play(StreakSoundId.streakActivityComplete);
              await Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => StreakCelebrationScreen(outcome: outcome)),
              );
            },
            icon: Icon(alreadyDone ? Icons.check_rounded : Icons.local_fire_department_rounded),
            label: Text(alreadyDone ? 'Completed (Re-check)' : 'Mark Completed & Claim Streak'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 3: Interactive Daily Technology Quiz
// ---------------------------------------------------------------------------
class StreakDailyQuizScreen extends ConsumerStatefulWidget {
  final List<QuizQuestion>? customQuestions;
  final String? quizId;
  final String? quizTitle;

  const StreakDailyQuizScreen({
    super.key,
    this.customQuestions,
    this.quizId,
    this.quizTitle,
  });

  @override
  ConsumerState<StreakDailyQuizScreen> createState() => _StreakDailyQuizScreenState();
}

class _StreakDailyQuizScreenState extends ConsumerState<StreakDailyQuizScreen> {
  int _qIndex = 0;
  int _score = 0;
  int? _pickedOption;
  bool _answered = false;
  bool _finished = false;
  late final StreakSoundManager _sound;

  @override
  void initState() {
    super.initState();
    _sound = ref.read(streakSoundProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sound.startBgm(StreakSoundId.bgmLearningSession);
    });
  }

  @override
  void dispose() {
    _sound.stopBgm();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final p = st.profile;
    final isHi = p.languageMode == StreakLanguageMode.hinglish;
    final todayYmd = StreakDateEngine.ymdInTimezone(p.timezone);
    final questions = widget.customQuestions ?? StreakCurriculum.dailyQuizQuestionsForDate(todayYmd);
    final tokens = context.tokens;

    if (questions.isEmpty) {
      return const KadakGradientScaffold(body: Center(child: Text('No quiz questions available.')));
    }

    final q = questions[_qIndex];
    final opts = isHi ? q.optionsHi : q.optionsEn;

    return KadakGradientScaffold(
      appBar: AppBar(title: Text(widget.quizTitle ?? 'Daily Tech Quiz ($todayYmd)')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 26),
        child: _finished
            ? _buildQuizComplete(questions.length, todayYmd)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LinearProgressIndicator(value: (_qIndex + (_answered ? 1 : 0)) / questions.length),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      KadakMascotWidget(
                        variant: p.mascotVariant,
                        animState: _answered
                            ? (_pickedOption == q.correctIndex
                                ? KadakMascotAnimState.happyBouncing
                                : KadakMascotAnimState.thinking)
                            : KadakMascotAnimState.curious,
                        size: 76,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Question ${_qIndex + 1} of ${questions.length} • Score: $_score',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  KadakSurface(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      isHi ? q.questionHi : q.questionEn,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < opts.length; i++) ...[
                    Builder(builder: (_) {
                      Color? borderCol;
                      if (_answered) {
                        if (i == q.correctIndex) {
                          borderCol = const Color(0xFF22C55E);
                        } else if (i == _pickedOption) {
                          borderCol = Colors.redAccent;
                        }
                      } else if (_pickedOption == i) {
                        borderCol = tokens.primary;
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: KadakSurface(
                          padding: const EdgeInsets.all(14),
                          borderColor: borderCol,
                          onTap: _answered
                              ? null
                              : () {
                                  final isCorrect = i == q.correctIndex;
                                  setState(() {
                                    _pickedOption = i;
                                    _answered = true;
                                    if (isCorrect) _score++;
                                  });
                                  if (isCorrect) {
                                    _sound.play(StreakSoundId.uiSuccess);
                                    _sound.play(StreakSoundId.mascotHappy);
                                    _sound.play(StreakSoundId.xpReward);
                                  } else {
                                    _sound.play(StreakSoundId.uiError);
                                    _sound.play(StreakSoundId.mascotThinking);
                                  }
                                },
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  opts[i],
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                ),
                              ),
                              if (_answered && i == q.correctIndex)
                                const Icon(Icons.check_circle_rounded, color: Color(0xFF22C55E)),
                              if (_answered && i == _pickedOption && i != q.correctIndex)
                                const Icon(Icons.cancel_rounded, color: Colors.redAccent),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                  if (_answered) ...[
                    KadakSurface(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        isHi ? q.explanationHi : q.explanationEn,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () {
                        if (_qIndex + 1 < questions.length) {
                          _sound.play(StreakSoundId.uiTap);
                          setState(() {
                            _qIndex++;
                            _pickedOption = null;
                            _answered = false;
                          });
                        } else {
                          final passed = _score >= (questions.length / 2).ceil();
                          setState(() => _finished = true);
                          if (passed) {
                            _sound.play(StreakSoundId.uiProgressComplete);
                            _sound.play(StreakSoundId.mascotVictory);
                            _sound.play(StreakSoundId.voiceYouDidIt);
                          } else {
                            _sound.play(StreakSoundId.mascotSad);
                          }
                        }
                      },
                      child: Text(_qIndex + 1 < questions.length ? 'Next Question' : 'See Quiz Results'),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildQuizComplete(int total, String todayYmd) {
    final passed = _score >= (total / 2).ceil();
    final ctrl = ref.read(streakProvider.notifier);
    final st = ref.read(streakProvider);

    return Center(
      child: KadakSurface(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KadakMascotWidget(
              variant: st.profile.mascotVariant,
              animState: passed ? KadakMascotAnimState.victory : KadakMascotAnimState.sad,
              size: 132,
            ),
            const SizedBox(height: 12),
            Text(
              passed ? 'Quiz Passed!' : 'Keep Practicing!',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text('You scored $_score / $total correct answers.'),
            const SizedBox(height: 18),
            if (passed)
              FilledButton.icon(
                onPressed: () async {
                  final outcome = await ctrl.completeQualifyingActivity(
                    type: QualifyingActivityType.quiz,
                    activityId: widget.quizId ?? 'daily_quiz_$todayYmd',
                    title: widget.quizTitle ?? 'Daily Technology Quiz ($todayYmd)',
                    category: 'Daily Quiz',
                    quizScore: _score,
                    quizTotal: total,
                    applyFreezeIfMissedOneDay: st.healthEvaluation().canUseFreezeToRecover,
                  );
                  if (!mounted) return;
                  await Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => StreakCelebrationScreen(outcome: outcome)),
                  );
                },
                icon: const Icon(Icons.local_fire_department_rounded),
                label: const Text('Claim Quiz XP & Streak'),
              )
            else
              FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _qIndex = 0;
                    _score = 0;
                    _pickedOption = null;
                    _answered = false;
                    _finished = false;
                  });
                },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry Quiz'),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 10: Learning History
// ---------------------------------------------------------------------------
class StreakLearningHistoryScreen extends ConsumerWidget {
  const StreakLearningHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(streakProvider);
    final tokens = context.tokens;

    return KadakGradientScaffold(
      appBar: AppBar(title: Text('Learning History (${st.learningLogs.length})')),
      body: st.learningLogs.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KadakMascotWidget(
                    variant: st.profile.mascotVariant,
                    animState: KadakMascotAnimState.sleeping,
                    size: 120,
                  ),
                  const SizedBox(height: 12),
                  const Text('No completed lessons or quizzes yet.', style: TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              itemCount: st.learningLogs.length,
              itemBuilder: (context, idx) {
                final item = st.learningLogs[idx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: KadakSurface(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: tokens.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.check_circle_rounded, color: tokens.primary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                              Text(
                                '${item.category} • ${item.dateYmd}${item.quizScore != null ? ' • Score ${item.quizScore}/${item.quizTotal}' : ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '+${item.earnedXp} XP',
                            style: const TextStyle(color: Color(0xFF22C55E), fontWeight: FontWeight.w800, fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
