// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/ai_assistant_provider.dart';
import '../theme/ai_theme.dart';

class AiPermissionsScreen extends ConsumerStatefulWidget {
  const AiPermissionsScreen({super.key});

  @override
  ConsumerState<AiPermissionsScreen> createState() => _AiPermissionsScreenState();
}

class _AiPermissionsScreenState extends ConsumerState<AiPermissionsScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(aiAssistantProvider.notifier).refreshPermissionsAndVoices();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(aiAssistantProvider.notifier).refreshPermissionsAndVoices();
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(aiAssistantProvider);
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final theme = AiThemeTokens.resolve(st.settings.theme);
    final p = st.permissions;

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
                            'Permissions & Integrations',
                            style: TextStyle(color: theme.textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Android ${p.release} (API ${p.sdkInt}) • Scoped & User-Authorized',
                            style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: ctrl.refreshPermissionsAndVoices,
                      icon: Icon(Icons.refresh_rounded, color: theme.accent),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  children: [
                    AiGlassCard(
                      theme: theme,
                      borderColorOverride: theme.accent.withValues(alpha: 0.38),
                      child: Row(
                        children: [
                          Icon(Icons.verified_user_outlined, color: theme.accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'KadakStore never bypasses Android protections, never silently captures your screen/mic, and adapts runtime prompts for Android 13–16.',
                              style: TextStyle(color: theme.textSecondary, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 0. Android Default Digital Assistant (VoiceInteractionService + RoleManager)
                    AiGlassCard(
                      theme: theme,
                      borderColorOverride: p.defaultAssistant ? const Color(0xFF2ED47A).withValues(alpha: 0.45) : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.assistant_rounded, color: theme.accent, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Default Digital Assistant (JARVIS)',
                                  style: TextStyle(color: theme.textPrimary, fontSize: 15, fontWeight: FontWeight.w800),
                                ),
                              ),
                              _StatusChip(
                                label: p.defaultAssistant ? 'Default Set' : 'Not Default',
                                ok: p.defaultAssistant,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Registers Riddhi AI via Android VoiceInteractionService & RoleManager so corner-swipe or power-button hold gestures invoke Riddhi directly across the OS.',
                            style: TextStyle(color: theme.textSecondary, fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _MiniStatusTag(
                                label: 'VoiceInteraction: ${p.voiceInteractionServiceReady ? 'Ready' : 'Standby'}',
                                theme: theme,
                              ),
                              _MiniStatusTag(
                                label: 'Role Active: ${p.defaultAssistant ? 'Yes' : 'No'}',
                                theme: theme,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () => ctrl.requestPermission('assistant_role'),
                                icon: const Icon(Icons.bolt_rounded, size: 16),
                                label: Text(p.defaultAssistant ? 'Default Assistant Ready' : 'Set as Default Assistant'),
                              ),
                              OutlinedButton(
                                onPressed: () => ctrl.requestPermission('assistant_settings'),
                                child: const Text('System Assist Settings'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 0b. System Floating Overlay Permission
                    _PermissionCard(
                      theme: theme,
                      icon: Icons.picture_in_picture_alt_rounded,
                      title: 'Floating Assistant Overlay (Draw Over Apps)',
                      statusLabel: p.overlay ? (p.overlayRunning ? 'Granted & Active' : 'Granted') : 'Disabled',
                      granted: p.overlay,
                      description:
                          'Allows Riddhi\'s floating orb/pill to appear above other apps for quick voice activation and drag-to-reposition controls.',
                      actionLabel: p.overlay ? 'Manage Overlay' : 'Allow Display Over Apps',
                      onAction: () => ctrl.requestPermission('overlay'),
                    ),

                    // 1. Accessibility Service
                    _PermissionCard(
                      theme: theme,
                      icon: Icons.accessibility_new_rounded,
                      title: 'Accessibility Service',
                      statusLabel: p.accessibility ? 'Enabled' : 'Disabled',
                      granted: p.accessibility,
                      description:
                          'Enables voice-triggered scrolling, tapping UI elements, Back/Home navigation, and typing search queries in other apps. Active only when you invoke a command.',
                      actionLabel: p.accessibility ? 'Accessibility Settings' : 'Enable Accessibility',
                      onAction: () => ctrl.requestPermission('accessibility'),
                    ),

                    // 2. Shizuku Integration
                    AiGlassCard(
                      theme: theme,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.terminal_rounded, color: theme.accent, size: 22),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Shizuku Privileged API',
                                  style: TextStyle(color: theme.textPrimary, fontSize: 15, fontWeight: FontWeight.w800),
                                ),
                              ),
                              _StatusChip(
                                label: p.shizuku.authorized
                                    ? 'Authorized'
                                    : p.shizuku.running
                                        ? 'Running'
                                        : p.shizuku.installed
                                            ? 'Stopped'
                                            : 'Not Installed',
                                ok: p.shizuku.authorized,
                                warn: p.shizuku.installed && !p.shizuku.authorized,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Uses official dev.rikka.shizuku binder APIs. Useful for silent APK installation and advanced system utilities once you start Shizuku via Wireless Debugging/ADB and authorize KadakStore.',
                            style: TextStyle(color: theme.textSecondary, fontSize: 12),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _MiniStatusTag(label: 'Installed: ${p.shizuku.installed ? 'Yes' : 'No'}', theme: theme),
                              _MiniStatusTag(label: 'Binder Running: ${p.shizuku.running ? 'Yes' : 'No'}', theme: theme),
                              _MiniStatusTag(label: 'Authorized: ${p.shizuku.authorized ? 'Yes' : 'No'}', theme: theme),
                              if (p.shizuku.version > 0)
                                _MiniStatusTag(label: 'API v${p.shizuku.version}', theme: theme),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: p.shizuku.running ? ctrl.requestShizukuPermission : null,
                                icon: const Icon(Icons.key_rounded, size: 16),
                                label: const Text('Authorize Shizuku'),
                              ),
                              if (p.shizuku.installed)
                                OutlinedButton.icon(
                                  onPressed: ctrl.openShizukuApp,
                                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                  label: const Text('Open Shizuku'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 3. Microphone
                    _PermissionCard(
                      theme: theme,
                      icon: Icons.mic_none_rounded,
                      title: 'Microphone (RECORD_AUDIO)',
                      statusLabel: p.microphone ? 'Granted' : 'Required for Voice',
                      granted: p.microphone,
                      description: 'Captures spoken prompts and live microphone energy levels during Live Voice conversations.',
                      actionLabel: p.microphone ? 'Manage in Settings' : 'Grant Microphone',
                      onAction: () => p.microphone ? ctrl.requestPermission('app_settings') : ctrl.requestPermission('microphone'),
                    ),

                    // 4. Speech Recognition
                    _PermissionCard(
                      theme: theme,
                      icon: Icons.record_voice_over_outlined,
                      title: 'Android Speech Recognition Service',
                      statusLabel: p.speechRecognition ? 'Available' : 'Unavailable',
                      granted: p.speechRecognition,
                      description: 'Device speech recognizer package used for streaming Hinglish/Hindi/English transcription.',
                      actionLabel: 'App Info / Settings',
                      onAction: () => ctrl.requestPermission('app_settings'),
                    ),

                    // 5. Notifications & Foreground Service
                    _PermissionCard(
                      theme: theme,
                      icon: Icons.notifications_active_outlined,
                      title: 'Notifications & Foreground Voice Session',
                      statusLabel: p.notifications ? 'Granted' : 'Denied (Android 13+)',
                      granted: p.notifications,
                      description: p.backgroundVoiceRunning
                          ? 'Background voice foreground service notification is currently active.'
                          : 'Required on Android 13–16 to display the persistent Stop button when Background Voice Session is turned on.',
                      actionLabel: p.notifications ? 'System Settings' : 'Allow Notifications',
                      onAction: () => p.notifications ? ctrl.requestPermission('app_settings') : ctrl.requestPermission('notifications'),
                    ),

                    // 6. Media & SAF
                    _PermissionCard(
                      theme: theme,
                      icon: Icons.perm_media_outlined,
                      title: 'Media Photos & Storage Access Framework',
                      statusLabel: p.media ? 'Media Granted • SAF (${p.safFoldersCount})' : 'SAF Picker Active',
                      granted: p.media || p.safFoldersCount > 0,
                      description:
                          'Image/document attachments work directly via Android Storage Access Framework without requesting broad unrestricted storage access.',
                      actionLabel: p.media ? 'Manage Media Access' : 'Allow Media Access',
                      onAction: () => ctrl.requestPermission('media'),
                    ),

                    // 7. Contacts (Optional)
                    _PermissionCard(
                      theme: theme,
                      icon: Icons.contacts_outlined,
                      title: 'Contacts (Optional On-Demand)',
                      statusLabel: p.contacts ? 'Granted' : 'Not Requested',
                      granted: p.contacts,
                      description:
                          'Kept disabled by default. Grant only if you want voice lookup for saved contact phone numbers.',
                      actionLabel: p.contacts ? 'Manage Access' : 'Request Contacts',
                      onAction: () => p.contacts ? ctrl.requestPermission('app_settings') : ctrl.requestPermission('contacts'),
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

class _PermissionCard extends StatelessWidget {
  final AiThemeTokens theme;
  final IconData icon;
  final String title;
  final String statusLabel;
  final bool granted;
  final String description;
  final String actionLabel;
  final VoidCallback onAction;

  const _PermissionCard({
    required this.theme,
    required this.icon,
    required this.title,
    required this.statusLabel,
    required this.granted,
    required this.description,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AiGlassCard(
        theme: theme,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(color: theme.textPrimary, fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ),
                _StatusChip(label: statusLabel, ok: granted),
              ],
            ),
            const SizedBox(height: 6),
            Text(description, style: TextStyle(color: theme.textSecondary, fontSize: 12)),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool ok;
  final bool warn;

  const _StatusChip({required this.label, required this.ok, this.warn = false});

  @override
  Widget build(BuildContext context) {
    final c = ok
        ? const Color(0xFF2ED47A)
        : warn
            ? Colors.amber
            : Colors.orangeAccent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: c, fontSize: 10.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _MiniStatusTag extends StatelessWidget {
  final String label;
  final AiThemeTokens theme;
  const _MiniStatusTag({required this.label, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.cardBorder),
      ),
      child: Text(label, style: TextStyle(color: theme.textPrimary, fontSize: 10.5)),
    );
  }
}
