## 0.2.0

- `publishableKey` (`beepo_pk_…`): a send-only key that is safe to ship in Flutter and web apps. Action buttons, links (`url`, `image`), high priority and `setChat()` are refused before sending; `sendError()` defaults to normal priority with it; a daily-cap 429 isn't retried. Matches `@getbeepo/sdk` 0.7.

## 0.1.0

- First release: `send()`, `topic()`, `sendError()`, `guard()`, `setChat()`, `validate()` and `verifySignature()`, matching `@getbeepo/sdk` 0.6.
