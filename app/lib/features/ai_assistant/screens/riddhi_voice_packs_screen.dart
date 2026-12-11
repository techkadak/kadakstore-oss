// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ai_models.dart';
import '../providers/ai_assistant_provider.dart';
import '../services/riddhi_voice_pack_service.dart';
import '../theme/ai_theme.dart';

class RiddhiVoicePacksScreen extends ConsumerWidget {
  const RiddhiVoicePacksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(aiAssistantProvider);
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final s = st.settings;
    final theme = AiThemeTokens.resolve(s.theme);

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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Riddhi Human Voice Studio',
                            style: TextStyle(color: theme.textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Free Open-Source Offline Neural & Edge Voices (Zero API Key)',
                            style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: ctrl.testVoiceSpeaker,
                      tooltip: 'Test Selected Voice',
                      icon: Icon(Icons.volume_up_rounded, color: theme.accent),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
                  children: [
                    AiGlassCard(
                      theme: theme,
                      borderColorOverride: theme.accent.withValues(alpha: 0.45),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Speech Engine Priority',
                            style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<RiddhiVoiceEnginePreference>(
                            initialValue: s.voiceEnginePreference,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Preferred Speech Synthesizer',
                              border: OutlineInputBorder(),
                            ),
                            items: RiddhiVoiceEnginePreference.values
                                .map((e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e.label, overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) ctrl.updateSettings(s.copyWith(voiceEnginePreference: v));
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Active last speaker: ${st.activeVoiceEngineLabel}',
                            style: TextStyle(color: theme.accent, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Free Online Neural Voices (Edge Neural)',
                      style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: RiddhiEdgeVoicePreset.presets.any((p) => p.shortName == s.edgeVoiceId)
                                ? s.edgeVoiceId
                                : RiddhiEdgeVoicePreset.presets.first.shortName,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Edge Human Neural Persona',
                              border: OutlineInputBorder(),
                            ),
                            items: RiddhiEdgeVoicePreset.presets
                                .map((p) => DropdownMenuItem(
                                      value: p.shortName,
                                      child: Text('${p.label} • ${p.gender}', overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) ctrl.updateSettings(s.copyWith(edgeVoiceId: v));
                            },
                          ),
                          const SizedBox(height: 10),
                          FilledButton.tonalIcon(
                            onPressed: ctrl.testVoiceSpeaker,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Speak Sample with Current Settings'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Downloadable Offline Neural Models (Sherpa-ONNX)',
                      style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Runs 100% locally on your phone CPU with realistic human breathing & tone — works offline anytime.',
                      style: TextStyle(color: theme.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    for (final pack in RiddhiVoicePack.catalog)
                      _VoicePackCard(
                        pack: pack,
                        installed: st.installedVoicePacks[pack.id],
                        progress: st.packProgress[pack.id],
                        selectedPackId: s.selectedVoicePackId,
                        selectedKokoroSpeakerId: s.selectedKokoroSpeakerId,
                        theme: theme,
                        onDownload: () => ctrl.installVoicePack(pack),
                        onCancel: () => ctrl.cancelVoicePackDownload(pack.id),
                        onDelete: () => ctrl.deleteVoicePack(pack.id),
                        onSelectDefault: pack.type == RiddhiVoicePackType.wakeWord
                            ? null
                            : () => ctrl.updateSettings(s.copyWith(selectedVoicePackId: () => pack.id)),
                        onPickSpeaker: pack.type == RiddhiVoicePackType.kokoro
                            ? (sid) => ctrl.updateSettings(s.copyWith(
                                  selectedVoicePackId: () => pack.id,
                                  selectedKokoroSpeakerId: sid,
                                ))
                            : null,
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

class _VoicePackCard extends StatelessWidget {
  final RiddhiVoicePack pack;
  final RiddhiInstalledPack? installed;
  final RiddhiVoicePackProgress? progress;
  final String? selectedPackId;
  final int selectedKokoroSpeakerId;
  final AiThemeTokens theme;
  final VoidCallback onDownload;
  final VoidCallback onCancel;
  final VoidCallback onDelete;
  final VoidCallback? onSelectDefault;
  final ValueChanged<int>? onPickSpeaker;

  const _VoicePackCard({
    required this.pack,
    required this.installed,
    required this.progress,
    required this.selectedPackId,
    required this.selectedKokoroSpeakerId,
    required this.theme,
    required this.onDownload,
    required this.onCancel,
    required this.onDelete,
    required this.onSelectDefault,
    required this.onPickSpeaker,
  });

  @override
  Widget build(BuildContext context) {
    final isInstalled = installed != null;
    final isBusy = progress != null &&
        (progress!.stage == 'downloading' ||
            progress!.stage == 'extracting' ||
            progress!.stage == 'verifying');
    final isSelected = selectedPackId == pack.id;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AiGlassCard(
        theme: theme,
        borderColorOverride: isSelected ? theme.accent : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  pack.type == RiddhiVoicePackType.wakeWord
                      ? Icons.hearing_rounded
                      : Icons.record_voice_over_rounded,
                  color: theme.accent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pack.name,
                    style: TextStyle(color: theme.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (isInstalled ? const Color(0xFF2ED47A) : theme.accent).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isInstalled ? 'Installed' : pack.badge,
                    style: TextStyle(
                      color: isInstalled ? const Color(0xFF2ED47A) : theme.accent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(pack.description, style: TextStyle(color: theme.textSecondary, fontSize: 12)),
            if (isBusy) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: progress!.progress > 0 ? progress!.progress : null),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${progress!.stage.toUpperCase()} • ${(progress!.progress * 100).round()}%',
                      style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                    ),
                  ),
                  TextButton(onPressed: onCancel, child: const Text('Cancel')),
                ],
              ),
            ] else if (progress?.stage == 'error') ...[
              const SizedBox(height: 6),
              Text(
                progress!.errorMessage ?? 'Install failed',
                style: const TextStyle(color: Colors.redAccent, fontSize: 11.5),
              ),
            ],
            if (isInstalled && onPickSpeaker != null) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: pack.speakerLabels.containsKey(selectedKokoroSpeakerId)
                    ? selectedKokoroSpeakerId
                    : pack.defaultSpeakerId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Kokoro Speaker Voice',
                  border: OutlineInputBorder(),
                ),
                items: pack.speakerLabels.entries
                    .map((e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) onPickSpeaker!(v);
                },
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (!isInstalled && !isBusy)
                  FilledButton.icon(
                    onPressed: onDownload,
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: Text('Download (~${pack.approxSizeMb} MB)'),
                  ),
                if (isInstalled && onSelectDefault != null)
                  isSelected
                      ? FilledButton.tonalIcon(
                          onPressed: null,
                          icon: const Icon(Icons.check_circle_rounded, size: 16),
                          label: const Text('Active Offline Voice'),
                        )
                      : OutlinedButton.icon(
                          onPressed: onSelectDefault,
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('Use This Voice'),
                        ),
                if (isInstalled)
                  OutlinedButton.icon(
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.redAccent),
                    label: const Text('Remove', style: TextStyle(color: Colors.redAccent)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
