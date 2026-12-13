import 'dart:convert';

import 'package:beepo/beepo.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

const pk = 'beepo_pk_example';

({List<http.Request> requests, http.Client client}) api(int status, Map<String, Object?> body) {
  final requests = <http.Request>[];
  return (
    requests: requests,
    client: MockClient((req) async {
      requests.add(req);
      return http.Response(jsonEncode(body), status, headers: {'retry-after': '1'});
    }),
  );
}

Beepo pkClient(http.Client c, {List<BeepoException>? errors}) => Beepo(
      publishableKey: pk,
      httpClient: c,
      environment: 'production',
      retryDelay: const Duration(milliseconds: 1),
      onError: errors?.add,
    );

void main() {
  test('sends plain events with the publishable key', () async {
    final a = api(202, {'id': 'e1', 'chat_id': 'c1'});
    final b = pkClient(a.client);
    expect(b.publishable, isTrue);
    final r = await b.send(const BeepoEvent('Crash', event: 'app.crash', priority: Priority.normal));
    expect(r.ok, isTrue);
    expect(a.requests.single.headers['authorization'], 'Bearer $pk');
  });

  test('a token wins over the publishable key', () {
    expect(Beepo(token: 'beepo_tk_x', publishableKey: pk).publishable, isFalse);
  });

  test('buttons, links and high priority are sent; the server warnings come back', () async {
    final a = api(202, {
      'id': 'e1',
      'warnings': [
        {'field': 'actions', 'message': 'action buttons were removed'},
        {'field': 'priority', 'message': 'high priority was lowered to normal'},
      ],
    });
    final b = pkClient(a.client);
    final r = await b.send(const BeepoEvent('x',
        priority: Priority.high, actions: [BeepoAction(id: 'a', label: 'A', url: 'https://example.com/a')]));
    expect(r.ok, isTrue);
    expect(r.warnings!.map((w) => w.field), ['actions', 'priority']);
    expect((jsonDecode(a.requests.single.body) as Map)['priority'], 'high');
  });

  test('setChat is refused', () async {
    final a = api(200, {});
    final r = await pkClient(a.client).setChat(name: 'x');
    expect(r.status, 403);
    expect(a.requests, isEmpty);
  });

  test('sendError defaults to normal priority', () async {
    final a = api(202, {'id': 'e1'});
    await pkClient(a.client).sendError(StateError('boom'));
    expect((jsonDecode(a.requests.single.body) as Map)['priority'], 'normal');
  });

  test('the daily cap is not retried; a turned-off key says so', () async {
    var a = api(429, {'error': 'this publishable key reached its daily cap', 'daily_cap': 1000});
    var r = await pkClient(a.client).send(const BeepoEvent('x'));
    expect(r.status, 429);
    expect(a.requests, hasLength(1));
    a = api(401, {'error': 'this publishable key is turned off'});
    r = await pkClient(a.client).send(const BeepoEvent('x'));
    expect(r.error, contains('turn it on'));
  });
}
