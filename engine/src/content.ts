// Sitara's content tables: remedies and plain-English meanings. Product copy, so this file is
// Sitara specific (another app would bring its own). Generated once from tools/make_readings.py;
// edit here from now on. No em dashes.

export interface Remedy { kind: string; title: string; text: string; why: string }

/** Free, easy remedies per planet (D25: no gemstones, nothing paid). */
export const REMEDIES: Record<string, Remedy[]> = {
  "Moon": [
    {
      "kind": "water",
      "title": "Drink water slowly",
      "text": "Keep a glass of water close and take slow sips through the day. Let each one feel like a small pause.",
      "why": "The Moon rules water and the mind, so calm water helps calm the mood."
    },
    {
      "kind": "mantra",
      "title": "Om Som Somaya Namah",
      "text": "Say it softly 11 times, morning or night. Let your breath slow down with the words.",
      "why": "This is the Moon's own mantra, a gentle way to steady the heart."
    },
    {
      "kind": "colour",
      "title": "Wear something white or silver",
      "text": "A white shirt, a silver ring, even a pale scarf. Something soft and light, like moonlight.",
      "why": "White is the Moon's colour, a quiet reminder to stay cool and kind."
    }
  ],
  "Mars": [
    {
      "kind": "habit",
      "title": "Move before noon",
      "text": "A brisk walk, a few stairs, a short run. Let your body burn off the extra heat early.",
      "why": "Mars is energy. Used early, it turns into drive instead of irritation."
    },
    {
      "kind": "mantra",
      "title": "Om Angarakaya Namah",
      "text": "Say it 9 times before a demanding task, steady and unhurried.",
      "why": "Mars' mantra channels courage without the sharp edges."
    }
  ],
  "Mercury": [
    {
      "kind": "colour",
      "title": "Wear a touch of green",
      "text": "A green top, a leaf on your desk, a green pen. Small is enough.",
      "why": "Green belongs to Mercury, the planet of clear words and quick thinking."
    },
    {
      "kind": "mantra",
      "title": "Om Budhaya Namah",
      "text": "Say it 7 times before an important conversation or email.",
      "why": "Mercury's mantra helps the right words arrive at the right time."
    }
  ],
  "Jupiter": [
    {
      "kind": "habit",
      "title": "Thank a teacher",
      "text": "Send a short note to someone who once taught you something. One line is plenty.",
      "why": "Jupiter is the teacher. Honouring one invites good advice back to you."
    },
    {
      "kind": "colour",
      "title": "Wear something yellow",
      "text": "A soft yellow, like early sun. A scarf, a shirt or a flower on the table.",
      "why": "Yellow is Jupiter's colour, linked with growth and good judgement."
    }
  ],
  "Venus": [
    {
      "kind": "habit",
      "title": "Bring fresh flowers home",
      "text": "Even one stem in a glass. Put it where you will see it this evening.",
      "why": "Venus loves beauty and ease, and small beauty softens the whole day."
    },
    {
      "kind": "mantra",
      "title": "Om Shukraya Namah",
      "text": "Say it 6 times in the evening, slowly, with your eyes closed.",
      "why": "Venus' mantra invites warmth into relationships."
    }
  ],
  "Saturn": [
    {
      "kind": "habit",
      "title": "Clear one small corner",
      "text": "A drawer, a desk, a shelf. Finish it completely, then stop.",
      "why": "Saturn rewards patient, finished work, even tiny pieces of it."
    },
    {
      "kind": "mantra",
      "title": "Om Shanaischaraya Namah",
      "text": "Say it 8 times, slowly. Saturn likes things done without rush.",
      "why": "Saturn's mantra turns heaviness into steadiness."
    }
  ],
  "Sun": [
    {
      "kind": "habit",
      "title": "Catch the morning light",
      "text": "Step outside within an hour of sunrise and let the light reach your face for a few minutes.",
      "why": "The Sun is vitality and confidence, and its light is the simplest way to borrow some."
    },
    {
      "kind": "mantra",
      "title": "Om Suryaya Namah",
      "text": "Say it 12 times facing east in the morning.",
      "why": "The Sun's mantra wakes up energy and self-belief."
    }
  ],
  "Rahu": [
    {
      "kind": "habit",
      "title": "Unplug for twenty minutes",
      "text": "Put the phone in another room and do one thing with your hands.",
      "why": "Rahu stirs restlessness, and a short break from screens settles it."
    }
  ],
  "Ketu": [
    {
      "kind": "habit",
      "title": "Sit quietly for five minutes",
      "text": "No goal, no app. Just sit and notice your breath.",
      "why": "Ketu is the inner world, and stillness is its remedy."
    }
  ]
};

/** What an hour is good for, from the planet that rules it. Each line reads after "a good hour for".
 *  A line says what the hour suits, never what will happen: unplanned things are worded with "if".
 *  No line assumes the person has a partner, children, pets, siblings or a job.
 *  Time tags: "day" lines only when the hour starts before sunset (outdoors, offices, errands);
 *  "evening" lines only when it starts at 16:00 or later; untagged lines fit any hour.
 *  Approved by Hitesh 4 Dec 2026 after his and Grok's review (D81, doc
 *  https://claude.ai/artifact/RQGvkAg5g3q5JQWQtV5hxu).
 *  Theme keys are the day's topic area: work, money, love (people), health (body and energy), mind (inner day). */
export type When = "day" | "evening";
export type Line = string | [string, When];
export interface HourLines { theme: Record<string, Line>; general: Line[]; situations: Line[] }
export const lineText = (l: Line) => (typeof l === "string" ? l : l[0]);
export const lineWhen = (l: Line): When | null => (typeof l === "string" ? null : l[1]);

export const HOUR_LINES: Record<string, HourLines> = {
  Sun: {
    theme: { work: "putting your work out there", money: "asking for what you need", love: "saying what you mean, kindly", health: ["getting outside and into the light", "day"], mind: "a decision you've been circling" },
    general: ["speaking up for yourself", "taking the lead on something", "the conversation you'd rather have face to face"],
    situations: [["meeting someone senior or important", "day"], "time with someone you look up to", ["time outdoors", "day"], ["a job interview or a presentation", "day"], "showing your work to others"],
  },
  Moon: {
    theme: { work: "work that needs a gentle touch", money: "sorting out things at home", love: "family and the people closest to you", health: "rest and a slower pace", mind: "noticing how you really feel" },
    general: ["looking after someone", "a call home"],
    situations: ["catching up with relatives", "having people over", "reaching out to an old friend", ["a short trip", "day"], "cooking a proper meal at home", "a video call with family far away"],
  },
  Mars: {
    theme: { work: "a task that's been waiting", money: "a job you can finish in one go", love: "clearing the air, if anything needs it", health: "a workout or a brisk walk", mind: "cutting through something that's been dragging" },
    general: ["making a start on something", "anything that needs a bit of courage", "standing your ground, kindly"],
    situations: ["physical work, like moving or fixing things", "a hard workout or a game", ["a trip that needs energy", "day"], "the tiring jobs", "a deep clean or a big clear-out", "cooking something that takes effort"],
  },
  Mercury: {
    theme: { work: "emails, calls and paperwork", money: "numbers, bills and forms", love: "a long talk", health: "planning a better routine", mind: "writing things down" },
    general: ["learning something new", ["errands", "day"], "games, puzzles or a good laugh"],
    situations: ["catching up with friends", "meeting new people", ["a day out", "day"], "messages to people you've lost touch with", "groceries and quick shopping", "studying or revising", "sorting out your phone, laptop or apps"],
  },
  Jupiter: {
    theme: { work: "asking someone experienced for advice", money: "thinking long term", love: "a generous gesture", health: "a calm, unhurried routine", mind: "reading, learning or reflecting" },
    general: ["helping someone learn something", "looking at the bigger picture"],
    situations: ["a longer journey, or planning one", "time with elders or teachers", "a celebration or a gathering", "meeting people who could help you grow", "prayer or quiet worship", "looking into a course or a class", "planning a family occasion"],
  },
  Venus: {
    theme: { work: "work that needs a good eye", money: "small pleasures that cost little", love: "time with someone you love", health: "something that makes you feel good", mind: "music and slowing down" },
    general: ["making plans with someone", "making your space a little nicer", "smoothing things over"],
    situations: ["meeting friends", ["a date or an evening out", "evening"], "guests, if anyone drops by", "an unplanned meetup, if one comes up", "a creative hobby you enjoy", "choosing a gift", ["getting ready to go out", "evening"]],
  },
  Saturn: {
    theme: { work: "steady, careful work", money: "tidying accounts and paperwork", love: "keeping a promise", health: "sticking to a routine", mind: "finishing what you started" },
    general: ["clearing a backlog", "the jobs that keep things running", "slow work that lasts"],
    situations: ["visiting an older relative", ["a long drive or a slow journey", "day"], "helping someone who needs it", "laundry, dishes and the weekly chores", ["renewals, forms and queues", "day"], "an hour on your own", ["gardening or looking after plants", "day"]],
  },
};

/** Chandra house (Moon from birth Moon) in plain words. */
export const CHANDRA_PLAIN: Record<number, string> = {
  "1": "you feel things more strongly than usual",
  "2": "your mind turns to money, food and family",
  "3": "you have more courage than usual to start and follow through",
  "4": "you want comfort and home more than the outside world",
  "5": "your heart leads, which is lovely for play and less good for big bets",
  "6": "you are sharp at clearing problems and beating a to-do list",
  "7": "your attention goes to partners and the people you deal with",
  "8": "energy and mood run lower than usual",
  "9": "you look for meaning, advice and a bigger picture",
  "10": "your work and public side get the spotlight",
  "11": "wishes, gains and friends come together",
  "12": "you need rest and quiet, and spending comes more easily"
};

/** The part of life each house is about, for the "why" line. */
export const TOPIC_FLAVOUR: Record<number, string> = {
  "1": "your energy and how you come across",
  "2": "savings, family and the way you speak",
  "3": "messages, outreach and short trips",
  "4": "home, family and comfort",
  "5": "romance, children and play",
  "6": "chores, competition and health routines",
  "7": "partners, deals and agreements",
  "8": "hidden matters, research and rest",
  "9": "mentors, luck and travel",
  "10": "your career and how you are seen",
  "11": "gains, friends and wishes",
  "12": "expenses, rest and closing loops"
};
