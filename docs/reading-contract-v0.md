# Reading contract v0 (draft)

The written reading the home screen shows. Draft written 30 Nov 2026 for the mock UI; not yet
reviewed by Hitesh. It follows the LLM output schema in the rules layer doc
(https://claude.ai/artifact/25hMkicS8kTQK6EwXt8UTb) and adds the bands, windows and remedies the
home screen needs.

In production the rules layer fills everything except the prose, and the LLM fills only the prose
fields from fixed facts (D34, D36). For now `tools/make_readings.py` fills all of it with templates
so the UI has realistic data. Mocks live in `mocks/readings/`.

```json
{
  "contract": "reading/v0",
  "user_id": "u_asha",
  "date": "2026-12-01",
  "confidence": "high | medium | low",
  "tone": "strong | good | steady | careful | rough | split",
  "start_flag": "begin | maintain",
  "headline_area": "work | money | love | health | mind",
  "notification": "<= 90 chars, one window as a clock time, one action",
  "home": {
    "headline": "<= 70 chars, includes one exact time (a turn time or the best hour); the greeting above it carries the first name (D38)",
    "summary": "2 to 3 sentences",
    "body": ["longer reading, 2 to 4 short paragraphs, revealed by scroll"],
    "area_lines": {"work": {"band": "good", "text": "short label, e.g. Hold big spends", "detail": "one plain line"}, "money": {}, "love": {}, "health": {}, "mind": {}},
    "window_lines": {
      "best": {"start": "ISO", "end": "ISO", "text": "..."},
      "avoid": {"start": "ISO", "end": "ISO", "text": "..."}
    },
    "segments": [{"start": "ISO", "end": "ISO", "band": "steady"}],
    "day_shape": [{"start": "ISO", "end": "ISO", "band": "steady"}],
    "why": [{"reason_id": "chandra | tara | topic | dasha | window", "title": "...", "text": "..."}],
    "remedies": [{"planet": "Moon", "kind": "mantra | water | colour | habit", "title": "...", "text": "...", "why": "..."}],
    "remedy_callback": "optional line that refers to a past remedy (D26), null on day one"
  }
}
```

Rules:

- `segments` are the coarse Moon segments (split days). `day_shape` is hour by hour across waking hours,
  shown on every day as the day bar (Hitesh, 1 Dec 2026).
- Copy is plain first: every sentence says what will happen and what to do. Dreaminess only in remedies.

- Every clock time in the prose must exist in `window_lines` or `segments` (rules doc validator).
- `why` items come from score drivers only, top 2 or 3, plain and causal (D34, D39).
- Remedies: easy, free, gentle voice (D25). Chosen by the engine with a reason (D36, D37).
- Low confidence (unknown birth time): no split-day claims, no dasha talk, phrase as
  "for Scorpio Moons today".
