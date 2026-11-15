import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../data/review_prompt.dart';
import '../../l10n/app_localizations.dart';

/// Asks for a store review, once the app has been used for a few days.
///
/// A plain dialog, like the tree hints: three answers that each mean something
/// the app remembers, and nothing that has to be dismissed before it can be read.
/// The wording is the developer's own voice - a review is the only way most people
/// find an app like this - but it asks, it does not beg, and "no" is a real answer.
class ReviewPromptDialog extends StatelessWidget {
  const ReviewPromptDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      icon: const Icon(Icons.rate_review_outlined),
      title: Text(l10n.reviewPromptTitle),
      content: SingleChildScrollView(
        child: Text(
          l10n.reviewPromptBody,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const ValueKey<String>('review-prompt-never'),
          onPressed: () => Navigator.of(context).pop(ReviewAnswer.never),
          child: Text(l10n.reviewPromptNever),
        ),
        TextButton(
          key: const ValueKey<String>('review-prompt-later'),
          onPressed: () => Navigator.of(context).pop(ReviewAnswer.later),
          child: Text(l10n.reviewPromptLater),
        ),
        FilledButton(
          key: const ValueKey<String>('review-prompt-yes'),
          onPressed: () => Navigator.of(context).pop(ReviewAnswer.reviewed),
          child: Text(l10n.reviewPromptYes),
        ),
      ],
    );
  }
}

/// Asks the review question on startup, when [prompter] says it is due.
///
/// Wrapped around the first screen rather than put inside it: the question is
/// about the app, not about a family code, and the screen underneath has no
/// business knowing that stores exist.
class ReviewPromptGate extends StatefulWidget {
  const ReviewPromptGate({
    super.key,
    required this.prompter,
    required this.child,
  });

  final ReviewPrompter prompter;
  final Widget child;

  @override
  State<ReviewPromptGate> createState() => _ReviewPromptGateState();
}

class _ReviewPromptGateState extends State<ReviewPromptGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_askIfDue()));
  }

  Future<void> _askIfDue() async {
    // Let the app draw first: a question about the app arriving before the app
    // reads as an interstitial, and a link that opens a tree needs the moment to
    // push its own screen.
    await Future<void>.delayed(AppInfo.reviewPromptDelay);
    if (!mounted) return;

    // A tree opened from a link has the screen to itself. The question can wait
    // for the next launch; nothing has been written, so nothing is lost.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;

    if (!await widget.prompter.shouldAsk() || !mounted) return;

    final answer = await showDialog<ReviewAnswer>(
      context: context,
      builder: (context) => const ReviewPromptDialog(),
    );
    if (!mounted) return;

    // Dismissing it is a "later": the reader said nothing, so the app says nothing
    // for three days.
    await widget.prompter.record(answer ?? ReviewAnswer.later);
    if (answer != ReviewAnswer.reviewed || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reviewPromptThanks)),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
