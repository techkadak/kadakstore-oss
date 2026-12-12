class TimezoneOption {
  final String id;
  final String label;

  const TimezoneOption(this.id, this.label);

  static const supported = <TimezoneOption>[
    TimezoneOption('Asia/Kolkata', 'India Standard Time (Asia/Kolkata, +05:30)'),
    TimezoneOption('Device/Local', 'Phone System Local Timezone'),
    TimezoneOption('UTC', 'Coordinated Universal Time (UTC)'),
    TimezoneOption('Asia/Dubai', 'Gulf Standard Time (Asia/Dubai, +04:00)'),
    TimezoneOption('Asia/Tokyo', 'Japan Standard Time (Asia/Tokyo, +09:00)'),
    TimezoneOption('Europe/London', 'UK Time (GMT/BST Auto-DST)'),
    TimezoneOption('America/New_York', 'US Eastern (EST/EDT Auto-DST)'),
  ];
}

enum StreakHealthStatus {
  brandNew,
  completedToday,
  pendingToday,
  missedOneDayRecoverable,
  streakReset,
}

class StreakHealthEvaluation {
  final StreakHealthStatus status;
  final int displayStreak;
  final int gapDays;
  final String todayYmd;
  final String yesterdayYmd;
  final bool canUseFreezeToRecover;

  const StreakHealthEvaluation({
    required this.status,
    required this.displayStreak,
    required this.gapDays,
    required this.todayYmd,
    required this.yesterdayYmd,
    this.canUseFreezeToRecover = false,
  });
}

class StreakDateEngine {
  /// Returns `'YYYY-MM-DD'` for [nowUtc] evaluated inside [timezoneId], handling fixed offsets and EU/US DST.
  static String ymdInTimezone(String timezoneId, {DateTime? nowUtc}) {
    final baseUtc = (nowUtc ?? DateTime.now()).toUtc();
    if (timezoneId == 'Device/Local') {
      final local = (nowUtc ?? DateTime.now()).toLocal();
      return formatYmd(local.year, local.month, local.day);
    }
    final offset = _offsetForTimezone(timezoneId, baseUtc);
    final shifted = baseUtc.add(offset);
    return formatYmd(shifted.year, shifted.month, shifted.day);
  }

  static int currentHourInTimezone(String timezoneId, {DateTime? nowUtc}) {
    final baseUtc = (nowUtc ?? DateTime.now()).toUtc();
    if (timezoneId == 'Device/Local') {
      return (nowUtc ?? DateTime.now()).toLocal().hour;
    }
    return baseUtc.add(_offsetForTimezone(timezoneId, baseUtc)).hour;
  }

  static Duration _offsetForTimezone(String timezoneId, DateTime utc) {
    switch (timezoneId) {
      case 'Asia/Kolkata':
        return const Duration(hours: 5, minutes: 30);
      case 'Asia/Dubai':
        return const Duration(hours: 4);
      case 'Asia/Tokyo':
        return const Duration(hours: 9);
      case 'UTC':
        return Duration.zero;
      case 'Europe/London':
        return _isEuDst(utc) ? const Duration(hours: 1) : Duration.zero;
      case 'America/New_York':
        return _isUsEasternDst(utc) ? const Duration(hours: -4) : const Duration(hours: -5);
      default:
        return const Duration(hours: 5, minutes: 30);
    }
  }

  static bool _isEuDst(DateTime utc) {
    // Last Sunday of March 01:00 UTC to Last Sunday of October 01:00 UTC
    final y = utc.year;
    final start = _lastSundayOfMonthUtc(y, 3, hour: 1);
    final end = _lastSundayOfMonthUtc(y, 10, hour: 1);
    return !utc.isBefore(start) && utc.isBefore(end);
  }

  static bool _isUsEasternDst(DateTime utc) {
    // Second Sunday of March 07:00 UTC to First Sunday of November 06:00 UTC
    final y = utc.year;
    final start = _nthSundayOfMonthUtc(y, 3, 2, hour: 7);
    final end = _nthSundayOfMonthUtc(y, 11, 1, hour: 6);
    return !utc.isBefore(start) && utc.isBefore(end);
  }

  static DateTime _lastSundayOfMonthUtc(int year, int month, {int hour = 0}) {
    final lastDay = DateTime.utc(year, month + 1, 0);
    final diff = lastDay.weekday % 7; // Sunday = 7 -> 0
    return DateTime.utc(year, month, lastDay.day - diff, hour);
  }

  static DateTime _nthSundayOfMonthUtc(int year, int month, int n, {int hour = 0}) {
    final first = DateTime.utc(year, month, 1);
    final offsetToSun = (DateTime.sunday - first.weekday) % 7;
    final day = 1 + offsetToSun + (n - 1) * 7;
    return DateTime.utc(year, month, day, hour);
  }

  static String formatYmd(int year, int month, int day) {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? parseCivilUtc(String ymd) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(ymd)) return null;
    final parts = ymd.split('-');
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime.utc(y, m, d);
  }

  /// Pure civil calendar difference in whole days (DST-immune).
  static int daysBetweenYmd(String prevYmd, String nextYmd) {
    final p = parseCivilUtc(prevYmd);
    final n = parseCivilUtc(nextYmd);
    if (p == null || n == null) return 9999;
    return n.difference(p).inDays;
  }

  static String addDaysYmd(String ymd, int deltaDays) {
    final d = parseCivilUtc(ymd) ?? DateTime.now().toUtc();
    final moved = d.add(Duration(days: deltaDays));
    return formatYmd(moved.year, moved.month, moved.day);
  }

  static List<String> currentWeekYmdsSundayStart(String todayYmd) {
    final today = parseCivilUtc(todayYmd) ?? DateTime.now().toUtc();
    final sundayOffset = today.weekday % 7; // Sun=7 -> 0, Mon=1 -> 1
    final sunday = today.subtract(Duration(days: sundayOffset));
    return List.generate(7, (i) {
      final dt = sunday.add(Duration(days: i));
      return formatYmd(dt.year, dt.month, dt.day);
    });
  }

  static StreakHealthEvaluation evaluateStreakHealth({
    required int storedStreak,
    required String lastQualifiedDateYmd,
    required String timezoneId,
    required int streakFreezesAvailable,
    Set<String> frozenDates = const {},
    DateTime? nowUtc,
  }) {
    final todayYmd = ymdInTimezone(timezoneId, nowUtc: nowUtc);
    final yesterdayYmd = addDaysYmd(todayYmd, -1);

    if (lastQualifiedDateYmd.isEmpty || storedStreak <= 0) {
      return StreakHealthEvaluation(
        status: StreakHealthStatus.brandNew,
        displayStreak: 0,
        gapDays: 9999,
        todayYmd: todayYmd,
        yesterdayYmd: yesterdayYmd,
      );
    }

    final gap = daysBetweenYmd(lastQualifiedDateYmd, todayYmd);
    if (gap <= 0) {
      return StreakHealthEvaluation(
        status: StreakHealthStatus.completedToday,
        displayStreak: storedStreak,
        gapDays: 0,
        todayYmd: todayYmd,
        yesterdayYmd: yesterdayYmd,
      );
    }

    if (gap == 1) {
      return StreakHealthEvaluation(
        status: StreakHealthStatus.pendingToday,
        displayStreak: storedStreak,
        gapDays: 1,
        todayYmd: todayYmd,
        yesterdayYmd: yesterdayYmd,
      );
    }

    // Check if yesterday was explicitly protected with an active Streak Freeze
    if (gap == 2 && frozenDates.contains(yesterdayYmd)) {
      return StreakHealthEvaluation(
        status: StreakHealthStatus.pendingToday,
        displayStreak: storedStreak,
        gapDays: 1,
        todayYmd: todayYmd,
        yesterdayYmd: yesterdayYmd,
      );
    }

    if (gap == 2 && streakFreezesAvailable > 0) {
      return StreakHealthEvaluation(
        status: StreakHealthStatus.missedOneDayRecoverable,
        displayStreak: storedStreak,
        gapDays: 2,
        todayYmd: todayYmd,
        yesterdayYmd: yesterdayYmd,
        canUseFreezeToRecover: true,
      );
    }

    return StreakHealthEvaluation(
      status: StreakHealthStatus.streakReset,
      displayStreak: 0,
      gapDays: gap,
      todayYmd: todayYmd,
      yesterdayYmd: yesterdayYmd,
    );
  }
}
