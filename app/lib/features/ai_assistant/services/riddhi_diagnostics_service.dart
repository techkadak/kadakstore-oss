import 'dart:collection';

enum RiddhiLogSeverity {
  info,
  warn,
  error,
}

class RiddhiDiagnosticEntry {
  final DateTime timestamp;
  final String category;
  final RiddhiLogSeverity severity;
  final String message;

  const RiddhiDiagnosticEntry({
    required this.timestamp,
    required this.category,
    required this.severity,
    required this.message,
  });

  String formatLine() {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return '[$hh:$mm:$ss] [${severity.name.toUpperCase()}] [$category] $message';
  }
}

class RiddhiDiagnosticsService {
  static const int maxEntries = 140;

  static final ListQueue<RiddhiDiagnosticEntry> _entries = ListQueue<RiddhiDiagnosticEntry>();

  static List<RiddhiDiagnosticEntry> get entries => List.unmodifiable(_entries);

  static String redactSecrets(String raw) {
    var out = raw;
    out = out.replaceAll(RegExp(r'AIza[0-9A-Za-z\-_]{18,}'), '[REDACTED_GOOGLE_KEY]');
    out = out.replaceAll(RegExp(r'sk-[A-Za-z0-9\-_]{14,}'), '[REDACTED_API_KEY]');
    out = out.replaceAll(RegExp(r'gsk_[A-Za-z0-9\-_]{14,}'), '[REDACTED_GROQ_KEY]');
    out = out.replaceAll(RegExp(r'Bearer\s+[A-Za-z0-9\._\-]{10,}', caseSensitive: false), 'Bearer [REDACTED_TOKEN]');
    out = out.replaceAll(RegExp(r'(x-api-key|api[_-]?key)\s*[:=]\s*[^\s,;"]+', caseSensitive: false), r'$1=[REDACTED]');
    out = out.replaceAll(RegExp(r'([?&](?:key|token|secret)=)[^&\s]+', caseSensitive: false), r'$1[REDACTED]');
    return out;
  }

  static void log(
    String category,
    String message, {
    RiddhiLogSeverity severity = RiddhiLogSeverity.info,
  }) {
    final clean = redactSecrets(message.trim());
    if (clean.isEmpty) return;
    _entries.addLast(
      RiddhiDiagnosticEntry(
        timestamp: DateTime.now(),
        category: category,
        severity: severity,
        message: clean,
      ),
    );
    while (_entries.length > maxEntries) {
      _entries.removeFirst();
    }
  }

  static void info(String category, String message) =>
      log(category, message, severity: RiddhiLogSeverity.info);

  static void warn(String category, String message) =>
      log(category, message, severity: RiddhiLogSeverity.warn);

  static void error(String category, String message) =>
      log(category, message, severity: RiddhiLogSeverity.error);

  static void clear() => _entries.clear();

  static String buildExportText({
    required String activeProvider,
    required String activeModel,
    required String voiceEngineLabel,
    required String wakeStatus,
    required String assistantRoleStatus,
  }) {
    final buf = StringBuffer()
      ..writeln('=== Riddhi AI Diagnostics Report ===')
      ..writeln('Generated: ${DateTime.now().toIso8601String()}')
      ..writeln('Provider: $activeProvider | Model: $activeModel')
      ..writeln('Voice Engine: $voiceEngineLabel')
      ..writeln('Wake Word Status: $wakeStatus')
      ..writeln('Default Assistant Status: $assistantRoleStatus')
      ..writeln('')
      ..writeln('--- Recent Events (${_entries.length}) ---');
    for (final e in _entries) {
      buf.writeln(e.formatLine());
    }
    return buf.toString();
  }
}
