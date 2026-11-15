import 'package:wikitree_viewer/core/constants.dart';
import 'package:wikitree_viewer/data/person.dart';
import 'package:wikitree_viewer/data/wikitree_api.dart';

/// A search that always finds nothing.
///
/// Every fake API in the tests answers people, relatives and links; searching is
/// only interesting to the search screen's own tests, so the rest of them mix this
/// in rather than repeating an empty answer none of their tests look at.
mixin NoSearch {
  Future<PeopleSearchPage> searchPeople({
    String? firstName,
    String? lastName,
    int? birthYear,
    int? deathYear,
    bool exactSurname = false,
    SearchOrder order = SearchOrder.wikiTree,
    int limit = ApiConfig.searchPageSize,
    int start = 0,
  }) async => PeopleSearchPage(
    matches: const <Person>[],
    total: 0,
    start: start,
    limit: limit,
  );
}
