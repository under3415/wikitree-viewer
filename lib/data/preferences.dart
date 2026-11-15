import 'package:shared_preferences/shared_preferences.dart';

import '../core/crash_reporter.dart';

/// What the app remembers between runs.
///
/// Deliberately tiny: the family codes the user opened recently, and whether the
/// how-to hints for the tree have been shown. Nothing about the people in the
/// tree is ever written - WikiTree's app policies do not allow keeping profile
/// data beyond the session - and there is no account, so there is nothing else
/// worth storing.
abstract interface class AppPreferences {
  /// How many codes are kept for the suggestions on the lookup screen.
  ///
  /// Ten is enough to cover the handful of families somebody actually revisits
  /// without turning the box into a history list.
  static const int maxRecentCodes = 10;

  /// The code of the last family opened, ready to go back in the box.
  Future<String?> lastCode();

  /// Remembers [code] as the code that was opened last, and moves it to the
  /// front of the recent list. The same code never appears twice.
  Future<void> rememberCode(String code);

  /// The codes opened recently, most recent first, for the suggestions offered
  /// while a code is being typed.
  Future<List<String>> recentCodes();

  /// Whether the "how to use the tree" hints have already been shown.
  Future<bool> hasSeenTreeTips();

  /// Records that the hints have been shown, so they are not shown again.
  Future<void> markTreeTipsSeen();

  /// When this device was first used, or null when that has never been written.
  Future<DateTime?> firstUseAt();

  /// Records [moment] as the first use *unless one is already stored*, and
  /// returns whichever is kept.
  ///
  /// Write-if-absent rather than a plain write: the first launch after this was
  /// added is the first use, and every launch after it must not move the date or
  /// the review question would never come due.
  Future<DateTime> stampFirstUse(DateTime moment);

  /// The moment before which the review question must not be asked again, or
  /// null when it has never been postponed.
  Future<DateTime?> reviewPromptAfter();

  /// Postpones the review question until [moment].
  Future<void> postponeReviewPrompt(DateTime moment);

  /// Whether the review question has been answered, either way.
  ///
  /// "Yes, I'll leave one" and "no, never ask again" are the same here on
  /// purpose: both mean there is nothing left to ask.
  Future<bool> reviewPromptDone();

  /// Records an answer to the review question, so it is never asked again.
  Future<void> markReviewPromptDone();
}

/// The real thing: three keys in the device's own storage.
///
/// Every call is guarded. If the platform storage is unavailable the app simply
/// forgets, because a convenience from the last run is never worth an error on
/// the screen the user is looking at.
class DevicePreferences implements AppPreferences {
  DevicePreferences({SharedPreferencesAsync? store})
    : _store = store ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _store;

  /// Only has to be unique inside this app; the plugin namespaces the rest.
  static const String lastCodeKey = 'lastFamilyCode';
  static const String recentCodesKey = 'recentFamilyCodes';
  static const String treeTipsKey = 'treeTipsSeen';
  static const String firstUseKey = 'firstUseAt';
  static const String reviewAfterKey = 'reviewPromptAfter';
  static const String reviewDoneKey = 'reviewPromptDone';

  @override
  Future<String?> lastCode() async {
    try {
      final code = await _store.getString(lastCodeKey);
      return (code == null || code.isEmpty) ? null : code;
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-read');
      return null;
    }
  }

  @override
  Future<void> rememberCode(String code) async {
    try {
      await _store.setString(lastCodeKey, code);

      // Newest first, and opening the same family again moves it up rather than
      // adding a duplicate.
      final previous =
          await _store.getStringList(recentCodesKey) ?? const <String>[];
      final next = <String>[
        code,
        ...previous.where(
          (existing) => existing.toLowerCase() != code.toLowerCase(),
        ),
      ].take(AppPreferences.maxRecentCodes).toList(growable: false);
      await _store.setStringList(recentCodesKey, next);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-write');
    }
  }

  @override
  Future<List<String>> recentCodes() async {
    try {
      final codes = await _store.getStringList(recentCodesKey);
      if (codes == null) return const <String>[];
      return codes
          .where((code) => code.trim().isNotEmpty)
          .toList(growable: false);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-read');
      return const <String>[];
    }
  }

  @override
  Future<bool> hasSeenTreeTips() async {
    try {
      return await _store.getBool(treeTipsKey) ?? false;
    } catch (error, stack) {
      // Not knowing is the same as not having seen them: showing the hints one
      // more time costs nothing.
      CrashReporter.record(error, stack, reason: 'prefs-read');
      return false;
    }
  }

  @override
  Future<void> markTreeTipsSeen() async {
    try {
      await _store.setBool(treeTipsKey, true);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-write');
    }
  }

  /// Timestamps are epoch milliseconds: a number has no timezone, no locale and
  /// no daylight-saving hour that does not exist.
  @override
  Future<DateTime?> firstUseAt() async {
    try {
      final millis = await _store.getInt(firstUseKey);
      return millis == null ? null : _fromMillis(millis);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-read');
      return null;
    }
  }

  @override
  Future<DateTime> stampFirstUse(DateTime moment) async {
    final stored = await firstUseAt();
    if (stored != null) return stored;
    try {
      await _store.setInt(firstUseKey, moment.millisecondsSinceEpoch);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-write');
      return moment;
    }
    return moment;
  }

  @override
  Future<DateTime?> reviewPromptAfter() async {
    try {
      final millis = await _store.getInt(reviewAfterKey);
      return millis == null ? null : _fromMillis(millis);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-read');
      return null;
    }
  }

  @override
  Future<void> postponeReviewPrompt(DateTime moment) async {
    try {
      await _store.setInt(reviewAfterKey, moment.millisecondsSinceEpoch);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-write');
    }
  }

  @override
  Future<bool> reviewPromptDone() async {
    try {
      return await _store.getBool(reviewDoneKey) ?? false;
    } catch (error, stack) {
      // Not knowing whether the question was answered is the safe direction: an
      // unanswered question is asked again, never the other way round.
      CrashReporter.record(error, stack, reason: 'prefs-read');
      return false;
    }
  }

  @override
  Future<void> markReviewPromptDone() async {
    try {
      await _store.setBool(reviewDoneKey, true);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'prefs-write');
    }
  }

  static DateTime _fromMillis(int millis) =>
      DateTime.fromMillisecondsSinceEpoch(millis);
}
