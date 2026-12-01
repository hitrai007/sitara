# Prompt for a second opinion (paste into Grok)

Attach 4 to 6 screenshots with it: intro, the Moon sign reveal, the home screen top (headline),
the "Your day at a glance" section with the best hour card, "Take care with" or "Going well", and
coming soon. Copy everything below the line.

---

You are a senior product designer and UX writer who has shipped calm, premium consumer apps
(think Calm, Headspace, Co-Star, The Pattern, CRED). I want a blunt second opinion on the content
and design language of my app. Do not be polite; tell me what is weak and how to fix it.

## The product

**Sitara: How is your day?** An Android-first app for a global, premium audience (India metros, UK,
US first). From your name, date, time and place of birth, it tells you how your day will go.
Vedic astrology (sidereal, Lahiri) is the engine, but every word the user reads is plain, warm,
universal English. Nobody should need to know words like dasha or nakshatra.

- Core promise: "How will your day be?" A 7am push with one line, then a home screen with today's
  reading, why it applies to you, and easy things you can do.
- Positioning: soothing, protected, comfortable. Premium, not mass-market.
- Design rule: type is the hero. Soft, minimal colour, fluid motion. Nothing decorative.
- Tone rules: simple, motivating, positive framing of honest readings. Bad days are allowed but
  framed gently ("this may happen, and that is okay"). No scary words, no medical, legal or
  investment advice. No em dashes.
- Readings must feel personal and specific: one exact time window and one concrete action.
  The exact time in the headline is the hook I believe in most.
- MVP is free. Later: paid, high-intent purchases (finding an auspicious day, compatibility).
  For now these are "coming soon" cards to measure interest.

## Current design language

- Warm off-white background (#F6F2EC), near-black ink text, one muted dusk-violet accent, soft gold
  for stars. Reveal screen is deep indigo.
- Fonts: Fraunces (soft serif) for headlines and reveals, Inter for body.
- Onboarding: one question per screen (name, date of birth, birth time with an "I don't know" path,
  birth place, current city). A Sun sign reveal after date of birth, a Moon sign reveal after birth
  time, then a 5 second animated reveal (orbit speeds up, collapses into a gold star with a check)
  with trait lines, then home.
- Home, top to bottom: greeting with name; big serif headline (1 to 2 sentences, with a time); a
  2 sentence summary; a scroll cue; 2 to 4 short paragraphs of the fuller reading; "Your day at a
  glance" bar; a card with the best hour and a keep-clear window; areas of life grouped into "Going
  well today", "Take care with" and "Business as usual"; expandable "Why this prediction for you?"
  and "What can you do?"; then "Coming soon" cards.

## Real content from two days (generated from templates today; an LLM will phrase it later from fixed facts)

**A tough day**
- Push: "Make the call you have been putting off between 1:03 and 1:55pm."
- Headline: "Slow start, a little easier after 10:23am."
- Summary: "The day changes partway through, so timing matters more than usual. Today, the Moon sits
  in its most tender spot for you, so energy and mood run lower."
- Reading: "Until 10:23am your energy is low and small things can feel heavy. After that, things may
  feel slow or a bit off. Put the things that matter most in the later part of the day." /
  "Most of today's energy goes to health and energy. Your energy runs lower than usual. Plan fewer
  tasks and sleep a little earlier." / "If you only do one thing, make the call you have been
  putting off between 1:03 and 1:55pm. It is the calmest hour you have today."
- Day at a glance: an hourly bar from sunrise to 11pm, green = good time, amber = go easy, plain =
  ordinary, then a line: "Go easy 6:59am to 1:03pm, 2:46 to 7:39pm, 9:55 to 11pm".
- Best hour card: "1:03 to 1:55pm. Use it to make the call you have been putting off." Keep clear:
  "10:53am to 12:11pm. Keep this window free of fresh starts and big decisions."
- Take care with: "Work: go slow. Expect delays, finish what you started." / "Money: hold big
  spends. Wait a day before buying." / "Love and family: be patient. Small things may sting more." /
  "Health and energy: low energy. Rest is the priority." / "Mind and mood: feeling low. Be kind to
  yourself today."
- Why this: "Your Moon sign is Aquarius. Today's Moon is in Virgo, the 8th sign from your Aquarius
  Moon, its most tender spot for you, so energy and mood run lower." / "The Moon is in Hasta, a
  low-energy star for you. It moves on at 10:23am." / "From Taurus rising, today's Moon falls in your
  5th house, linked to romance, children and play."
- What you can do: "Wear something white or silver. A white shirt, a silver ring, even a pale scarf.
  Something soft and light, like moonlight. White is the Moon's colour, a quiet reminder to stay
  cool and kind." Callback: "The Moon asked for a little care yesterday as well. Keep the same
  gentle rhythm, it is building something."

**A good day**
- Push: "Have the money talk you have been planning between 8:26 and 9:06am."
- Headline: "A day that carries you. Your best hour starts at 8:26am."
- Summary: "Things you push on today are likely to move, and people meet you halfway. Today, your
  feelings sit close to the surface, and that is a strength today."
- Reading: "Most of today's energy goes to money, especially savings, family and the way you speak.
  A good day for money matters: paying, planning or asking for what you are owed." / "If you only
  do one thing, have the money talk you have been planning between 8:26 and 9:06am."
- Going well: "Money: good for deals. Ask, negotiate, settle." / "Mind and mood: clear and upbeat." /
  "Work: good progress." / "Love and family: easy to connect." / "Health and energy: good energy."
- What you can do: "Thank a teacher. Send a short note to someone who once taught you something."
  / "Om Shukraya Namah. Say it 6 times in the evening, slowly, with your eyes closed."

**Coming soon cards:** "When is your lucky day? Find the best day for a big step, like a move, a new
job or a wedding." / "Are you two meant to be? See how your stars and theirs fit together."

## What the founder has already pushed back on

- Vague lines ("keep things simple there and you will be fine").
- Labels that do not mean anything on their own ("Gentle", "Protect", "Even").
- A best hour that suggested resting or sleeping.
- The day bar: first a multi-colour version with a legend, now a three-state version. Both felt
  confusing; it needs to be instantly readable, maybe with more detail.
- Weak coming-soon copy ("Who are you truly in sync with?").

## What I want from you

1. **Overall verdict** in 3 sentences: does this feel premium, calm and personal, or generic?
2. **Information architecture of home:** is the order right? What should be cut, merged or moved?
   Is there too much on one screen for a "few sentences a day" product?
3. **"Your day at a glance":** propose 2 or 3 concrete alternatives (describe layout, labels and
   exact copy), and say which you would ship. It must be readable in 2 seconds.
4. **Copy:** rewrite the tough-day headline, summary, reading and areas, and the good-day headline
   and summary, in a voice that is warm, plain and specific. Keep one exact time in each headline.
   Flag any sentence that sounds like a newspaper horoscope.
5. **Areas of life:** is "Going well / Take care with / Business as usual" the right split? Better
   labels?
6. **Why this and What you can do:** how should these read so they build trust without teaching
   astrology? Rewrite one example of each.
7. **Coming soon cards:** 3 options each for the two cards, simple words that spark curiosity and
   emotion.
8. **Visual design language:** colours, type pairing, spacing, motion. What would make it feel more
   premium? What feels off?
9. **Retention:** what one change to the reading would most make someone open it tomorrow?

Be specific: give exact copy and concrete layout changes, not principles.
