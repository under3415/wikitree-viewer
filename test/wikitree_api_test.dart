import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wikitree_viewer/core/failures.dart';
import 'package:wikitree_viewer/data/cache/response_cache.dart';
import 'package:wikitree_viewer/data/wikitree_api.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

http.Response _json(String body, [int statusCode = 200]) => http.Response(
  body,
  statusCode,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test(
    'sends the required parameters and never asks for a biography',
    () async {
      late Uri captured;
      final api = HttpWikiTreeApi(
        client: MockClient((request) async {
          captured = request.url;
          return _json(_fixture('get_people.json'));
        }),
      );

      await api.getPeople(key: 'Clemens-1', ancestors: 3, descendants: 2);

      expect(captured.host, 'api.wikitree.com');
      expect(captured.queryParameters['action'], 'getPeople');
      expect(captured.queryParameters['keys'], 'Clemens-1');
      expect(captured.queryParameters['ancestors'], '3');
      expect(captured.queryParameters['descendants'], '2');
      expect(captured.queryParameters['appId'], 'WikiTreeViewer');
      expect(captured.queryParameters['resolveRedirect'], '1');
      expect(captured.queryParameters['fields'], contains('PhotoData'));
      expect(captured.queryParameters['fields'], contains('Father'));
      expect(captured.queryParameters['fields'], isNot(contains('Bio')));
      expect(captured.queryParameters.containsKey('nuclear'), isFalse);
    },
  );

  test('parses people and the resolved id', () async {
    final api = HttpWikiTreeApi(
      client: MockClient((request) async => _json(_fixture('get_people.json'))),
    );

    final response = await api.getPeople(key: 'Clemens-1');

    expect(response.people.length, 6);
    expect(response.resolvedId, 5185);
    expect(response.people.first.wikiTreeId, 'Clemens-1');
  });

  test('encodes letters outside ASCII in the request', () async {
    late Uri captured;
    final api = HttpWikiTreeApi(
      client: MockClient((request) async {
        captured = request.url;
        return _json(_fixture('get_people.json'));
      }),
    );

    // Mileva Marić is Marić-75 on WikiTree: the surname is not ASCII.
    await api.getPeople(key: 'Marić-75');

    expect(captured.queryParameters['keys'], 'Marić-75');
    expect(captured.query, contains('Mari%C4%87-75'));
  });

  test('maps an invalid key status to a not-found failure', () async {
    final api = HttpWikiTreeApi(
      client: MockClient(
        (request) async => _json(_fixture('status_invalid_key.json')),
      ),
    );

    await expectLater(
      api.getPeople(key: 'NotA-real-key'),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('reports a withheld family tree as a private profile', () async {
    // What WikiTree answers for an Unlisted profile: the id, a reason, and a
    // nameless placeholder in `people`. It used to surface as "not found".
    final api = HttpWikiTreeApi(
      client: MockClient(
        (request) async => _json(
          '{"status":"","resultByKey":{"Umićević-2":{"Id":49242991,'
          '"status":"Ancestor/Descendant permission denied."}},'
          '"people":{"-1":{"Id":-1,"PageId":54442844,"Privacy":10,'
          '"Father":-2,"Mother":-3}}}',
        ),
      ),
    );

    await expectLater(
      api.getPeople(key: 'Umićević-2', ancestors: 3, descendants: 2),
      throwsA(isA<PrivateProfileFailure>()),
    );
  });

  test('asks for child ids only when checking for descendants', () async {
    late Uri captured;
    final api = HttpWikiTreeApi(
      client: MockClient((request) async {
        captured = request.url;
        return _json(
          '[{"items":['
          '{"key":"Clemens-1","person":{"Id":5185,"Children":'
          '{"3586":{"Id":3586},"3587":{"Id":3587}}}},'
          '{"key":"Clemens-10","person":{"Id":3586,"Children":[]}}'
          '],"status":0}]',
        );
      }),
    );

    final children = await api.probeChildren(
      keys: <String>['Clemens-1', 'Clemens-10'],
    );

    expect(captured.queryParameters['action'], 'getRelatives');
    expect(captured.queryParameters['keys'], 'Clemens-1,Clemens-10');
    expect(captured.queryParameters['getChildren'], '1');
    expect(captured.queryParameters['getParents'], '0');
    expect(captured.queryParameters['getSiblings'], '0');
    expect(captured.queryParameters['getSpouses'], '0');
    // Ids only: the answer has to stay far smaller than the profile fields.
    expect(captured.queryParameters['fields'], 'Id,Children');
    expect(captured.queryParameters['appId'], 'WikiTreeViewer');

    expect(children['Clemens-1'], <int>[3586, 3587]);
    expect(children['Clemens-10'], isEmpty);
  });

  test('reads child ids given as a bare list', () async {
    final api = HttpWikiTreeApi(
      client: MockClient(
        (request) async => _json(
          '[{"items":[{"key":"Clemens-1",'
          '"person":{"Id":5185,"Children":[3586,3587]}}],"status":0}]',
        ),
      ),
    );

    final children = await api.probeChildren(keys: <String>['Clemens-1']);

    expect(children['Clemens-1'], <int>[3586, 3587]);
  });

  test('reports a withheld child list as unknown, not as empty', () async {
    final api = HttpWikiTreeApi(
      client: MockClient(
        (request) async => _json(
          '[{"items":[{"key":"Living-1","person":{"Id":7000}}],"status":0}]',
        ),
      ),
    );

    final children = await api.probeChildren(keys: <String>['Living-1']);

    // WikiTree leaves `Children` out entirely for a private profile, which is
    // not the same answer as an empty list.
    expect(children.containsKey('Living-1'), isTrue);
    expect(children['Living-1'], isNull);
  });

  test('asks nobody when given no keys', () async {
    final api = HttpWikiTreeApi(
      client: MockClient((request) async => throw StateError('no request')),
    );

    expect(await api.probeChildren(keys: const <String>[]), isEmpty);
  });

  test('maps rate limiting', () async {
    final api = HttpWikiTreeApi(
      client: MockClient((request) async => _json('{}', 429)),
    );

    await expectLater(
      api.getPeople(key: 'Clemens-1'),
      throwsA(isA<RateLimitFailure>()),
    );
  });

  test('maps server errors', () async {
    final api = HttpWikiTreeApi(
      client: MockClient((request) async => _json('{}', 503)),
    );

    await expectLater(
      api.getPeople(key: 'Clemens-1'),
      throwsA(isA<ServerFailure>()),
    );
  });

  test('maps connection problems to a retryable network failure', () async {
    final api = HttpWikiTreeApi(
      client: MockClient(
        (request) async => throw http.ClientException('offline'),
      ),
    );

    await expectLater(
      api.getPeople(key: 'Clemens-1'),
      throwsA(
        isA<NetworkFailure>().having(
          (failure) => failure.retryable,
          'retryable',
          isTrue,
        ),
      ),
    );
  });

  test('maps unreadable bodies to a parse failure', () async {
    final api = HttpWikiTreeApi(
      client: MockClient((request) async => _json('not json')),
    );

    await expectLater(
      api.getPeople(key: 'Clemens-1'),
      throwsA(isA<ParseFailure>()),
    );
  });

  test('caches responses for the session', () async {
    var calls = 0;
    final api = HttpWikiTreeApi(
      cache: SessionResponseCache(),
      client: MockClient((request) async {
        calls++;
        return _json(_fixture('get_people.json'));
      }),
    );

    await api.getPeople(key: 'Clemens-1');
    await api.getPeople(key: 'Clemens-1');

    expect(calls, 1);
  });

  test('a refresh throws the session cache away', () async {
    var calls = 0;
    final api = HttpWikiTreeApi(
      cache: SessionResponseCache(),
      client: MockClient((request) async {
        calls++;
        return _json(_fixture('get_people.json'));
      }),
    );

    await api.getPeople(key: 'Clemens-1');
    // This is the whole mechanism behind the refresh button: without it the
    // cached answer would be served for the rest of the session.
    api.invalidate();
    await api.getPeople(key: 'Clemens-1');

    expect(calls, 2);
  });

  test('parses spouses, marriage details and hidden marriages', () async {
    final api = HttpWikiTreeApi(
      client: MockClient(
        (request) async => _json(_fixture('get_relatives.json')),
      ),
    );

    final response = await api.getRelatives(keys: <String>['Clemens-1']);

    expect(response.groups, hasLength(1));
    final group = response.groups.first;
    expect(group.person.wikiTreeId, 'Clemens-1');
    expect(group.siblings.map((person) => person.wikiTreeId), <String>[
      'Clemens-3',
      'Clemens-5',
    ]);
    expect(group.spouses, hasLength(3));

    final olivia = group.spouses.firstWhere(
      (link) => link.person.wikiTreeId == 'Langdon-1',
    );
    expect(olivia.person.id, 5256);
    expect(olivia.marriageYear, 1870);
    expect(olivia.marriageEnded, isFalse);
    expect(olivia.visible, isTrue);

    final hidden = group.spouses.firstWhere(
      (link) => link.person.wikiTreeId == 'Hidden-2',
    );
    expect(hidden.visible, isFalse);
  });

  test('requests relatives with the plural keys parameter', () async {
    late Uri captured;
    final api = HttpWikiTreeApi(
      client: MockClient((request) async {
        captured = request.url;
        return _json(_fixture('get_relatives.json'));
      }),
    );

    await api.getRelatives(keys: <String>['Clemens-1', 'Langdon-1']);

    expect(captured.queryParameters['action'], 'getRelatives');
    expect(captured.queryParameters['keys'], 'Clemens-1,Langdon-1');
    expect(captured.queryParameters['getSiblings'], '1');
    expect(captured.queryParameters['getSpouses'], '1');
    // `Father` and `Mother` are only ids; the relatives themselves arrive in
    // `Parents`, which WikiTree leaves out unless it is asked for.
    expect(captured.queryParameters['getParents'], '1');
  });

  test('searches for people with the fields a result list draws', () async {
    late Uri captured;
    final api = HttpWikiTreeApi(
      client: MockClient((request) async {
        captured = request.url;
        return _json(
          '[{"status":0,"matches":['
          '{"Id":6023,"Name":"Einstein-1","FirstName":"Albert",'
          '"LastNameAtBirth":"Einstein","BirthDate":"1879-03-14",'
          '"DeathDate":"1955-04-18","PhotoData":{"path":"/photo.php/7/75",'
          '"url":"/photo.php/thumb/7/75/75px-Einstein-1.png"}},'
          '{"Id":8468798,"index":1}],"total":2,"start":0,"limit":100}]',
        );
      }),
    );

    final page = await api.searchPeople(
      firstName: 'Albert',
      lastName: 'Einstein',
      birthYear: 1879,
      deathYear: 1955,
      exactSurname: true,
      order: SearchOrder.birth,
    );

    expect(captured.queryParameters['action'], 'searchPerson');
    expect(captured.queryParameters['FirstName'], 'Albert');
    expect(captured.queryParameters['LastName'], 'Einstein');
    // Four digits and nothing else: that is a year to WikiTree, and it matches
    // that year exactly.
    expect(captured.queryParameters['BirthDate'], '1879');
    expect(captured.queryParameters['DeathDate'], '1955');
    expect(captured.queryParameters['skipVariants'], '1');
    expect(captured.queryParameters['sort'], 'birth');
    expect(captured.queryParameters['limit'], '100');
    expect(captured.queryParameters['appId'], 'WikiTreeViewer');
    // No spread, so no neighbouring years are pulled in, and no offset to begin
    // with.
    expect(captured.queryParameters.containsKey('dateSpread'), isFalse);
    expect(captured.queryParameters.containsKey('start'), isFalse);
    expect(captured.queryParameters['fields'], contains('PhotoData'));

    // The private match comes back as an id and nothing else, so it is counted
    // rather than parsed into a person with no name.
    expect(page.matches.single.wikiTreeId, 'Einstein-1');
    expect(page.matches.single.photoUrl, isNotNull);
    expect(page.hiddenPrivate, 1);
    expect(page.total, 2);
    expect(page.hasMore, isFalse);
  });

  test('leaves the order out when WikiTree\'s own is asked for', () async {
    late Uri captured;
    final api = HttpWikiTreeApi(
      client: MockClient((request) async {
        captured = request.url;
        return _json(
          '[{"status":0,"matches":[],"total":0,"start":0,"limit":100}]',
        );
      }),
    );

    await api.searchPeople(lastName: 'Einstein');

    expect(captured.queryParameters.containsKey('sort'), isFalse);
    expect(captured.queryParameters['LastName'], 'Einstein');
    expect(captured.queryParameters.containsKey('FirstName'), isFalse);
  });

  test('keeps a search page inside what WikiTree will answer', () async {
    late Uri captured;
    final api = HttpWikiTreeApi(
      client: MockClient((request) async {
        captured = request.url;
        return _json(
          '[{"status":0,"matches":[],"total":260,"start":100,"limit":100}]',
        );
      }),
    );

    final page = await api.searchPeople(
      lastName: 'Smith',
      limit: 500,
      start: 100,
    );

    // A page size WikiTree will not accept is refused outright, so it is clamped
    // rather than sent as asked.
    expect(captured.queryParameters['limit'], '100');
    expect(captured.queryParameters['start'], '100');
    expect(page.total, 260);
    expect(page.hasMore, isTrue);
  });

  test('reads the birth-year restriction as its own failure', () async {
    final api = HttpWikiTreeApi(
      client: MockClient(
        (request) async => _json(
          '[{"status":"Birth dates after 1940 can only be searched within the '
          'Watchlists of logged-in members."}]',
        ),
      ),
    );

    expect(
      () => api.searchPeople(lastName: 'Smith', birthYear: 1950),
      throwsA(isA<SearchRestrictedFailure>()),
    );
  });

  test('drops compound surnames when the surname has to match exactly', () async {
    const body =
        '[{"status":0,"matches":['
        '{"Id":1,"Name":"Nakarada-1","FirstName":"Dejan",'
        '"LastNameAtBirth":"Nakarada"},'
        '{"Id":2,"Name":"Nakarada-Kordic-1","FirstName":"Dejan",'
        '"LastNameAtBirth":"Nakarada-Kordic"},'
        '{"Id":3,"Name":"Umićević-2","FirstName":"Ivana",'
        '"LastNameAtBirth":"Umićević","LastNameCurrent":"Nakarada-Kordic"},'
        '{"Id":4,"Name":"Nakarada-2","FirstName":"Ivana",'
        '"LastNameAtBirth":"Nakarada"}],'
        '"total":4,"start":0,"limit":100}]';

    final exact = HttpWikiTreeApi(
      client: MockClient((request) async => _json(body)),
    );
    final page = await exact.searchPeople(
      lastName: 'Nakarada',
      exactSurname: true,
    );

    // Measured against the live API: `skipVariants`, `lastNameMatch=strict` and
    // `=birth` all still return `Nakarada-Kordic` for "Nakarada", because matching
    // either half of a compound name is not a variant. The tick is honoured here,
    // after the answer arrives.
    expect(page.matches.map((person) => person.wikiTreeId), <String>[
      'Nakarada-1',
      'Nakarada-2',
    ]);
    expect(page.filteredOut, 2);
    expect(page.total, 4);
    // Every row this page carried is behind us, dropped ones included.
    expect(page.nextStart, 4);
    expect(page.hasMore, isFalse);

    // Without the tick, WikiTree's own answer is passed through untouched.
    final loose = HttpWikiTreeApi(
      client: MockClient((request) async => _json(body)),
    );
    final all = await loose.searchPeople(lastName: 'Nakarada');
    expect(all.matches, hasLength(4));
    expect(all.filteredOut, 0);
  });

  test(
    'an exact surname still matches the same name in another accent',
    () async {
      final api = HttpWikiTreeApi(
        client: MockClient(
          (request) async => _json(
            '[{"status":0,"matches":[{"Id":1,"Name":"Kordić-1",'
            '"FirstName":"Ivana","LastNameAtBirth":"Kordić"}],'
            '"total":1,"start":0,"limit":100}]',
          ),
        ),
      );

      final page = await api.searchPeople(
        lastName: 'Kordic',
        exactSurname: true,
      );

      expect(page.matches.single.wikiTreeId, 'Kordić-1');
      expect(page.filteredOut, 0);
    },
  );
}
