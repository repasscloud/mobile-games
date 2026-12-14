# Global leaderboard: design notes (not built yet)

The ask: arcade-style high scores (name, score, date), unique names, no
sign-in, and losing the app can mean losing the name. The
[games privacy policy](https://repasscloud.com/legal/games-privacy/) and
[terms](https://repasscloud.com/legal/games-terms/) already cover what's
below, so building it shouldn't need a policy rewrite. Re-read section 5 of
the privacy policy before shipping, in case the design drifts.

## Recommendation

**Player names: 3 to 10 characters, A–Z and 0–9, unique per game.**

- Three letters (17,576 combinations, fewer once rude ones are filtered) run
  out fast and collide constantly, so "AAA" becomes everyone's frustration.
  Ten characters gives room for real handles and stays arcade-shaped.
- Show it arcade-style: big blocky letters and a fixed-width row, entered
  with an up/down letter picker (or the keyboard) for the full retro feel.
- Uppercase only, no spaces or symbols. That kills most lookalike and
  impersonation tricks.
- Profanity filter on the server with a blocklist plus leetspeak folding
  (0→O, 1→I, 3→E, 4→A, 5→S, 7→T), applied to the whole name and to substrings.

**Claiming a name without sign-in**

1. On first submit the game generates a random 128-bit **install token**
   (`Random.secure()`), stores it in shared_preferences and sends it once over
   HTTPS. The server stores only `sha256(token)`.
2. `POST /v1/names {game, name, token}` → 201 if free, 409 if taken.
3. Every score submit includes the token. The server checks
   `sha256(token) == owner`.
4. **Recovery code:** after claiming, show a 12-character code (the token, or
   a code derived from it), e.g. `ORBT-7KQ2-M9XA`, with "Write this down to
   keep your name on a new phone". Entering it on a new install restores the
   token. It's optional; players who skip it lose the name when they delete
   the app, which is exactly the arcade spirit you described.
5. Names unused for 12 months are released (the policy says so).

**What the server stores per score:** game, name, score, wave, created_at,
platform, app version, token hash. No IP address in the score table. The
privacy policy says IPs are only in short-lived security logs.

**Anti-cheat (cheap but effective)**

- Server-side sanity limits per game: max plausible score for a wave, and max
  waves per minute of run time (send the run duration).
- Rate limit per token and per IP (Cloudflare rate limiting rules).
- Optional: sign the payload with an HMAC key baked into the app. It's not
  secret against determined reverse engineering, but it stops curl-level
  spoofing.
- Admin endpoint or D1 console to delete a score or rename a name.

**Boards:** all-time, this month, today. A monthly reset keeps it fresh and
matches the "we may reset leaderboards" clause.

## Suggested stack (fits what RePass Cloud already runs)

A Cloudflare Worker plus D1 (SQLite), one Worker shared by every game:

```
names(game TEXT, name TEXT, owner_hash TEXT, created_at, last_used_at,
      PRIMARY KEY (game, name))
scores(id INTEGER PRIMARY KEY, game TEXT, name TEXT, score INTEGER,
       wave INTEGER, platform TEXT, version TEXT, created_at)
CREATE INDEX scores_board ON scores(game, score DESC);
```

Endpoints: `POST /v1/names`, `POST /v1/scores`, `GET /v1/boards/{game}?period=all|month|day`,
`POST /v1/recover`. The website can show the same board on
`/products/orbit-guard/`.

## Store paperwork when it ships

- Android: add the `INTERNET` permission. Data safety: declare **User IDs**
  and **other user-generated content**, collected, not shared, for app
  functionality, with deletion by email request.
- iOS App Privacy: **Identifiers → User ID** and **User Content → Other**,
  not linked to identity, no tracking.
- Age rating: user-generated content (names) is visible to others, so answer
  the UGC questions. Filtering plus a report or removal route is required.
