## Unreleased

- `BeepoEvent(status: CardStatus.success)`: the card's color and chip (success green, warning amber, error red, info blue), separate from priority. Matches `@getbeepo/sdk` `status`.

## 0.3.0

- `BeepoEvent(dedupeKey: 'order-1042')`: Beepo posts an event with that key once per source (30 days). A repeat comes back `ok` with `SendResult.duplicate` and the first event's id. Matches `@getbeepo/sdk` `dedupeKey`.

## 0.2.0

- `publishableKey` (`beepo_pk_…`): a send-only key that is safe to ship in Flutter and web apps. Action buttons, high priority and links (`url`, `image`) outside the source's allowed domains are taken off by the server (`SendResult.warnings` and a printed warning say so); `setChat()` is refused; `sendError()` defaults to normal priority with it; a daily-cap 429 isn't retried. Matches `@getbeepo/sdk` 0.7.

## 0.1.0

- First release: `send()`, `topic()`, `sendError()`, `guard()`, `setChat()`, `validate()` and `verifySignature()`, matching `@getbeepo/sdk` 0.6.
