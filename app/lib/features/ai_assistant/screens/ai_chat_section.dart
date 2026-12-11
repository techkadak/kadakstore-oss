import 'dart:convert';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/ai_models.dart';
import '../providers/ai_assistant_provider.dart';
import '../theme/ai_theme.dart';
import '../widgets/ai_character_widget.dart';
import '../widgets/ai_markdown_bubble.dart';

class AiChatSection extends ConsumerStatefulWidget {
  final AiThemeTokens theme;
  final VoidCallback onSwitchToVoice;

  const AiChatSection({
    super.key,
    required this.theme,
    required this.onSwitchToVoice,
  });

  @override
  ConsumerState<AiChatSection> createState() => _AiChatSectionState();
}

class _AiChatSectionState extends ConsumerState<AiChatSection> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final List<AiAttachment> _pendingAttachments = [];
  bool _attaching = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _send() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty && _pendingAttachments.isEmpty) return;
    final atts = List<AiAttachment>.from(_pendingAttachments);
    _inputCtrl.clear();
    setState(() => _pendingAttachments.clear());
    _scrollToBottom();
    await ref.read(aiAssistantProvider.notifier).sendMessage(text, attachments: atts);
    _scrollToBottom();
  }

  Future<void> _pickAttachment(String kind) async {
    if (_attaching) return;
    setState(() => _attaching = true);
    try {
      final att = await ref.read(aiAssistantProvider.notifier).pickAttachment(kind);
      if (att != null && mounted) {
        setState(() => _pendingAttachments.add(att));
      }
    } finally {
      if (mounted) setState(() => _attaching = false);
    }
  }

  Future<void> _showAttachPicker() async {
    final t = widget.theme;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: AiGlassCard(
          theme: t,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Attach Context via Android SAF',
                style: TextStyle(color: t.textPrimary, fontWeight: FontWeight.w800, fontSize: 15),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _AttachOptionTile(
                      theme: t,
                      icon: Icons.image_outlined,
                      title: 'Image / Photo',
                      subtitle: 'For vision models',
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickAttachment('image');
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AttachOptionTile(
                      theme: t,
                      icon: Icons.description_outlined,
                      title: 'Document / Code',
                      subtitle: 'TXT, MD, JSON, CSV...',
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickAttachment('document');
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditMessageDialog(AiChatMessage msg) async {
    final ctrl = TextEditingController(text: msg.content);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit & Resend'),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          minLines: 2,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Resend'),
          ),
        ],
      ),
    );
    if (updated != null && updated.isNotEmpty) {
      await ref.read(aiAssistantProvider.notifier).editAndResendUserMessage(msg.id, updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(aiAssistantProvider);
    final t = widget.theme;
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final accent = kCharacterAccentColors[st.settings.characterColorIndex.clamp(0, kCharacterAccentColors.length - 1)];
    final hasKey = st.activeProvider.format == AiProviderFormat.ollama ||
        (st.maskedKeys[st.activeProvider.id]?.isNotEmpty ?? false);

    return Column(
      children: [
        if (!hasKey)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: AiGlassCard(
              theme: t,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              borderColorOverride: t.accent.withValues(alpha: 0.5),
              onTap: () => context.push('/ai/providers'),
              child: Row(
                children: [
                  Icon(Icons.key_rounded, color: t.accent, size: 19),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Add your ${st.activeProvider.name} or Custom API Key to start chatting.',
                      style: TextStyle(color: t.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: t.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Setup',
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),

        if (st.isExecutingTask && st.activeTaskLabel != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
            child: AiGlassCard(
              theme: t,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              borderColorOverride: t.accent,
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: t.accent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Executing: ${st.activeTaskLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textPrimary, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: ctrl.stopGeneration,
                    icon: const Icon(Icons.stop_circle_outlined, size: 16),
                    label: const Text('Stop'),
                  ),
                ],
              ),
            ),
          ),

        Expanded(
          child: st.messages.isEmpty
              ? _EmptyChatHero(
                  theme: t,
                  state: st,
                  accent: accent,
                  onPickSuggestion: (prompt) {
                    _inputCtrl.text = prompt;
                    _send();
                  },
                  onOpenVoice: widget.onSwitchToVoice,
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                  itemCount: st.messages.length,
                  itemBuilder: (context, index) {
                    final msg = st.messages[index];
                    return _MessageBubbleCard(
                      theme: t,
                      message: msg,
                      settings: st.settings,
                      accentColor: accent,
                      isLastMessage: index == st.messages.length - 1,
                      onCopy: () {
                        Clipboard.setData(ClipboardData(text: msg.content));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied to clipboard')),
                        );
                      },
                      onSpeak: () => ctrl.speakText(msg.content),
                      onRegenerate: () => ctrl.regenerateLastResponse(assistantMessageId: msg.id),
                      onEdit: () => _showEditMessageDialog(msg),
                      onConfirmStep: (step, approve) => ctrl.confirmAndRunToolStep(msg.id, step, approve),
                      onOpenAccessibility: () => ctrl.requestPermission('accessibility'),
                    );
                  },
                ),
        ),

        // Bottom Frosted Composer Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Capability Pills + Pending Attachments Preview
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _MiniTogglePill(
                      theme: t,
                      icon: Icons.public_rounded,
                      label: 'Web Search',
                      active: st.settings.webSearchEnabled,
                      onTap: () => ctrl.updateSettings(
                        st.settings.copyWith(webSearchEnabled: !st.settings.webSearchEnabled),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MiniTogglePill(
                      theme: t,
                      icon: Icons.bolt_rounded,
                      label: 'Device Control',
                      active: st.settings.deviceAutomationEnabled,
                      onTap: () => ctrl.updateSettings(
                        st.settings.copyWith(deviceAutomationEnabled: !st.settings.deviceAutomationEnabled),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MiniTogglePill(
                      theme: t,
                      icon: Icons.psychology_outlined,
                      label: 'Memory',
                      active: st.settings.memoryEnabled,
                      onTap: () => ctrl.updateSettings(
                        st.settings.copyWith(memoryEnabled: !st.settings.memoryEnabled),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MiniTogglePill(
                      theme: t,
                      icon: Icons.graphic_eq_rounded,
                      label: 'Voice Mode',
                      active: false,
                      onTap: widget.onSwitchToVoice,
                    ),
                  ],
                ),
              ),
              if (_pendingAttachments.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 54,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _pendingAttachments.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final att = _pendingAttachments[idx];
                      return AiGlassCard(
                        theme: t,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        borderRadius: 14,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (att.isImage)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  base64Decode(att.base64Data!),
                                  width: 36,
                                  height: 36,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Icon(Icons.description_outlined, color: t.accent, size: 22),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 120),
                              child: Text(
                                att.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: t.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(Icons.close_rounded, size: 16, color: t.textSecondary),
                              onPressed: () => setState(() => _pendingAttachments.removeAt(idx)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 8),
              AiGlassCard(
                theme: t,
                borderRadius: 28,
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: _attaching ? null : _showAttachPicker,
                      tooltip: 'Attach image or file',
                      icon: _attaching
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: t.accent),
                            )
                          : Icon(Icons.add_circle_outline_rounded, color: t.textPrimary),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: TextStyle(color: t.textPrimary, fontSize: 14.5),
                        decoration: InputDecoration(
                          hintText: 'Ask ${st.settings.assistantName} anything...',
                          hintStyle: TextStyle(color: t.textSecondary),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        widget.onSwitchToVoice();
                        ctrl.startVoiceListening();
                      },
                      tooltip: 'Speak in Live Voice',
                      icon: Icon(Icons.mic_none_rounded, color: t.textPrimary),
                    ),
                    const SizedBox(width: 2),
                    GestureDetector(
                      onTap: st.isGenerating ? ctrl.stopGeneration : _send,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: st.isGenerating
                                ? [const Color(0xFFFF4D6D), const Color(0xFFFF758F)]
                                : [t.userBubbleStart, t.userBubbleEnd],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: t.accent.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          st.isGenerating ? Icons.stop_rounded : Icons.arrow_upward_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyChatHero extends StatelessWidget {
  final AiThemeTokens theme;
  final AiAssistantState state;
  final Color accent;
  final ValueChanged<String> onPickSuggestion;
  final VoidCallback onOpenVoice;

  const _EmptyChatHero({
    required this.theme,
    required this.state,
    required this.accent,
    required this.onPickSuggestion,
    required this.onOpenVoice,
  });

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final suggestions = [
      (Icons.smart_display_rounded, 'YouTube + Search', 'YouTube kholo aur search mein Android apps type karo'),
      (Icons.lightbulb_outline_rounded, 'Find OSS Apps', 'Search KadakStore catalog for best open-source privacy apps'),
      (Icons.auto_fix_high_rounded, 'Explain & Code', 'Explain how Gemini & OpenAI streaming SSE works in Flutter'),
      (Icons.graphic_eq_rounded, 'Talk Live', '__OPEN_VOICE__'),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
      child: Column(
        children: [
          KadakAiCharacter(
            design: s.characterDesign,
            emotion: state.characterEmotion,
            animStyle: s.characterAnimStyle,
            appearance: s.characterAppearance,
            accentColor: accent,
            themeIsDark: theme.isDark,
            animationsEnabled: s.animationsEnabled,
            size: 164,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: theme.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: theme.accent.withValues(alpha: 0.35)),
            ),
            child: Text(
              '${s.assistantName} • ${state.characterEmotion.label}',
              style: TextStyle(color: theme.accent, fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Hello! How can I help you today?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Using ${state.activeProvider.name} (${state.activeProvider.selectedChatModel.isEmpty ? 'Select model' : state.activeProvider.selectedChatModel})',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: suggestions.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
            ),
            itemBuilder: (_, idx) {
              final item = suggestions[idx];
              return AiGlassCard(
                theme: theme,
                padding: const EdgeInsets.all(12),
                borderRadius: 18,
                onTap: () {
                  if (item.$3 == '__OPEN_VOICE__') {
                    onOpenVoice();
                  } else {
                    onPickSuggestion(item.$3);
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: theme.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.$1, size: 18, color: theme.accent),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: theme.textPrimary, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.$3 == '__OPEN_VOICE__' ? 'Start real-time voice orb' : item.$3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: theme.textSecondary, fontSize: 10.5),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MessageBubbleCard extends StatelessWidget {
  final AiThemeTokens theme;
  final AiChatMessage message;
  final AiAssistantSettings settings;
  final Color accentColor;
  final bool isLastMessage;
  final VoidCallback onCopy;
  final VoidCallback onSpeak;
  final VoidCallback onRegenerate;
  final VoidCallback onEdit;
  final void Function(AiToolExecutionStep step, bool approve) onConfirmStep;
  final VoidCallback onOpenAccessibility;

  const _MessageBubbleCard({
    required this.theme,
    required this.message,
    required this.settings,
    required this.accentColor,
    required this.isLastMessage,
    required this.onCopy,
    required this.onSpeak,
    required this.onRegenerate,
    required this.onEdit,
    required this.onConfirmStep,
    required this.onOpenAccessibility,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final timeStr = DateFormat('HH:mm').format(DateTime.fromMillisecondsSinceEpoch(message.createdAt));

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!isUser)
            Padding(
              padding: const EdgeInsets.only(bottom: 5, left: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KadakAiCharacter(
                    design: settings.characterDesign,
                    emotion: message.emotion,
                    appearance: settings.characterAppearance,
                    accentColor: accentColor,
                    themeIsDark: theme.isDark,
                    animationsEnabled: message.isStreaming && settings.animationsEnabled,
                    size: 28,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    settings.assistantName,
                    style: TextStyle(color: theme.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      message.emotion.label,
                      style: TextStyle(color: theme.accent, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (message.modelId != null && message.modelId!.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        message.modelId!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: theme.textSecondary, fontSize: 10.5),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          if (message.attachments.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: message.attachments.map((att) {
                  if (att.isImage) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        base64Decode(att.base64Data!),
                        width: 150,
                        height: 110,
                        fit: BoxFit.cover,
                      ),
                    );
                  }
                  return AiGlassCard(
                    theme: theme,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    borderRadius: 12,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.insert_drive_file_outlined, size: 16, color: theme.accent),
                        const SizedBox(width: 6),
                        Text(att.name, style: TextStyle(color: theme.textPrimary, fontSize: 12)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * (isUser ? 0.82 : 0.92)),
            child: isUser
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [theme.userBubbleStart, theme.userBubbleEnd],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                        bottomLeft: Radius.circular(20),
                        bottomRight: Radius.circular(6),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.userBubbleStart.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: AiMarkdownBody(content: message.content, theme: theme, isUser: true),
                  )
                : AiGlassCard(
                    theme: theme,
                    borderRadius: 20,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (message.toolSteps.isNotEmpty) ...[
                          for (final step in message.toolSteps)
                            _ToolStepCard(
                              theme: theme,
                              step: step,
                              onApprove: () => onConfirmStep(step, true),
                              onReject: () => onConfirmStep(step, false),
                              onOpenAccessibility: onOpenAccessibility,
                            ),
                          if (message.content.isNotEmpty) const SizedBox(height: 6),
                        ],
                        if (message.isStreaming && message.content.isEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2, color: theme.accent),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${settings.assistantName} is thinking...',
                                style: TextStyle(color: theme.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                              ),
                            ],
                          )
                        else if (message.content.isNotEmpty)
                          AiMarkdownBody(content: message.content, theme: theme),

                        if (message.errorMessage != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.redAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.redAccent.withValues(alpha: 0.45)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    message.errorMessage!,
                                    style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                                  ),
                                ),
                                TextButton(onPressed: onRegenerate, child: const Text('Retry')),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),

          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(timeStr, style: TextStyle(color: theme.textSecondary, fontSize: 10.5)),
              if (isUser) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: onEdit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Icon(Icons.edit_outlined, size: 14, color: theme.textSecondary),
                  ),
                ),
              ] else if (!message.isStreaming) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: onCopy,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Icon(Icons.copy_rounded, size: 14, color: theme.textSecondary),
                  ),
                ),
                InkWell(
                  onTap: onSpeak,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Icon(Icons.volume_up_outlined, size: 15, color: theme.textSecondary),
                  ),
                ),
                if (isLastMessage)
                  InkWell(
                    onTap: onRegenerate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Icon(Icons.refresh_rounded, size: 15, color: theme.textSecondary),
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ToolStepCard extends StatelessWidget {
  final AiThemeTokens theme;
  final AiToolExecutionStep step;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onOpenAccessibility;

  const _ToolStepCard({
    required this.theme,
    required this.step,
    required this.onApprove,
    required this.onReject,
    required this.onOpenAccessibility,
  });

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (step.status) {
      AiToolStepStatus.completed => (Icons.check_circle_rounded, const Color(0xFF2ED47A)),
      AiToolStepStatus.failed => (Icons.error_outline_rounded, Colors.redAccent),
      AiToolStepStatus.cancelled => (Icons.cancel_outlined, Colors.orangeAccent),
      AiToolStepStatus.awaitingConfirmation => (Icons.shield_outlined, Colors.amber),
      AiToolStepStatus.running => (Icons.sync_rounded, theme.accent),
      AiToolStepStatus.planned => (Icons.schedule_rounded, theme.textSecondary),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  step.description,
                  style: TextStyle(color: theme.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                step.status.name.toUpperCase(),
                style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          if (step.resultMessage != null && step.resultMessage!.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              step.resultMessage!,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
            ),
          ],
          if (step.status == AiToolStepStatus.awaitingConfirmation) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton.tonal(
                  onPressed: onApprove,
                  child: const Text('Approve & Run'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onReject,
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
          if (step.needsPermission) ...[
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: onOpenAccessibility,
              icon: const Icon(Icons.accessibility_new_rounded, size: 16),
              label: const Text('Open Accessibility Setup'),
            ),
          ],
        ],
      ),
    );
  }
}

class _AttachOptionTile extends StatelessWidget {
  final AiThemeTokens theme;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AttachOptionTile({
    required this.theme,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AiGlassCard(
      theme: theme,
      borderRadius: 18,
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, size: 28, color: theme.accent),
          const SizedBox(height: 6),
          Text(title, style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(color: theme.textSecondary, fontSize: 11)),
        ],
      ),
    );
  }
}

class _MiniTogglePill extends StatelessWidget {
  final AiThemeTokens theme;
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _MiniTogglePill({
    required this.theme,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? theme.accent.withValues(alpha: 0.22) : theme.cardBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? theme.accent : theme.cardBorder,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: active ? theme.accent : theme.textSecondary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: active ? theme.accent : theme.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showAiConversationsDrawer(BuildContext context, WidgetRef ref, AiThemeTokens theme) async {
  final searchCtrl = TextEditingController();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Consumer(
      builder: (context, ref, _) {
        final st = ref.watch(aiAssistantProvider);
        final ctrl = ref.read(aiAssistantProvider.notifier);
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (_, scrollController) => Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: AiGlassCard(
              theme: theme,
              borderRadius: 28,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'Conversations',
                        style: TextStyle(color: theme.textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: () async {
                          await ctrl.startNewConversation();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('New Chat'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: searchCtrl,
                    onChanged: ctrl.searchConversations,
                    style: TextStyle(color: theme.textPrimary, fontSize: 13.5),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded, color: theme.textSecondary),
                      hintText: 'Search conversation history...',
                      hintStyle: TextStyle(color: theme.textSecondary),
                      filled: true,
                      fillColor: theme.cardBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: theme.cardBorder),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: st.conversations.isEmpty
                        ? Center(
                            child: Text(
                              'No saved chats yet.',
                              style: TextStyle(color: theme.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: st.conversations.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final c = st.conversations[idx];
                              final selected = c.id == st.activeConversationId;
                              return AiGlassCard(
                                theme: theme,
                                borderRadius: 16,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                borderColorOverride: selected ? theme.accent : null,
                                onTap: () async {
                                  await ctrl.selectConversation(c.id);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                                child: Row(
                                  children: [
                                    Icon(
                                      c.pinned ? Icons.push_pin_rounded : Icons.chat_bubble_outline_rounded,
                                      size: 18,
                                      color: c.pinned ? theme.accent : theme.textSecondary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            c.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: theme.textPrimary,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          if (c.lastPreview.isNotEmpty)
                                            Text(
                                              c.lastPreview,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                                            ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      icon: Icon(Icons.more_vert_rounded, size: 18, color: theme.textSecondary),
                                      onSelected: (act) async {
                                        if (act == 'pin') {
                                          await ctrl.togglePinConversation(c.id);
                                        } else if (act == 'export') {
                                          await ctrl.selectConversation(c.id);
                                          final md = ctrl.exportConversationMarkdown(c.id);
                                          await Share.share(md, subject: c.title);
                                        } else if (act == 'rename') {
                                          final rCtrl = TextEditingController(text: c.title);
                                          final res = await showDialog<String>(
                                            context: context,
                                            builder: (dCtx) => AlertDialog(
                                              title: const Text('Rename Chat'),
                                              content: TextField(controller: rCtrl),
                                              actions: [
                                                TextButton(
                                                  onPressed: () => Navigator.pop(dCtx),
                                                  child: const Text('Cancel'),
                                                ),
                                                FilledButton(
                                                  onPressed: () => Navigator.pop(dCtx, rCtrl.text),
                                                  child: const Text('Save'),
                                                ),
                                              ],
                                            ),
                                          );
                                          if (res != null) await ctrl.renameConversation(c.id, res);
                                        } else if (act == 'delete') {
                                          await ctrl.deleteConversation(c.id);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        PopupMenuItem(
                                          value: 'pin',
                                          child: Text(c.pinned ? 'Unpin' : 'Pin chat'),
                                        ),
                                        const PopupMenuItem(value: 'rename', child: Text('Rename')),
                                        const PopupMenuItem(value: 'export', child: Text('Export Markdown')),
                                        const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
