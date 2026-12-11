// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/ai_models.dart';
import '../providers/ai_assistant_provider.dart';
import '../theme/ai_theme.dart';
import 'ai_chat_section.dart';
import 'ai_live_voice_section.dart';

class AiAssistantHubScreen extends ConsumerWidget {
  const AiAssistantHubScreen({super.key});

  Future<void> _showQuickProviderModelSwitcher(
    BuildContext context,
    WidgetRef ref,
    AiThemeTokens theme,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final st = ref.watch(aiAssistantProvider);
          final ctrl = ref.read(aiAssistantProvider.notifier);
          final active = st.activeProvider;
          return DraggableScrollableSheet(
            initialChildSize: 0.65,
            minChildSize: 0.45,
            maxChildSize: 0.90,
            builder: (_, scrollCtrl) => Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: AiGlassCard(
                theme: theme,
                borderRadius: 28,
                padding: const EdgeInsets.all(16),
                child: ListView(
                  controller: scrollCtrl,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Switch Provider & Model',
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            context.push('/ai/providers');
                          },
                          icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                          label: const Text('Manage'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final p in st.providers) ...[
                      AiGlassCard(
                        theme: theme,
                        borderRadius: 18,
                        padding: const EdgeInsets.all(12),
                        borderColorOverride: p.id == active.id ? theme.accent : null,
                        onTap: () => ctrl.setActiveProvider(p.id),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  p.id == active.id ? Icons.radio_button_checked : Icons.radio_button_off,
                                  size: 18,
                                  color: p.id == active.id ? theme.accent : theme.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    p.name,
                                    style: TextStyle(
                                      color: theme.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: theme.accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    p.format.label,
                                    style: TextStyle(color: theme.accent, fontSize: 10, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            if (p.models.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: p.models.take(8).map((m) {
                                  final chosen = p.id == active.id && p.selectedChatModel == m.id;
                                  return ChoiceChip(
                                    label: Text(
                                      m.displayName,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    selected: chosen,
                                    onSelected: (_) async {
                                      await ctrl.setActiveProvider(p.id, modelId: m.id);
                                      if (ctx.mounted) Navigator.pop(ctx);
                                    },
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(aiAssistantProvider);
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final theme = AiThemeTokens.resolve(st.settings.theme);
    final active = st.activeProvider;
    final modelName = st.activeSection == AiAssistantSection.voice && active.selectedVoiceModel.isNotEmpty
        ? active.selectedVoiceModel
        : active.selectedChatModel;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AiThemeBackdrop(
        theme: theme,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Compact Futuristic Top Header
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Row(
                  children: [
                    AiGlassCard(
                      theme: theme,
                      borderRadius: 999,
                      padding: const EdgeInsets.all(9),
                      onTap: () => showAiConversationsDrawer(context, ref, theme),
                      child: Icon(Icons.menu_rounded, color: theme.textPrimary, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AiGlassCard(
                        theme: theme,
                        borderRadius: 999,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        onTap: () => _showQuickProviderModelSwitcher(context, ref, theme),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.auto_awesome_rounded, color: theme.accent, size: 16),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                modelName.isEmpty ? active.name : '${active.name} • $modelName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.keyboard_arrow_down_rounded, color: theme.textSecondary, size: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AiGlassCard(
                      theme: theme,
                      borderRadius: 999,
                      padding: const EdgeInsets.all(9),
                      onTap: () => context.push('/ai/permissions'),
                      child: Icon(
                        st.permissions.accessibility && st.permissions.microphone
                            ? Icons.verified_user_outlined
                            : Icons.security_rounded,
                        color: st.permissions.microphone ? theme.accent : Colors.orangeAccent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 6),
                    AiGlassCard(
                      theme: theme,
                      borderRadius: 999,
                      padding: const EdgeInsets.all(9),
                      onTap: () => context.push('/ai/settings'),
                      child: Icon(Icons.tune_rounded, color: theme.textPrimary, size: 20),
                    ),
                  ],
                ),
              ),

              // Two Completely Separate Main Sections Switcher: Chat Assistant vs Live Voice
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: AiGlassCard(
                  theme: theme,
                  borderRadius: 999,
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ModeTabButton(
                          theme: theme,
                          icon: Icons.chat_bubble_outline_rounded,
                          label: 'Chat Assistant',
                          selected: st.activeSection == AiAssistantSection.chat,
                          onTap: () => ctrl.setActiveSection(AiAssistantSection.chat),
                        ),
                      ),
                      Expanded(
                        child: _ModeTabButton(
                          theme: theme,
                          icon: Icons.graphic_eq_rounded,
                          label: 'Live Voice',
                          selected: st.activeSection == AiAssistantSection.voice,
                          onTap: () => ctrl.setActiveSection(AiAssistantSection.voice),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: 88 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    child: st.activeSection == AiAssistantSection.chat
                        ? AiChatSection(
                            key: const ValueKey('chat_section'),
                            theme: theme,
                            onSwitchToVoice: () => ctrl.setActiveSection(AiAssistantSection.voice),
                          )
                        : AiLiveVoiceSection(
                            key: const ValueKey('voice_section'),
                            theme: theme,
                            onSwitchToChat: () => ctrl.setActiveSection(AiAssistantSection.chat),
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
}

class _ModeTabButton extends StatelessWidget {
  final AiThemeTokens theme;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.theme,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: selected
              ? LinearGradient(colors: [theme.userBubbleStart, theme.userBubbleEnd])
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : theme.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : theme.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
