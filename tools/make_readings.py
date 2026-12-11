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
    1: "you feel things more strongly than usual",
    2: "your mind turns to money, food and family",
    3: "you have more courage than usual to start and follow through",
    4: "you want comfort and home more than the outside world",
    5: "your heart leads, which is lovely for play and less good for big bets",
    6: "you are sharp at clearing problems and beating a to-do list",
    7: "your attention goes to partners and the people you deal with",
    8: "energy and mood run lower than usual",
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
    ("health", False): ["take a real break away from screens", "drink more water than usual",
                        "rest for twenty minutes"],
    ("mind", True): ["ask someone wiser for their view", "make the decision you have been weighing",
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


SPLIT_FEEL = {
    "strong": "you have real momentum", "good": "things flow easily",
    "steady": "the day feels even", "careful": "things may feel slow or a bit off",
    "rough": "your energy is low and small things can feel heavy",
}
AREA_GUIDE = {  # (area, positive) -> what it means and what to do, in plain words
    ("work", True): "Effort pays off today, so tackle the task you have been putting off.",
    ("work", False): "Work may move slower than you want. Finish what is already started instead of starting something new.",
    ("money", True): "A good day for money matters: paying, planning or asking for what you are owed.",
    ("money", False): "Spending comes easily today. Wait a day before any big purchase.",
    ("love", True): "People close to you are warm and easy to reach. Make the plan or the call.",
    ("love", False): "Small comments can land harder than meant. Listen first and keep plans at home simple.",
    ("health", True): "Your body has energy to spare. Good for exercise or starting a new routine.",
    ("health", False): "Your energy runs lower than usual. Plan fewer tasks and sleep a little earlier.",
    ("mind", True): "Your mind is clear and hopeful. A good day to plan or ask for advice.",
    ("mind", False): "You may feel more sensitive or restless than usual. Give yourself quiet time and keep the noise low.",
}
AREA_STRONG = {
    "work": "a good time to push on something that matters", "money": "a good time for money decisions",
    "love": "a good time to reach out to someone", "health": "your body is ready to move",
    "mind": "your thinking is clear",
}
AREA_WEAK = {
    "work": "keep work to what is already on your plate", "money": "hold off on big spends",
    "love": "be a little more patient with people close to you", "health": "do not overbook yourself",
    "mind": "expect to feel a bit more sensitive",
}
AREA_LINE = {  # area -> band -> (short label shown in the list, longer line)
    "work": {"strong": ("Push ahead", "Effort turns into results."), "good": ("Good progress", "Things move without forcing."),
             "steady": ("Routine day", "Keep to your usual pace."), "careful": ("Go slow", "Expect delays, finish what you started."),
             "rough": ("Do the essentials", "Keep work to the minimum.")},
    "money": {"strong": ("Good for deals", "Ask, negotiate, settle."), "good": ("Good for money talks", "Plans and payments go smoothly."),
              "steady": ("Nothing major", "A normal money day."), "careful": ("Hold big spends", "Wait a day before buying."),
              "rough": ("Avoid big spends", "Keep money moves small.")},
    "love": {"strong": ("Warm and close", "People are easy to reach."), "good": ("Easy to connect", "A good day to make plans."),
             "steady": ("Calm", "Nothing unusual at home."), "careful": ("Be patient", "Small things may sting more."),
             "rough": ("Give space", "Keep conversations light.")},
    "health": {"strong": ("High energy", "A good day to exercise."), "good": ("Good energy", "You can do a bit more."),
               "steady": ("Normal", "Your usual energy."), "careful": ("Rest more", "Energy dips, pace yourself."),
               "rough": ("Low energy", "Rest is the priority.")},
    "mind": {"strong": ("Clear and upbeat", "Good for big thinking."), "good": ("Positive", "Your mood is light."),
             "steady": ("Balanced", "An even mood."), "careful": ("Easily unsettled", "Keep the noise low."),
             "rough": ("Feeling low", "Be kind to yourself today.")},
}

BEST_HOUR_FALLBACK = ["do the one task that matters most today", "make the call you have been putting off",
                      "send the message that matters most today"]

HOUR_SUITS = {  # what an hour is good for, from the planet that rules it (plain words, no astrology)
    "Mercury": "talking things through, writing and sorting things out",
    "Jupiter": "asking for help or advice",
    "Venus": "the people you care about",
    "Sun": "speaking up for yourself",
    "Mars": "getting moving on something",
    "Saturn": "steady, careful work",
    "Moon": "family and things close to home",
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


def make(natal, daily, prev, lighter_next=None, next_hour=None):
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

    # Windows. One story per day (Grok review, agreed with Hitesh 1 Dec 2026): one hour, used by the
    # push, the headline and the chapters alike, plus at most one window to leave empty.
    w = daily["windows"]
    blocked = [w[k] for k in ("rahu_kaal", "yamaganda", "gulika") if w.get(k) and w[k].get("start")]
    ref_lord = SIGN_LORD[lagna] if lagna else SIGN_LORD[natal_moon]
    send = iso(date + "T07:30:00" + tz_sample[-6:])
    latest = iso(date + "T20:00:00" + tz_sample[-6:])
    best_seg_v = max(sg["v"] for sg in segs)
    best, best_score = None, -99
    for strict in (True, False):  # strict: never put the hour in the weaker part of a split day
        if best:
            break
        for h in w.get("hora", []):
            a, b = iso(h["start"]), iso(h["end"])
            if a < send or b > latest:
                continue
            if any(overlaps(a, b, iso(x["start"]), iso(x["end"])) for x in blocked):
                continue
            seg_v = next((sg["v"] for sg in segs if iso(sg["start"]) <= a < iso(sg["end"])), v_day)
            if strict and split and seg_v < best_seg_v:
                continue
            lord = h["lord"]
            sc = seg_v
            sc += 1 if lord in FRIENDS.get(ref_lord, set()) or lord == ref_lord else 0
            sc -= 1 if lord in ENEMIES.get(ref_lord, set()) else 0
            sc += 0.5 if lord in KARAKA[headline_area] else 0
            if any(c["quality"] == "good" and overlaps(a, b, iso(c["start"]), iso(c["end"]))
                   for c in w.get("choghadiya", [])):
                sc += 0.5
            if sc > best_score:
                best, best_score = h, sc
        if best and not strict and split:
            # The hour had to fall outside the stronger part, so do not tell a split-day story.
            split, tone = False, band(v_day)
    rk = w.get("rahu_kaal") or {}

    # What the hour suits comes from the ruler of that hour, a real engine fact. We never invent a
    # task from the user's life (voice guide, 1 Dec 2026).
    lord = best["lord"] if best else None
    friendly = bool(lord) and (lord == ref_lord or lord in FRIENDS.get(ref_lord, set()))
    suits = HOUR_SUITS.get(lord) if friendly else None
    hard = tone in ("careful", "rough") or (split and after["v"] > before["v"])
    prev_hard = bool(prev) and prev.get("hard", False)

    # Unknown birth time: no exact minutes. Widen to a two-hour window on round hours.
    hour_start = hour_end = None
    if best:
        hour_start, hour_end = best["start"], best["end"]
        if not known:
            a = iso(best["start"]).replace(minute=0, second=0)
            hour_start, hour_end = a.isoformat(), a.replace(hour=min(a.hour + 2, 23)).isoformat()
    t = clock(hour_start) if best else None
    part = "morning" if (best and iso(hour_start).hour < 12) else ("afternoon" if best and iso(hour_start).hour < 17 else "evening")
    window = f"around {span(hour_start, hour_end)}" if best else None

    # When it gets better: the next lighter day, from the engine's own look-ahead.
    lift = None
    if hard and lighter_next:
        lift = "Tomorrow starts lighter." if lighter_next == "tomorrow" else f"{lighter_next} looks lighter."

    # Headline: forecast first, with the exact hour. Never an order, never a personality word.
    if not best:
        headline = "A quiet day. Go at your own pace."
    elif not known:
        mood = {"strong": "A bright day", "good": "A good day", "steady": "An ordinary day",
                "careful": "A slower day", "rough": "A slower day", "split": "A day of two halves"}[tone]
        headline = f"{mood}, easier in the {part}." if hard or tone == "steady" else f"{mood}, at its best in the {part}."
    elif hard and prev_hard:
        headline = f"Another slower one, but your kinder hour comes {'early' if part == 'morning' else 'later'}, at {t}."
    elif split and after["v"] > before["v"]:
        headline = {
            "rough": f"A heavy start, and it isn't you. It should feel lighter from {t}.",
            "careful": f"A heavy start, and it isn't you. It should feel lighter from {t}.",
            "steady": f"A slower start, and it gets better from {t}.",
        }.get(band(before["v"]), f"A good day that gets better from {t}.")
    elif split:
        headline = f"A strong day until about {clock(after['start'])}. Your hour is {t}."
    elif hard:
        lead = "A heavy morning" if part != "morning" else "A slower day"
        headline = f"{lead}, and it isn't you. " + (f"It should feel lighter from {t}." if part != "morning" else f"Your kinder hour is {t}.")
    elif tone == "strong":
        headline = f"A strong {part} ahead, at its best at {t}."
    elif tone == "good":
        headline = f"A good day, with your best hour at {t}."
    else:
        headline = f"An ordinary day, with a better hour at {t}."

    # The line under it: what to make of it. A use for the hour only when the engine gives one.
    if not best:
        under = "Nothing needs pushing today."
    elif not known:
        under = f"The better window is {window}. If something can wait, wait for then."
        if prev is None:
            under += " We don't have your birth time, so this is a window rather than an exact hour."
    elif hard:
        under = (f"Keep today small. {lift}" if prev_hard and lift else
                 f"If something has been sitting with you, {t} is a kinder hour for it." if suits else
                 f"Let {t} be the first thing that asks something of you.")
        if lift and not prev_hard:
            under += f" {lift}"
    elif suits:
        under = f"It's a good hour for {suits}."
        if tone == "steady":
            under += " If nothing needs it, that's fine too."
    else:
        under = f"If something can wait until {t}, it can. If it can't, that's fine too."

    # Push: the same hour, written the same way. A real use if there is one, else the forecast.
    lead_phrase = headline.split(",")[0].split(". ")[0].rstrip(".")
    if not best:
        notification = headline
    elif not known:
        notification = f"{lead_phrase}. {window[0].upper() + window[1:]} is the better window."
    elif hard:
        notification = f"{lead_phrase}. If you can, keep the harder thing for {t}."
    elif suits:
        notification = f"{lead_phrase}. {t} is a good hour for {suits}."
    else:
        notification = f"{lead_phrase}. If something can wait, {t} is the better hour."
    if len(notification) > 110:
        notification = notification[:107].rsplit(" ", 1)[0] + "..."
    summary = under

    # Opened at different times of day (D-list, 2 Dec 2026). The app picks one of three states by the
    # city's current time: before the hour (headline as above), during it, or after it.
    during = later = None
    if best:
        end_t = clock(hour_end)
        during = f"You're in your good hour now, until {end_t}."
        after_seg = band(next((sg["v"] for sg in segs if iso(sg["start"]) <= iso(hour_end) < iso(sg["end"])), v_day))
        rest = {"strong": "The rest of the day keeps its pace.", "good": "The rest of the day stays easy.",
                "steady": "The rest of the day runs steady.", "careful": "The rest of the day stays slower, so keep it light.",
                "rough": "The rest of the day stays slower, so keep it light."}[after_seg]
        nh = clock(next_hour["start"]) if (known and next_hour and next_hour.get("start")) else None
        if lift == "Tomorrow starts lighter.":
            nxt = f"Tomorrow starts lighter, and its good hour opens at {nh}." if nh else "Tomorrow starts lighter."
        elif nh:
            nxt = f"Tomorrow's good hour opens at {nh}." + (f" {lift}" if lift else "")
        else:
            nxt = lift or "Tomorrow brings a new hour."
        lead_later = f"Your good hour was at {t}." if known else f"Your better window was {window}."
        later = {"headline": f"{lead_later} {rest}", "summary": nxt}

    # "What can you do": a heading and one plain line that continue the story.
    remedy_heading = "To make the heavy part lighter" if hard else "To make the most of it"
    remedy_intro = ("Today's slower pace comes from where the Moon is, not from you. These small things help soften it."
                    if hard else "The sky is on your side today. A small ritual helps you keep it that way.")

    best_line = avoid_line = None
    if best:
        best_line = {"start": hour_start, "end": hour_end,
                     "text": (f"Good for {suits}." if suits else "Your kinder hour today." if hard else "The better hour today.")}
    if rk.get("start") and iso(rk["start"]) >= send and not (
            hour_start and overlaps(iso(rk["start"]), iso(rk["end"]), iso(hour_start), iso(hour_end))):
        avoid_line = {"start": rk["start"], "end": rk["end"], "text": f"Better for routine things. New starts and big decisions fit better after {clock(rk['end'])}."}

    # Chapters: before your hour, your hour, after it.
    def chapter_text(v, when):
        bnd = band(v)
        if when == "before":
            return {"strong": "Steady work. Save the bigger thing for your hour.",
                    "good": "Steady work. Save the bigger thing for your hour.",
                    "steady": "Ordinary pace. Clear the small things.",
                    "careful": "Go slow. Finish things rather than start new ones.",
                    "rough": "Go slow. Finish things rather than start new ones."}[bnd]
        return {"strong": "Keep going on what you started.", "good": "Keep going on what you started.",
                "steady": "Keep it light.",
                "careful": "Keep the evening light and sleep a little earlier.",
                "rough": "Keep the evening light and sleep a little earlier."}[bnd]

    chapters = []
    if best:
        seg_at = lambda tt: next((sg["v"] for sg in segs if iso(sg["start"]) <= tt < iso(sg["end"])), v_day)
        chapters.append({"label": f"Until {clock(hour_start)}", "text": chapter_text(seg_at(day_start), "before")})
        chapters.append({"label": span(hour_start, hour_end),
                         "text": ("Your kinder hour. Keep it for the thing that matters most." if hard else
                                  "Your better hour. Use it if something needs it.")})
        after_txt = chapter_text(seg_at(min(iso(hour_end), day_end - (day_end - day_start) / 1000)), "after")
        if lift:
            after_txt += f" {lift}"
        chapters.append({"label": "After that", "text": after_txt})

    # Areas: only the two or three that moved. Health and mind merge into "How you feel".
    s2 = dict(scores)
    hv, mv = s2.pop("health"), s2.pop("mind")
    s2["feel"] = min(hv, mv) if (hv < 0 and mv < 0) else (hv if abs(hv) >= abs(mv) else mv)
    sentences = {
        ("work", True): "Follow up on something already moving. Effort lands today.",
        ("work", False): "Finish what you started." + (f" Don't open anything new before {t}." if t and known else ""),
        ("money", True): "Money should be the easier subject today." + (f" If something needs asking or settling, {t} is the hour." if t and known else ""),
        ("money", False): "Wait a day on anything you don't need.",
        ("love", True): "People close to you are easy to reach. Make the plan.",
        ("love", False): "Listen first. Keep plans at home light.",
        ("feel", True): "You have energy to spare. Good for a workout or a fresh routine.",
        ("feel", False): "Energy is lower. Plan fewer things today.",
    }
    moved = sorted((a for a in s2 if abs(s2[a]) > 1), key=lambda a: -abs(s2[a]))[:3]
    areas = [{"area": a, "band": band(s2[a]), "lean": s2[a] > 0, "text": sentences[(a, s2[a] > 0)]} for a in moved]


    # ---- v0.5.0 daily reading (approved 2 Dec 2026, "Sitara daily reading mocks") ----
    # One theme line, time-aware headlines, the day in four parts, up to three areas that moved
    # (a positive one first, People included), one remedy, and a Why list tagged by what it explains.
    THEME = {
        "love": "Today leans towards the people around you. Conversations go further than tasks.",
        "work": "Today leans towards work and getting things done. Steady effort counts more than talk.",
        "money": "Today leans towards money and the practical side of life. Small sums matter.",
        "health": "Today leans towards your body and energy. How you pace yourself shapes the day.",
        "mind": "Today leans inward, towards your thoughts and plans. Quiet time pays off.",
    }
    theme = THEME[topic_area]

    rk_s = iso(rk["start"]) if rk.get("start") else None
    rk_e = iso(rk["end"]) if rk.get("end") else None
    b_s = iso(hour_start) if best else None
    b_e = iso(hour_end) if best else None
    off = tz_sample[-6:]
    sunrise = iso(daily["sun"]["sunrise"])
    noon = iso(date + "T12:00:00" + off)
    five = iso(date + "T17:00:00" + off)
    ten = iso(date + "T22:00:00" + off)
    next_sr = iso(daily["sun"].get("next_sunrise") or (date + "T06:00:00" + off)) if daily["sun"].get("next_sunrise") else ten.replace(hour=23, minute=59)

    def v_at(t):
        return next((sg["v"] for sg in segs if iso(sg["start"]) <= t < iso(sg["end"])), segs[-1]["v"] if t >= day_end else segs[0]["v"])

    # Something real after 10pm: the Moon changing sign or star before next sunrise.
    night_event = None
    for key in ("moon_sign_changes_at", "moon_nakshatra_ends"):
        val = p.get(key)
        if val and ten <= iso(val) < next_sr:
            night_event = val if night_event is None or iso(val) < iso(night_event) else night_event

    FEEL = {"strong": "Clear and bright", "good": "Easy", "steady": "Even", "careful": "Slow to get going",
            "rough": "Low and slow"}
    LINE = {
        "morning": {"strong": "A good start. Put the harder thing first.", "good": "An easy start. Get the awkward task done early.",
                    "steady": "An ordinary start. Clear the small things.",
                    "careful": "Stick to what's already on your list. It picks up later.",
                    "rough": "Go gently. Do the essentials and leave the rest."},
        "afternoon": {"strong": "The strongest stretch of the day. Use it for what matters.", "good": "Things move without forcing.",
                      "steady": "Even and workable.", "careful": "Things may take longer than you want.",
                      "rough": "Energy dips. Keep the afternoon light."},
        "evening": {"strong": "Good for plans and people. Say yes to the invitation.", "good": "Good for long talks and slow dinners.",
                    "steady": "A quiet evening. Nothing needs pushing.",
                    "careful": "Keep it light. Leave decisions for another day.",
                    "rough": "Rest early. Tomorrow looks after itself."},
    }

    def part(pid, name, rng, s, e):
        v = (v_at(s) + v_at(e - (e - s) / 2) + v_at(e - (e - s) / 10)) / 3
        bnd = band(v)
        feel = {"afternoon": {"careful": "Patchy"}, "evening": {"careful": "Slow and quiet", "rough": "Low-key"}}.get(pid, {}).get(bnd, FEEL[bnd])
        line = LINE[pid][bnd]
        has_best = best and b_s and s <= b_s < e
        has_rk = rk_s and s <= rk_s < e
        if has_best and has_rk:
            feel = "Patchy, then clear" if b_s > rk_s else "Clear, then patchy"
        elif has_best:
            feel = "Clearer" if bnd in ("careful", "rough") else feel
        if has_rk:
            # "Slow patch" (9 Dec 2026, matches the engine): every mention says what the time suits;
            # no "Otherwise", which had nothing to point at.
            line = (f"A slow patch from {clock(rk['start'])} to {clock(rk['end'])}, better for routine things "
                    "than for starting something new. ") + (
                f"Then the clearest part of the day from {clock(hour_start)}." if has_best and b_s > rk_s
                else line)
        elif has_best:
            line = f"The clearest part of the day from {clock(hour_start)}. " + line
        return {"id": pid, "name": name, "range": rng, "start": s.isoformat(), "end": e.isoformat(), "feel": feel, "line": line}

    parts = [part("morning", "Morning", "until 12pm", min(sunrise, noon), noon),
             part("afternoon", "Afternoon", "12 to 5pm", noon, five),
             part("evening", "Evening", "5 to 10pm", five, ten)]
    if night_event:
        parts.append({"id": "night", "name": "Night", "range": "after 10pm", "start": ten.isoformat(),
                      "end": next_sr.isoformat(), "feel": "Unsettled",
                      "line": f"The sky shifts at {clock(night_event)}. If sleep comes late, it isn't you."})
    evening_band = band(v_at(five + (ten - five) / 2))

    # Headlines and the line under, one per time of opening.
    headline_before = headline
    if best and known and split and after["v"] > before["v"] and parts[0]["feel"] in ("Easy", "Clear and bright"):
        headline_before = f"A good day that gets better from {clock(hour_start)}."  # agree with the Morning part
    if best and not known:
        headline_during = f"Your better window is now, until {clock(hour_end)}."
    elif best:
        headline_during = f"The clearest part of your day is now, until {clock(hour_end)}."
    else:
        headline_during = headline
    eve_word = {"strong": "A bright", "good": "A warm, easy", "steady": "A quiet", "careful": "A slow", "rough": "A low-key"}[evening_band]
    late = night_event and iso(night_event) < ten.replace(hour=23, minute=59)
    headline_after = f"{eve_word} evening" + (f", steady until {clock(night_event)}." if late and evening_band in ("strong", "good", "steady") else ".")
    # Opened after the hour but before the evening: speak to the rest of the afternoon.
    aft_band = band(v_at(noon + (five - noon) / 2))
    headline_after_day = {"strong": "A strong afternoon. Keep the momentum going.",
                          "good": "An easy afternoon ahead.",
                          "steady": "An even afternoon. Nothing needs pushing.",
                          "careful": "A slower afternoon. Keep it light.",
                          "rough": "A low-energy afternoon. Do the essentials."}[aft_band]
    under_after = theme.split(".")[0].replace("Today leans", "The day still leans") + (
        ", and tonight is the best of it." if evening_band in ("strong", "good") else ".")

    # Tomorrow's hour for the evening view.
    tomorrow = None
    if next_hour and next_hour.get("start") and known:
        tomorrow = {"label": "Tomorrow's hour", "start": next_hour["start"], "end": next_hour["end"],
                    "text": (next_hour.get("text") or "").replace("Your kinder hour today.", "A kinder hour tomorrow.")
                            .replace("The better hour today.", "The better hour tomorrow.") or "The better hour tomorrow."}

    # Areas that moved: a positive one first, People included, at most three.
    AREA_NAME2 = {"love": "People", "work": "Work", "money": "Money", "feel": "How you feel"}
    WORD = {("love", True): "warm", ("love", False): "tender", ("work", True): "moving", ("work", False): "slow start",
            ("money", True): "steady", ("money", False): "hold back", ("feel", True): "bright", ("feel", False): "low"}
    TEXT = {
        ("love", True): "The easiest part of today. Time with people you're close to comes without effort.",
        ("love", False): "Small comments can land harder than meant. Listen first.",
        ("work", True): "Effort lands today. Follow up on something already moving.",
        ("work", False): "Finish rather than start. Anything that needs a reply goes better later.",
        ("money", True): "A good day to ask, settle or plan.",
        ("money", False): "Wait a day on anything you don't need.",
        ("feel", True): "You have energy to spare. Good for a walk or a fresh routine.",
        ("feel", False): "Energy is lower than usual. Don't judge the day by its first hours.",
    }
    EVENING_TEXT = {
        ("love", True): "If someone has been on your mind, tonight is a good time to reach out.",
        ("love", False): "Keep tonight's conversations light.",
        ("money", True): "A calm evening to look over plans.",
        ("money", False): "Leave spending decisions for tomorrow.",
        ("feel", True): "Still plenty in the tank this evening.",
        ("feel", False): "Wind down a little earlier than usual.",
    }
    moved2 = sorted((a for a in s2 if abs(s2[a]) > 1), key=lambda a: (s2[a] <= 0, -abs(s2[a])))[:3]
    if not any(s2[a] > 1 for a in moved2):
        pos = [a for a in s2 if s2[a] > 0 and a not in moved2]
        if pos:
            moved2 = ([max(pos, key=lambda a: s2[a])] + moved2)[:3]
    areas_now = [{"area": a, "name": AREA_NAME2[a], "word": WORD[(a, s2[a] > 0)], "text": TEXT[(a, s2[a] > 0)],
                  "lean": s2[a] > 0} for a in moved2]
    areas_evening = [{"area": a, "name": AREA_NAME2[a], "word": WORD[(a, s2[a] > 0)], "text": EVENING_TEXT[(a, s2[a] > 0)],
                      "lean": s2[a] > 0} for a in moved2 if a != "work"]

    # Why, tagged by the part of the reading each line explains.
    why_tagged = [{"tag": "The day", "text": f"Today's Moon sits in the part of your chart about {topic_flavour}."}]
    if parts[0]["feel"] in ("Slow to get going", "Low and slow"):
        why_tagged.append({"tag": "Morning", "text": "Until later in the day the Moon is at a weak angle to your birth Moon, which slows the start."})
    if best and known:
        why_tagged.append({"tag": "Good hour", "text": f"From {clock(hour_start)} the hour is ruled by {best['lord']}, "
                           f"a friendly planet for your Moon sign. It lasts until {clock(hour_end)}."})
    elif best:
        why_tagged.append({"tag": "Good hour", "text": "Without a birth time we can only narrow it to a two-hour window."})
    if rk.get("start"):
        why_tagged.append({"tag": "Slow patch", "text": f"{clock(rk['start'])} to {clock(rk['end'])} is Rahu kaal in "
                           f"{daily['city']['name']} today. In Vedic tradition this stretch comes every day, and it is "
                           "kept for routine things, not new starts."})
    if night_event:
        why_tagged.append({"tag": "Night", "text": f"The Moon moves on at {clock(night_event)}."})

    remedy_one = None

    # Why: answers "why should I believe this hour?", in plain words, no astrology terms.
    why = []
    why.append({"reason_id": "moon", "title": f"Your Moon sign is {natal_moon}",
                "text": f"You were born with the Moon in {natal_moon}. Today the Moon is in a spot where "
                        f"{CHANDRA_PLAIN[segs[0]['house']]}."})
    if split and known:
        why.append({"reason_id": "turn", "title": "Why the day changes",
                    "text": ("The Moon moves to a kinder place for you later today, which is why the morning is the hard part."
                             if after["v"] > before["v"] else
                             "The Moon moves somewhere quieter for you later today, which is why the early hours are your best.")})
    if best:
        why.append({"reason_id": "hour", "title": f"Why {clock(hour_start)}",
                    "text": (f"{span(hour_start, hour_end)} is the hour that works best with your chart today, "
                             "and it stays clear of the day's slower windows.") if known else
                            ("Without a birth time we can only narrow it down to a two-hour window. "
                             "Add even a rough birth time to sharpen it.")})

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
    if prev and prev["tone"] in ("careful", "rough") and tone in ("careful", "rough"):
        callback = "Yesterday also asked you to go slower. Today is the same kind of day, so keep the lighter plan."
    elif prev:
        prev_titles = {r["title"]: r for r in prev["home"]["remedies"]}
        for r in remedies:
            if r["title"] in prev_titles and r["kind"] == "mantra":
                callback = (f"Yesterday you had {r['title']} too. Today a few quiet repetitions are enough, "
                            f"and you can add a white flower nearby for a little extra calm.")
                break
    return {
        "contract": "reading/v0",
        "generator": "tools/make_readings.py (templated mock, not the production engine)",
        "user_id": uid, "first_name": name, "date": date,
        "confidence": confidence, "tone": tone, "start_flag": start_flag,
        "headline_area": headline_area,
        "hard": hard,
        "notification": notification,
        "home": {
            "headline": headline,
            "summary": summary,
            "chapters": chapters,
            "areas": areas,
            "window_lines": {"best": best_line, "avoid": avoid_line},
            "segments": [{"start": sg["start"], "end": sg["end"], "band": band(sg["v"])} for sg in segs],
            "why": why,
            "remedies": remedies,
            "remedy_callback": callback,
            "remedy_heading": remedy_heading,
            "remedy_intro": remedy_intro,
            "during": during,
            "later": later,
            "theme": theme,
            "headlines": {"before": headline_before, "during": headline_during, "after": headline_after,
                          "after_day": headline_after_day},
            "unders": {"before": theme, "during": theme, "after": under_after, "after_day": theme},
            "tomorrow": tomorrow,
            "parts": parts,
            "areas_now": areas_now,
            "areas_evening": areas_evening,
            "why_tagged": why_tagged,
        },
    }


# Third person, for reading someone else's day (2 Dec 2026). The app swaps {name} for their name.
# The cause stays the sky, never them. Templates are known, so targeted swaps are safe here; the
# real writer will get the subject as an input instead.
THIRD = [
    ("You're in your good hour now", "{name} is in their good hour now"),
    ("and it isn't you", "and it isn't {name}"),
    ("not from you", "not from {name}"),
    ("sitting with you,", "sitting with {name},"),
    ("asks something of you", "asks something of {name}"),
    ("You were born with the Moon in", "{name} was born with the Moon in"),
    ("We don't have your birth time", "We don't have {name}'s birth time"),
    ("Your good hour", "{name}'s good hour"), ("your good hour", "{name}'s good hour"),
    ("Your better window", "{name}'s better window"),
    ("your kinder hour", "{name}'s kinder hour"), ("Your kinder hour", "{name}'s kinder hour"),
    ("Your better hour", "{name}'s better hour"), ("your best hour", "{name}'s best hour"),
    ("Your hour is", "{name}'s hour is"), ("by your hour", "by {name}'s hour"),
    ("up to your hour", "up to {name}'s hour"), ("for your hour", "for {name}'s hour"),
    ("with your chart", "with {name}'s chart"), ("for you later today", "for {name} later today"),
    ("Your Moon sign is", "{name}'s Moon sign is"), ("spot where your", "spot where their"),
    ("Your energy", "Their energy"), ("for you.", "for them."),
    ("The clearest part of your day", "The clearest part of {name}'s day"),
    ("Your better window is now", "{name}'s better window is now"),
    ("around you", "around them"), ("you're close to", "they're close to"),
    ("If sleep comes late, it isn't you", "If sleep comes late, it isn't {name}"),
    ("your birth Moon", "their birth Moon"), ("your Moon sign", "their Moon sign"),
    ("part of your chart", "part of their chart"), ("If someone has been on your mind", "If someone has been on their mind"),
    ("Today's slower pace comes from where the Moon is, not from you", "Today's slower pace comes from where the Moon is, not from {name}"),
]


def third_person(obj):
    if isinstance(obj, str):
        for a, b in THIRD:
            obj = obj.replace(a, b)
        return obj
    if isinstance(obj, list):
        return [third_person(x) for x in obj]
    if isinstance(obj, dict):
        return {k: third_person(v) for k, v in obj.items()}
    return obj


def main():
    os.makedirs(OUT, exist_ok=True)
    n = 0
    for natal_path in sorted(glob.glob(os.path.join(MOCKS, "natal_*.json"))):
        natal = json.load(open(natal_path))
        uid = natal["user_id"]
        dailies = [json.load(open(pth)) for pth in sorted(glob.glob(os.path.join(MOCKS, f"daily_{uid}_*.json")))]
        # First pass: which days are lighter, so a hard day can say when it gets better.
        first = [make(natal, d, None) for d in dailies]
        light = [not r0["hard"] for r0 in first]
        hours = [r0["home"]["window_lines"]["best"] for r0 in first]
        prev = None
        for i, daily in enumerate(dailies):
            nxt = next((j for j in range(i + 1, len(dailies)) if light[j]), None)
            lighter_next = None
            if nxt is not None:
                lighter_next = "tomorrow" if nxt == i + 1 else datetime.fromisoformat(dailies[nxt]["date"]).strftime("%A")
            nh = hours[i + 1] if i + 1 < len(dailies) else None
            r = make(natal, daily, prev, lighter_next, nh)
            r["home_third"] = third_person({k: v for k, v in r["home"].items() if k not in ("remedies",)})
            with open(os.path.join(OUT, f"reading_{uid}_{daily['date']}.json"), "w") as f:
                json.dump(r, f, indent=1, ensure_ascii=False)
            prev = r
            n += 1
    print(f"wrote {n} readings to {OUT}")


if __name__ == "__main__":
    main()
