import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/crash_reporter.dart';
import '../../core/failures.dart';
import '../../data/person.dart';
import '../../data/preferences.dart';
import '../../data/wikitree_api.dart';
import '../../data/wikitree_repository.dart';
import '../../l10n/app_localizations.dart';
import '../format/failure_text.dart';
import '../format/person_text.dart';
import '../widgets/photo_avatar.dart';
import '../widgets/status_views.dart';
import 'family_tree_screen.dart';

/// Finding a person by name, for readers who know who they are looking for but
/// not the family code that opens them.
///
/// The search itself is WikiTree's: the name fields, the two year fields and the
/// order control are passed to `searchPerson` as they are typed, and the app adds
/// no ranking of its own. What it does add is validation - WikiTree silently
/// ignores a year it cannot read, and refuses any birth date after 1940 - so both
/// are caught before a request is made and said plainly.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.repository,
    required this.preferences,
  });

  final WikiTreeRepository repository;
  final AppPreferences preferences;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

/// Why a search was not sent, so the message can be written in the reader's
/// language when the screen is built rather than stored as prose in the state.
enum _Rejected { noName, badYear, birthTooLate }

class _SearchScreenState extends State<SearchScreen> {
  /// How many matches the "narrow it down" hint appears above. Below it the list
  /// is short enough to scroll; above it the reader is looking at the top of
  /// something they will never reach the end of.
  static const int _narrowHintAbove = 1000;

  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _born = TextEditingController();
  final TextEditingController _died = TextEditingController();
  final ScrollController _scroll = ScrollController();

  SearchOrder _order = SearchOrder.wikiTree;
  bool _exactSurname = false;

  /// A page of results is on its way and nothing is on screen yet.
  bool _busy = false;

  /// The next page is being appended under what is already there.
  bool _more = false;

  /// A search has been run, so an empty list means "no matches" rather than
  /// "nothing searched yet".
  bool _searched = false;

  List<Person> _matches = const <Person>[];
  int _total = 0;
  int _hidden = 0;
  int _filtered = 0;

  /// Where the next page starts on WikiTree's side: the rows already carried,
  /// including the ones this screen dropped, or the next request would ask for
  /// matches it has seen.
  int _nextStart = 0;

  _Rejected? _rejected;
  WikiTreeFailure? _failure;

  /// The match being opened, so only that row shows a spinner and the others stop
  /// taking taps while the tree loads.
  String? _opening;

  /// Bumped by every new search, so an answer that arrives after the reader has
  /// searched again is dropped instead of landing under the newer list.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_handleScroll);
    _scroll.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _born.dispose();
    _died.dispose();
    super.dispose();
  }

  bool get _hasMore => _nextStart < _total;

  /// Asks for the next page once the list is nearly at its end, so scrolling
  /// continues into more matches instead of stopping at a button.
  void _handleScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter > 400) return;
    unawaited(_loadMore());
  }

  static String? _text(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  static int? _year(TextEditingController controller) =>
      int.tryParse(controller.text.trim());

  /// One page of results, with whatever went wrong kept as a value rather than
  /// thrown at the widget tree.
  Future<({PeopleSearchPage? page, WikiTreeFailure? failure})> _requestPage({
    required int start,
  }) async {
    try {
      final page = await widget.repository.searchPeople(
        firstName: _text(_firstName),
        lastName: _text(_lastName),
        birthYear: _year(_born),
        deathYear: _year(_died),
        exactSurname: _exactSurname,
        order: _order,
        start: start,
      );
      return (page: page, failure: null);
    } on WikiTreeFailure catch (failure) {
      return (page: null, failure: failure);
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'search');
      return (page: null, failure: const ServerFailure());
    }
  }

  /// Runs the search from the first page, replacing whatever is on screen.
  Future<void> _search() async {
    FocusScope.of(context).unfocus();

    final first = _text(_firstName);
    final last = _text(_lastName);
    final bornText = _born.text.trim();
    final diedText = _died.text.trim();
    final born = _year(_born);
    final died = _year(_died);

    // Checked here, before any request: WikiTree answers a year it cannot read by
    // ignoring it and returning unfiltered names, and a birth year after 1940 by
    // refusing the search altogether.
    if (first == null && last == null) {
      setState(() => _rejected = _Rejected.noName);
      return;
    }
    final badYear =
        (bornText.isNotEmpty && (born == null || bornText.length != 4)) ||
        (diedText.isNotEmpty && (died == null || diedText.length != 4));
    if (badYear) {
      setState(() => _rejected = _Rejected.badYear);
      return;
    }
    if (born != null && born > ApiConfig.searchBirthYearCeiling) {
      setState(() => _rejected = _Rejected.birthTooLate);
      return;
    }

    final generation = ++_generation;
    setState(() {
      _busy = true;
      _searched = true;
      _rejected = null;
      _failure = null;
      _matches = const <Person>[];
      _total = 0;
      _hidden = 0;
      _filtered = 0;
      _nextStart = 0;
    });

    final (page: answer, failure: problem) = await _requestPage(start: 0);
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      _failure = problem;
      _matches = answer?.matches ?? const <Person>[];
      _total = answer?.total ?? 0;
      _hidden = answer?.hiddenPrivate ?? 0;
      _filtered = answer?.filteredOut ?? 0;
      _nextStart = answer?.nextStart ?? 0;
    });
    // A new search starts at the top: staying at the offset of the previous list
    // would drop the reader into the middle of someone else's results.
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Adds the next page below the matches already listed.
  Future<void> _loadMore() async {
    if (_busy || _more || !_hasMore) return;
    final generation = _generation;
    setState(() => _more = true);

    final (page: answer, failure: problem) = await _requestPage(
      start: _nextStart,
    );
    if (!mounted || generation != _generation) return;
    setState(() {
      _more = false;
      // A page that failed leaves the list as it is: losing matches the reader can
      // already see would be worse than not adding more.
      if (problem != null) {
        _failure = problem;
        return;
      }
      _matches = <Person>[..._matches, ...answer!.matches];
      _total = answer.total;
      _hidden += answer.hiddenPrivate;
      _filtered += answer.filteredOut;
      _nextStart = answer.nextStart;
    });
  }

  /// The order is one of the search's own settings, like the years: choosing one
  /// does not search, it decides how the next search comes back. The orders are
  /// WikiTree's, so they arrange the whole result set - reordering the page that
  /// happens to be loaded would not be the same thing at all.
  void _changeOrder(SearchOrder order) {
    if (order == _order) return;
    setState(() => _order = order);
  }

  /// Opens a match as its own family tree, the way a typed code is opened: the
  /// code is remembered for next time, and the tree is pushed on top so that
  /// closing it comes back to these results.
  Future<void> _open(Person person) async {
    if (_opening != null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _opening = person.wikiTreeId;
      _failure = null;
    });

    FocusBundle? bundle;
    WikiTreeFailure? failure;
    try {
      bundle = await widget.repository.loadFocus(person.wikiTreeId);
    } on WikiTreeFailure catch (error) {
      failure = error;
    } catch (error, stack) {
      CrashReporter.record(error, stack, reason: 'search-open');
      failure = const ServerFailure();
    }

    if (!mounted) return;
    setState(() {
      _opening = null;
      _failure = failure;
    });

    final loaded = bundle;
    if (loaded == null) return;

    unawaited(widget.preferences.rememberCode(loaded.focus.wikiTreeId));
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => FamilyTreeScreen(
          repository: widget.repository,
          bundle: loaded,
          preferences: widget.preferences,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final failure = _failure;
    final failureText = failure == null ? null : describeFailure(l10n, failure);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.searchTitle)),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Loose, so the form gives way to the keyboard instead of pushing the
            // results off the bottom of the screen.
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: _form(theme, l10n),
              ),
            ),
            const Divider(height: 1),
            if (failureText != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: ErrorBanner(
                  message: failureText.message,
                  hint: failureText.hint,
                ),
              ),
            if (_matches.isNotEmpty) _resultsHeader(theme, scheme, l10n),
            Expanded(child: _results(l10n)),
          ],
        ),
      ),
    );
  }

  Widget _form(ThemeData theme, AppLocalizations l10n) {
    final warning = switch (_rejected) {
      null => null,
      _Rejected.noName => l10n.searchNeedName,
      _Rejected.badYear => l10n.searchNeedYear,
      _Rejected.birthTooLate => l10n.searchBirthLimit,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _field(
                boxKey: const ValueKey<String>('search-first-name'),
                controller: _firstName,
                label: l10n.searchFirstName,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _field(
                boxKey: const ValueKey<String>('search-last-name'),
                controller: _lastName,
                label: l10n.searchLastName,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _yearField(
                boxKey: const ValueKey<String>('search-born'),
                controller: _born,
                label: l10n.searchBirthYear,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _yearField(
                boxKey: const ValueKey<String>('search-died'),
                controller: _died,
                label: l10n.searchDeathYear,
              ),
            ),
          ],
        ),
        // The ceiling is WikiTree's, not the app's, so it is said up front rather
        // than only when somebody runs into it.
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
          child: Text(
            warning ?? l10n.searchBirthLimit,
            style: theme.textTheme.bodySmall?.copyWith(
              color: warning == null
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.error,
            ),
          ),
        ),
        const SizedBox(height: 4),
        InkWell(
          key: const ValueKey<String>('search-exact-surname'),
          onTap: () => setState(() => _exactSurname = !_exactSurname),
          borderRadius: BorderRadius.circular(12),
          child: Row(
            children: <Widget>[
              Checkbox(
                value: _exactSurname,
                onChanged: (value) =>
                    setState(() => _exactSurname = value ?? false),
              ),
              Expanded(child: Text(l10n.searchExactSurname)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // The order is a search setting, chosen before searching - not a control
        // over the list already on screen.
        Row(
          children: <Widget>[
            Flexible(
              child: Text(
                l10n.searchSort,
                style: theme.textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: _SortButton(
                order: _order,
                onSelected: _changeOrder,
                tooltip: l10n.searchSort,
                label: _orderLabel(l10n, _order),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          key: const ValueKey<String>('search-submit'),
          onPressed: _busy ? null : () => unawaited(_search()),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: _busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.search_rounded),
          label: Text(_busy ? l10n.searchBusy : l10n.searchSubmit),
        ),
      ],
    );
  }

  Widget _field({
    required Key boxKey,
    required TextEditingController controller,
    required String label,
  }) => TextField(
    key: boxKey,
    controller: controller,
    autocorrect: false,
    textInputAction: TextInputAction.search,
    onTapOutside: (_) => FocusScope.of(context).unfocus(),
    onSubmitted: (_) => unawaited(_search()),
    decoration: InputDecoration(
      labelText: label,
      isDense: true,
      border: const OutlineInputBorder(),
    ),
  );

  Widget _yearField({
    required Key boxKey,
    required TextEditingController controller,
    required String label,
  }) => TextField(
    key: boxKey,
    controller: controller,
    keyboardType: TextInputType.number,
    // Only the year is searched, and only four digits can be a year: anything else
    // would be ignored by WikiTree rather than questioned.
    inputFormatters: <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(4),
    ],
    textInputAction: TextInputAction.search,
    onTapOutside: (_) => FocusScope.of(context).unfocus(),
    onSubmitted: (_) => unawaited(_search()),
    decoration: InputDecoration(
      labelText: label,
      isDense: true,
      border: const OutlineInputBorder(),
    ),
  );

  Widget _resultsHeader(
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
  ) {
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.searchShowing(_matches.length, _total),
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (_total > _narrowHintAbove)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Text(l10n.searchNarrowHint, style: muted),
            ),
          if (_filtered > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Text(l10n.searchSurnameFiltered, style: muted),
            ),
          if (_hidden > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Text(l10n.searchPrivateHidden, style: muted),
            ),
        ],
      ),
    );
  }

  Widget _results(AppLocalizations l10n) {
    if (_busy) return LoadingView(message: l10n.searchBusy);

    if (_matches.isEmpty) {
      // A failed search is explained by the banner above; saying "no profiles
      // match" underneath it would be a second, untrue answer.
      if (_failure != null) return const SizedBox.shrink();
      return _Notice(
        icon: _searched
            ? Icons.search_off_rounded
            : Icons.person_search_outlined,
        message: _searched ? l10n.searchNoMatches : l10n.searchIntro,
      );
    }

    final text = PersonText.of(context);
    final more = _hasMore;

    return ListView.builder(
      key: const ValueKey<String>('search-results'),
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: _matches.length + (more ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _matches.length) {
          // A spinner only while a page really is on its way; an idle animation at
          // the end of a list that nobody is loading says otherwise.
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: _more
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : TextButton(
                      key: const ValueKey<String>('search-more'),
                      onPressed: () => unawaited(_loadMore()),
                      child: Text(l10n.searchShowMore),
                    ),
            ),
          );
        }

        final person = _matches[index];
        final opening = _opening == person.wikiTreeId;
        return ListTile(
          key: ValueKey<String>('search-result-${person.wikiTreeId}'),
          // One tree at a time: while a match is opening, the other rows stop
          // taking taps rather than queueing a second tree behind the first.
          onTap: _opening == null ? () => unawaited(_open(person)) : null,
          leading: PhotoAvatar(person: person, size: 48),
          title: Text(
            text.displayName(person),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            '${person.wikiTreeId} · ${text.lifeSpan(person)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: opening
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.chevron_right_rounded),
        );
      },
    );
  }

  static String _orderLabel(AppLocalizations l10n, SearchOrder order) =>
      switch (order) {
        SearchOrder.wikiTree => l10n.searchSortWikiTree,
        SearchOrder.firstName => l10n.searchFirstName,
        SearchOrder.lastName => l10n.searchLastName,
        SearchOrder.birth => l10n.searchSortBirth,
        SearchOrder.death => l10n.searchSortDeath,
      };
}

/// The order control: a menu of the API's own orders, with the current one
/// written next to it so the list never rearranges itself unannounced.
class _SortButton extends StatelessWidget {
  const _SortButton({
    required this.order,
    required this.onSelected,
    required this.tooltip,
    required this.label,
  });

  final SearchOrder order;
  final ValueChanged<SearchOrder> onSelected;
  final String tooltip;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopupMenuButton<SearchOrder>(
      key: const ValueKey<String>('search-sort'),
      tooltip: tooltip,
      initialValue: order,
      onSelected: onSelected,
      itemBuilder: (context) => <PopupMenuEntry<SearchOrder>>[
        for (final option in SearchOrder.values)
          PopupMenuItem<SearchOrder>(
            key: ValueKey<String>('search-sort-${option.name}'),
            value: option,
            child: Text(
              _SearchScreenState._orderLabel(
                AppLocalizations.of(context),
                option,
              ),
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.sort_rounded,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            // Long wordings - "WikiTree-Reihenfolge" - have to shorten rather than
            // overflow the row on a narrow phone.
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the results area says when there is nothing to list.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 48, color: scheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
