// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/ai_models.dart';
import '../providers/ai_assistant_provider.dart';
import '../services/riddhi_wakeword_service.dart';
import '../theme/ai_theme.dart';
import '../widgets/ai_character_widget.dart';
import '../widgets/riddhi_floating_activation_view.dart';

class AiLiveVoiceSection extends ConsumerWidget {
  final AiThemeTokens theme;
  final VoidCallback onSwitchToChat;

  const AiLiveVoiceSection({
    super.key,
    required this.theme,
    required this.onSwitchToChat,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(aiAssistantProvider);
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final s = st.settings;
    final accent = kCharacterAccentColors[s.characterColorIndex.clamp(0, kCharacterAccentColors.length - 1)];

    final isListening = st.voiceState == VoiceInteractionState.listening ||
        st.voiceState == VoiceInteractionState.speechRecognition;
    final isSpeaking = st.voiceState == VoiceInteractionState.speaking;
    final isBusy = st.voiceState == VoiceInteractionState.thinking ||
        st.voiceState == VoiceInteractionState.generating;

    final stateColor = switch (st.voiceState) {
      VoiceInteractionState.listening || VoiceInteractionState.speechRecognition => const Color(0xFF3EE5FF),
      VoiceInteractionState.thinking || VoiceInteractionState.generating => const Color(0xFFA76BFF),
      VoiceInteractionState.speaking => theme.accent,
      VoiceInteractionState.interrupted => Colors.amber,
      VoiceInteractionState.error => Colors.redAccent,
      VoiceInteractionState.completed => const Color(0xFF2ED47A),
      VoiceInteractionState.idle => theme.textSecondary,
    };

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        children: [
          // Top State + Emotion + Language Quick Controls
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: stateColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: stateColor.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: stateColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      st.voiceState.label,
                      style: TextStyle(color: stateColor, fontSize: 11.5, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.cardBg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: theme.cardBorder),
                ),
                child: Text(
                  st.characterEmotion.label,
                  style: TextStyle(color: theme.textPrimary, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
              const Spacer(),
              // Language Quick Selector (Auto / Hinglish / Hindi / English)
              PopupMenuButton<String>(
                initialValue: s.speechLanguage,
                onSelected: (lang) => ctrl.updateSettings(s.copyWith(speechLanguage: lang)),
                child: AiGlassCard(
                  theme: theme,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  borderRadius: 999,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.translate_rounded, size: 14, color: theme.accent),
                      const SizedBox(width: 5),
                      Text(
                        _langLabel(s.speechLanguage),
                        style: TextStyle(color: theme.textPrimary, fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'auto', child: Text('Auto Detect')),
                  PopupMenuItem(value: 'hi-IN', child: Text('Hindi / Hinglish (hi-IN)')),
                  PopupMenuItem(value: 'en-IN', child: Text('Indian English (en-IN)')),
                  PopupMenuItem(value: 'en-US', child: Text('English US (en-US)')),
                ],
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Central Animated 3D Character & Audio-Reactive Floating Effect
          Stack(
            alignment: Alignment.center,
            children: [
              RiddhiFloatingActivationView(
                variant: s.floatingVariant,
                voiceState: st.voiceState,
                audioLevel: st.voiceAudioLevel,
                glowIntensity: s.floatingGlowIntensity,
                animSpeed: s.floatingAnimSpeed,
                transparency: 0.72,
                size: 214,
              ),
              KadakAiCharacter(
                design: s.characterDesign,
                emotion: st.characterEmotion,
                animStyle: s.characterAnimStyle,
                appearance: s.characterAppearance,
                accentColor: accent,
                themeIsDark: theme.isDark,
                animationsEnabled: s.animationsEnabled,
                size: 168,
                audioLevel: st.voiceAudioLevel,
                showVoiceRings: true,
                onTap: () {
                  if (isSpeaking) {
                    ctrl.interruptVoiceSpeech();
                  } else if (isListening) {
                    ctrl.stopVoiceListening();
                  } else {
                    ctrl.startVoiceListening();
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Live Audio Meter Bars synced to real mic RMS / TTS pulse
          _LiveAudioWaveBars(
            theme: theme,
            accent: stateColor,
            level: st.voiceAudioLevel,
            active: isListening || isSpeaking || isBusy,
          ),

          const SizedBox(height: 10),

          // Live Transcript / AI Subtitle Glass Panel
          AiGlassCard(
            theme: theme,
            borderRadius: 22,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (st.voiceError != null) ...[
                  Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          st.voiceError!,
                          style: const TextStyle(color: Colors.redAccent, fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  isListening
                      ? (st.liveTranscript.isEmpty ? 'Go ahead, I am listening...' : '"${st.liveTranscript}"')
                      : (st.liveAiSpeechText.isNotEmpty
                          ? st.liveAiSpeechText
                          : 'Tap the Mic below to talk to ${s.assistantName} in Hinglish, Hindi, or English — or command Android apps.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 14.5,
                    height: 1.45,
                    fontWeight: isListening ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _QuickVoiceBadge(
                      theme: theme,
                      icon: Icons.speed_rounded,
                      label: '${s.speechRate.toStringAsFixed(1)}x Speed',
                      onTap: () {
                        final next = s.speechRate >= 1.5 ? 0.8 : (s.speechRate + 0.25);
                        ctrl.updateSettings(s.copyWith(speechRate: double.parse(next.toStringAsFixed(2))));
                      },
                    ),
                    _QuickVoiceBadge(
                      theme: theme,
                      icon: Icons.record_voice_over_rounded,
                      label: 'Voices & Packs',
                      active: st.installedVoicePacks.isNotEmpty,
                      onTap: () => context.push('/ai/voice-packs'),
                    ),
                    _QuickVoiceBadge(
                      theme: theme,
                      icon: st.wakeStatus.stage == RiddhiWakeWordStage.listening
                          ? Icons.hearing_rounded
                          : Icons.hearing_disabled_rounded,
                      label: s.wakeWordEnabled ? 'Hey Riddhi: On' : 'Wake Word: Off',
                      active: st.wakeStatus.stage == RiddhiWakeWordStage.listening,
                      onTap: () => ctrl.updateSettings(
                        s.copyWith(wakeWordEnabled: !s.wakeWordEnabled),
                      ),
                    ),
                    _QuickVoiceBadge(
                      theme: theme,
                      icon: Icons.bubble_chart_rounded,
                      label: s.floatingVariant.label,
                      active: s.floatingOverlayEnabled,
                      onTap: () => context.push('/ai/settings'),
                    ),
                    _QuickVoiceBadge(
                      theme: theme,
                      icon: Icons.volume_up_outlined,
                      label: 'Test Speaker',
                      onTap: ctrl.testVoiceSpeaker,
                    ),
                    _QuickVoiceBadge(
                      theme: theme,
                      icon: Icons.tune_rounded,
                      label: 'Riddhi Settings',
                      onTap: () => context.push('/ai/settings'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Primary Voice Control Dock: Mute | Giant Mic / Interrupt | Pause | Chat Switch
          AiGlassCard(
            theme: theme,
            borderRadius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CircleControlBtn(
                  theme: theme,
                  icon: st.voiceMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  label: st.voiceMuted ? 'Muted' : 'Audio',
                  active: st.voiceMuted,
                  onTap: ctrl.toggleVoiceMute,
                ),
                _CircleControlBtn(
                  theme: theme,
                  icon: st.voicePaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  label: st.voicePaused ? 'Resume' : 'Pause',
                  active: st.voicePaused,
                  onTap: ctrl.togglePauseVoice,
                ),
                // Main Central Mic / Stop / Interrupt Orb Button
                GestureDetector(
                  onTap: () {
                    if (isSpeaking) {
                      ctrl.interruptVoiceSpeech();
                      ctrl.startVoiceListening();
                    } else if (isListening) {
                      ctrl.stopVoiceListening();
                    } else if (isBusy) {
                      ctrl.cancelVoiceSession();
                    } else {
                      ctrl.startVoiceListening();
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isListening
                            ? [const Color(0xFF00E5FF), const Color(0xFF2979FF)]
                            : isSpeaking
                                ? [const Color(0xFFFF7A45), const Color(0xFFFF2E93)]
                                : [theme.userBubbleStart, theme.userBubbleEnd],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isListening ? const Color(0xFF00E5FF) : theme.accent)
                              .withValues(alpha: 0.45 + st.voiceAudioLevel * 0.35),
                          blurRadius: 22 + st.voiceAudioLevel * 14,
                        ),
                      ],
                    ),
                    child: Icon(
                      isListening
                          ? Icons.stop_rounded
                          : isSpeaking
                              ? Icons.pan_tool_alt_rounded
                              : isBusy
                                  ? Icons.close_rounded
                                  : Icons.mic_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
                _CircleControlBtn(
                  theme: theme,
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'Chat View',
                  onTap: onSwitchToChat,
                ),
                _CircleControlBtn(
                  theme: theme,
                  icon: Icons.close_rounded,
                  label: 'Reset',
                  onTap: ctrl.cancelVoiceSession,
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          Text(
            'Tip: Tap mic while ${s.assistantName} is speaking to interrupt immediately.',
            style: TextStyle(color: theme.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }

  static String _langLabel(String code) => switch (code) {
        'hi-IN' => 'Hindi/Hinglish',
        'en-IN' => 'English IN',
        'en-US' => 'English US',
        _ => 'Auto Lang',
      };
}

class _LiveAudioWaveBars extends StatelessWidget {
  final AiThemeTokens theme;
  final Color accent;
  final double level;
  final bool active;

  const _LiveAudioWaveBars({
    required this.theme,
    required this.accent,
    required this.level,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    const weights = [0.35, 0.55, 0.78, 0.95, 1.0, 0.88, 0.65, 0.45, 0.72, 0.92, 0.60, 0.38];
    return SizedBox(
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(weights.length, (i) {
          final barLevel = active ? (0.15 + level * weights[i] * 0.85).clamp(0.14, 1.0) : 0.14;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: 5,
            height: 34 * barLevel,
            decoration: BoxDecoration(
              color: active ? accent.withValues(alpha: 0.7 + weights[i] * 0.3) : theme.cardBorder,
              borderRadius: BorderRadius.circular(999),
            ),
          );
        }),
      ),
    );
  }
}

class _QuickVoiceBadge extends StatelessWidget {
  final AiThemeTokens theme;
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _QuickVoiceBadge({
    required this.theme,
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? theme.accent.withValues(alpha: 0.18) : theme.cardBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? theme.accent : theme.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? theme.accent : theme.textSecondary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? theme.accent : theme.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleControlBtn extends StatelessWidget {
  final AiThemeTokens theme;
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CircleControlBtn({
    required this.theme,
    required this.icon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: active ? theme.accent : theme.textPrimary),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: active ? theme.accent : theme.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
