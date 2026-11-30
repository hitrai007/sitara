"""Generate app mock data that follows the chart data contract (v1).

Produces, for a handful of synthetic users:
  natal_<user>.json   NatalChart, computed once at signup
  daily_<user>_<date>.json   DailyContext for that user's current city
Values are real Swiss Ephemeris output, so mocks behave like production data.

Usage: python3 make_mocks.py OUTDIR 2026-12-01 [days]
"""
import json
import os
import sys
from datetime import date, datetime, timedelta, timezone
from zoneinfo import ZoneInfo

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import vedic_baseline as vb  # noqa: E402
swe = vb.swe

CONTRACT = "chart-contract/v1"
TROPICAL_SIGNS = vb.SIGNS
NAK_LORD = [vb.DASHA_LORDS[i % 9] for i in range(27)]
TARA = ["Janma", "Sampat", "Vipat", "Kshema", "Pratyari", "Sadhaka", "Vadha", "Mitra", "Parama Mitra"]
CHOG_NAMES = ["Udveg", "Char", "Labh", "Amrit", "Kaal", "Shubh", "Rog"]
CHOG_QUALITY = {"Amrit": "good", "Shubh": "good", "Labh": "good", "Char": "neutral",
                "Udveg": "bad", "Kaal": "bad", "Rog": "bad"}
CHOG_DAY_START = {6: 0, 0: 3, 1: 6, 2: 2, 3: 5, 4: 1, 5: 4}  # python weekday -> index (Sun=6)
RAHU_SEG = {0: 2, 1: 7, 2: 5, 3: 6, 4: 4, 5: 3, 6: 8}   # 1-based eighth of daytime
YAMA_SEG = {0: 4, 1: 3, 2: 2, 3: 1, 4: 7, 5: 6, 6: 5}
GULIKA_SEG = {0: 6, 1: 5, 2: 4, 3: 3, 4: 2, 5: 1, 6: 7}

USERS = [
    # user, name, birth date, time (None = unknown), birth place, current city
    ("u_asha", "Asha", "1993-04-17", "07:42", "Pune", "Bengaluru"),
    ("u_rohan", "Rohan", "1988-11-03", "23:10", "Delhi", "London"),
    ("u_meera", "Meera", "1996-08-02", "01:47", "Delhi", "Delhi"),
    ("u_james", "James", "1991-02-21", "14:05", "London", "London"),
    ("u_priya", "Priya", "1999-03-10", None, "Mumbai", "San Jose"),
]
PLACES = {
    "Pune": (18.5204, 73.8567, "Asia/Kolkata"), "Bengaluru": (12.9716, 77.5946, "Asia/Kolkata"),
    "Delhi": (28.6139, 77.2090, "Asia/Kolkata"), "London": (51.5074, -0.1278, "Europe/London"),
    "Mumbai": (18.9750, 72.8258, "Asia/Kolkata"), "San Jose": (37.3382, -121.8863, "America/Los_Angeles"),
}


def iso(jd, tz):
    return vb.utc_from_jd(jd).astimezone(tz).replace(microsecond=0).isoformat()


def place(name):
    lat, lon, tz = PLACES[name]
    return {"name": name, "lat": lat, "lon": lon, "tz": tz}


def planet_block(jd, lagna_sign_idx=None):
    out = {}
    for name, pid in vb.PLANETS + [("Rahu", swe.MEAN_NODE)]:
        lon, spd = vb.sid_lon(jd, pid)
        d = vb.describe(lon)
        out[name] = {"sign": d["sign"], "lon": d["lon"], "nakshatra": d["nakshatra"], "pada": d["pada"],
                     "retro": spd < 0 if name != "Rahu" else True}
    k = (out["Rahu"]["lon"] + 180) % 360
    dk = vb.describe(k)
    out["Ketu"] = {"sign": dk["sign"], "lon": dk["lon"], "nakshatra": dk["nakshatra"], "pada": dk["pada"],
                   "retro": True}
    if lagna_sign_idx is not None:
        for p in out.values():
            p["house"] = (vb.SIGNS.index(p["sign"]) - lagna_sign_idx) % 12 + 1
    return out


def natal(user):
    uid, name, d, t, bplace, cur = user
    row = {"id": uid, "category": "mock", "label": name, "date": d, "time": t or "", "place": bplace,
           "lat": PLACES[bplace][0], "lon": PLACES[bplace][1], "tz": PLACES[bplace][2],
           "offset_override": "", "fold": 0}
    b = vb.compute(row)
    utc = datetime.fromisoformat(b["utc"])
    jd = vb.jd_from_utc(utc)
    trop_sun = swe.calc_ut(jd, swe.SUN)[0][0]
    lagna = b.get("lagna")
    lagna_idx = vb.SIGNS.index(lagna["sign"]) if lagna else None
    moon_opts = None
    if not t and b["moon_changes_sign_today"]:
        moon_opts = [b["moon_sign_start_of_day"], b["moon_sign_end_of_day"]]
    return {
        "contract": CONTRACT,
        "user_id": uid,
        "computed_at": datetime.now(timezone.utc).replace(microsecond=0).isoformat(),
        "engine": {"source": "swisseph-mock", "ayanamsa": "lahiri", "node": "mean",
                   "dasha_year_days": vb.YEAR_DAYS, "house_system": "whole_sign"},
        "birth": {"date": d, "time": t, "time_precision": "exact" if t else "unknown",
                  "place": place(bplace), "utc": b["utc"] if t else None,
                  "utc_offset_used": b["offset_used"] if t else None, "tz_flags": b["flags"]},
        "sun_sign_tropical": TROPICAL_SIGNS[int(trop_sun // 30)],
        "moon": {k: b["planets"]["Moon"][k] for k in ("sign", "lon", "nakshatra", "pada")},
        "moon_sign_options": moon_opts,
        "lagna": {"sign": lagna["sign"], "lon": lagna["lon"]} if lagna else None,
        "planets": planet_block(jd, lagna_idx) if t else
                   {k: v for k, v in planet_block(jd).items() if k != "Moon"} | {"Moon": None},
        "dasha": {"system": "vimshottari", "balance_at_birth_years": b["dasha"]["balance_years"],
                  "maha": b["dasha"]["maha"]},
    }


def segments(start, end, n):
    step = (end - start) / n
    return [(start + i * step, start + (i + 1) * step) for i in range(n)]


def daily(nat, day, city):
    lat, lon, tzname = PLACES[city]
    tz = ZoneInfo(tzname)
    mid = datetime.combine(day, datetime.min.time(), tz).astimezone(timezone.utc)
    jd0 = vb.jd_from_utc(mid)
    rise, sset = vb.sun_events(jd0, lat, lon)
    nrise, _ = vb.sun_events(jd0 + 1, lat, lon)
    wd = day.weekday()
    sun_l = vb.sid_lon(rise, swe.SUN)[0]
    moon_l = vb.sid_lon(rise, swe.MOON)[0]
    pan = vb.panchang(rise, sun_l, moon_l)

    # Moon nakshatra and sign change times within the next 24 h from sunrise
    def next_change(fn, j):
        base = fn(j)
        step = 1 / 96
        k = j
        while k < j + 1.2:
            if fn(k + step) != base:
                lo, hi = k, k + step
                for _ in range(30):
                    m = (lo + hi) / 2
                    lo, hi = (m, hi) if fn(m) == base else (lo, m)
                return hi
            k += step
        return None
    nak_fn = lambda j: int(vb.sid_lon(j, swe.MOON)[0] // vb.NAK)
    sign_fn = lambda j: int(vb.sid_lon(j, swe.MOON)[0] // 30)
    nak_end = next_change(nak_fn, rise)
    sign_chg = next_change(sign_fn, rise)

    eighths = segments(rise, sset, 8)
    def seg(n):
        a, b = eighths[n - 1]
        return {"start": iso(a, tz), "end": iso(b, tz)}
    mu = (sset - rise) / 15
    day_lord = vb.WEEKDAY_LORD[wd]
    h0 = vb.CHALDEAN.index(day_lord)
    hora = [{"start": iso(a, tz), "end": iso(b, tz), "lord": vb.CHALDEAN[(h0 + i) % 7], "part": "day"}
            for i, (a, b) in enumerate(segments(rise, sset, 12))]
    hora += [{"start": iso(a, tz), "end": iso(b, tz), "lord": vb.CHALDEAN[(h0 + 12 + i) % 7], "part": "night"}
             for i, (a, b) in enumerate(segments(sset, nrise, 12))]
    c0 = CHOG_DAY_START[wd]
    chog = [{"start": iso(a, tz), "end": iso(b, tz), "name": CHOG_NAMES[(c0 + i) % 7],
             "quality": CHOG_QUALITY[CHOG_NAMES[(c0 + i) % 7]], "part": "day"}
            for i, (a, b) in enumerate(segments(rise, sset, 8))]
    n0 = (c0 + 5) % 7
    chog += [{"start": iso(a, tz), "end": iso(b, tz), "name": CHOG_NAMES[(n0 - 2 * i) % 7],
              "quality": CHOG_QUALITY[CHOG_NAMES[(n0 - 2 * i) % 7]], "part": "night"}
             for i, (a, b) in enumerate(segments(sset, nrise, 8))]

    # Current dasha at sunrise
    today = day.isoformat()
    maha = next(m for m in nat["dasha"]["maha"] if m["start"] <= today < m["end"])
    antar = next(a for a in maha["antar"] if a["start"] <= today < a["end"])

    # Simple personal factors the rules layer reads (from natal Moon)
    tmoon_nak = nak_fn(rise)
    tr = planet_block(rise)
    personal = None
    if nat["moon"]:
        n_nak = vb.NAKSHATRAS.index(nat["moon"]["nakshatra"])
        tara_i = ((tmoon_nak - n_nak) % 27) % 9
        personal = {"tara": {"index": tara_i + 1, "name": TARA[tara_i]},
                    "moon_house_from_natal_moon": (vb.SIGNS.index(tr["Moon"]["sign"]) -
                                                   vb.SIGNS.index(nat["moon"]["sign"])) % 12 + 1}
    return {
        "contract": CONTRACT,
        "user_id": nat["user_id"],
        "date": today,
        "city": place(city),
        "sun": {"sunrise": iso(rise, tz), "sunset": iso(sset, tz), "next_sunrise": iso(nrise, tz)},
        "panchang": {"vara": day_lord, "tithi": pan["tithi"], "tithi_index": pan["tithi_index"],
                     "paksha": "Shukla" if pan["tithi_index"] <= 15 else "Krishna",
                     "yoga": pan["yoga"], "karana": pan["karana"],
                     "moon_nakshatra": vb.NAKSHATRAS[tmoon_nak], "moon_nakshatra_lord": NAK_LORD[tmoon_nak],
                     "moon_nakshatra_ends": iso(nak_end, tz) if nak_end else None,
                     "moon_sign": tr["Moon"]["sign"],
                     "moon_sign_changes_at": iso(sign_chg, tz) if sign_chg and sign_chg < nrise else None},
        "windows": {"rahu_kaal": seg(RAHU_SEG[wd]), "yamaganda": seg(YAMA_SEG[wd]),
                    "gulika": seg(GULIKA_SEG[wd]),
                    "abhijit": {"start": iso(rise + 7 * mu, tz), "end": iso(rise + 8 * mu, tz)},
                    "hora": hora, "choghadiya": chog},
        "transits": {k: {kk: v[kk] for kk in ("sign", "lon", "nakshatra", "retro")} for k, v in tr.items()},
        "current_dasha": {"maha": maha["lord"], "maha_ends": maha["end"],
                          "antar": antar["lord"], "antar_ends": antar["end"]},
        "personal": personal,
    }


def main():
    out = sys.argv[1]
    start = date.fromisoformat(sys.argv[2])
    days = int(sys.argv[3]) if len(sys.argv) > 3 else 1
    os.makedirs(out, exist_ok=True)
    for u in USERS:
        nat = natal(u)
        json.dump(nat, open(os.path.join(out, f"natal_{u[0]}.json"), "w"), indent=1)
        for i in range(days):
            d = start + timedelta(days=i)
            json.dump(daily(nat, d, u[5]), open(os.path.join(out, f"daily_{u[0]}_{d}.json"), "w"), indent=1)
    print(f"wrote mocks for {len(USERS)} users x {days} days to {out}")


if __name__ == "__main__":
    main()
