import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../core/crash_reporter.dart';
import 'preferences.dart';

/// What the reader did with the review question.
enum ReviewAnswer {
  /// They said yes: the store's own sheet is asked for, and nothing is ever
  /// asked again either way.
  reviewed,

  /// They said later: the question comes back three days from now.
  later,

  /// They said no: never again.
  never,
}

/// The store's review sheet, behind an interface.
///
/// The plugin talks to Play's in-app review API and Apple's review prompt, which
/// no test can drive, so everything the app decides is decided in [ReviewPrompter]
/// and only the last tap reaches a platform.
abstract interface class ReviewLauncher {
  /// Whether this device can show the sheet at all.
  Future<bool> isAvailable();

  /// Asks for the sheet, and falls back to the store page when it will not open.
  Future<void> requestReview();

  /// Opens the store page for this app.
  Future<void> openStoreListing();
}

/// Decides whether the app should ask for a review, and remembers the answer.
///
/// The rule is deliberately small: the question is only ever asked on startup,
/// three days after the first use, and only once unless the reader asks to be
/// reminded. [ReviewAnswer.reviewed] and [ReviewAnswer.never] store the same
/// fact - there is nothing left to ask - because a "yes" that did not reach the
/// store (Play limits how often a sheet may appear, and a debug build cannot show
/// one) still means the reader has answered.
class ReviewPrompter {
  ReviewPrompter({
    required this.preferences,
    required this.launcher,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AppPreferences preferences;
  final ReviewLauncher launcher;
  final DateTime Function() _now;

  /// Whether the question has been shown in this run of the app.
  ///
  /// One launch, one question: a rebuild or a re-initialised screen must not ask
  /// twice, and the persisted state alone cannot tell the difference between
  /// "asking now" and "asked a moment ago".
  bool _askedThisSession = false;

  /// Whether the question is due, stamping the first use on the way.
  ///
  /// Everything it reads can fail; a storage that will not answer means the app
  /// stays quiet rather than asking a question it cannot remember the answer to.
  Future<bool> shouldAsk() async {
    if (_askedThisSession) return false;
    final moment = _now();

    try {
      if (await preferences.reviewPromptDone()) return false;

      // The first launch after this was added is the first use, whatever earlier
      // versions did. On that launch the question is never due: three days have
      // not passed yet.
      final firstUse = await preferences.stampFirstUse(moment);
      if (moment.difference(firstUse) < AppInfo.reviewWait) return false;

      final after = await preferences.reviewPromptAfter();
      if (after != null && moment.isBefore(after)) return false;
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'review-due');
      return false;
    }

    _askedThisSession = true;
    return true;
  }

  /// Remembers [answer], and asks the store for the sheet when that is what the
  /// reader chose.
  Future<void> record(ReviewAnswer answer) async {
    final moment = _now();
    try {
      switch (answer) {
        case ReviewAnswer.reviewed:
          // Written first: whether or not a sheet appears, the reader has said
          // yes and must not be asked again.
          await preferences.markReviewPromptDone();
          await launcher.requestReview();
        case ReviewAnswer.later:
          await preferences.postponeReviewPrompt(
            moment.add(AppInfo.reviewRepeat),
          );
        case ReviewAnswer.never:
          await preferences.markReviewPromptDone();
      }
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'review-answer');
    }
  }
}

/// The real launcher: the phone's own review sheet, and the store page behind it.
///
/// Both stores rate limit the sheet themselves and neither tells the app whether
/// one appeared, so this asks once and accepts that it may be a no-op. The plugin
/// has no Windows or web implementation, so an unsupported platform has to look
/// like "not available" rather than an exception on the first screen.
class StoreReviewLauncher implements ReviewLauncher {
  const StoreReviewLauncher();

  @override
  Future<bool> isAvailable() async {
    try {
      return await InAppReview.instance.isAvailable();
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'review-available');
      return false;
    }
  }

  @override
  Future<void> requestReview() async {
    if (await isAvailable()) {
      try {
        await InAppReview.instance.requestReview();
        return;
      } catch (error, stack) {
        // A store that refuses the sheet still has a page to rate on.
        CrashReporter.record(error, stack, reason: 'review-sheet');
      }
    }
    await openStoreListing();
  }

  @override
  Future<void> openStoreListing() async {
    try {
      await InAppReview.instance.openStoreListing();
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'review-store');
      // Apple's listing needs a numeric app id this app does not have; on Android
      // the web listing is always a working way to the same page.
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _openWebListing();
      }
    }
  }

  Future<void> _openWebListing() async {
    try {
      await launchUrl(
        Uri.parse(AppInfo.installUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'review-store-web');
    }
  }
}
