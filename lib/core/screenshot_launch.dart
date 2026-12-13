import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Which screen a screenshot run should show first.
///
/// The App Store screenshots are taken in the iOS Simulator on a CI machine, and
/// a simulator cannot be tapped from there: `simctl` has no touch injection, and
/// handing the app a URL with `simctl openurl` makes iOS show its own "Open in
/// WikiTree Viewer?" confirmation over the screen being photographed. A debug
/// build therefore takes its first screen from the launch environment instead,
/// which is an ordinary process variable and involves no URL and no dialog.
///
/// Set it with the `SIMCTL_CHILD_` prefix `simctl` uses to pass variables into the
/// app:
///
/// ```
/// SIMCTL_CHILD_WIKITREE_SHOT=Windsor-1 xcrun simctl launch booted <bundle id>
/// ```
///
/// The value is `lookup` for the first screen, `search` for the name search, and
/// anything else is read as a WikiTree ID and opened as if a link had arrived.
/// Release builds and real devices never take this path: [fromEnvironment]
/// returns null unless the build is a debug build.
@immutable
class ScreenshotLaunch {
  const ScreenshotLaunch({this.family, this.search = false});

  /// The WikiTree ID to open, or null for a screen that needs no family.
  final String? family;

  /// Whether to open the name search on top of the first screen.
  final bool search;

  /// The variable CI sets. The prefix is added by `simctl`, not here.
  static const String variable = 'WIKITREE_SHOT';

  /// What this launch asked for, or null for a run that asked for nothing.
  static ScreenshotLaunch? fromEnvironment() {
    if (!kDebugMode) return null;
    final value = Platform.environment[variable]?.trim();
    if (value == null || value.isEmpty) return null;
    if (value == 'search') return const ScreenshotLaunch(search: true);
    if (value == 'lookup') return const ScreenshotLaunch();
    return ScreenshotLaunch(family: value);
  }
}
