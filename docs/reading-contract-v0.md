# Reading contract v0 (draft)

The written reading the home screen shows. Draft written 30 Nov 2026 for the mock UI; not yet
reviewed by Hitesh. It follows the LLM output schema in the rules layer doc
(https://claude.ai/artifact/25hMkicS8kTQK6EwXt8UTb) and adds the bands, windows and the small thing the
home screen needs.

In production the rules layer fills everything except the prose, and the LLM fills only the prose
fields from fixed facts (D34, D36). For now `tools/make_readings.py` fills all of it with templates
so the UI has realistic data. Mocks live in `mocks/readings/`.

```json
{
  "contract": "reading/v0",
  "user_id": "u_meera", "date": "2026-12-04",
  "confidence": "high | low",
  "tone": "strong | good | steady | careful | rough | split",
  "start_flag": "begin | maintain",
  "headline_area": "work | money | love | health | mind",
  "topic_area": "the area the theme line is about (people, work, money, feel, mind...), used to spot a theme repeated from yesterday (v0.9.6)",
  "notification": "the headline's action with the full window, e.g. Make the call you have been putting off between 1:03 and 1:55pm.",
  "home": {
    "headline": "<= 70 chars, the action at the hour, e.g. Make the call you have been putting off at 1:03pm.",
    "summary": "one line, the feeling of the day, no astrology",
    "chapters": [{"label": "Until 1:03pm", "text": "Go slow. Finish things, don't start new ones."},
                 {"label": "1:03 to 1:55pm", "text": "Make the call you have been putting off."},
                 {"label": "After that", "text": "Keep the evening light and sleep a little earlier."}],
    "areas": [{"area": "work | money | love | feel", "band": "careful", "lean": false, "text": "one specific sentence"}],
    "window_lines": {
      "best": {"start": "ISO", "end": "ISO", "text": "the action"},
      "avoid": {"start": "ISO", "end": "ISO", "text": "Better to hold fresh starts and big decisions until after."}
    },
    "segments": [{"start": "ISO", "end": "ISO", "band": "steady"}],
    "why": [{"reason_id": "moon | turn | hour", "title": "...", "text": "plain, no houses, stars or rising sign"}],
    "small_thing": {"id": "moon-1", "planet": "Moon", "kind": "action | wear | kindness | mantra", "text": "one short instruction", "why": "one line", "day": true, "until": "ISO sunset, only when day"},
    "small_thing_after_dark": "same shape without day/until, or null; shown instead after until",
    "theme": "the line under the headline: what the day suits, by area and direction (17 Dec 2026): A good day to sort out money, like paying a bill or planning this month's spending. When the same area and direction repeat from yesterday: Today is still a good day to sort out money, but quieter than yesterday. <a new angle>",
    "theme_past": "the same day seen from the next day's Yesterday tab: We read it as a good day to sort out money.",
    "during": "You're in your good hour now, until 1:55pm.",
    "later": {"headline": "Your good hour was at 1:03pm. The rest of the day ...", "summary": "Tomorrow starts lighter, and its good hour opens at 5:22pm."}
  }
}
```

Rules (agreed with Hitesh after the Grok review, 1 Dec 2026):

- **One story per day.** The push, the headline, the hour block and the chapters all use the same hour.
  At most two times on the page: the best hour, and a window to leave empty only when it is real,
  after send time and not overlapping the hour.
- The best hour is for doing something, never resting, and never in the weaker part of a split day.
- Areas: only the 2 or 3 that moved (|score| > 1). Health and mind merge into "feel" (How you feel).
  Shown as "Lean into" and "Go easy on"; empty groups hidden.
- Why answers "why should I believe this hour?" in plain words. No nakshatra names, houses, "8th from"
  or rising sign on the default screen. Moon sign is allowed.
- **The day in parts** (`home.parts`, each `{id, name, range, start, end, feel, band, line}`): the `feel`
  label describes what is inside the part (4 Dec 2026). The part holding the good hour is at least
  "Easy" ("Clearer" on a slower part); a part holding only the slow patch (Rahu kaal; "stuck stretch" before 9 Dec 2026) is never above "Even"
  and reads "A slow patch"; both in one part read "Patchy, then clear" or "Clear, then patchy".
  `home.parts_summary` is null unless morning, afternoon and evening still share one label; then it
  holds one line such as "Even all day" and the app shows it once and hides the per-part labels, so
  the part lines carry the differences.
- **No repeats across days (v0.9.6):** the headline never has the same shape as yesterday's (times
  ignored), and a repeated theme says it is a repeat and what changed. The app swaps only the day
  words for the tab it is shown on ("Today is still" reads "Tomorrow is still"); the stored text never
  changes.
- **One small thing** (`home.small_thing`, 5 Dec 2026, replaced `remedies`, `remedy_callback`,
  `remedy_heading` and `remedy_intro`): one item, shown under "One small thing" with "Suits today's
  <Planet>". When `day` is true, show `small_thing_after_dark` instead once the city's clock passes
  `until` (sunset). Not present in `home_third` or in the `person` function's days. Readings written
  before 5 Dec 2026 still carry `remedies`: show the first one, or nothing.
- **Good wish** (`home.wish`, 6 Dec 2026, `docs/good-wish.md`): null, or
  `{hours: [{start, end}], thursday, story: {id, text}, persons: [{id, text}] (3), open: {id, text},
  starters: [{id, text, tag}]}`. `hours` are today's Jupiter hours the card may suggest, in the city's
  time. Person lines and some starters hold `{name}`, which the app fills with the chosen person's
  first name on the phone (starters with `{name}` are left out when writing to "someone else"). Starter
  `tag` is `any | day | afternoon | evening | night`: show only starters whose tag fits the clock
  (day 6am to 5pm, afternoon 12 to 5pm, evening from 5pm, night from 8pm). Also copied into the facts
  (`factsOf`). Not present in `home_third` or the `person` function's days. Readings written before
  6 Dec 2026 have no `wish`: treat as null.
- Each part also carries `band` (`strong | good | steady | careful | rough`), the score band behind
  its label. Apps use `band` for logic (hard parts, shared hours), never the `feel` text.
- **"Still ..." (5 Dec 2026):** when two neighbouring parts would carry the same label, the second
  reads "Still ..." ("Clear and bright" then "Still clear and bright", "Slow to get going" then
  "Still slow"), so the list never looks stuck. Not applied when `parts_summary` is set.
- **Facts** (`refresh` with `stream: true`, `docs/server-api.md`): before the written reading
  arrives, the server sends the engine-only part: tone, confidence, hard, good hour and avoid
  windows, parts (with `feel` and `band`) and night times. These never change when the reading
  lands, so the app can show them while it waits.
- Unknown birth time: no exact minutes. The hour becomes a two-hour window on round hours, and the
  summary says so once.
- No em dashes. Every clock time in the prose must exist in `window_lines`.
