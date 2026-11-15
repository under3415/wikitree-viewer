import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wikitree_viewer/app.dart';
import 'package:wikitree_viewer/core/constants.dart';
import 'package:wikitree_viewer/core/failures.dart';
import 'package:wikitree_viewer/data/person.dart';
import 'package:wikitree_viewer/data/preferences.dart';
import 'package:wikitree_viewer/data/wikitree_api.dart';
import 'package:wikitree_viewer/data/wikitree_repository.dart';
import 'package:wikitree_viewer/ui/tree/tree_view.dart';

/// What one request asked WikiTree for.
typedef _Call = ({
  String? firstName,
  String? lastName,
  int? birthYear,
  int? deathYear,
  bool exactSurname,
  SearchOrder order,
  int start,
});

/// Answers searches from a list of prepared pages, one page per request, and
/// hands back the same people when one of them is opened as a tree.
class _SearchApi implements WikiTreeApi {
  _SearchApi(this.pages, {this.people = const <Person>[], this.failure});

  final List<PeopleSearchPage> pages;
  final List<Person> people;
  final WikiTreeFailure? failure;

  final List<_Call> calls = <_Call>[];

  @override
  Future<PeopleSearchPage> searchPeople({
    String? firstName,
    String? lastName,
    int? birthYear,
    int? deathYear,
    bool exactSurname = false,
    SearchOrder order = SearchOrder.wikiTree,
    int limit = ApiConfig.searchPageSize,
    int start = 0,
  }) async {
    calls.add((
      firstName: firstName,
      lastName: lastName,
      birthYear: birthYear,
      deathYear: deathYear,
      exactSurname: exactSurname,
      order: order,
      start: start,
    ));
    final refused = failure;
    if (refused != null) throw refused;
    if (pages.isEmpty) {
      return const PeopleSearchPage(
        matches: <Person>[],
        total: 0,
        start: 0,
        limit: 0,
      );
    }
    // The first request gets the first page, later ones the rest in turn.
    final index = (calls.length - 1).clamp(0, pages.length - 1);
    return pages[index];
  }

  @override
  Future<PeopleResponse> getPeople({
    required String key,
    int ancestors = 0,
    int descendants = 0,
  }) async => PeopleResponse(
    people: people,
    resolvedId: people.isEmpty ? null : people.first.id,
  );

  @override
  Future<RelativesResponse> getRelatives({
    required List<String> keys,
    bool siblings = true,
    bool spouses = true,
    bool children = false,
  }) async => const RelativesResponse(groups: <RelativeGroup>[]);

  @override
  Future<Map<String, List<int>?>> probeChildren({
    required List<String> keys,
  }) async => <String, List<int>?>{for (final key in keys) key: null};

  @override
  void invalidate() {}

  @override
  void close() {}
}

/// Preferences that live in memory, with the tree hints already seen so the
/// tree screen opens without an overlay in the way.
class _Prefs implements AppPreferences {
  String? storedCode;
  bool treeTipsSeen = true;
  List<String> recent = <String>[];

  /// Review bookkeeping, in memory. A fresh fake has never been used, so the
  /// first check stamps it and nothing is due yet.
  DateTime? firstUse;
  DateTime? reviewAfter;
  bool reviewDone = false;

  @override
  Future<String?> lastCode() async => storedCode;

  @override
  Future<void> rememberCode(String code) async {
    storedCode = code;
    recent = <String>[code, ...recent].toList(growable: false);
  }

  @override
  Future<List<String>> recentCodes() async => recent;

  @override
  Future<bool> hasSeenTreeTips() async => treeTipsSeen;

  @override
  Future<void> markTreeTipsSeen() async => treeTipsSeen = true;

  @override
  Future<DateTime?> firstUseAt() async => firstUse;

  @override
  Future<DateTime> stampFirstUse(DateTime moment) async {
    firstUse ??= moment;
    return firstUse!;
  }

  @override
  Future<DateTime?> reviewPromptAfter() async => reviewAfter;

  @override
  Future<void> postponeReviewPrompt(DateTime moment) async =>
      reviewAfter = moment;

  @override
  Future<bool> reviewPromptDone() async => reviewDone;

  @override
  Future<void> markReviewPromptDone() async => reviewDone = true;
}

const Person _albert = Person(
  id: 1,
  wikiTreeId: 'Einstein-1',
  firstName: 'Albert',
  lastNameAtBirth: 'Einstein',
  birthDate: '1879-03-14',
  deathDate: '1955-04-18',
  privacy: 60,
  privacyIsOpen: true,
  privacyIsAtLeastPublic: true,
);

const Person _hansAlbert = Person(
  id: 2,
  wikiTreeId: 'Einstein-39',
  firstName: 'Hans Albert',
  lastNameAtBirth: 'Einstein',
  birthDate: '1904-05-14',
  deathDate: '1973-07-26',
);

PeopleSearchPage _page(
  List<Person> matches, {
  int? total,
  int start = 0,
  int hidden = 0,
  int filtered = 0,
}) => PeopleSearchPage(
  matches: matches,
  total: total ?? matches.length,
  start: start,
  limit: ApiConfig.searchPageSize,
  hiddenPrivate: hidden,
  filteredOut: filtered,
);

/// The real app, then the button on its first screen that opens the search.
Future<void> _openSearch(
  WidgetTester tester, {
  required _SearchApi api,
  _Prefs? preferences,
}) async {
  await tester.pumpWidget(
    WikiTreeViewerApp(
      repository: WikiTreeRepository(api: api),
      preferences: preferences ?? _Prefs(),
    ),
  );
  await tester.tap(find.byKey(const ValueKey<String>('lookup-search')));
  await tester.pumpAndSettle();
}

/// Types into a field and settles, so the form is not still scrolling the field
/// into view when the next tap is dispatched.
Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(ValueKey<String>(key)), text);
  await tester.pumpAndSettle();
}

/// Presses Search, bringing it into view first: the form scrolls, so on a short
/// screen the button can sit below the fold while a field has the focus.
Future<void> _submit(WidgetTester tester) async {
  final submit = find.byKey(const ValueKey<String>('search-submit'));
  await tester.ensureVisible(submit);
  await tester.pumpAndSettle();
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

/// Ticks "Match surname exactly", bringing it into view first.
Future<void> _tickExactSurname(WidgetTester tester) async {
  final tick = find.byKey(const ValueKey<String>('search-exact-surname'));
  await tester.ensureVisible(tick);
  await tester.pumpAndSettle();
  await tester.tap(tick);
  await tester.pumpAndSettle();
}

/// Types a surname and presses Search.
Future<void> _searchFor(WidgetTester tester, String surname) async {
  await _type(tester, 'search-last-name', surname);
  await _submit(tester);
}

void main() {
  testWidgets('the first screen offers the search', (tester) async {
    await _openSearch(tester, api: _SearchApi(const <PeopleSearchPage>[]));

    expect(find.text('Search WikiTree'), findsOneWidget);
    expect(find.text('Born (year)'), findsOneWidget);
    // The rule WikiTree applies is said before anybody runs into it.
    expect(
      find.text('WikiTree searches birth years up to 1940.'),
      findsOneWidget,
    );
  });

  testWidgets('the form fits a narrow phone', (tester) async {
    // Long translations and four fields on a small screen are where a row
    // overflows, so the layout is exercised at the narrow end rather than only at
    // the test default of 800x600.
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _openSearch(tester, api: _SearchApi(const <PeopleSearchPage>[]));

    expect(tester.takeException(), isNull);
    expect(find.text('Search WikiTree'), findsOneWidget);
    expect(find.text('Born (year)'), findsOneWidget);
  });

  testWidgets('a match shows its name, its code and its years', (tester) async {
    final api = _SearchApi(
      <PeopleSearchPage>[
        _page(const <Person>[_albert, _hansAlbert]),
      ],
      people: const <Person>[_albert, _hansAlbert],
    );
    await _openSearch(tester, api: api);

    await _searchFor(tester, 'Einstein');

    expect(api.calls.single.lastName, 'Einstein');
    expect(api.calls.single.start, 0);
    expect(find.text('Albert Einstein'), findsOneWidget);
    expect(find.text('Einstein-1 · 1879–1955'), findsOneWidget);
    expect(find.text('Showing 2 of 2'), findsOneWidget);
  });

  testWidgets('the year boxes are sent as years', (tester) async {
    final api = _SearchApi(
      <PeopleSearchPage>[
        _page(const <Person>[_albert]),
      ],
      people: const <Person>[_albert],
    );
    await _openSearch(tester, api: api);

    await _type(tester, 'search-first-name', 'Albert');
    await _type(tester, 'search-born', '1879');
    await _submit(tester);

    expect(api.calls.single.firstName, 'Albert');
    expect(api.calls.single.birthYear, 1879);
    expect(api.calls.single.deathYear, isNull);
  });

  testWidgets('a match opens its own tree, and closing it comes back here', (
    tester,
  ) async {
    final api = _SearchApi(
      <PeopleSearchPage>[
        _page(const <Person>[_albert]),
      ],
      people: const <Person>[_albert],
    );
    final preferences = _Prefs();
    await _openSearch(tester, api: api, preferences: preferences);
    await _searchFor(tester, 'Einstein');

    await tester.tap(
      find.byKey(const ValueKey<String>('search-result-Einstein-1')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TreeView), findsOneWidget);
    // The code is remembered, so the first screen can offer it next time.
    expect(preferences.storedCode, 'Einstein-1');

    // Back from the tree returns to the matches, not to the first screen.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Albert Einstein'), findsOneWidget);
  });

  testWidgets('a search with no name is refused without asking WikiTree', (
    tester,
  ) async {
    final api = _SearchApi(const <PeopleSearchPage>[]);
    await _openSearch(tester, api: api);

    await _type(tester, 'search-born', '1850');
    await _submit(tester);

    expect(api.calls, isEmpty);
    expect(find.text('Enter a first or last name.'), findsOneWidget);
  });

  testWidgets('a birth year after 1940 is refused before WikiTree is asked', (
    tester,
  ) async {
    // WikiTree answers such a search with a status message about watchlists; the
    // reader should get a sentence and no request.
    final api = _SearchApi(const <PeopleSearchPage>[]);
    await _openSearch(tester, api: api);

    await _type(tester, 'search-last-name', 'Smith');
    await _type(tester, 'search-born', '1950');
    await _submit(tester);

    expect(api.calls, isEmpty);
  });

  testWidgets('the surname can be matched exactly', (tester) async {
    final api = _SearchApi(
      <PeopleSearchPage>[
        _page(const <Person>[_albert]),
      ],
      people: const <Person>[_albert],
    );
    await _openSearch(tester, api: api);

    await _tickExactSurname(tester);
    await _searchFor(tester, 'Smith');

    expect(api.calls.single.exactSurname, isTrue);
  });

  testWidgets('an order chosen before the search is sent with it', (
    tester,
  ) async {
    final api = _SearchApi(
      <PeopleSearchPage>[
        _page(const <Person>[_albert, _hansAlbert]),
      ],
      people: const <Person>[_albert, _hansAlbert],
    );
    await _openSearch(tester, api: api);

    await tester.tap(find.byKey(const ValueKey<String>('search-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('search-sort-birth')));
    await tester.pumpAndSettle();

    // The order is a setting of the search, like the years, so choosing it costs
    // no request - it decides how the search that follows comes back.
    expect(api.calls, isEmpty);

    await _searchFor(tester, 'Einstein');

    expect(api.calls.single.order, SearchOrder.birth);
    expect(api.calls.single.lastName, 'Einstein');
  });

  testWidgets('matches hidden by the exact surname are accounted for', (
    tester,
  ) async {
    final api = _SearchApi(
      <PeopleSearchPage>[
        _page(const <Person>[_albert], total: 7, filtered: 5, hidden: 1),
      ],
      people: const <Person>[_albert],
    );
    await _openSearch(tester, api: api);
    await _tickExactSurname(tester);

    await _searchFor(tester, 'Nakarada');

    expect(find.text('Showing 1 of 7'), findsOneWidget);
    expect(
      find.text(
        'Some matches have a similar surname and are hidden by the exact match.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('reaching the end of the list asks for the next page', (
    tester,
  ) async {
    final first = <Person>[
      for (var index = 0; index < 12; index++)
        Person(
          id: 100 + index,
          wikiTreeId: 'Smith-${100 + index}',
          firstName: 'John',
          lastNameAtBirth: 'Smith',
          birthDate: '1850-00-00',
        ),
    ];
    const extra = Person(
      id: 200,
      wikiTreeId: 'Smith-200',
      firstName: 'John',
      lastNameAtBirth: 'Smith',
      birthDate: '1851-00-00',
    );
    final api = _SearchApi(
      <PeopleSearchPage>[
        _page(first, total: 13),
        _page(const <Person>[extra], total: 13, start: 12),
      ],
      people: <Person>[...first, extra],
    );
    await _openSearch(tester, api: api);
    await _searchFor(tester, 'Smith');

    await tester.drag(
      find.byKey(const ValueKey<String>('search-results')),
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();

    expect(api.calls, hasLength(2));
    expect(api.calls.last.start, 12);
  });

  testWidgets('matches WikiTree will not describe are counted, not listed', (
    tester,
  ) async {
    final api = _SearchApi(
      <PeopleSearchPage>[
        _page(const <Person>[_albert], total: 3, hidden: 2),
      ],
      people: const <Person>[_albert],
    );
    await _openSearch(tester, api: api);

    await _searchFor(tester, 'Einstein');

    expect(find.text('Showing 1 of 3'), findsOneWidget);
    expect(
      find.text(
        'Some matches are private profiles, which WikiTree does not list.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a search with no matches says so', (tester) async {
    final api = _SearchApi(<PeopleSearchPage>[_page(const <Person>[])]);
    await _openSearch(tester, api: api);

    await _searchFor(tester, 'Zzyzxquux');

    expect(find.text('No profiles match that search.'), findsOneWidget);
  });

  testWidgets('a birth year WikiTree refuses is explained', (tester) async {
    final api = _SearchApi(
      const <PeopleSearchPage>[],
      failure: const SearchRestrictedFailure(),
    );
    await _openSearch(tester, api: api);

    await _type(tester, 'search-last-name', 'Smith');
    await _type(tester, 'search-born', '1940');
    await _submit(tester);

    expect(
      find.text('WikiTree only searches birth years up to 1940.'),
      findsOneWidget,
    );
    expect(
      find.text('Search with the year of death instead, or without a year.'),
      findsOneWidget,
    );
  });
}
