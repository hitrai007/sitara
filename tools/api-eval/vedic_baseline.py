"""Swiss Ephemeris baseline for the astrology API accuracy check.

Computes, for each test chart: UTC conversion (with ambiguity flags), sidereal
(Lahiri) planet longitudes, sign, nakshatra and pada, lagna, Vimshottari maha and
antardasha dates, panchang at birth (tithi, yoga, karana, vara by sunrise),
sunrise/sunset, hora at birth, and whether the Moon changed sign on the birth day.

Internal validation use only. pyswisseph is AGPL: running it on our own machine to
check vendors is fine; shipping it inside the app or a public backend needs the
AGPL route or the CHF 700 Professional License (decisions log D7).

Usage: python3 vedic_baseline.py charts.csv baseline.json [--node mean|true]
"""
import csv
import json
import os
import sys
from datetime import datetime, timedelta, timezone
from zoneinfo import ZoneInfo

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import swisseph as swe  # noqa: E402

swe.set_ephe_path(os.path.join(HERE, "ephe"))
swe.set_sid_mode(swe.SIDM_LAHIRI)

SIGNS = ["Aries", "Taurus", "Gemini", "Cancer", "Leo", "Virgo", "Libra",
         "Scorpio", "Sagittarius", "Capricorn", "Aquarius", "Pisces"]
NAKSHATRAS = ["Ashwini", "Bharani", "Krittika", "Rohini", "Mrigashira", "Ardra",
              "Punarvasu", "Pushya", "Ashlesha", "Magha", "Purva Phalguni",
              "Uttara Phalguni", "Hasta", "Chitra", "Swati", "Vishakha", "Anuradha",
              "Jyeshtha", "Mula", "Purva Ashadha", "Uttara Ashadha", "Shravana",
              "Dhanishta", "Shatabhisha", "Purva Bhadrapada", "Uttara Bhadrapada",
              "Revati"]
DASHA_LORDS = ["Ketu", "Venus", "Sun", "Moon", "Mars", "Rahu", "Jupiter", "Saturn", "Mercury"]
DASHA_YEARS = {"Ketu": 7, "Venus": 20, "Sun": 6, "Moon": 10, "Mars": 7, "Rahu": 18,
               "Jupiter": 16, "Saturn": 19, "Mercury": 17}
YEAR_DAYS = 365.25  # convention; JH default is also selectable. Vendors vary (365.2422, 360).
TITHIS = (["Shukla " + n for n in ["Pratipada", "Dwitiya", "Tritiya", "Chaturthi", "Panchami",
           "Shashthi", "Saptami", "Ashtami", "Navami", "Dashami", "Ekadashi", "Dwadashi",
           "Trayodashi", "Chaturdashi"]] + ["Purnima"] +
          ["Krishna " + n for n in ["Pratipada", "Dwitiya", "Tritiya", "Chaturthi", "Panchami",
           "Shashthi", "Saptami", "Ashtami", "Navami", "Dashami", "Ekadashi", "Dwadashi",
           "Trayodashi", "Chaturdashi"]] + ["Amavasya"])
YOGAS = ["Vishkambha", "Priti", "Ayushman", "Saubhagya", "Shobhana", "Atiganda", "Sukarma",
         "Dhriti", "Shula", "Ganda", "Vriddhi", "Dhruva", "Vyaghata", "Harshana", "Vajra",
         "Siddhi", "Vyatipata", "Variyan", "Parigha", "Shiva", "Siddha", "Sadhya", "Shubha",
         "Shukla", "Brahma", "Indra", "Vaidhriti"]
MOVABLE_KARANAS = ["Bava", "Balava", "Kaulava", "Taitila", "Garaja", "Vanija", "Vishti"]
WEEKDAY_LORD = ["Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Sun"]  # Mon=0
CHALDEAN = ["Saturn", "Jupiter", "Mars", "Sun", "Venus", "Mercury", "Moon"]
PLANETS = [("Sun", swe.SUN), ("Moon", swe.MOON), ("Mars", swe.MARS), ("Mercury", swe.MERCURY),
           ("Jupiter", swe.JUPITER), ("Venus", swe.VENUS), ("Saturn", swe.SATURN)]
NAK = 360 / 27


def jd_from_utc(dt):
    h = dt.hour + dt.minute / 60 + dt.second / 3600
    return swe.julday(dt.year, dt.month, dt.day, h, swe.GREG_CAL)


def utc_from_jd(jd):
    y, m, d, h = swe.revjul(jd, swe.GREG_CAL)
    return datetime(y, m, d, tzinfo=timezone.utc) + timedelta(hours=h)


def local_to_utc(date_s, time_s, tzname, override_offset=None, fold=0):
    """Return (utc datetime, offset string, flags)."""
    flags = []
    naive = datetime.fromisoformat(f"{date_s}T{time_s}")
    if override_offset:
        sign = -1 if override_offset.startswith("-") else 1
        hh, mm = override_offset.lstrip("+-").split(":")[:2]
        off = timedelta(hours=int(hh), minutes=int(mm)) * sign
        flags.append("offset_override")
        return (naive - off).replace(tzinfo=timezone.utc), override_offset, flags
    tz = ZoneInfo(tzname)
    a = naive.replace(tzinfo=tz, fold=0)
    b = naive.replace(tzinfo=tz, fold=1)
    if a.utcoffset() != b.utcoffset():
        # Either ambiguous (fall back) or nonexistent (spring forward).
        ra = a.astimezone(timezone.utc).astimezone(tz).replace(tzinfo=None)
        flags.append("ambiguous_time" if ra == naive else "nonexistent_time")
    chosen = naive.replace(tzinfo=tz, fold=fold)
    off = chosen.utcoffset()
    return chosen.astimezone(timezone.utc), str(off), flags


def sid_lon(jd, pid):
    xx, _ = swe.calc_ut(jd, pid, swe.FLG_SWIEPH | swe.FLG_SIDEREAL | swe.FLG_SPEED)
    return xx[0] % 360, xx[3]


def describe(lon):
    n = int(lon // NAK)
    return {"lon": round(lon, 5), "sign": SIGNS[int(lon // 30)], "deg_in_sign": round(lon % 30, 4),
            "nakshatra": NAKSHATRAS[n], "pada": int((lon % NAK) // (NAK / 4)) + 1}


def vimshottari(moon_lon, birth_utc):
    n = int(moon_lon // NAK)
    lord_i = n % 9
    frac_left = 1 - (moon_lon % NAK) / NAK
    lord = DASHA_LORDS[lord_i]
    start = birth_utc - timedelta(days=DASHA_YEARS[lord] * YEAR_DAYS * (1 - frac_left))
    out = []
    t = start
    for k in range(9):
        L = DASHA_LORDS[(lord_i + k) % 9]
        length = DASHA_YEARS[L] * YEAR_DAYS
        antars = []
        ta = t
        for j in range(9):
            A = DASHA_LORDS[(lord_i + k + j) % 9]
            alen = length * DASHA_YEARS[A] / 120
            antars.append({"lord": A, "start": ta.date().isoformat(),
                           "end": (ta + timedelta(days=alen)).date().isoformat()})
            ta += timedelta(days=alen)
        out.append({"lord": L, "start": t.date().isoformat(),
                    "end": (t + timedelta(days=length)).date().isoformat(), "antar": antars})
        t += timedelta(days=length)
    return {"balance_years": round(DASHA_YEARS[lord] * frac_left, 4), "maha": out}


def sun_events(jd_local_midnight_utc, lat, lon):
    geopos = (lon, lat, 0)
    flags = swe.BIT_DISC_CENTER  # Hindu convention: centre of disc, with refraction
    try:
        rise = swe.rise_trans(jd_local_midnight_utc, swe.SUN, swe.CALC_RISE | flags, geopos)[1][0]
        sset = swe.rise_trans(jd_local_midnight_utc, swe.SUN, swe.CALC_SET | flags, geopos)[1][0]
    except swe.Error:
        return None, None
    return (rise if rise > 0 else None), (sset if sset > 0 else None)


def panchang(jd, sun, moon):
    diff = (moon - sun) % 360
    t = int(diff // 12)
    y = int(((sun + moon) % 360) // NAK)
    k = int(diff // 6)
    if k == 0:
        kar = "Kimstughna"
    elif k >= 57:
        kar = ["Shakuni", "Chatushpada", "Naga"][k - 57]
    else:
        kar = MOVABLE_KARANAS[(k - 1) % 7]
    return {"tithi": TITHIS[t], "tithi_index": t + 1, "yoga": YOGAS[y], "karana": kar}


def hora_at(jd, rise, sset, next_rise, prev_set, prev_rise, weekday_of_rise):
    """Planetary hour ruler: 12 equal parts of day, 12 of night, starting from day lord."""
    if rise is None:
        return None
    if jd >= rise and jd < sset:
        part = int((jd - rise) / ((sset - rise) / 12))
        idx = part
        day_lord = WEEKDAY_LORD[weekday_of_rise]
    elif jd >= sset:
        part = int((jd - sset) / ((next_rise - sset) / 12))
        idx = 12 + part
        day_lord = WEEKDAY_LORD[weekday_of_rise]
    else:  # before sunrise: belongs to previous Vedic day night
        part = int((jd - prev_set) / ((rise - prev_set) / 12))
        idx = 12 + part
        day_lord = WEEKDAY_LORD[(weekday_of_rise - 1) % 7]
    start = CHALDEAN.index(day_lord)
    return CHALDEAN[(start + idx) % 7]


def compute(row, node="mean"):
    res = {"id": row["id"], "category": row["category"], "label": row["label"], "input": dict(row)}
    tzname = row["tz"]
    known_time = bool(row["time"].strip())
    time_s = row["time"].strip() or "12:00"
    utc, off, flags = local_to_utc(row["date"], time_s, tzname, row.get("offset_override") or None,
                                   int(row.get("fold") or 0))
    iana_utc, iana_off, _ = local_to_utc(row["date"], time_s, tzname, None, int(row.get("fold") or 0))
    if not known_time:
        flags.append("time_unknown_noon_used")
    res.update({"utc": utc.isoformat(), "offset_used": off, "iana_offset": iana_off, "flags": flags})
    jd = jd_from_utc(utc)
    lat, lon = float(row["lat"]), float(row["lon"])
    res["ayanamsa_lahiri"] = round(swe.get_ayanamsa_ut(jd), 6)

    planets = {}
    for name, pid in PLANETS:
        L, spd = sid_lon(jd, pid)
        d = describe(L)
        d["retro"] = spd < 0
        planets[name] = d
    rahu_id = swe.MEAN_NODE if node == "mean" else swe.TRUE_NODE
    r, _ = sid_lon(jd, rahu_id)
    planets["Rahu"] = describe(r)
    planets["Ketu"] = describe((r + 180) % 360)
    res["planets"] = planets
    res["node_type"] = node

    if known_time:
        cusps, ascmc = swe.houses_ex(jd, lat, lon, b"W", swe.FLG_SIDEREAL)
        res["lagna"] = describe(ascmc[0] % 360)
    moon = planets["Moon"]["lon"]
    sun = planets["Sun"]["lon"]
    res["dasha"] = vimshottari(moon, utc)
    res["panchang"] = panchang(jd, sun, moon)

    # Local day boundaries (in the offset actually used) for sunrise, hora and Moon sign change.
    # With an override, the override offset applies all day. Otherwise use the IANA zone,
    # so a DST change during the day (fall-back, spring-forward) is honoured.
    if row.get("offset_override"):
        fixed = timezone(-(utc.replace(tzinfo=None) - datetime.fromisoformat(f"{row['date']}T{time_s}")))
        ltz = fixed
    else:
        ltz = ZoneInfo(tzname)
    local_mid_utc = datetime.fromisoformat(row["date"] + "T00:00").replace(tzinfo=ltz).astimezone(timezone.utc)
    jd0 = jd_from_utc(local_mid_utc)
    rise, sset = sun_events(jd0, lat, lon)
    prev_rise, prev_set = sun_events(jd0 - 1, lat, lon)
    next_rise, _ = sun_events(jd0 + 1, lat, lon)
    def loc(j):
        return utc_from_jd(j).astimezone(ltz).strftime("%H:%M:%S") if j else None
    res["sunrise_local"], res["sunset_local"] = loc(rise), loc(sset)
    if rise:
        weekday = utc_from_jd(rise).astimezone(ltz).weekday()
        vedic_wd = weekday if jd >= rise else (weekday - 1) % 7
        res["panchang"]["vara"] = WEEKDAY_LORD[vedic_wd] + " day"
        if known_time:
            res["hora_at_birth"] = hora_at(jd, rise, sset, next_rise, prev_set, prev_rise, weekday)
    else:
        flags.append("no_sunrise_polar")

    m0 = sid_lon(jd0, swe.MOON)[0]
    m1 = sid_lon(jd0 + 1, swe.MOON)[0]
    res["moon_sign_start_of_day"] = SIGNS[int(m0 // 30)]
    res["moon_sign_end_of_day"] = SIGNS[int(m1 // 30)]
    res["moon_changes_sign_today"] = int(m0 // 30) != int(m1 // 30)
    res["moon_nak_margin_deg"] = round(min(moon % NAK, NAK - moon % NAK), 4)
    if "lagna" in res:
        lg = res["lagna"]["lon"]
        res["lagna_sign_margin_deg"] = round(min(lg % 30, 30 - lg % 30), 4)
    # Minutes of clock error that would flip Moon nakshatra (Moon ~0.55 deg/hour)
    res["minutes_to_flip_nakshatra"] = round(res["moon_nak_margin_deg"] / (13.2 / 24 / 60), 1)
    return res


def main():
    src, dst = sys.argv[1], sys.argv[2]
    node = "true" if "--node" in sys.argv and sys.argv[sys.argv.index("--node") + 1] == "true" else "mean"
    rows = list(csv.DictReader(open(src)))
    out = [compute(r, node) for r in rows]
    json.dump({"engine": f"Swiss Ephemeris {swe.version}, Lahiri, {node} node, whole sign lagna, "
                         f"dasha year {YEAR_DAYS} d, sunrise disc centre with refraction",
               "charts": out}, open(dst, "w"), indent=1)
    print(f"wrote {len(out)} charts to {dst}")


if __name__ == "__main__":
    main()
