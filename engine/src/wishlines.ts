// Good wish lines (6 Dec 2026): the copy bank for the weekly "A good wish" card and the writing
// sheet. Product copy, so Sitara specific. Drafted by Grok, reviewed against the copy rules and
// approved by Hitesh; the full review with reasons is in docs/good-wish.md. Rules every line keeps
// (engine/test/wish.test.ts checks them): no em or en dashes, no figurative images, no "bless" or
// "prayer", no claim that a wish changes anything, no times or digits, person lines start with
// {name} and never say why the person is named. Ids are stable: never reuse a removed id.

export interface WishLine { id: string; text: string }
export type StarterTag = "any" | "day" | "afternoon" | "evening" | "night";
export interface Starter extends WishLine { tag: StarterTag }

/** One sentence about Jupiter's hour, stated plainly. Shown any day. */
export const WISH_STORY: WishLine[] = [
  { id: "S2", text: "In old Vedic tradition, Jupiter's hour belongs to blessings, teaching and generosity." },
  { id: "S3", text: "Jupiter's hour, the old hour of blessings, suits your kindest words." },
  { id: "S6", text: "Long ago, people chose Jupiter's hour for generous acts and good beginnings." },
  { id: "S7", text: "Jupiter's hour has long been known as the hour of blessings and generosity." },
  { id: "S10", text: "Old Vedic tradition calls Jupiter's hour the hour of blessings." },
  { id: "S12", text: "Jupiter's hour has long been linked with generous thoughts and giving." },
  { id: "S14", text: "Jupiter's hour was traditionally chosen for kind and generous acts." },
  { id: "S15", text: "In Vedic tradition, Jupiter's hour is the hour of generosity and blessings." },
  { id: "S18", text: "Jupiter's hour is a lovely hour for sending a good wish." },
  { id: "S22", text: "A good wish in Jupiter's hour, the hour of giving, is a small gift." },
  { id: "S24", text: "There is something lovely about sending a good wish in Jupiter's hour." },
  { id: "S25", text: "Long ago, Jupiter's hour was the hour for giving, teaching and blessings." },
  { id: "S32", text: "In Vedic tradition, every hour of the day has a planet, and Jupiter's hour is for blessings." },
  { id: "C1", text: "In Vedic tradition, Jupiter's hour is the hour of blessings and generosity." },
  { id: "C2", text: "Jupiter's hour is traditionally a time for giving and wishing people well." },
  { id: "C3", text: "People have long kept Jupiter's hour for kind words and generous acts." },
  { id: "C4", text: "In Vedic tradition, Jupiter is the planet of teachers and givers." },
  { id: "C5", text: "Jupiter's hour has long been a time for blessings and good beginnings." },
  { id: "C6", text: "A good wish suits Jupiter's hour, the traditional hour of generosity." },
  { id: "C7", text: "In Vedic tradition, each hour belongs to a planet, and Jupiter's is the hour of blessings." },
];

/** Story lines about Thursday, Jupiter's own day in Vedic tradition. Shown only on Thursdays. */
export const WISH_STORY_THURSDAY: WishLine[] = [
  { id: "S33", text: "Thursday is Jupiter's own day, and a lovely day for a good wish." },
  { id: "S34", text: "In Vedic tradition, Thursday belongs to Jupiter, the planet of blessings." },
  { id: "S35", text: "Thursday is Jupiter's own day, traditionally kept for generosity and giving." },
  { id: "S36", text: "On Thursday, Jupiter's own day, the day begins in Jupiter's hour." },
  { id: "S37", text: "In Vedic tradition, Thursday is Jupiter's own day, a day for generosity." },
  { id: "S39", text: "Old tradition keeps Thursday, Jupiter's day, for honouring teachers and giving." },
];

/** Names someone the user added. The app replaces {name}. Never says why they are named. */
export const WISH_PERSON: WishLine[] = [
  { id: "P1", text: "{name} could use a good wish today." },
  { id: "P2", text: "{name} might like a kind word today." },
  { id: "P4", text: "{name} would probably like a kind word today." },
  { id: "P5", text: "{name} might enjoy a good wish from you today." },
  { id: "P6", text: "{name} could use a kind word from you today." },
  { id: "P9", text: "{name} would likely welcome a kind word today." },
  { id: "P10", text: "{name} might like a small good wish today." },
  { id: "P13", text: "{name} would likely enjoy a good wish today." },
  { id: "P14", text: "{name} might be happy to get a kind word today." },
  { id: "P16", text: "{name} might like hearing a good wish from you." },
  { id: "P17", text: "{name} could use a gentle good wish today." },
  { id: "P18", text: "{name} might appreciate a kind word today." },
  { id: "P19", text: "{name} could use a warm good wish today." },
  { id: "P20", text: "{name} would probably enjoy a good wish from you." },
  { id: "P24", text: "{name} could use a short, kind word today." },
  { id: "P25", text: "{name} might welcome a good wish today." },
  { id: "P27", text: "{name} might like a warm, kind word today." },
  { id: "P28", text: "{name} would likely appreciate a good wish today." },
  { id: "P29", text: "{name} might value a kind word today." },
  { id: "P30", text: "{name} might like a simple good wish today." },
];

/** For a card that names nobody. */
export const WISH_OPEN: WishLine[] = [
  { id: "O1", text: "Is there someone you would like to send a good wish to today?" },
  { id: "O2", text: "Who would you like to send a good wish to today?" },
  { id: "O3", text: "Is there someone who might like a kind word from you today?" },
  { id: "O4", text: "Who are you thinking of today who might like a good wish?" },
  { id: "O5", text: "Is there a friend you would like to send a kind word to today?" },
  { id: "O6", text: "Would you like to send someone a good wish today?" },
  { id: "O7", text: "Who might enjoy a good wish from you today?" },
  { id: "O8", text: "Is there someone you have been thinking about who might like a good wish?" },
  { id: "O9", text: "Who would you like to send a kind word to today?" },
  { id: "O10", text: "Is there someone close to you who might like a good wish today?" },
  { id: "O11", text: "Would you like to send a kind word to someone today?" },
  { id: "O12", text: "Is there someone you miss who might like a good wish today?" },
];

/** Starters for the writing sheet, in the user's own voice. tag: when the line fits (day: before
 *  4pm, afternoon: 12pm to 5pm, evening: from 5pm, night: from 8pm, any: always). */
export const WISH_STARTERS: Starter[] = [
  { id: "W1", tag: "any", text: "Thinking of you. Sending you a good wish." },
  { id: "W2", tag: "any", text: "Just wanted to say I'm thinking of you." },
  { id: "W3", tag: "any", text: "Sending you a good wish, just because." },
  { id: "W4", tag: "any", text: "I was thinking about you, so here is a good wish." },
  { id: "W5", tag: "any", text: "Wishing you good things, {name}." },
  { id: "W6", tag: "any", text: "Hi {name}, I just wanted to send you a kind word." },
  { id: "W8", tag: "any", text: "A small good wish for you, from me." },
  { id: "W9", tag: "any", text: "No reason, just thinking of you and wishing you well." },
  { id: "W10", tag: "any", text: "Wishing you calm and good things." },
  { id: "W12", tag: "any", text: "Hope you are doing well. I'm thinking of you." },
  { id: "W13", tag: "any", text: "Sending a good wish to a favourite person of mine." },
  { id: "W14", tag: "any", text: "Just a quick hello and a good wish for you." },
  { id: "W15", tag: "any", text: "I was thinking of you and smiled. Good wishes to you." },
  { id: "W16", tag: "any", text: "You matter to me. Wishing you well." },
  { id: "W17", tag: "any", text: "Hello {name}, wishing you something nice today." },
  { id: "W18", tag: "any", text: "Good wishes to you, {name}. Talk soon?" },
  { id: "W19", tag: "any", text: "I hope good things happen for you today." },
  { id: "W20", tag: "any", text: "Thinking of you. Coffee soon?" },
  { id: "W21", tag: "any", text: "Wishing you well. Shall we talk soon?" },
  { id: "W22", tag: "any", text: "Sending you a good wish. Let's meet soon." },
  { id: "W23", tag: "any", text: "A good wish for you. Tea soon?" },
  { id: "W24", tag: "any", text: "Here is a good wish for you, no reply needed." },
  { id: "W25", tag: "any", text: "Just a kind word for you. No need to reply." },
  { id: "W28", tag: "any", text: "Sending you a good wish and a big hello." },
  { id: "W30", tag: "any", text: "Hi {name}. A good wish for you, with love." },
  { id: "W31", tag: "day", text: "Wishing you a lovely day, {name}." },
  { id: "W32", tag: "day", text: "Good wishes for the rest of your day." },
  { id: "W33", tag: "day", text: "Hope your day has a few nice moments." },
  { id: "W34", tag: "day", text: "Sending you a good wish for today." },
  { id: "W35", tag: "afternoon", text: "Thinking of you this afternoon. Good wishes." },
  { id: "W36", tag: "afternoon", text: "Have a lovely afternoon. I'm thinking of you." },
  { id: "W37", tag: "day", text: "Lunch soon? Good wishes for your day." },
  { id: "W38", tag: "day", text: "A good wish for your day, from me." },
  { id: "W39", tag: "day", text: "Hope today is a good day for you." },
  { id: "W40", tag: "day", text: "Wishing you a calm and happy day." },
  { id: "W41", tag: "day", text: "Coffee this week? Good wishes for today." },
  { id: "W42", tag: "day", text: "Just sending you a good wish for the day ahead." },
  { id: "W43", tag: "day", text: "Hope you have a nice lunch and a good day." },
  { id: "W44", tag: "day", text: "A small hello and a good wish in the middle of your day." },
  { id: "W45", tag: "day", text: "Wishing you a pleasant day with good people around you." },
  { id: "W46", tag: "evening", text: "Wishing you a lovely evening, {name}." },
  { id: "W47", tag: "evening", text: "Good wishes for your evening." },
  { id: "W48", tag: "evening", text: "Hope you have a calm and cosy evening." },
  { id: "W49", tag: "evening", text: "Thinking of you this evening. Sending a good wish." },
  { id: "W50", tag: "evening", text: "Sending you a good wish before the day ends." },
  { id: "W51", tag: "night", text: "Wishing you a peaceful night and good sleep." },
  { id: "W52", tag: "night", text: "Dinner soon? Good wishes for tonight." },
  { id: "W53", tag: "evening", text: "Hope you have something nice to enjoy this evening." },
  { id: "W54", tag: "evening", text: "A good wish for your evening, from me." },
  { id: "W55", tag: "night", text: "Wishing you a good night, {name}." },
  { id: "W56", tag: "night", text: "Thinking of you tonight. Talk soon?" },
  { id: "W57", tag: "evening", text: "Sending a kind word as your day comes to an end." },
  { id: "W58", tag: "night", text: "Hope you get a little time for yourself tonight." },
  { id: "W59", tag: "evening", text: "Wishing you a warm and quiet evening." },
  { id: "W60", tag: "night", text: "Good wishes for tonight. Let's plan a meal together soon." },
];
