import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ai_models.dart';
import '../providers/ai_assistant_provider.dart';
import '../services/ai_provider_client.dart';
import '../theme/ai_theme.dart';

class AiProviderManagerScreen extends ConsumerStatefulWidget {
  const AiProviderManagerScreen({super.key});

  @override
  ConsumerState<AiProviderManagerScreen> createState() => _AiProviderManagerScreenState();
}

class _AiProviderManagerScreenState extends ConsumerState<AiProviderManagerScreen> {
  Future<void> _openProviderEditor({AiProviderConfig? existing}) async {
    final st = ref.read(aiAssistantProvider);
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final initialKey = existing != null ? await ctrl.getProviderApiKey(existing.id) : '';
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ProviderEditorSheet(
        theme: AiThemeTokens.resolve(st.settings.theme),
        existing: existing,
        initialApiKey: initialKey,
      ),
    );
  }

  Future<void> _runTestConversation(AiProviderConfig p) async {
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final key = await ctrl.getProviderApiKey(p.id);
    if (p.format != AiProviderFormat.ollama && key.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Add API key for ${p.name} first.')),
        );
      }
      return;
    }

    if (!mounted) return;
    final buf = StringBuffer();
    String? err;
    final client = AiProviderClient();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return _TestPingDialog(
            provider: p,
            runStream: () async {
              buf.clear();
              err = null;
              await for (final ev in client.streamCompletion(
                provider: p,
                apiKey: key,
                modelId: p.selectedChatModel,
                history: [
                  AiChatMessage(
                    id: 'ping_u',
                    conversationId: 'ping',
                    role: 'user',
                    content: 'Reply in one short sentence confirming you are online.',
                    createdAt: DateTime.now().millisecondsSinceEpoch,
                  ),
                ],
                systemPrompt: 'Be brief.',
                temperature: 0.2,
                enableTools: false,
                enableGoogleSearchGrounding: false,
              )) {
                if (ev is AiStreamTextDelta) {
                  buf.write(ev.delta);
                  if (ctx.mounted) setModalState(() {});
                } else if (ev is AiStreamError) {
                  err = ev.message;
                  if (ctx.mounted) setModalState(() {});
                }
              }
            },
            outputText: () => buf.toString(),
            errorText: () => err,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(aiAssistantProvider);
    final ctrl = ref.read(aiAssistantProvider.notifier);
    final theme = AiThemeTokens.resolve(st.settings.theme);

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
                            'AI Providers & Models',
                            style: TextStyle(color: theme.textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Gemini, OpenAI, Custom Base URL & Encrypted Keystore Vault',
                            style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => _openProviderEditor(),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                  itemCount: st.providers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final p = st.providers[idx];
                    final isActive = p.id == st.activeProviderId;
                    final masked = st.maskedKeys[p.id];

                    return AiGlassCard(
                      theme: theme,
                      borderColorOverride: isActive ? theme.accent : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isActive ? Icons.check_circle_rounded : Icons.hub_outlined,
                                color: isActive ? theme.accent : theme.textSecondary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: TextStyle(
                                        color: theme.textPrimary,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      p.baseUrl,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: theme.textSecondary, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isActive)
                                FilledButton.tonal(
                                  onPressed: () => ctrl.setActiveProvider(p.id),
                                  child: const Text('Set Default'),
                                )
                              else
                                Chip(
                                  label: const Text('Active', style: TextStyle(fontSize: 11)),
                                  backgroundColor: theme.accent.withValues(alpha: 0.2),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _CapPill(theme: theme, label: p.format.label),
                              _CapPill(
                                theme: theme,
                                label: masked != null ? 'Key: $masked' : (p.format == AiProviderFormat.ollama ? 'Local No-Key' : 'No Key Set'),
                              ),
                              if (p.lastLatencyMs != null) _CapPill(theme: theme, label: '${p.lastLatencyMs} ms'),
                              if (p.supportsStreaming) _CapPill(theme: theme, label: 'Stream'),
                              if (p.supportsVision) _CapPill(theme: theme, label: 'Vision'),
                              if (p.supportsTools) _CapPill(theme: theme, label: 'Tools'),
                              if (p.supportsAudio) _CapPill(theme: theme, label: 'Audio'),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (p.models.isNotEmpty)
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: p.models.any((m) => m.id == p.selectedChatModel)
                                        ? p.selectedChatModel
                                        : p.models.first.id,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Chat Model',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                    items: p.models
                                        .map((m) => DropdownMenuItem(
                                              value: m.id,
                                              child: Text(m.displayName, overflow: TextOverflow.ellipsis),
                                            ))
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) ctrl.updateSelectedModels(p.id, chatModel: v);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: p.models.any((m) => m.id == p.selectedVoiceModel)
                                        ? p.selectedVoiceModel
                                        : (p.models.any((m) => m.id == p.selectedChatModel)
                                            ? p.selectedChatModel
                                            : p.models.first.id),
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Voice Model',
                                      isDense: true,
                                      border: OutlineInputBorder(),
                                    ),
                                    items: p.models
                                        .map((m) => DropdownMenuItem(
                                              value: m.id,
                                              child: Text(m.displayName, overflow: TextOverflow.ellipsis),
                                            ))
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) ctrl.updateSelectedModels(p.id, voiceModel: v);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _openProviderEditor(existing: p),
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text('Configure / Key'),
                              ),
                              OutlinedButton.icon(
                                onPressed: st.isFetchingModels
                                    ? null
                                    : () async {
                                        final res = await ctrl.testAndFetchModels(p);
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              res.ok
                                                  ? 'Fetched ${res.models.length} models in ${res.latencyMs}ms'
                                                  : (res.error ?? 'Failed to fetch models'),
                                            ),
                                          ),
                                        );
                                      },
                                icon: const Icon(Icons.sync_rounded, size: 16),
                                label: const Text('Fetch Models'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _runTestConversation(p),
                                icon: const Icon(Icons.bolt_rounded, size: 16),
                                label: const Text('Test Chat'),
                              ),
                              if (!p.isBuiltIn && st.providers.length > 1)
                                TextButton.icon(
                                  onPressed: () => ctrl.deleteProvider(p.id),
                                  icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.redAccent),
                                  label: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                ),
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
  }
}

class _CapPill extends StatelessWidget {
  final AiThemeTokens theme;
  final String label;
  const _CapPill({required this.theme, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: theme.cardBorder),
      ),
      child: Text(label, style: TextStyle(color: theme.textPrimary, fontSize: 10.5, fontWeight: FontWeight.w600)),
    );
  }
}

class _ProviderEditorSheet extends ConsumerStatefulWidget {
  final AiThemeTokens theme;
  final AiProviderConfig? existing;
  final String initialApiKey;

  const _ProviderEditorSheet({
    required this.theme,
    this.existing,
    required this.initialApiKey,
  });

  @override
  ConsumerState<_ProviderEditorSheet> createState() => _ProviderEditorSheetState();
}

class _ProviderEditorSheetState extends ConsumerState<_ProviderEditorSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _keyCtrl;
  late final TextEditingController _chatModelCtrl;
  late final TextEditingController _voiceModelCtrl;
  late final TextEditingController _headersCtrl;
  late final TextEditingController _modelFilterCtrl;

  late AiProviderFormat _format;
  late bool _supportsChat;
  late bool _supportsStreaming;
  late bool _supportsVision;
  late bool _supportsAudio;
  late bool _supportsTools;
  late List<AiModelInfo> _fetchedModels;

  bool _obscureKey = true;
  bool _testing = false;
  String? _statusMsg;
  bool _statusOk = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _nameCtrl = TextEditingController(text: ex?.name ?? '');
    _urlCtrl = TextEditingController(text: ex?.baseUrl ?? 'https://');
    _keyCtrl = TextEditingController(text: widget.initialApiKey);
    _chatModelCtrl = TextEditingController(text: ex?.selectedChatModel ?? '');
    _voiceModelCtrl = TextEditingController(text: ex?.selectedVoiceModel ?? '');
    _headersCtrl = TextEditingController(
      text: ex != null && ex.customHeaders.isNotEmpty
          ? ex.customHeaders.entries.map((e) => '${e.key}: ${e.value}').join('\n')
          : '',
    );
    _modelFilterCtrl = TextEditingController();
    _format = ex?.format ?? AiProviderFormat.openAiCompatible;
    _supportsChat = ex?.supportsChat ?? true;
    _supportsStreaming = ex?.supportsStreaming ?? true;
    _supportsVision = ex?.supportsVision ?? true;
    _supportsAudio = ex?.supportsAudio ?? false;
    _supportsTools = ex?.supportsTools ?? true;
    _fetchedModels = List<AiModelInfo>.from(ex?.models ?? const []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    _keyCtrl.dispose();
    _chatModelCtrl.dispose();
    _voiceModelCtrl.dispose();
    _headersCtrl.dispose();
    _modelFilterCtrl.dispose();
    super.dispose();
  }

  Map<String, String> _parseHeaders() {
    final out = <String, String>{};
    for (final line in _headersCtrl.text.split('\n')) {
      final idx = line.indexOf(':');
      if (idx > 0) {
        final k = line.substring(0, idx).trim();
        final v = line.substring(idx + 1).trim();
        if (k.isNotEmpty) out[k] = v;
      }
    }
    return out;
  }

  AiProviderConfig _draftConfig() {
    final id = widget.existing?.id ?? 'custom_${DateTime.now().millisecondsSinceEpoch}';
    final chatId = _chatModelCtrl.text.trim();
    final voiceId = _voiceModelCtrl.text.trim().isEmpty ? chatId : _voiceModelCtrl.text.trim();
    final mergedModels = [..._fetchedModels];
    if (chatId.isNotEmpty && !mergedModels.any((m) => m.id == chatId)) {
      mergedModels.insert(0, AiModelInfo(id: chatId, supportsVision: _supportsVision, supportsTools: _supportsTools));
    }
    if (voiceId.isNotEmpty && !mergedModels.any((m) => m.id == voiceId)) {
      mergedModels.add(AiModelInfo(id: voiceId, supportsVision: _supportsVision, supportsTools: _supportsTools));
    }
    return AiProviderConfig(
      id: id,
      name: _nameCtrl.text.trim().isEmpty ? 'Custom Provider' : _nameCtrl.text.trim(),
      baseUrl: AiProviderClient.normalizeBaseUrl(_urlCtrl.text),
      format: _format,
      customHeaders: _parseHeaders(),
      models: mergedModels,
      selectedChatModel: chatId,
      selectedVoiceModel: voiceId,
      supportsChat: _supportsChat,
      supportsStreaming: _supportsStreaming,
      supportsVision: _supportsVision,
      supportsAudio: _supportsAudio,
      supportsTools: _supportsTools,
      isBuiltIn: widget.existing?.isBuiltIn ?? false,
    );
  }

  Future<void> _fetchModels() async {
    setState(() {
      _testing = true;
      _statusMsg = null;
    });
    final res = await ref.read(aiAssistantProvider.notifier).testAndFetchModels(
          _draftConfig(),
          overrideApiKey: _keyCtrl.text.trim(),
        );
    if (!mounted) return;
    setState(() {
      _testing = false;
      _statusOk = res.ok;
      if (res.ok) {
        _fetchedModels = res.models;
        if (_chatModelCtrl.text.trim().isEmpty && res.models.isNotEmpty) {
          _chatModelCtrl.text = res.models.first.id;
        }
        if (_voiceModelCtrl.text.trim().isEmpty && res.models.isNotEmpty) {
          _voiceModelCtrl.text = _chatModelCtrl.text;
        }
        _statusMsg = 'Connected! Fetched ${res.models.length} models (${res.latencyMs}ms).';
      } else {
        _statusMsg = res.error ?? 'Connection failed.';
      }
    });
  }

  Future<void> _save() async {
    final err = AiProviderClient.validateBaseUrl(_urlCtrl.text);
    if (err != null) {
      setState(() {
        _statusOk = false;
        _statusMsg = err;
      });
      return;
    }
    final cfg = _draftConfig();
    final ctrl = ref.read(aiAssistantProvider.notifier);
    await ctrl.saveProvider(cfg, apiKey: _keyCtrl.text.trim());
    await ctrl.setActiveProvider(cfg.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final filter = _modelFilterCtrl.text.toLowerCase().trim();
    final visibleModels = _fetchedModels
        .where((m) => filter.isEmpty || m.id.toLowerCase().contains(filter) || m.displayName.toLowerCase().contains(filter))
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.90,
      minChildSize: 0.60,
      maxChildSize: 0.96,
      builder: (_, scrollCtrl) => Container(
        margin: EdgeInsets.fromLTRB(10, 0, 10, MediaQuery.viewInsetsOf(context).bottom + 10),
        child: AiGlassCard(
          theme: t,
          borderRadius: 28,
          padding: const EdgeInsets.all(16),
          child: ListView(
            controller: scrollCtrl,
            children: [
              Text(
                widget.existing == null ? 'Add Custom AI Provider' : 'Edit ${widget.existing!.name}',
                style: TextStyle(color: t.textPrimary, fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: AiProviderQuickTemplate.templates.map((tpl) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        label: Text(tpl.name, style: const TextStyle(fontSize: 11.5)),
                        onPressed: () {
                          setState(() {
                            _nameCtrl.text = tpl.name;
                            _urlCtrl.text = tpl.baseUrl;
                            _format = tpl.format;
                            if (tpl.hintModel.isNotEmpty) {
                              _chatModelCtrl.text = tpl.hintModel;
                              _voiceModelCtrl.text = tpl.hintModel;
                            }
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Provider Name', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<AiProviderFormat>(
                initialValue: _format,
                decoration: const InputDecoration(labelText: 'API Compatibility Format', border: OutlineInputBorder()),
                items: AiProviderFormat.values
                    .map((f) => DropdownMenuItem(value: f, child: Text('${f.label} — ${f.subtitle}', overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _format = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _urlCtrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Base URL',
                  hintText: 'https://generativelanguage.googleapis.com/v1beta',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _keyCtrl,
                obscureText: _obscureKey,
                decoration: InputDecoration(
                  labelText: _format == AiProviderFormat.ollama ? 'API Key (Optional for Local Ollama)' : 'API Key (Encrypted in Keystore)',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscureKey = !_obscureKey),
                    icon: Icon(_obscureKey ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _testing ? null : _fetchModels,
                      icon: _testing
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.cloud_download_outlined, size: 18),
                      label: Text(_testing ? 'Connecting...' : 'Test & Fetch Models'),
                    ),
                  ),
                ],
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 8),
                Text(
                  _statusMsg!,
                  style: TextStyle(
                    color: _statusOk ? const Color(0xFF2ED47A) : Colors.redAccent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (_fetchedModels.isNotEmpty) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _modelFilterCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    labelText: 'Filter fetched models',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 140,
                  child: ListView.builder(
                    itemCount: visibleModels.length,
                    itemBuilder: (_, idx) {
                      final m = visibleModels[idx];
                      final isChat = _chatModelCtrl.text.trim() == m.id;
                      return ListTile(
                        dense: true,
                        title: Text(m.displayName, style: TextStyle(color: t.textPrimary, fontSize: 13)),
                        subtitle: Text(m.id, style: TextStyle(color: t.textSecondary, fontSize: 11)),
                        trailing: isChat
                            ? Icon(Icons.check_circle_rounded, color: t.accent, size: 18)
                            : const Text('Use', style: TextStyle(fontSize: 11.5)),
                        onTap: () => setState(() {
                          _chatModelCtrl.text = m.id;
                          if (_voiceModelCtrl.text.trim().isEmpty) _voiceModelCtrl.text = m.id;
                        }),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatModelCtrl,
                      decoration: const InputDecoration(labelText: 'Default Chat Model ID', border: OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _voiceModelCtrl,
                      decoration: const InputDecoration(labelText: 'Default Voice Model ID', border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _headersCtrl,
                maxLines: 3,
                minLines: 1,
                decoration: const InputDecoration(
                  labelText: 'Custom Headers (Optional, Key: Value per line)',
                  hintText: 'HTTP-Referer: https://techkadak.app',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  FilterChip(label: const Text('Chat'), selected: _supportsChat, onSelected: (v) => setState(() => _supportsChat = v)),
                  FilterChip(label: const Text('Streaming'), selected: _supportsStreaming, onSelected: (v) => setState(() => _supportsStreaming = v)),
                  FilterChip(label: const Text('Vision'), selected: _supportsVision, onSelected: (v) => setState(() => _supportsVision = v)),
                  FilterChip(label: const Text('Audio'), selected: _supportsAudio, onSelected: (v) => setState(() => _supportsAudio = v)),
                  FilterChip(label: const Text('Tool Calling'), selected: _supportsTools, onSelected: (v) => setState(() => _supportsTools = v)),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _save,
                child: const Text('Save & Activate Provider'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TestPingDialog extends StatefulWidget {
  final AiProviderConfig provider;
  final Future<void> Function() runStream;
  final String Function() outputText;
  final String? Function() errorText;

  const _TestPingDialog({
    required this.provider,
    required this.runStream,
    required this.outputText,
    required this.errorText,
  });

  @override
  State<_TestPingDialog> createState() => _TestPingDialogState();
}

class _TestPingDialogState extends State<_TestPingDialog> {
  bool _running = true;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    await widget.runStream();
    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    final err = widget.errorText();
    final out = widget.outputText();
    return AlertDialog(
      title: Text('Test ${widget.provider.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Model: ${widget.provider.selectedChatModel}', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 10),
          if (_running && out.isEmpty && err == null) const LinearProgressIndicator(),
          if (err != null)
            Text(err, style: const TextStyle(color: Colors.redAccent, fontSize: 13))
          else if (out.isNotEmpty)
            Text(out, style: const TextStyle(fontSize: 13.5)),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }
}
