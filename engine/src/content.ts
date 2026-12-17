// Sitara's content tables: one small thing per planet, and plain-English meanings. Product copy, so this file is
// Sitara specific (another app would bring its own). Generated once from tools/make_readings.py;
// edit here from now on. No em dashes.

export type SmallThingKind = "action" | "wear" | "kindness" | "mantra";
/** One small thing (5 Dec 2026, replaces the old remedies; the word "remedy" is not used). `id` is
 *  stable: it is stored per person for the 14-day no-repeat, so add new items at the end of a planet's
 *  list and never reorder or reuse ids. `day`: daylight only, hidden after local sunset. */
export interface SmallThing { id: string; kind: SmallThingKind; text: string; why: string; day?: boolean }

/** "One small thing" per planet: 10 each, free and easy (D25), drafted with Grok and edited by
 *  Hitesh (5 Dec 2026). Safety rule for every item: nothing involving unfamiliar places, strangers,
 *  physical strain, or food or health claims, and wording a first-time reader cannot misread.
 *  Mantras are shown only in India, never in a person's first 14 days, at most once in 10 days.
 *  Reworded 9 Dec 2026 after a dumb-proof review (one obvious action, no idioms, nothing that fails
 *  at night): 26 texts and 6 "why" lines, ids unchanged. Before and after with reasons:
 *  docs/review/small-things-2026-12-09.md */
export const SMALL_THINGS: Record<string, SmallThing[]> = {
  "Sun": [
    { id: "sun-1", kind: "action", text: "Stand in daylight for two minutes.",
      why: "The Sun stands for light and vitality.", day: true },
    { id: "sun-2", kind: "action", text: "Open a curtain or window and let the light in.",
      why: "The Sun is light itself; letting it in suits its day.", day: true },
    { id: "sun-3", kind: "action", text: "Sit up tall and take three slow breaths.",
      why: "The Sun is tied to confidence and how you carry yourself." },
    { id: "sun-4", kind: "action", text: "Write down one thing you did well recently, on paper or your phone.",
      why: "The Sun stands for your sense of self." },
    { id: "sun-5", kind: "action", text: "Make one small decision, like what to cook or what to wear.",
      why: "The Sun rules leadership, starting with leading yourself." },
    { id: "sun-6", kind: "wear", text: "Wear or keep something orange or gold near you.",
      why: "Orange and gold are the Sun's traditional colours." },
    { id: "sun-7", kind: "kindness", text: "Tell someone one specific thing they did well.",
      why: "The Sun stands for recognition, and giving it is its part in the tradition of giving." },
    { id: "sun-8", kind: "kindness", text: "Tell someone who helped you that their help made a difference.",
      why: "The Sun is about being seen; help someone else be seen." },
    { id: "sun-9", kind: "kindness", text: "Message someone you look up to, just to say thanks.",
      why: "The Sun is linked to elders and mentors." },
    { id: "sun-10", kind: "mantra", text: "If you like, say \"Om Suryaya Namah\" softly, a few times. It means \"I bow to the Sun\".",
      why: "A traditional greeting to the Sun as the source of light." },
  ],
  "Moon": [
    { id: "moon-1", kind: "action", text: "Sip a glass of water slowly.",
      why: "The Moon is linked to water and calm." },
    { id: "moon-2", kind: "action", text: "Take five slow breaths. Breathe out for longer than you breathe in.",
      why: "The Moon stands for the mind, and a slow moment suits it." },
    { id: "moon-3", kind: "action", text: "Sit back and rest for five minutes.",
      why: "The Moon is linked to rest and comfort." },
    { id: "moon-4", kind: "action", text: "Choose one word for how you feel right now. Say it quietly to yourself.",
      why: "The Moon stands for feelings." },
    { id: "moon-5", kind: "action", text: "Make yourself a warm drink and drink it slowly.",
      why: "The Moon is nourishment and comfort." },
    { id: "moon-6", kind: "wear", text: "Wear or keep something white or pale near you.",
      why: "White and pale shades are the Moon's traditional colours." },
    { id: "moon-7", kind: "kindness", text: "Send a short thank-you message to someone who has looked after you.",
      why: "The Moon stands for care, and returning it is its part in the tradition of giving." },
    { id: "moon-8", kind: "kindness", text: "Ask someone how their day is going, and listen.",
      why: "The Moon rules emotions, yours and other people's." },
    { id: "moon-9", kind: "kindness", text: "Offer to do one small chore for someone you live with or see often.",
      why: "The Moon stands for care and home, and looking after someone is its part in the tradition of giving." },
    { id: "moon-10", kind: "mantra", text: "If you like, say \"Om Chandraya Namah\" softly, a few times. It means \"I bow to the Moon\".",
      why: "A traditional greeting to the Moon, keeper of the mind." },
  ],
  "Mars": [
    { id: "mars-1", kind: "action", text: "Walk at an easy pace for five minutes. Indoors is fine.",
      why: "Mars stands for energy and moving your body." },
    { id: "mars-2", kind: "action", text: "Reach your arms up gently, then let them drop. Do it three times.",
      why: "Mars stands for strength." },
    { id: "mars-3", kind: "action", text: "Spend five minutes on one task you haven't started yet.",
      why: "Mars is courage and getting started." },
    { id: "mars-4", kind: "action", text: "Stand up and shake out your hands and shoulders.",
      why: "Mars stands for physical energy, and a little movement suits it." },
    { id: "mars-5", kind: "action", text: "Press your palms together gently for ten seconds, then let go.",
      why: "Mars stands for strength; a short, steady press suits it." },
    { id: "mars-6", kind: "wear", text: "Wear or keep something red near you.",
      why: "Red is Mars's traditional colour." },
    { id: "mars-7", kind: "kindness", text: "Offer to help someone with a small job, like tidying or fixing something small.",
      why: "Lending your strength is Mars's part in the tradition of giving." },
    { id: "mars-8", kind: "kindness", text: "Message a sibling, or someone who feels like one.",
      why: "Mars is traditionally linked to siblings." },
    { id: "mars-9", kind: "kindness", text: "Tell someone close to you that you will help if they need it.",
      why: "Mars stands for protection." },
    { id: "mars-10", kind: "mantra", text: "If you like, say \"Om Mangalaya Namah\" softly, a few times. It means \"I bow to Mars\".",
      why: "A traditional greeting to Mars, the planet of courage." },
  ],
  "Mercury": [
    { id: "mercury-1", kind: "action", text: "Write down three things on your mind, on paper or your phone.",
      why: "Mercury rules thought and writing." },
    { id: "mercury-2", kind: "action", text: "Learn one new word, in any language, and say it once.",
      why: "Mercury is language and learning." },
    { id: "mercury-3", kind: "action", text: "Read one page of something you enjoy.",
      why: "Mercury is the curious, reading mind." },
    { id: "mercury-4", kind: "action", text: "Reply to one message you haven't answered yet.",
      why: "Mercury rules communication." },
    { id: "mercury-5", kind: "action", text: "Do one small puzzle, like a crossword clue or a riddle.",
      why: "Mercury is wit and a quick mind." },
    { id: "mercury-6", kind: "wear", text: "Wear or keep something green near you, even a plant.",
      why: "Green is Mercury's traditional colour." },
    { id: "mercury-7", kind: "kindness", text: "Tell someone one useful tip you know, like an easier way to do a task.",
      why: "Passing knowledge on is Mercury's part in the tradition of giving." },
    { id: "mercury-8", kind: "kindness", text: "The next time someone asks you something, take your time and answer patiently.",
      why: "Mercury rules speech and how we explain things." },
    { id: "mercury-9", kind: "kindness", text: "Send someone something that will make them laugh.",
      why: "Mercury is wit and humour." },
    { id: "mercury-10", kind: "mantra", text: "If you like, say \"Om Budhaya Namah\" softly, a few times. It means \"I bow to Mercury\".",
      why: "A traditional greeting to Mercury, the planet of the mind." },
  ],
  "Jupiter": [
    { id: "jupiter-1", kind: "action", text: "Write down one thing you're grateful for, on paper or your phone.",
      why: "Jupiter is gratitude and abundance." },
    { id: "jupiter-2", kind: "action", text: "Read a few lines of something wise or uplifting.",
      why: "Jupiter stands for wisdom." },
    { id: "jupiter-3", kind: "action", text: "Write down one thing you learned this week, on paper or your phone.",
      why: "Jupiter is growth and learning." },
    { id: "jupiter-4", kind: "action", text: "Think of one thing you're looking forward to.",
      why: "Jupiter is hope and optimism." },
    { id: "jupiter-5", kind: "action", text: "Think of one thing on your mind. Ask yourself what a wise friend would say about it.",
      why: "Jupiter is the teacher and guide." },
    { id: "jupiter-6", kind: "wear", text: "Wear or keep something yellow near you.",
      why: "Yellow is Jupiter's traditional colour." },
    { id: "jupiter-7", kind: "kindness", text: "Thank someone who taught you something.",
      why: "Jupiter rules teachers, and saying thanks is its part in the tradition of giving." },
    { id: "jupiter-8", kind: "kindness", text: "Teach someone a small thing you know well.",
      why: "Sharing knowledge is Jupiter's traditional gift." },
    { id: "jupiter-9", kind: "kindness", text: "Give someone ten minutes of your full attention, in person or on a call.",
      why: "Jupiter is generosity." },
    { id: "jupiter-10", kind: "mantra", text: "If you like, say \"Om Brihaspataye Namah\" softly, a few times. It means \"I bow to Jupiter\".",
      why: "A traditional greeting to Jupiter, the planet of wisdom." },
  ],
  "Venus": [
    { id: "venus-1", kind: "action", text: "Put on a song you love and just listen.",
      why: "Venus is music and pleasure." },
    { id: "venus-2", kind: "action", text: "Tidy one corner of your space so it looks nice to you.",
      why: "Venus is beauty and harmony." },
    { id: "venus-3", kind: "action", text: "Smell something you love, like tea, soap or a flower.",
      why: "Venus rules the senses." },
    { id: "venus-4", kind: "action", text: "Draw anything you like for five minutes, on paper or your phone.",
      why: "Venus is art and making things beautiful." },
    { id: "venus-5", kind: "action", text: "The next time you eat, take the first few bites slowly and notice the taste.",
      why: "Venus is pleasure and taste." },
    { id: "venus-6", kind: "wear", text: "Wear or keep something white or soft pink near you.",
      why: "White and soft pastels belong to Venus." },
    { id: "venus-7", kind: "kindness", text: "Give someone you know a sincere compliment.",
      why: "Venus is love and appreciation." },
    { id: "venus-8", kind: "kindness", text: "Think of someone you love. Tell them one thing you like about them.",
      why: "Venus rules affection." },
    { id: "venus-9", kind: "kindness", text: "Send someone a photo of something beautiful. An old photo is fine.",
      why: "Venus stands for beauty, and sharing it is its part in the tradition of giving." },
    { id: "venus-10", kind: "mantra", text: "If you like, say \"Om Shukraya Namah\" softly, a few times. It means \"I bow to Venus\".",
      why: "A traditional greeting to Venus, the planet of beauty." },
  ],
  "Saturn": [
    { id: "saturn-1", kind: "action", text: "Tidy one small surface, like a desk or a shelf.",
      why: "Saturn is order and structure." },
    { id: "saturn-2", kind: "action", text: "Finish one small task you started earlier.",
      why: "Saturn is about seeing things through." },
    { id: "saturn-3", kind: "action", text: "Do one everyday thing slowly, like making tea or folding a shirt.",
      why: "Saturn is patience." },
    { id: "saturn-4", kind: "action", text: "Throw away or recycle three things you don't need.",
      why: "Saturn is about keeping only what matters." },
    { id: "saturn-5", kind: "action", text: "Write down your top three things for tomorrow, on paper or your phone.",
      why: "Saturn rules time and planning." },
    { id: "saturn-6", kind: "wear", text: "Wear or keep something dark blue or black near you.",
      why: "Dark blue and black are Saturn's traditional colours." },
    { id: "saturn-7", kind: "kindness", text: "Thank someone whose work usually goes unnoticed.",
      why: "Saturn stands for quiet, steady work." },
    { id: "saturn-8", kind: "kindness", text: "Help someone with a dull task they're stuck on.",
      why: "Helping out is Saturn's part in the tradition of giving." },
    { id: "saturn-9", kind: "kindness", text: "Message or call someone older you haven't spoken to lately.",
      why: "Saturn is linked to age and elders." },
    { id: "saturn-10", kind: "mantra", text: "If you like, say \"Om Shanaischaraya Namah\" softly, a few times. It means \"I bow to Saturn\".",
      why: "A traditional greeting to Saturn, the slow, patient planet." },
  ],
  "Rahu": [
    { id: "rahu-1", kind: "action", text: "Put your phone face down for ten minutes.",
      why: "Rahu, the restless shadow point, is linked to endless scrolling." },
    { id: "rahu-2", kind: "action", text: "Close every tab or app you aren't using.",
      why: "Rahu is linked to distraction, and closing things suits a quieter moment." },
    { id: "rahu-3", kind: "action", text: "Turn off one notification you don't need.",
      why: "Rahu thrives on interruptions." },
    { id: "rahu-4", kind: "action", text: "Look at something far away for one minute.",
      why: "Rahu pulls attention close, and looking far away suits a wider view." },
    { id: "rahu-5", kind: "action", text: "Write down the one thing you keep thinking about, on paper or your phone.",
      why: "Rahu is linked to restless attention, and writing a thought down suits it." },
    { id: "rahu-6", kind: "action", text: "Listen to a song you've never heard before.",
      why: "Rahu is drawn to what is new to you." },
    { id: "rahu-7", kind: "wear", text: "Wear or keep something grey or smoky blue near you.",
      why: "Smoky, hazy shades are linked to Rahu." },
    { id: "rahu-8", kind: "kindness", text: "Send a short hello to someone you know but rarely talk to.",
      why: "Rahu is linked to people outside your usual circle." },
    { id: "rahu-9", kind: "kindness", text: "Help someone sort out something on their phone or computer.",
      why: "Rahu rules technology, and sharing that know-how is its part in the tradition of giving." },
    { id: "rahu-10", kind: "mantra", text: "If you like, say \"Om Rahave Namah\" softly, a few times. It means \"I bow to Rahu\".",
      why: "A traditional greeting to Rahu, the restless shadow point." },
  ],
  "Ketu": [
    { id: "ketu-1", kind: "action", text: "Sit quietly for five minutes, doing nothing.",
      why: "Ketu, the quiet shadow point, stands for stillness." },
    { id: "ketu-2", kind: "action", text: "Delete a few blurry or duplicate photos.",
      why: "Ketu is letting go." },
    { id: "ketu-3", kind: "action", text: "Count ten breaths, breathing as you normally do.",
      why: "Ketu is attention turned inward." },
    { id: "ketu-4", kind: "action", text: "Write down one worry, on paper or your phone, then put it away.",
      why: "Ketu is release." },
    { id: "ketu-5", kind: "action", text: "Do one task in silence, without music or screens.",
      why: "Ketu is quiet." },
    { id: "ketu-6", kind: "wear", text: "Wear or keep something grey or earthy brown near you.",
      why: "Earthy, muted shades are linked to Ketu." },
    { id: "ketu-7", kind: "kindness", text: "Set aside one thing you no longer use, to give away.",
      why: "Ketu stands for letting go, and passing things on is its part in the tradition of giving." },
    { id: "ketu-8", kind: "kindness", text: "Listen to someone without offering advice.",
      why: "Ketu is quiet presence." },
    { id: "ketu-9", kind: "kindness", text: "The next time you can, let someone else go first, like through a door or in a queue.",
      why: "Ketu stands for giving without wanting credit." },
    { id: "ketu-10", kind: "mantra", text: "If you like, say \"Om Ketave Namah\" softly, a few times. It means \"I bow to Ketu\".",
      why: "A traditional greeting to Ketu, the quiet shadow point." },
  ],
};

/** What an hour is good for, from the planet that rules it. Each line reads after "a good hour for".
 *  A line says what the hour suits, never what will happen: unplanned things are worded with "if".
 *  No line assumes the person has a partner, children, pets, siblings or a job.
 *  Time tags: "day" lines only when the hour starts before sunset (outdoors, offices, errands);
 *  "evening" lines only when it starts at 16:00 or later; untagged lines fit any hour.
 *  Approved by Hitesh 4 Dec 2026 after his and Grok's review (D81, doc
 *  https://claude.ai/artifact/RQGvkAg5g3q5JQWQtV5hxu). 15 lines reworded or day-tagged 9 Dec 2026
 *  (docs/review/small-things-2026-12-09.md).
 *  Theme keys are the day's topic area: work, money, love (people), health (body and energy), mind (inner day). */
export type When = "day" | "evening";
export type Line = string | [string, When];
export interface HourLines { theme: Record<string, Line>; general: Line[]; situations: Line[] }
export const lineText = (l: Line) => (typeof l === "string" ? l : l[0]);
export const lineWhen = (l: Line): When | null => (typeof l === "string" ? null : l[1]);

export const HOUR_LINES: Record<string, HourLines> = {
  Sun: {
    theme: { work: "sharing work you are proud of", money: "working out what you need this month", love: "saying what you mean, kindly", health: ["getting outside and into the light", "day"], mind: "writing down a choice you need to make, if you have one" },
    general: ["speaking up for yourself", "taking the lead on something", "the conversation you'd rather have face to face"],
    situations: [["meeting someone senior or important", "day"], "time with someone you look up to", ["time outdoors", "day"], ["a job interview or a presentation, if you have one", "day"], "showing your work to others"],
  },
  Moon: {
    theme: { work: "work that needs care and patience", money: "household bills and the weekly budget", love: "being with family or the people closest to you", health: "rest and a slower pace", mind: "writing down what you want from the week" },
    general: ["looking after someone", "calling someone close to you"],
    situations: ["catching up with relatives", "having people over", "reaching out to an old friend", ["a short trip", "day"], "cooking a meal at home", "a video call with family far away"],
  },
  Mars: {
    theme: { work: "a task you want to get done", money: "paying a bill, if one is due", love: "doing something active with someone", health: "an easy walk or some light stretching", mind: "finishing something you started a while ago" },
    general: ["making a start on something", "asking for something you want", "saying no, kindly"],
    situations: ["physical work, like moving or fixing things", "exercise you are used to, or a game", ["a trip that needs energy", "day"], "tiring chores you want to finish", "a deep clean or a big clear-out", "cooking something that takes effort"],
  },
  Mercury: {
    theme: { work: "emails, calls and paperwork", money: "sorting bills and filling in forms", love: "a long talk", health: "planning when you'll walk or stretch this week", mind: "writing down your plans for the week" },
    general: ["learning something new", ["errands", "day"], "games, puzzles or a good laugh"],
    situations: ["catching up with friends", ["meeting new people", "day"], ["a day out", "day"], "messages to people you've lost touch with", ["groceries and quick shopping", "day"], "studying or revising", "sorting out your phone, laptop or apps"],
  },
  Jupiter: {
    theme: { work: "asking someone experienced for advice", money: "planning your spending for the next few months", love: "a small kind gesture for someone", health: "your usual walk or exercise, without rushing", mind: "reading or thinking a plan through" },
    general: ["helping someone learn something", "planning the weeks ahead"],
    situations: ["a longer journey, or planning one", "time with elders or teachers", "a celebration or a gathering", "meeting someone who can teach you something", "prayer or quiet worship", "looking into a course or a class", "planning a family occasion"],
  },
  Venus: {
    theme: { work: "tidying up a piece of work, like a report or a slide", money: "planning what you'd like to save up for", love: "being with someone you love", health: "something you enjoy, like a favourite film", mind: "music and slowing down" },
    general: ["making plans with someone", "making your space a little nicer", "making peace after a disagreement"],
    situations: ["meeting friends", ["a date or an evening out", "evening"], "guests, if anyone drops by", "an unplanned meetup, if one comes up", "a creative hobby you enjoy", "choosing a gift", ["getting ready to go out", "evening"]],
  },
  Saturn: {
    theme: { work: "steady, careful work", money: "tidying accounts and paperwork", love: "doing something you said you would do for someone", health: "your usual walk or exercise", mind: "going over a plan you already have" },
    general: ["clearing a backlog", "small repairs and upkeep", "a task that needs care, like checking your work"],
    situations: ["visiting an older relative", ["a long drive or a slow journey", "day"], "helping someone who needs it", "laundry, dishes and the weekly chores", ["renewals, forms and queues", "day"], "an hour on your own", ["gardening or looking after plants", "day"]],
  },
};

/** Good-hour uses that push an area forward, skipped when that area is a hold-back area for the day
 *  (17 Dec 2026, Hitesh approved the "misread test" list after Fable's audit): a go-easy money day
 *  never offers "choosing a gift" for its good hour, a low-energy day never offers "a deep clean".
 *  Keys are the shown areas (love = People, feel = How you feel). The lines themselves stay for
 *  every other day. */
export const HOLD_BACK_SKIP: Record<string, string[]> = {
  money: ["groceries and quick shopping", "choosing a gift", "a date or an evening out"],
  love: [
    "a long talk", "saying what you mean, kindly", "the conversation you'd rather have face to face", "speaking up for yourself",
  ],
  work: ["making a start on something", "taking the lead on something"],
  feel: [
    "physical work, like moving or fixing things", "a trip that needs energy", "tiring chores you want to finish",
    "a deep clean or a big clear-out", "exercise you are used to, or a game",
  ],
};
/** The other way round: uses that pull against a GOOD day for an area ("rest and a slower pace" under
 *  "A good day for a walk or something active you enjoy"). */
export const GOOD_DAY_SKIP: Record<string, string[]> = { feel: ["rest and a slower pace"] };
/** Small things that push a theme forward, skipped on a hold-back day for that theme (same rule). */
/** An hour's own line for the day's area that points the other way from that area's direction (a
 * film or music on a day whose line says get moving or plan the week). Used only for the day's area
 * in the good-hour part; then the plain area use (AREA_USE in reading.ts) is named instead. */
export const THEME_OFF: Record<string, { good: string[]; hold: string[] }> = {
  health: { good: ["something you enjoy, like a favourite film", "rest and a slower pace"], hold: [] },
  mind: { good: ["music and slowing down", "finishing something you started a while ago"], hold: [] },
};
export const SMALL_HOLD_BACK_SKIP: Record<string, string[]> = { mind: ["sun-5"] };
/** Small things that ask for effort, skipped when How you feel is go-easy; and rest ones, skipped on a
 *  get-moving day (Fable, 17 Dec 2026: "Offer to do one small chore" on low-energy days). */
export const SMALL_LOW_ENERGY_SKIP = ["mars-3", "mars-7", "moon-9", "saturn-8", "rahu-9"];
export const SMALL_GET_MOVING_SKIP = ["moon-3", "ketu-1"];

/** Chandra house (Moon from birth Moon) in plain words. */
export const CHANDRA_PLAIN: Record<number, string> = {
  "1": "strong feelings",
  "2": "money, home and family",
  "3": "courage and getting started",
  "4": "home and comfort",
  "5": "play and the things you enjoy",
  "6": "clearing tasks and solving problems",
  "7": "partners and the people you deal with",
  "8": "rest and a slower pace",
  "9": "learning, advice and the bigger picture",
  "10": "work and being seen",
  "11": "friends and hopes",
  "12": "rest, quiet and spending less"
};

/** The part of life each house is about, for the "why" line. */
export const TOPIC_FLAVOUR: Record<number, string> = {
  "1": "your body and energy",
  "2": "money, savings and family",
  "3": "everyday tasks, messages and short trips",
  "4": "home, family and the people close to you",
  "5": "the people you enjoy, play and creative things",
  "6": "daily work, chores and routines",
  "7": "partners and the people you deal with",
  "8": "your body, energy and private matters",
  "9": "thinking, learning and advice",
  "10": "your work and how you are seen",
  "11": "money plans, friends and hopes",
  "12": "spending, rest and finishing things"
};
