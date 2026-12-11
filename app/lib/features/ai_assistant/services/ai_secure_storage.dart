import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_models.dart';

class AiSecureStorage {
  static const _kProvidersKey = 'kadak_ai_providers_v1';
  static const _kActiveProviderKey = 'kadak_ai_active_provider_v1';
  static const _kSettingsKey = 'kadak_ai_settings_v1';
  static const _kApiKeyPrefix = 'kadak_ai_key_';
  static const _kHeaderSecretPrefix = 'kadak_ai_hdr_';

  final FlutterSecureStorage _secure;

  const AiSecureStorage({
    FlutterSecureStorage secure = const FlutterSecureStorage(),
  }) : _secure = secure;

  Future<List<AiProviderConfig>> loadProviders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kProvidersKey);
      if (raw == null || raw.isEmpty) {
        return AiProviderConfig.builtInDefaults();
      }
      final list = jsonDecode(raw) as List;
      final parsed = list
          .whereType<Map>()
          .map((m) => AiProviderConfig.fromJson(Map<String, dynamic>.from(m)))
          .toList();
      return parsed.isEmpty ? AiProviderConfig.builtInDefaults() : parsed;
    } catch (_) {
      return AiProviderConfig.builtInDefaults();
    }
  }

  Future<void> saveProviders(List<AiProviderConfig> providers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kProvidersKey,
      jsonEncode(providers.map((p) => p.toJson()).toList()),
    );
  }

  Future<String> loadActiveProviderId(List<AiProviderConfig> providers) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kActiveProviderKey);
      if (saved != null && providers.any((p) => p.id == saved)) {
        return saved;
      }
    } catch (_) {}
    return providers.isNotEmpty ? providers.first.id : 'builtin_gemini';
  }

  Future<void> saveActiveProviderId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kActiveProviderKey, id);
  }

  Future<AiAssistantSettings> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kSettingsKey);
      if (raw == null || raw.isEmpty) return const AiAssistantSettings();
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AiAssistantSettings.fromJson(map);
    } catch (_) {
      return const AiAssistantSettings();
    }
  }

  Future<void> saveSettings(AiAssistantSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSettingsKey, jsonEncode(settings.toJson()));
  }

  Future<String> getApiKey(String providerId) async {
    try {
      return (await _secure.read(key: '$_kApiKeyPrefix$providerId'))?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<bool> hasApiKey(String providerId) async {
    final key = await getApiKey(providerId);
    return key.isNotEmpty;
  }

  Future<String?> getMaskedApiKey(String providerId) async {
    final key = await getApiKey(providerId);
    if (key.isEmpty) return null;
    if (key.length <= 8) return '••••••••';
    return '${key.substring(0, 4)}••••${key.substring(key.length - 4)}';
  }

  Future<void> setApiKey(String providerId, String apiKey) async {
    final clean = apiKey.trim();
    if (clean.isEmpty) {
      await deleteApiKey(providerId);
      return;
    }
    await _secure.write(key: '$_kApiKeyPrefix$providerId', value: clean);
  }

  Future<void> deleteApiKey(String providerId) async {
    try {
      await _secure.delete(key: '$_kApiKeyPrefix$providerId');
      await _secure.delete(key: '$_kHeaderSecretPrefix$providerId');
    } catch (_) {}
  }

  Future<Map<String, String>> getSecureHeaders(String providerId) async {
    try {
      final raw = await _secure.read(key: '$_kHeaderSecretPrefix$providerId');
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw) as Map;
      return {for (final e in decoded.entries) e.key.toString(): e.value?.toString() ?? ''};
    } catch (_) {
      return const {};
    }
  }

  Future<void> setSecureHeaders(String providerId, Map<String, String> headers) async {
    if (headers.isEmpty) {
      await _secure.delete(key: '$_kHeaderSecretPrefix$providerId');
      return;
    }
    await _secure.write(key: '$_kHeaderSecretPrefix$providerId', value: jsonEncode(headers));
  }
}
