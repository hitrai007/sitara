"""Make reading/v0 mocks from chart contract v1 mocks.

A templated stand-in for the rules layer plus LLM, so the UI has realistic, varied copy.
It follows the rules layer doc's starting scores (tara, chandra, bands, windows) closely enough
to feel right, but it is NOT the production engine. Weights are the doc's guesses.

Usage: python3 tools/make_readings.py            (reads mocks/, writes mocks/readings/)
No dependencies beyond the standard library. No em dashes in any string.
"""
import glob
import hashlib
import json
import os
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOCKS = os.path.join(ROOT, "mocks")
OUT = os.path.join(MOCKS, "readings")

FIRST_NAMES = {"u_asha": "Asha", "u_rohan": "Rohan", "u_meera": "Meera", "u_james": "James", "u_priya": "Priya"}

SIGNS = ["Aries", "Taurus", "Gemini", "Cancer", "Leo", "Virgo", "Libra", "Scorpio",
         "Sagittarius", "Capricorn", "Aquarius", "Pisces"]
SIGN_LORD = {"Aries": "Mars", "Taurus": "Venus", "Gemini": "Mercury", "Cancer": "Moon", "Leo": "Sun",
             "Virgo": "Mercury", "Libra": "Venus", "Scorpio": "Mars", "Sagittarius": "Jupiter",
             "Capricorn": "Saturn", "Aquarius": "Saturn", "Pisces": "Jupiter"}
ORDINAL = ["", "1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th", "9th", "10th", "11th", "12th"]

# Rules layer starting scores (guesses, to calibrate)
TARA_SCORE = {1: -1, 2: 2, 3: -2, 4: 1, 5: -2, 6: 2, 7: -3, 8: 1, 9: 2}
TARA_PLAIN = {
    1: ("a star that mirrors your own", "you may feel things a little more personally"),
    2: ("a star of plenty for you", "money and resources flow more easily"),
    3: ("a star of small obstacles for you", "plans may need a second try"),
    4: ("a star of comfort for you", "the body and home feel settled"),
    5: ("a star of friction for you", "small delays and crossed wires are more likely"),
    6: ("a star of achievement for you", "effort turns into results"),
    7: ("a low-energy star for you", "your battery runs lower than usual"),
    8: ("a friendly star for you", "people are more willing to help"),
    9: ("a deeply supportive star for you", "the people around you have your back"),
}
CHANDRA_SCORE = {1: 1, 2: -1, 3: 2, 4: -1, 5: -1, 6: 2, 7: 1, 8: -3, 9: -1, 10: 2, 11: 3, 12: -2}
CHANDRA_PLAIN = {
    1: "your feelings sit close to the surface, and that is a strength today",
    2: "your mind turns to money, food and family",
    3: "you have more courage than usual to start and follow through",
    4: "you want comfort and home more than the outside world",
    5: "your heart leads, which is lovely for play and less good for big bets",
    6: "you are sharp at clearing problems and beating a to-do list",
    7: "your attention goes to partners and the people you deal with",
    8: "this is the Moon's most tender spot for you, so energy and mood run lower",
    9: "you look for meaning, advice and a bigger picture",
    10: "your work and public side get the spotlight",
    11: "wishes, gains and friends come together",
    12: "you need rest and quiet, and spending comes more easily",
}
TOPIC = {  # transit Moon house -> (area, flavour for copy)
    1: ("health", "your energy and how you come across"),
    2: ("money", "savings, family and the way you speak"),
    3: ("work", "messages, outreach and short trips"),
    4: ("love", "home, family and comfort"),
    5: ("love", "romance, children and play"),
    6: ("work", "chores, competition and health routines"),
    7: ("love", "partners, deals and agreements"),
    8: ("health", "hidden matters, research and rest"),
    9: ("mind", "mentors, luck and travel"),
    10: ("work", "your career and how you are seen"),
    11: ("money", "gains, friends and wishes"),
    12: ("money", "expenses, rest and closing loops"),
}
AREA_NAME = {"work": "work", "money": "money", "love": "love and family", "health": "health and energy",
             "mind": "mind and mood"}
COUPLING = {"mind": 1.0, "health": 0.8, "work": 0.7, "money": 0.7, "love": 0.7}
KARAKA = {"work": {"Sun", "Saturn", "Mercury"}, "money": {"Mercury", "Jupiter", "Venus"},
          "love": {"Venus", "Moon"}, "health": {"Sun", "Mars"}, "mind": {"Moon", "Jupiter"}}
FRIENDS = {
    "Sun": {"Moon", "Mars", "Jupiter"}, "Moon": {"Sun", "Mercury"}, "Mars": {"Sun", "Moon", "Jupiter"},
    "Mercury": {"Sun", "Venus"}, "Jupiter": {"Sun", "Moon", "Mars"}, "Venus": {"Mercury", "Saturn"},
    "Saturn": {"Mercury", "Venus"},
}
ENEMIES = {
    "Sun": {"Venus", "Saturn"}, "Moon": set(), "Mars": {"Mercury"}, "Mercury": {"Moon"},
    "Jupiter": {"Mercury", "Venus"}, "Venus": {"Sun", "Moon"}, "Saturn": {"Sun", "Moon", "Mars"},
}
PLANET_THEME = {
    "Sun": "confidence and authority", "Moon": "feelings and family", "Mars": "energy and drive",
    "Mercury": "talks, numbers and paperwork", "Jupiter": "growth, advice and good judgement",
    "Venus": "comfort, beauty and relationships", "Saturn": "patience, duty and steady work",
    "Rahu": "ambition and the new", "Ketu": "letting go and inner focus",
}
RIKTA = ("Chaturthi", "Navami", "Chaturdashi")

ACTIONS = {
    ("work", True): ["send the message you have been sitting on", "ask for the thing you need at work",
                     "start the task you keep pushing back"],
    ("work", False): ["finish one small task fully", "tidy your list before adding to it",
                      "reply to the easy emails first"],
    ("money", True): ["settle a pending bill or claim", "have the money talk you have been planning",
                      "review one subscription and keep what you love"],
    ("money", False): ["hold off on big purchases", "check one bill before you pay it",
                       "write down what you spent today"],
    ("love", True): ["plan the dinner you keep postponing", "call someone you miss",
                     "say the kind thing out loud"],
    ("love", False): ["listen a little longer before you answer", "keep plans simple at home",
                      "give a little extra patience to the people closest to you"],
    ("health", True): ["take a long walk in daylight", "start the routine you keep meaning to try",
                       "move your body for twenty minutes"],
    ("health", False): ["go to bed a little earlier", "drink more water than usual",
                        "keep your evening slow and light"],
    ("mind", True): ["ask someone wiser for their view", "read something that lifts you",
                     "make a plan for something you want"],
    ("mind", False): ["write down what is on your mind", "take ten quiet minutes for yourself",
                      "keep the news and noise low"],
}

REMEDIES = {  # planet -> list of (kind, title, text, why)
    "Moon": [("water", "Drink water slowly",
              "Keep a glass of water close and take slow sips through the day. Let each one feel like a small pause.",
              "The Moon rules water and the mind, so calm water helps calm the mood."),
             ("mantra", "Om Som Somaya Namah",
              "Say it softly 11 times, morning or night. Let your breath slow down with the words.",
              "This is the Moon's own mantra, a gentle way to steady the heart."),
             ("colour", "Wear something white or silver",
              "A white shirt, a silver ring, even a pale scarf. Something soft and light, like moonlight.",
              "White is the Moon's colour, a quiet reminder to stay cool and kind.")],
    "Mars": [("habit", "Move before noon",
              "A brisk walk, a few stairs, a short run. Let your body burn off the extra heat early.",
              "Mars is energy. Used early, it turns into drive instead of irritation."),
             ("mantra", "Om Angarakaya Namah",
              "Say it 9 times before a demanding task, steady and unhurried.",
              "Mars' mantra channels courage without the sharp edges.")],
    "Mercury": [("colour", "Wear a touch of green",
                 "A green top, a leaf on your desk, a green pen. Small is enough.",
                 "Green belongs to Mercury, the planet of clear words and quick thinking."),
                ("mantra", "Om Budhaya Namah",
                 "Say it 7 times before an important conversation or email.",
                 "Mercury's mantra helps the right words arrive at the right time.")],
    "Jupiter": [("habit", "Thank a teacher",
                 "Send a short note to someone who once taught you something. One line is plenty.",
                 "Jupiter is the teacher. Honouring one invites good advice back to you."),
                ("colour", "Wear something yellow",
                 "A soft yellow, like early sun. A scarf, a shirt or a flower on the table.",
                 "Yellow is Jupiter's colour, linked with growth and good judgement.")],
    "Venus": [("habit", "Bring fresh flowers home",
               "Even one stem in a glass. Put it where you will see it this evening.",
               "Venus loves beauty and ease, and small beauty softens the whole day."),
              ("mantra", "Om Shukraya Namah",
               "Say it 6 times in the evening, slowly, with your eyes closed.",
               "Venus' mantra invites warmth into relationships.")],
    "Saturn": [("habit", "Clear one small corner",
                "A drawer, a desk, a shelf. Finish it completely, then stop.",
                "Saturn rewards patient, finished work, even tiny pieces of it."),
               ("mantra", "Om Shanaischaraya Namah",
                "Say it 8 times, slowly. Saturn likes things done without rush.",
                "Saturn's mantra turns heaviness into steadiness.")],
    "Sun": [("habit", "Catch the morning light",
             "Step outside within an hour of sunrise and let the light reach your face for a few minutes.",
             "The Sun is vitality and confidence, and its light is the simplest way to borrow some."),
            ("mantra", "Om Suryaya Namah",
             "Say it 12 times facing east in the morning.",
             "The Sun's mantra wakes up energy and self-belief.")],
    "Rahu": [("habit", "Unplug for twenty minutes",
              "Put the phone in another room and do one thing with your hands.",
              "Rahu stirs restlessness, and a short break from screens settles it.")],
    "Ketu": [("habit", "Sit quietly for five minutes",
              "No goal, no app. Just sit and notice your breath.",
              "Ketu is the inner world, and stillness is its remedy.")],
}

BAND_ORDER = ["rough", "careful", "steady", "good", "strong"]


def band(x):
    if x <= -3:
        return "rough"
    if x < -1:
        return "careful"
    if x <= 1:
        return "steady"
    if x < 3:
        return "good"
    return "strong"


def clip(x, lo, hi):
    return max(lo, min(hi, x))


def iso(s):
    return datetime.fromisoformat(s)


def clock(s):
    """'2026-12-01T16:05:00+05:30' -> '4:05pm', from the string's own local time."""
    hh, mm = int(s[11:13]), int(s[14:16])
    suffix = "am" if hh < 12 else "pm"
    h12 = hh % 12 or 12
    return f"{h12}{suffix}" if mm == 0 else f"{h12}:{mm:02d}{suffix}"


def span(a, b):
    ca, cb = clock(a), clock(b)
    if ca[-2:] == cb[-2:]:
        ca = ca[:-2]
    return f"{ca} to {cb}"


def between(a, b):
    ca, cb = clock(a), clock(b)
    if ca[-2:] == cb[-2:]:
        ca = ca[:-2]
    return f"between {ca} and {cb}"


def the(planet):
    return f"the {planet}" if planet in ("Sun", "Moon") else planet


def pick(options, *keys):
    h = int(hashlib.sha1("|".join(map(str, keys)).encode()).hexdigest(), 16)
    return options[h % len(options)]


def house_from(sign_from, sign_to):
    return (SIGNS.index(sign_to) - SIGNS.index(sign_from)) % 12 + 1


def overlaps(a0, a1, b0, b1):
    return a0 < b1 and b0 < a1


def make(natal, daily, prev):
    uid, date = daily["user_id"], daily["date"]
    name = FIRST_NAMES.get(uid, "friend")
    known = natal["birth"]["time_precision"] == "exact"
    confidence = "high" if known else "low"
    natal_moon = natal["moon"]["sign"]
    lagna = natal["lagna"]["sign"] if natal.get("lagna") else None
    p = daily["panchang"]
    tz_sample = daily["sun"]["sunrise"]
    day_start = iso(date + "T06:00:00" + tz_sample[-6:])
    day_end = iso(date + "T23:00:00" + tz_sample[-6:])

    # Step 1 and 2: segments and valence
    tara_i = daily["personal"]["tara"]["index"] if (known and daily.get("personal")) else None
    house = daily["personal"]["moon_house_from_natal_moon"]
    cuts = []
    if p.get("moon_nakshatra_ends") and day_start < iso(p["moon_nakshatra_ends"]) < day_end:
        cuts.append(("nak", iso(p["moon_nakshatra_ends"]), p["moon_nakshatra_ends"]))
    if p.get("moon_sign_changes_at") and day_start < iso(p["moon_sign_changes_at"]) < day_end:
        cuts.append(("sign", iso(p["moon_sign_changes_at"]), p["moon_sign_changes_at"]))
    cuts.sort(key=lambda c: c[1])
    segs, t_prev, s_prev = [], day_start, day_start.isoformat()
    ti, hs = tara_i, house
    for kind, t, s in cuts + [("end", day_end, day_end.isoformat())]:
        v = CHANDRA_SCORE[hs] + (TARA_SCORE[ti] if ti else 0)
        segs.append({"start": s_prev, "end": s, "v": v, "tara": ti, "house": hs,
                     "hours": (t - t_prev).total_seconds() / 3600})
        if kind == "nak" and ti:
            ti = ti % 9 + 1
        if kind == "sign":
            hs = hs % 12 + 1
        t_prev, s_prev = t, s
    if not known:  # low confidence: no split-day claims, one segment
        segs = [{"start": day_start.isoformat(), "end": day_end.isoformat(), "v": CHANDRA_SCORE[house],
                 "tara": None, "house": house, "hours": 17}]
    total_h = sum(s["hours"] for s in segs)
    v_day = sum(s["v"] * s["hours"] for s in segs) / total_h
    jump_i = max(range(1, len(segs)), key=lambda i: abs(segs[i]["v"] - segs[i - 1]["v"]), default=0)
    split = jump_i > 0 and abs(segs[jump_i]["v"] - segs[jump_i - 1]["v"]) >= 4
    before, after = (segs[jump_i - 1], segs[jump_i]) if split else (segs[0], segs[-1])
    tone = "split" if split else band(v_day)

    # Step 3 and 4: areas, topic, salience
    moon_now = p["moon_sign"]
    topic_house = house_from(lagna, moon_now) if lagna else house
    topic_area, topic_flavour = TOPIC[topic_house]
    flavour = {a: 0 for a in COUPLING}
    if tara_i == 2:
        flavour["money"] += 1
    if tara_i == 6:
        flavour["work"] += 1
    if tara_i == 7:
        flavour["health"] -= 1
    scores = {a: clip(clip(COUPLING[a] * v_day, -3, 3) + flavour[a], -5, 5) for a in COUPLING}
    salience = {a: 1.5 * (a == topic_area) + abs(scores[a]) for a in COUPLING}
    if prev and prev["headline_area"] in salience:
        salience[prev["headline_area"]] -= 1  # light anti-repetition
    headline_area = max(salience, key=salience.get)
    positive = scores[headline_area] >= 0

    # Step 5: start flag
    tithi_name = p["tithi"].split()[-1]
    start_flag = "begin" if (v_day >= 1 and tithi_name not in RIKTA and "Amavasya" not in p["tithi"]
                             and p["yoga"] not in ("Vyatipata", "Vaidhriti")) else "maintain"

    # Windows
    w = daily["windows"]
    blocked = [w[k] for k in ("rahu_kaal", "yamaganda", "gulika") if w.get(k) and w[k].get("start")]
    ref_lord = SIGN_LORD[lagna] if lagna else SIGN_LORD[natal_moon]
    send = iso(date + "T07:30:00" + tz_sample[-6:])
    best, best_score = None, -99
    for h in w.get("hora", []):
        a, b = iso(h["start"]), iso(h["end"])
        if a < send or b > day_end.replace(hour=21):
            continue
        if any(overlaps(a, b, iso(x["start"]), iso(x["end"])) for x in blocked):
            continue
        seg_v = next((s["v"] for s in segs if iso(s["start"]) <= a < iso(s["end"])), v_day)
        lord = h["lord"]
        sc = seg_v
        sc += 1 if lord in FRIENDS.get(ref_lord, set()) or lord == ref_lord else 0
        sc -= 1 if lord in ENEMIES.get(ref_lord, set()) else 0
        sc += 0.5 if lord in KARAKA[headline_area] else 0
        if any(c["quality"] == "good" and overlaps(a, b, iso(c["start"]), iso(c["end"])) for c in w.get("choghadiya", [])):
            sc += 0.5
        if h["part"] == "night":
            sc -= 0.75  # prefer daylight for action
        if sc > best_score:
            best, best_score = h, sc
    rk = w.get("rahu_kaal") or {}

    action = pick(ACTIONS[(headline_area, positive)], uid, date, headline_area)
    best_line = avoid_line = None
    if best:
        best_line = {"start": best["start"], "end": best["end"],
                     "text": f"Your best hour is {span(best['start'], best['end'])}. Use it to {action}."}
    if rk.get("start"):
        avoid_line = {"start": rk["start"], "end": rk["end"],
                      "text": f"Keep {span(rk['start'], rk['end'])} free of fresh starts and big decisions."}

    # Copy
    area = AREA_NAME[headline_area]
    first_day = prev is None
    lead = f"{name}, " if first_day else ""
    if not known:
        moon_label = f"{natal_moon} Moons"
        if tone in ("good", "strong"):
            headline = f"A bright day for {moon_label}."
        elif tone in ("careful", "rough"):
            headline = f"A gentle, go-slow day for {moon_label}."
        else:
            headline = f"An even day for {moon_label}."
        headline = lead + headline[0].lower() + headline[1:] if lead else headline
    elif tone == "split":
        early_better = before["v"] > after["v"]
        turn = clock(after["start"])
        headline = (f"{lead}strong start, softer after {turn}." if early_better
                    else f"{lead}slow start, things click after {turn}.")
    else:
        headline = {
            "strong": f"{lead}a day that carries you.",
            "good": f"{lead}a good day for {area}.",
            "steady": f"{lead}an even, steady day.",
            "careful": f"{lead}go gently with {area} today.",
            "rough": f"{lead}a low-battery day. Protect your energy.",
        }[tone]
    headline = headline[0].upper() + headline[1:]

    if best:
        notification = f"{action[0].upper() + action[1:]} {between(best['start'], best['end'])}."
    else:
        notification = f"{area.capitalize()} looks {band(scores[headline_area])} today."
    if len(notification) > 90:
        notification = notification[:87].rsplit(" ", 1)[0] + "..."

    feel = {
        "strong": "Today has a tailwind. Things you push on are likely to move, and people meet you halfway.",
        "good": "Today leans kind. There is room to get things done without forcing them.",
        "steady": "Nothing loud is coming today, which is its own kind of gift. Small, finished things count.",
        "careful": "Today asks for a little more care than usual. It is not a bad day, just one to take slowly.",
        "rough": "Your battery may run low today, and that is okay. Do less, and do it kindly.",
        "split": "Today has two moods, and knowing when it turns helps you use both.",
    }[tone]
    if not known:
        summary = (f"For {natal_moon} Moons, {CHANDRA_PLAIN[house]}. {feel}")
    else:
        summary = f"{feel} With the Moon where it is for you, {CHANDRA_PLAIN[segs[0]['house']]}."
    body = []
    if split:
        a_band, b_band = band(before["v"]), band(after["v"])
        body.append(f"Until {clock(after['start'])} the day feels {a_band}. After that it turns {b_band}. "
                    f"If you can, save what matters for the {'earlier' if before['v'] > after['v'] else 'later'} part.")
    best_area = max(scores, key=scores.get)
    low_area = min(scores, key=scores.get)
    focus = f"{area}, especially {topic_flavour}" if headline_area == topic_area else area
    body.append(f"The day lands most on {focus}. "
                + ("It is a good moment to act on it." if positive else "Keep things simple there and you will be fine."))
    if best_area != low_area:
        body.append(f"{AREA_NAME[best_area].capitalize()} looks the brightest today, while "
                    f"{AREA_NAME[low_area]} wants a softer touch. Lean on the first, go easy on the second.")
    if best_line:
        body.append(f"If you only do one thing, {action} {between(best['start'], best['end'])}. "
                    + ("That hour is on your side." if best_score > 0 else "It is the calmest hour you have today."))
    else:
        body.append("There is no clear standout hour today, so move at your own pace.")

    area_lines = {}
    for a, s in scores.items():
        bnd = band(s)
        txt = {
            "strong": "Wind at your back.", "good": "Open and easy.", "steady": "Even, nothing to push.",
            "careful": "Go gently here.", "rough": "Protect this today.",
        }[bnd]
        area_lines[a] = {"band": bnd, "text": txt}

    # Why: top drivers, plain and causal
    why = []
    why.append({"reason_id": "chandra", "title": f"Your Moon sign is {natal_moon}",
                "text": f"Today's Moon is in {moon_now}, the {ORDINAL[house]} sign from your {natal_moon} Moon. "
                        f"In that spot, {CHANDRA_PLAIN[house]}."})
    if tara_i:
        star, effect = TARA_PLAIN[tara_i]
        why.append({"reason_id": "tara", "title": f"The Moon is in {p['moon_nakshatra']}",
                    "text": f"{p['moon_nakshatra']} is {star}, so {effect}."
                            + (f" It moves on at {clock(p['moon_nakshatra_ends'])}." if any(
                                c[0] == "nak" for c in cuts) else "")})
    if lagna:
        why.append({"reason_id": "topic", "title": f"Your rising sign is {lagna}",
                    "text": f"From {lagna} rising, today's Moon falls in your {ORDINAL[topic_house]} house, "
                            f"the part of life linked to {topic_flavour}. That is why {AREA_NAME[topic_area]} is in focus."})
    if known and daily.get("current_dasha"):
        cd = daily["current_dasha"]
        why.append({"reason_id": "dasha", "title": f"You are in a {cd['maha']} chapter",
                    "text": f"Your long {cd['maha']} period is about {PLANET_THEME[cd['maha']]}. Inside it, "
                            f"{cd['antar']} leads until {cd['antar_ends'][:4]}, adding {PLANET_THEME[cd['antar']]}."})
    if not known:
        why.append({"reason_id": "confidence", "title": "Why this is broad",
                    "text": "Without a birth time we read from your Moon sign alone, so this reading is shared "
                            "with others born under the same Moon. Add a time range to make it yours."})
    why = why[:3] if known else why

    # Remedies (engine picks the planet, with a reason)
    planets = ["Moon"] if v_day < 1 else [sorted(KARAKA[headline_area])[0]]
    second = p["moon_nakshatra_lord"]
    if second not in planets:
        planets.append(second)
    remedies = []
    for pl in planets[:2]:
        kind, title, text, reason = pick(REMEDIES[pl], uid, date, pl)
        remedies.append({"planet": pl, "kind": kind, "title": title, "text": text, "why": reason})
    callback = None
    if prev:
        prev_titles = {r["title"]: r for r in prev["home"]["remedies"]}
        for r in remedies:
            if r["title"] in prev_titles and r["kind"] == "mantra":
                callback = (f"Yesterday you had {r['title']} too. Today a few quiet repetitions are enough, "
                            f"and you can add a white flower nearby for a little extra calm.")
                break
            if r["planet"] in {x["planet"] for x in prev["home"]["remedies"]}:
                callback = (f"{'The ' + r['planet'] if r['planet'] in ('Sun', 'Moon') else r['planet']} asked for a little care yesterday as well. Keep the same gentle rhythm, "
                            f"it is building something.")
                break

    return {
        "contract": "reading/v0",
        "generator": "tools/make_readings.py (templated mock, not the production engine)",
        "user_id": uid, "first_name": name, "date": date,
        "confidence": confidence, "tone": tone, "start_flag": start_flag,
        "headline_area": headline_area,
        "notification": notification,
        "home": {
            "headline": headline,
            "summary": summary,
            "body": body,
            "area_lines": area_lines,
            "window_lines": {"best": best_line, "avoid": avoid_line},
            "segments": [{"start": s["start"], "end": s["end"], "band": band(s["v"])} for s in segs],
            "why": why,
            "remedies": remedies,
            "remedy_callback": callback,
        },
    }


def main():
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for natal_path in sorted(glob.glob(os.path.join(MOCKS, "natal_*.json"))):
        natal = json.load(open(natal_path))
        uid = natal["user_id"]
        prev = None
        for daily_path in sorted(glob.glob(os.path.join(MOCKS, f"daily_{uid}_*.json"))):
            daily = json.load(open(daily_path))
            r = make(natal, daily, prev)
            with open(os.path.join(OUT, f"reading_{uid}_{daily['date']}.json"), "w") as f:
                json.dump(r, f, indent=1, ensure_ascii=False)
            prev = r
            n += 1
    print(f"wrote {n} readings to {OUT}")


if __name__ == "__main__":
    main()
