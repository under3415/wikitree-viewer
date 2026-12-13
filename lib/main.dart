import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/crash_reporter.dart';
import 'core/deep_links.dart';
import 'core/screenshot_launch.dart';
import 'data/preferences.dart';
import 'data/review_prompt.dart';
import 'data/wikitree_api.dart';
import 'data/wikitree_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Month names for every language the app speaks, so a date reads correctly the
  // first time a card is drawn rather than falling back to English.
  await initializeDateFormatting();

  // Anonymous crash reports only. This never blocks startup for long, and the
  // app runs normally when Firebase is unavailable.
  await CrashReporter.start();

  // A link that opened the app is read here; later ones arrive on the stream.
  final links = DeepLinkSource();
  await links.start();

  // Shared preferences: the last family code, whether the tree hints have been
  // seen, and when to ask for a review. Nothing about the people in the tree is
  // stored.
  final preferences = DevicePreferences();

  // A build shot for the App Store is launched straight into the screen the
  // screenshot workflow asked for; for every ordinary run this is null and
  // nothing below happens. See lib/core/screenshot_launch.dart.
  final shot = ScreenshotLaunch.fromEnvironment();
  if (shot != null) {
    // The first-run hints belong to a first run, not to a photograph of a tree.
    await preferences.markTreeTipsSeen();
    final family = shot.family;
    // The same path a shared link takes, so the tree opens exactly as it would.
    if (family != null) links.addKey(family);
  }

  runApp(
    WikiTreeViewerApp(
      repository: WikiTreeRepository(api: HttpWikiTreeApi()),
      preferences: preferences,
      startWithSearch: shot?.search ?? false,
      // The store's own review sheet, offered a few days in - never during the
      // first look at a tree. See lib/data/review_prompt.dart.
      reviewPrompter: ReviewPrompter(
        preferences: preferences,
        launcher: const StoreReviewLauncher(),
      ),
      links: links.keys,
    ),
  );
}
