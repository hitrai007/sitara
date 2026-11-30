# Chart data contract v1

Copied from the "Astrology API pick" doc (https://claude.ai/artifact/NP4z3RMELBbnKvWkL3LMA8),
30 Nov 2026. That doc is the source of truth; update both together.

The app reads only these two objects, never a vendor's raw response. Whatever we use later
(DivineAPI, RoxyAPI or our own engine) gets a small adapter that fills them, so the UI built on
mocks needs no change. Full examples are in `mocks/`.

## NatalChart

Computed once at signup and stored.

```json
{
  "contract": "chart-contract/v1",
  "user_id": "u_asha",
  "engine": {"source": "divineapi | swisseph", "ayanamsa": "lahiri", "node": "mean", "dasha_year_days": 365.25, "house_system": "whole_sign"},
  "birth": {"date": "1993-04-17", "time": "07:42", "time_precision": "exact | range | unknown",
            "place": {"name": "Pune", "lat": 18.52, "lon": 73.857, "tz": "Asia/Kolkata"},
            "utc": "1993-04-17T02:12:00+00:00", "utc_offset_used": "5:30:00", "tz_flags": []},
  "sun_sign_tropical": "Aries",
  "moon": {"sign": "Aquarius", "lon": 309.52, "nakshatra": "Shatabhisha", "pada": 1},
  "moon_sign_options": null,
  "lagna": {"sign": "Aries", "lon": 26.98},
  "planets": {"Sun": {"sign": "Aries", "lon": 3.32, "nakshatra": "Ashwini", "pada": 1, "retro": false, "house": 1}, "...": "Moon to Saturn, Rahu, Ketu"},
  "dasha": {"system": "vimshottari", "balance_at_birth_years": 14.14,
            "maha": [{"lord": "Rahu", "start": "...", "end": "...", "antar": [{"lord": "Rahu", "start": "...", "end": "..."}]}]}
}
```

## DailyContext

One per user per day, for the user's current city.

```json
{
  "contract": "chart-contract/v1",
  "user_id": "u_asha", "date": "2026-12-01",
  "city": {"name": "Bengaluru", "lat": 12.97, "lon": 77.595, "tz": "Asia/Kolkata"},
  "sun": {"sunrise": "2026-12-01T06:26:52+05:30", "sunset": "2026-12-01T17:50:08+05:30", "next_sunrise": "..."},
  "panchang": {"vara": "Mars", "tithi": "Krishna Ashtami", "tithi_index": 23, "paksha": "Krishna", "yoga": "Vaidhriti", "karana": "Balava",
               "moon_nakshatra": "Magha", "moon_nakshatra_lord": "Ketu", "moon_nakshatra_ends": "2026-12-01T09:00:57+05:30",
               "moon_sign": "Leo", "moon_sign_changes_at": null},
  "windows": {"rahu_kaal": {"start": "...", "end": "..."}, "yamaganda": {}, "gulika": {}, "abhijit": {},
              "hora": [{"start": "...", "end": "...", "lord": "Mars", "part": "day"}],
              "choghadiya": [{"start": "...", "end": "...", "name": "Rog", "quality": "good | neutral | bad", "part": "day"}]},
  "transits": {"Sun": {"sign": "Scorpio", "lon": 224.6, "nakshatra": "Anuradha", "retro": false}, "...": "all nine"},
  "current_dasha": {"maha": "Saturn", "maha_ends": "2042-06-08", "antar": "Mercury", "antar_ends": "2029-02-18"},
  "personal": {"tara": {"index": 5, "name": "Pratyari"}, "moon_house_from_natal_moon": 7}
}
```

## Rules for the UI build

- All times are full ISO timestamps in the city's own zone. Show them as they are; never convert
  with the phone's zone, since a traveller's phone may lag.
- `time_precision: "unknown"` means `lagna` is null, `planets.Moon` is null and
  `moon_sign_options` may hold two signs (D43). Screens must handle all three.
- `moon_nakshatra_ends` and `moon_sign_changes_at` matter: on many days the Moon changes nakshatra
  mid-morning, so a reading can split (the rules doc calls this a Split day).
- `personal` is the only per-user daily part. The rules layer adds its scores on top in its own
  object (see `reading-contract-v0.md`), not in this one.
- Windows can be empty where there is no sunrise (polar regions). Show a gentle fallback, not an error.

## Notes on the mocks

- Tara names in the mocks use the alternate spellings Pratyari, Sadhaka and Vadha for what the
  rules doc calls Pratyak, Sadhana and Naidhana. Same taras, same index. Code should key on `index`.
- `u_priya` has unknown birth time on a day the Moon changed sign: `moon_sign_options` is
  `["Scorpio", "Sagittarius"]`. Her daily mocks still carry `current_dasha` (computed at noon);
  the rules layer must ignore dasha in this mode.
