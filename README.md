# beepo

Send events from your Dart or Flutter app to your phone with [Beepo](https://beepo.dev): cards with fields and action buttons, topics, groups, and error reports. Works on Flutter (iOS, Android, web, desktop) and Dart servers. The Dart twin of [`@getbeepo/sdk`](https://www.npmjs.com/package/@getbeepo/sdk).

[![pub package](https://img.shields.io/pub/v/beepo.svg)](https://pub.dev/packages/beepo)

**Docs:** [Flutter and Dart guide](https://docs.beepo.dev/sdk/flutter) · [docs.beepo.dev](https://docs.beepo.dev) · [HTTP API](https://docs.beepo.dev/api) · [pub.dev](https://pub.dev/packages/beepo)

```bash
dart pub add beepo     # or: flutter pub add beepo
```

> **In an app, use the publishable key, not the token.** The source token (`beepo_tk_…`) is a secret for servers: anyone who unpacks your app could read it. The **publishable key** (`beepo_pk_…`) is made for apps. Turn it on in the Beepo app on the source's page (Sources › your source › Publishable key). It sends plain events only, with a per-device rate limit and a daily cap, so a leaked key can't use up your quota. See [Publishable keys](#publishable-keys).

## Send an event

```dart
import 'package:beepo/beepo.dart';

final beepo = Beepo(publishableKey: 'beepo_pk_...');   // in a Flutter app
// or: flutter run --dart-define=BEEPO_PUBLISHABLE_KEY=beepo_pk_...  then  Beepo()
// on a Dart server: Beepo(token: 'beepo_tk_...') or env BEEPO_TOKEN

beepo.sendTitle('Deploy finished');

beepo.send(BeepoEvent(
  'New signup',
  event: 'user.signup',
  topic: 'signups',
  data: {'plan': 'pro', 'country': 'NL'},
  url: 'https://admin.example.com/users/42',
));
```

`send()` never throws, so you can fire and forget it. It returns a `SendResult` (`ok`, `id`, `error`), and failures also go to `onError`. Network errors, 429 and 5xx are retried (twice by default) with one idempotency key, so an event is never posted twice.

| Field | | |
| --- | --- | --- |
| `title` | **required** | What happened, ≤ 120 chars |
| `event` | default `notification` | Dotted name like `order.paid`, used for muting and counters |
| `message` | | Body text (markdown subset), ≤ 4 KB |
| `priority` | `Priority.low / normal / high` | `high` for things that need action |
| `status` | `CardStatus.success / warning / error / info` | The card's color (green, amber, red, blue), separate from priority. A success with an alert's `group` marks it resolved |
| `topic` | | Routes by subject across apps, e.g. `payments` |
| `group` | | Stable key that folds related events into one card, e.g. `order-1042` |
| `data` | | Key/value fields shown on the card, ≤ 16 KB as JSON |
| `url`, `image` | https | Card's **Open** link and picture |
| `actions` | ≤ 3 | Buttons, see below |
| `environment`, `release` | | Default from the client, see [Options](#options) |
| `dedupeKey` | | Your own key, like `order-1042`: Beepo posts it once. A repeat comes back `ok` with `result.duplicate` and the first event's `id`. Remembered 30 days |

Events are checked before sending with the same limits as the API; `validate(event)` gives you the list of problems without sending.

## Topics

```dart
final orders = beepo.topic('orders', group: 'order-${order.id}');
await orders.sendTitle('Order placed');
await orders.send(const BeepoEvent('Payment failed', priority: Priority.high)); // same card
```

## Action buttons

```dart
beepo.send(BeepoEvent(
  'Payment failed for #1042',
  event: 'payment.failed',
  priority: Priority.high,
  actions: const [
    BeepoAction(id: 'refund', label: 'Refund', style: ActionStyle.danger, confirm: true, payload: {'order': 1042}),
  ],
));
```

Tapping a button POSTs a signed request to the source's **action URL** (set in the app under Chat settings). That URL is your server. If it's a Dart server, verify it with the signing secret (`beepo_sk_…`, server only, never in an app):

```dart
// shelf
final action = parseActionRequest(
  body: await request.readAsString(),
  signature: request.headers[signatureHeader],
  secret: Platform.environment['BEEPO_SIGNING_SECRET']!,
);
if (action == null) return Response(401);
if (action.actionId == 'refund') await refund(action.payload!['order']);
return Response.ok('{"ok":true}');
```

## Errors

```dart
try {
  await checkout(order);
} catch (err, stack) {
  beepo.sendError(err, stackTrace: stack, data: {'order': order.id});
  rethrow;
}
```

The card shows the error's type, message and a trimmed stack. Secrets (tokens, keys, passwords in URLs), card numbers and emails are hidden first (`scrub: Scrub.keepEmails` keeps emails, `Scrub.off` turns it off). The same error (type, message without numbers/ids, top frame of your own code) folds into one card with a count. Defaults: event `error.<type>`, priority high, no topic; pass `event: BeepoEvent('Checkout failed', topic: 'payments')` to change any of them.

**Uncaught errors in Flutter**, in `main()`:

```dart
void main() {
  FlutterError.onError = (details) {
    beepo.reportUncaught(details.exception, details.stack, caughtBy: 'FlutterError');
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    beepo.reportUncaught(error, stack, caughtBy: 'PlatformDispatcher');
    return false; // keep Flutter's default handling
  };
  runApp(const MyApp());
}
```

On a Dart server, `beepo.guard(() { ...your main... })` runs your code in a zone that reports uncaught async errors.

`sendError()` sends nothing while the environment is `development` (Flutter debug builds), so you don't get pushes from your simulator. Pass `dev: true` to try it.

## Publishable keys

```dart
final beepo = Beepo(publishableKey: 'beepo_pk_...');
FlutterError.onError = (d) => beepo.reportUncaught(d.exception, d.stack, caughtBy: 'flutter');
```

A publishable key sends plain events only. Action buttons are taken off, `url` and `image` too unless they are on the source's **allowed link domains** (set on the source's page, like `ayoayo.id`), and `Priority.high` becomes `normal`; the event still arrives, and `result.warnings` plus a one-time printed warning say what was removed. `sendError()` defaults to `normal` with it, and `setChat()` is refused. Its groups are kept apart from your server's, and its cards show a "From app" chip. Each device can send about 30 events a minute, and the key stops at its daily cap (1,000 a day by default, set on the source's page) with a 429 that isn't retried. Anyone can read the key, so treat its events as unverified: crash reports and client errors fit well, payments, signups and anything with buttons belong on your server with the token. See [docs](https://docs.beepo.dev/guides/sources-and-tokens#publishable-keys).

## Chat name and icon

Needs the source token (server side); a publishable key can't change the chat.

```dart
await beepo.setChat(name: 'Deploys', icon: '🚀'); // or ChatIcon.rocket, or an https:// picture
```

## Options

```dart
Beepo(
  publishableKey: 'beepo_pk_...', // apps. Default: --dart-define=BEEPO_PUBLISHABLE_KEY
  token: 'beepo_tk_...',      // servers; wins over publishableKey. Default: --dart-define=BEEPO_TOKEN, then env BEEPO_TOKEN
  environment: 'staging',     // default: BEEPO_ENV; else "production" in release builds, "development" in Flutter debug
  release: '1.4.2+31',        // default: BEEPO_RELEASE. Shown on error cards ("first seen in")
  timeout: Duration(seconds: 5),
  retries: 2,
  dryRun: false,              // print instead of sending
  onError: (e) => debugPrint('beepo: $e'),
  httpClient: myClient,       // reuse your own http.Client
);
```

Cards show an environment chip when it isn't `production`.

## License

MIT
