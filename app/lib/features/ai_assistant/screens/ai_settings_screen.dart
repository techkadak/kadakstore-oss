// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/ai_models.dart';
import '../providers/ai_assistant_provider.dart';
import '../services/riddhi_diagnostics_service.dart';
import '../theme/ai_theme.dart';
import '../widgets/ai_character_widget.dart';
import '../widgets/riddhi_floating_activation_view.dart';

class AiSettingsScreen extends ConsumerStatefulWidget {
  const AiSettingsScreen({super.key});

  @override
  ConsumerState<AiSettingsScreen> createState() => _AiSettingsScreenState();
}

class _AiSettingsScreenState extends ConsumerState<AiSettingsScreen> {
  AiEmotion _previewEmotion = AiEmotion.happy;

  Future<void> _showAddOrEditMemoryDialog({AiMemoryItem? existing}) async {
    final ctrl = TextEditingController(text: existing?.content ?? '');
    var category = existing?.category ?? 'preference';
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Add Assistant Memory' : 'Edit Memory'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'preference', child: Text('Preference')),
                  DropdownMenuItem(value: 'language', child: Text('Language Style')),
                  DropdownMenuItem(value: 'command', child: Text('Command Habit')),
                  DropdownMenuItem(value: 'instruction', child: Text('Saved Instruction')),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => category = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Fact or Preference',
                  hintText: 'e.g. Reply in friendly Hinglish unless I ask for English.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved == true && ctrl.text.trim().isNotEmpty) {
      final notifier = ref.read(aiAssistantProvider.notifier);
      if (existing == null) {
        await notifier.addMemory(ctrl.text.trim(), category: category);
      } else {
        await notifier.editMemory(existing.id, ctrl.text.trim());
      }
    }
  }

  Future<void> _editNameAndSystemPrompt() async {
    final s = ref.read(aiAssistantProvider).settings;
    final nameCtrl = TextEditingController(text: s.assistantName);
    final promptCtrl = TextEditingController(text: s.customSystemPrompt);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assistant Identity & Prompt'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Assistant Wake Name', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: promptCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Custom System Prompt',
                hintText: 'Optional rules or personality instructions...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(aiAssistantProvider.notifier).updateSettings(
            s.copyWith(
              assistantName: nameCtrl.text.trim().isEmpty ? 'Riddhi' : nameCtrl.text.trim(),
              customSystemPrompt: promptCtrl.text.trim(),
            ),
          );
    }
  }

  Future<void> _editWakePhrases() async {
    final s = ref.read(aiAssistantProvider).settings;
    final ctrl = TextEditingController(text: s.wakePhrases.join(', '));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hey Riddhi Wake Phrases'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter comma-separated wake phrases for on-device Sherpa-ONNX keyword detection:',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Wake Phrases',
                hintText: 'Hey Riddhi, Hi Riddhi, Riddhi',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Apply')),
        ],
      ),
    );
    if (ok == true) {
      final list = ctrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (list.isNotEmpty) {
        await ref.read(aiAssistantProvider.notifier).updateSettings(
              s.copyWith(wakePhrases: list),
            );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(aiAssistantProvider);
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final s = st.settings;
    final theme = AiThemeTokens.resolve(s.theme);
    final accent = kCharacterAccentColors[s.characterColorIndex.clamp(0, kCharacterAccentColors.length - 1)];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AiThemeBackdrop(
        theme: theme,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary),
                    ),
                    Expanded(
                      child: Text(
                        'AI Assistant Settings',
                        style: TextStyle(color: theme.textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    // 1. Shortcuts to Provider Manager & Permissions
                    Row(
                      children: [
                        Expanded(
                          child: AiGlassCard(
                            theme: theme,
                            onTap: () => context.push('/ai/providers'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.hub_outlined, color: theme.accent),
                                const SizedBox(height: 6),
                                Text(
                                  'AI Providers',
                                  style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  st.activeProvider.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AiGlassCard(
                            theme: theme,
                            onTap: () => context.push('/ai/permissions'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.security_rounded, color: theme.accent),
                                const SizedBox(height: 6),
                                Text(
                                  'Permissions & Shizuku',
                                  style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w800),
                                ),
                                Text(
                                  'A11y: ${st.permissions.accessibility ? 'On' : 'Off'} • Shizuku: ${st.permissions.shizuku.authorized ? 'Yes' : 'No'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: theme.textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: 'AI Themes (8 Premium Presets)'),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: AiThemePreset.values.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 2.35,
                      ),
                      itemBuilder: (_, idx) {
                        final preset = AiThemePreset.values[idx];
                        final preview = AiThemeTokens.resolve(preset);
                        final selected = s.theme == preset;
                        return GestureDetector(
                          onTap: () => ctrl.updateSettings(s.copyWith(theme: preset)),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [preview.bgTop, preview.bgBottom]),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected ? theme.accent : preview.cardBorder,
                                width: selected ? 2.2 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [preview.accent, preview.accentAlt],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    preset.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: preview.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: '3D Character & Emotion Studio'),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              KadakAiCharacter(
                                design: s.characterDesign,
                                emotion: _previewEmotion,
                                animStyle: s.characterAnimStyle,
                                appearance: s.characterAppearance,
                                accentColor: accent,
                                themeIsDark: theme.isDark,
                                animationsEnabled: s.animationsEnabled,
                                size: 112,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.characterDesign.label,
                                      style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w800, fontSize: 15),
                                    ),
                                    Text(
                                      'Preview Emotion: ${_previewEmotion.label}',
                                      style: TextStyle(color: theme.accent, fontWeight: FontWeight.w700, fontSize: 12),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      children: List.generate(kCharacterAccentColors.length, (i) {
                                        final c = kCharacterAccentColors[i];
                                        return GestureDetector(
                                          onTap: () => ctrl.updateSettings(s.copyWith(characterColorIndex: i)),
                                          child: Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              color: c,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: s.characterColorIndex == i ? Colors.white : Colors.transparent,
                                                width: 2.2,
                                              ),
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<AiCharacterDesign>(
                            initialValue: s.characterDesign,
                            decoration: const InputDecoration(labelText: 'Robot Design', border: OutlineInputBorder()),
                            items: AiCharacterDesign.values
                                .map((d) => DropdownMenuItem(value: d, child: Text('${d.label} — ${d.subtitle}')))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) ctrl.updateSettings(s.copyWith(characterDesign: v));
                            },
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<AiCharacterAnimStyle>(
                                  initialValue: s.characterAnimStyle,
                                  decoration: const InputDecoration(labelText: 'Animation Style', border: OutlineInputBorder()),
                                  items: AiCharacterAnimStyle.values
                                      .map((a) => DropdownMenuItem(value: a, child: Text(a.label)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) ctrl.updateSettings(s.copyWith(characterAnimStyle: v));
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: DropdownButtonFormField<AiCharacterAppearance>(
                                  initialValue: s.characterAppearance,
                                  decoration: const InputDecoration(labelText: 'Appearance', border: OutlineInputBorder()),
                                  items: AiCharacterAppearance.values
                                      .map((a) => DropdownMenuItem(value: a, child: Text(a.label)))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) ctrl.updateSettings(s.copyWith(characterAppearance: v));
                                  },
                                ),
                              ),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Enable Character Animations', style: TextStyle(color: theme.textPrimary)),
                            value: s.animationsEnabled,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(animationsEnabled: v)),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Test Emotional Expressions (14 States):',
                              style: TextStyle(color: theme.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: AiEmotion.values.map((em) {
                              return ChoiceChip(
                                label: Text(em.label, style: const TextStyle(fontSize: 10.5)),
                                selected: _previewEmotion == em,
                                onSelected: (_) => setState(() => _previewEmotion = em),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: 'Human Voice Studio & Speech Engine'),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.graphic_eq_rounded, color: theme.accent),
                            title: Text('Human Voice Studio & Offline Packs', style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700)),
                            subtitle: Text(
                              'Kokoro-82M, Piper Hindi/English & Free Edge Neural (${st.installedVoicePacks.length} packs installed)',
                              style: TextStyle(color: theme.textSecondary, fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => context.push('/ai/voice-packs'),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<RiddhiVoiceEnginePreference>(
                            initialValue: s.voiceEnginePreference,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Preferred Speech Engine', border: OutlineInputBorder()),
                            items: RiddhiVoiceEnginePreference.values
                                .map((v) => DropdownMenuItem(
                                      value: v,
                                      child: Text(v.label, overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) ctrl.updateSettings(s.copyWith(voiceEnginePreference: v));
                            },
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<RiddhiResponseStyle>(
                            initialValue: s.responseStyle,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Riddhi Response Style', border: OutlineInputBorder()),
                            items: RiddhiResponseStyle.values
                                .map((r) => DropdownMenuItem(
                                      value: r,
                                      child: Text('${r.label} — ${r.subtitle}', overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) ctrl.updateSettings(s.copyWith(responseStyle: v));
                            },
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue: s.speechLanguage,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Speech Language', border: OutlineInputBorder()),
                            items: const [
                              DropdownMenuItem(value: 'auto', child: Text('Auto Detect (Hinglish / Multi)', overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(value: 'hi-IN', child: Text('Hindi / Hinglish (hi-IN)', overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(value: 'en-IN', child: Text('English India (en-IN)', overflow: TextOverflow.ellipsis)),
                              DropdownMenuItem(value: 'en-US', child: Text('English US (en-US)', overflow: TextOverflow.ellipsis)),
                            ],
                            onChanged: (v) {
                              if (v != null) ctrl.updateSettings(s.copyWith(speechLanguage: v));
                            },
                          ),
                          if (st.availableVoices.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: st.availableVoices.any((v) => v.name == s.selectedVoiceName)
                                  ? s.selectedVoiceName
                                  : null,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Android System Fallback Voice', border: OutlineInputBorder()),
                              items: st.availableVoices
                                  .map((v) => DropdownMenuItem(
                                        value: v.name,
                                        child: Text('${v.language} (${v.locale}) — ${v.name}', overflow: TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                              onChanged: (v) => ctrl.updateSettings(s.copyWith(selectedVoiceName: () => v)),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text('Speech Speed: ${s.speechRate.toStringAsFixed(2)}x', style: TextStyle(color: theme.textPrimary)),
                              Expanded(
                                child: Slider(
                                  min: 0.6,
                                  max: 1.8,
                                  divisions: 12,
                                  value: s.speechRate,
                                  onChanged: (v) => ctrl.updateSettings(s.copyWith(speechRate: v)),
                                ),
                              ),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Auto-Speak Replies in Live Voice', style: TextStyle(color: theme.textPrimary)),
                            value: s.autoSpeakVoiceReplies,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(autoSpeakVoiceReplies: v)),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Background Voice Session Notification', style: TextStyle(color: theme.textPrimary)),
                            subtitle: Text('Starts persistent foreground session with Stop control', style: TextStyle(color: theme.textSecondary, fontSize: 11.5)),
                            value: s.backgroundVoiceEnabled,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(backgroundVoiceEnabled: v)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: 'Wake Word ("Hey Riddhi") & Default Assistant'),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.assistant_rounded, color: theme.accent),
                            title: Text(
                              st.permissions.defaultAssistant ? 'Riddhi is Default Assistant' : 'Set Riddhi as Default Phone Assistant',
                              style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              st.permissions.defaultAssistant
                                  ? 'VoiceInteractionService registered — power-hold / corner swipe ready where OEM supports it.'
                                  : 'Open Android Digital Assistant Role prompt to replace Google Assistant / Gemini.',
                              style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                            ),
                            trailing: OutlinedButton(
                              onPressed: () => ctrl.requestPermission('assistant_role'),
                              child: Text(st.permissions.defaultAssistant ? 'Active' : 'Set Now'),
                            ),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Enable "Hey Riddhi" On-Device Wake Word', style: TextStyle(color: theme.textPrimary)),
                            subtitle: Text(st.wakeStatus.summary, style: TextStyle(color: theme.textSecondary, fontSize: 11.5)),
                            value: s.wakeWordEnabled,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(wakeWordEnabled: v)),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Active Wake Phrases', style: TextStyle(color: theme.textPrimary)),
                            subtitle: Text(s.wakePhrases.join(' • '), style: TextStyle(color: theme.textSecondary, fontSize: 12)),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: _editWakePhrases,
                          ),
                          Row(
                            children: [
                              Text('Sensitivity: ${(s.wakeSensitivity * 100).round()}%', style: TextStyle(color: theme.textPrimary)),
                              Expanded(
                                child: Slider(
                                  min: 0.15,
                                  max: 0.85,
                                  divisions: 14,
                                  value: s.wakeSensitivity,
                                  onChanged: (v) => ctrl.updateSettings(s.copyWith(wakeSensitivity: v)),
                                ),
                              ),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Play Subtle Activation Chime', style: TextStyle(color: theme.textPrimary)),
                            value: s.wakeActivationChime,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(wakeActivationChime: v)),
                          ),
                          Text(
                            'Android transparency: Third-party apps cannot guarantee hardware-offloaded always-on listening across every screen-off OEM policy. When active, Riddhi uses a visible foreground microphone notification.',
                            style: TextStyle(color: theme.textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: 'Floating Activation Animation (10 Variants)'),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RiddhiFloatingVariantPickerGrid(
                            theme: theme,
                            selected: s.floatingVariant,
                            onSelected: (v) => ctrl.updateSettings(s.copyWith(floatingVariant: v)),
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Show Floating Assistant Orb Over Apps', style: TextStyle(color: theme.textPrimary)),
                            subtitle: Text(
                              st.permissions.overlay
                                  ? 'Draggable bubble launches Live Voice or Chat anytime'
                                  : 'Tap to grant Display Over Other Apps permission first',
                              style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                            ),
                            value: s.floatingOverlayEnabled,
                            onChanged: (v) async {
                              if (v && !st.permissions.overlay) {
                                final ok = await ctrl.requestPermission('overlay');
                                if (!ok) return;
                              }
                              await ctrl.updateSettings(s.copyWith(floatingOverlayEnabled: v));
                            },
                          ),
                          Row(
                            children: [
                              Text('Glow ${(s.floatingGlowIntensity * 100).round()}%', style: TextStyle(color: theme.textPrimary, fontSize: 12)),
                              Expanded(
                                child: Slider(
                                  min: 0.2,
                                  max: 1.0,
                                  value: s.floatingGlowIntensity,
                                  onChanged: (v) => ctrl.updateSettings(s.copyWith(floatingGlowIntensity: v)),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text('Speed ${s.floatingAnimSpeed.toStringAsFixed(1)}x', style: TextStyle(color: theme.textPrimary, fontSize: 12)),
                              Expanded(
                                child: Slider(
                                  min: 0.6,
                                  max: 1.8,
                                  value: s.floatingAnimSpeed,
                                  onChanged: (v) => ctrl.updateSettings(s.copyWith(floatingAnimSpeed: v)),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text('Opacity ${(s.floatingTransparency * 100).round()}%', style: TextStyle(color: theme.textPrimary, fontSize: 12)),
                              Expanded(
                                child: Slider(
                                  min: 0.45,
                                  max: 1.0,
                                  value: s.floatingTransparency,
                                  onChanged: (v) => ctrl.updateSettings(s.copyWith(floatingTransparency: v)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: 'Device Automation, Identity & Safety'),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        children: [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Wake Name & System Prompt', style: TextStyle(color: theme.textPrimary)),
                            subtitle: Text('Current name: ${s.assistantName}', style: TextStyle(color: theme.textSecondary)),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: _editNameAndSystemPrompt,
                          ),
                          DropdownButtonFormField<AiAssistantSection>(
                            initialValue: s.defaultSection,
                            decoration: const InputDecoration(labelText: 'Default Assistant Mode', border: OutlineInputBorder()),
                            items: AiAssistantSection.values
                                .map((m) => DropdownMenuItem(value: m, child: Text(m.label)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) ctrl.updateSettings(s.copyWith(defaultSection: v));
                            },
                          ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Voice & Tool Device Automation', style: TextStyle(color: theme.textPrimary)),
                            value: s.deviceAutomationEnabled,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(deviceAutomationEnabled: v)),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Confirm Sensitive Actions Before Running', style: TextStyle(color: theme.textPrimary)),
                            value: s.confirmSensitiveActions,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(confirmSensitiveActions: v)),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Allow Explicit "Read Screen" Requests', style: TextStyle(color: theme.textPrimary)),
                            subtitle: Text('Requires Accessibility enabled; never runs silently', style: TextStyle(color: theme.textSecondary, fontSize: 11.5)),
                            value: s.screenReadAllowed,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(screenReadAllowed: v)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _SectionHeading(theme: theme, title: 'Assistant Memory (${st.memories.length})')),
                        TextButton.icon(
                          onPressed: () => _showAddOrEditMemoryDialog(),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add Fact'),
                        ),
                      ],
                    ),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Use Approved Memory in Chats', style: TextStyle(color: theme.textPrimary)),
                            value: s.memoryEnabled,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(memoryEnabled: v)),
                          ),
                          if (st.memories.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text('No saved memories yet. Tap "Add Fact" to teach your preferences.', style: TextStyle(color: theme.textSecondary, fontSize: 12)),
                            )
                          else
                            for (final mem in st.memories)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Switch(
                                  value: mem.enabled,
                                  onChanged: (v) => ctrl.toggleMemory(mem.id, v),
                                ),
                                title: Text(mem.content, style: TextStyle(color: theme.textPrimary, fontSize: 13)),
                                subtitle: Text(mem.category, style: TextStyle(color: theme.textSecondary, fontSize: 11)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      onPressed: () => _showAddOrEditMemoryDialog(existing: mem),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                                      onPressed: () => ctrl.deleteMemory(mem.id),
                                    ),
                                  ],
                                ),
                              ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: 'Automation Action History & Privacy'),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (st.actionLogs.isEmpty)
                            Text('No device automation tasks executed yet.', style: TextStyle(color: theme.textSecondary, fontSize: 12.5))
                          else
                            for (final log in st.actionLogs.take(6))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    Icon(
                                      log.status == 'completed' ? Icons.check_circle_outline : Icons.info_outline,
                                      size: 16,
                                      color: log.status == 'completed' ? const Color(0xFF2ED47A) : Colors.amber,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        log.commandText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(color: theme.textPrimary, fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: st.actionLogs.isEmpty ? null : ctrl.clearActionHistory,
                                icon: const Icon(Icons.history_toggle_off_rounded, size: 16),
                                label: const Text('Clear Action Log'),
                              ),
                              OutlinedButton.icon(
                                onPressed: st.conversations.isEmpty ? null : ctrl.clearAllChats,
                                icon: const Icon(Icons.delete_sweep_outlined, size: 16, color: Colors.redAccent),
                                label: const Text('Clear All Chats', style: TextStyle(color: Colors.redAccent)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: 'Firebase Cloud Sync (Zero API Secrets)'),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('Sync Preferences & Memory to Account', style: TextStyle(color: theme.textPrimary)),
                            subtitle: Text(
                              'Syncs theme, voice settings, memories, and thread titles to Firestore. API keys NEVER leave encrypted device storage.',
                              style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                            ),
                            value: s.firebaseCloudSyncEnabled,
                            onChanged: (v) => ctrl.updateSettings(s.copyWith(firebaseCloudSyncEnabled: v)),
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: ctrl.syncCloudNow,
                                icon: const Icon(Icons.cloud_upload_outlined, size: 16),
                                label: const Text('Sync Now'),
                              ),
                              OutlinedButton.icon(
                                onPressed: ctrl.pullCloudConfigAndMemories,
                                icon: const Icon(Icons.cloud_download_outlined, size: 16),
                                label: const Text('Pull from Account'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                    _SectionHeading(theme: theme, title: 'Riddhi Diagnostics Log (Redacted)'),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (RiddhiDiagnosticsService.entries.isEmpty)
                            Text('No recent diagnostic events.', style: TextStyle(color: theme.textSecondary, fontSize: 12))
                          else
                            for (final d in RiddhiDiagnosticsService.entries.toList().reversed.take(6))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  d.formatLine(),
                                  style: TextStyle(
                                    color: d.severity == RiddhiLogSeverity.error
                                        ? Colors.redAccent
                                        : d.severity == RiddhiLogSeverity.warn
                                            ? Colors.amber
                                            : theme.textSecondary,
                                    fontSize: 11,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  final report = RiddhiDiagnosticsService.buildExportText(
                                    activeProvider: st.activeProvider.name,
                                    activeModel: st.activeProvider.selectedChatModel,
                                    voiceEngineLabel: st.activeVoiceEngineLabel,
                                    wakeStatus: st.wakeStatus.summary,
                                    assistantRoleStatus: st.permissions.defaultAssistant ? 'Default Assistant' : 'Not Default',
                                  );
                                  Clipboard.setData(ClipboardData(text: report));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Copied redacted Riddhi diagnostics report')),
                                  );
                                },
                                icon: const Icon(Icons.copy_all_rounded, size: 16),
                                label: const Text('Copy Diagnostics'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  RiddhiDiagnosticsService.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.clear_all_rounded, size: 16),
                                label: const Text('Clear Logs'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final AiThemeTokens theme;
  final String title;
  const _SectionHeading({required this.theme, required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(color: theme.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w800),
    );
  }
}
