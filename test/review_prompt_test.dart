import 'package:flutter_test/flutter_test.dart';
import 'package:wikitree_viewer/core/constants.dart';
import 'package:wikitree_viewer/data/preferences.dart';
import 'package:wikitree_viewer/data/review_prompt.dart';

/// Preferences with only the review keys kept; everything else is empty.
class _Store implements AppPreferences {
  _Store({this.firstUse});

  DateTime? firstUse;
  DateTime? after;
  bool done = false;

  @override
  Future<String?> lastCode() async => null;

  @override
  Future<void> rememberCode(String code) async {}

  @override
  Future<List<String>> recentCodes() async => const <String>[];

  @override
  Future<bool> hasSeenTreeTips() async => true;

  @override
  Future<void> markTreeTipsSeen() async {}

  @override
  Future<DateTime?> firstUseAt() async => firstUse;

  @override
  Future<DateTime> stampFirstUse(DateTime moment) async {
    firstUse ??= moment;
    return firstUse!;
  }

  @override
  Future<DateTime?> reviewPromptAfter() async => after;

  @override
  Future<void> postponeReviewPrompt(DateTime moment) async => after = moment;

  @override
  Future<bool> reviewPromptDone() async => done;

  @override
  Future<void> markReviewPromptDone() async => done = true;
}

/// A storage that cannot read or write: the phone's own storage does fail, and
/// the app has to stay quiet when it does.
class _BrokenStore extends _Store {
  @override
  Future<bool> reviewPromptDone() async => throw StateError('no storage');
}

/// Counts what reached the store, without a platform channel in sight.
class _Launcher implements ReviewLauncher {
  int reviews = 0;
  int listings = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> requestReview() async => reviews++;

  @override
  Future<void> openStoreListing() async => listings++;
}

void main() {
  final DateTime start = DateTime(2026, 1, 1, 9);

  /// A launch four days after the first use: the question is due.
  final DateTime dueDay = start.add(const Duration(days: 4));

  ReviewPrompter prompter(
    AppPreferences store,
    ReviewLauncher launcher, {
    DateTime Function()? now,
  }) => ReviewPrompter(
    preferences: store,
    launcher: launcher,
    now: now ?? () => dueDay,
  );

  test('the first launch stamps the first use and asks nothing', () async {
    final store = _Store();

    expect(await prompter(store, _Launcher()).shouldAsk(), isFalse);

    // Whatever earlier versions did, this device's first use is the launch that
    // found no stamp.
    expect(store.firstUse, dueDay);
  });

  test('three days after the first use is what makes it due', () async {
    final store = _Store(firstUse: start);

    expect(
      await prompter(
        store,
        _Launcher(),
        now: () => start.add(const Duration(days: 2, hours: 23)),
      ).shouldAsk(),
      isFalse,
    );
    expect(
      await prompter(
        store,
        _Launcher(),
        now: () => start.add(AppInfo.reviewWait),
      ).shouldAsk(),
      isTrue,
    );
  });

  test('"later" keeps the app quiet for three days from the answer', () async {
    final store = _Store(firstUse: start);
    final launcher = _Launcher();

    final first = prompter(store, launcher);
    expect(await first.shouldAsk(), isTrue);
    await first.record(ReviewAnswer.later);

    // The stamp is the moment they answered, not the first use.
    expect(store.after, dueDay.add(AppInfo.reviewRepeat));
    expect(store.done, isFalse);
    expect(launcher.reviews, 0);

    expect(
      await prompter(
        store,
        launcher,
        now: () => dueDay.add(const Duration(days: 2)),
      ).shouldAsk(),
      isFalse,
    );
    expect(
      await prompter(
        store,
        launcher,
        now: () => dueDay.add(AppInfo.reviewRepeat),
      ).shouldAsk(),
      isTrue,
    );
  });

  test('"never" is remembered for good', () async {
    final store = _Store(firstUse: start);
    final first = prompter(store, _Launcher());
    expect(await first.shouldAsk(), isTrue);

    await first.record(ReviewAnswer.never);

    expect(store.done, isTrue);
    expect(store.after, isNull);
    expect(
      await prompter(
        store,
        _Launcher(),
        now: () => start.add(const Duration(days: 365)),
      ).shouldAsk(),
      isFalse,
    );
  });

  test('"yes" asks the store once and is never asked again', () async {
    final store = _Store(firstUse: start);
    final launcher = _Launcher();

    final first = prompter(store, launcher);
    expect(await first.shouldAsk(), isTrue);
    await first.record(ReviewAnswer.reviewed);

    expect(launcher.reviews, 1);
    expect(store.done, isTrue);
    // A sheet the store refused does not bring the question back either.
    expect(
      await prompter(
        store,
        launcher,
        now: () => start.add(const Duration(days: 30)),
      ).shouldAsk(),
      isFalse,
    );
  });

  test('one launch asks at most once', () async {
    final store = _Store(firstUse: start);
    final once = prompter(store, _Launcher());

    expect(await once.shouldAsk(), isTrue);
    // A rebuild during the same run must not stack a second dialog behind the
    // first one; the persisted state cannot tell those apart.
    expect(await once.shouldAsk(), isFalse);
  });

  test('a clock set back cannot make the question repeat', () async {
    final store = _Store(firstUse: start);

    expect(
      await prompter(
        store,
        _Launcher(),
        now: () => start.subtract(const Duration(days: 5)),
      ).shouldAsk(),
      isFalse,
    );
  });

  test('a storage that will not answer keeps the app quiet', () async {
    expect(await prompter(_BrokenStore(), _Launcher()).shouldAsk(), isFalse);
  });

  test('recording an answer survives a store that throws', () async {
    // Nothing may bubble out of the answer: the reader has closed the dialog and
    // whatever happens next, it must not be an error on their screen.
    await expectLater(
      prompter(_BrokenStore(), _Launcher()).record(ReviewAnswer.never),
      completes,
    );
  });
}
