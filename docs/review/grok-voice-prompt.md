# Prompt for a second opinion on voice and headline logic (paste into Grok)

Copy everything below the line. Attach the latest home screen screenshot if you like.

---

Thanks for the earlier review of my app Sitara. We took most of it: one hour per day shared by the
push, the headline and the plan, at most two times on screen, a type-only best hour, the day in three
short chapters, only the areas that moved, and a "Why this" with no astrology jargon.

But we over-corrected in one place, and I want your opinion on the fix and on the voice.

## The problem

Every headline became an instruction: "Make the call you have been putting off at 1:03pm." "Have the
money talk you have been planning at 8:26am." After a few days it reads like a to-do app. The product
is called "How is your day?", so it should forecast the day first, and then tell me what to make of it.

## The voice we want

A warm conversation with a friend who deeply cares about you and knows you well, and who happens to
read the sky. Not a coach, not a guru, not a horoscope column, not a productivity app. Calm, honest,
specific. Bad days are allowed and said kindly. Plain words a person in Mumbai, London or Texas all
understand. No astrology terms on the main screen. No em dashes. No medical, legal or money advice.

## Our proposed structure

- **Headline (big serif):** how the day will go, anchored by one exact time. The time is the hook.
- **Line under it:** what to make of it, or the one thing to do in that hour.
- **7am push:** action-first, because it is read on the lock screen and must be specific and useful.
- **Same hour everywhere**, so the push, headline and plan never disagree.
- To avoid repetition, the engine (not the AI) picks a headline angle each day: the shape of the day,
  the best hour, a contrast with yesterday, or a quiet day. The AI only phrases it from fixed facts.

Our draft examples:

- Tough day. Headline: "A heavy morning that lifts by 1pm." Under: "Your hour is 1:03 to 1:55pm. Make
  the call you've been putting off then." Push: "Make the call you've been putting off between 1:03
  and 1:55pm."
- Good day. Headline: "A sharp, confident morning. It peaks at 8:26am." Under: "Have the money talk
  then. People are more likely to say yes."
- Ordinary day. Headline: "An even day with one bright hour, at 5:22pm." Under: "Save the decision
  you've been weighing for then."
- Unknown birth time (we only know the Moon sign, so no exact minutes). Headline: "A slower day for
  Scorpio Moons, easing in the evening." Under: "Your best window is around 6 to 8pm."

The facts the engine gives the writer each day: the day's tone (strong, good, steady, careful, rough,
or split into two parts), which part of the day is stronger, the best hour and what it suits, an
optional window to leave empty, the 2 or 3 areas of life that moved, yesterday's tone, and whether the
birth time is known.

## What I want from you

1. Is "forecast first, then what to make of it" the right logic? Would you structure the headline,
   the line under it and the push differently?
2. Critique our four draft examples for voice. Where do they sound like a coach, a horoscope or an
   app instead of a caring friend?
3. Write a **voice guide**: at most 5 short rules plus 3 example lines, small enough to paste into an
   LLM system prompt without the model drifting.
4. Rewrite headline + line under it + push for these 6 days, in that voice:
   a. tough day, heavy morning, best hour 1:03pm, leave empty 10:53am to 12:11pm
   b. strong day, best hour 8:26am, money matters favoured
   c. ordinary day, best hour 5:22pm, nothing else notable
   d. split day, strong until about 3:45pm then fading, best hour 3:01pm
   e. second tough day in a row, best hour 7:46am
   f. unknown birth time, Scorpio Moon, slower day, best window 6 to 8pm
5. How should it talk about yesterday, without guilt, streaks or sounding like it is tracking me?
6. Three things this voice must never do.

The voice guide (3) is what we will actually ship: every day's copy will be written by a small LLM
from fixed facts, so the rules must produce good lines on their own. The rewrites (4) are there to
show your rules working and to serve as examples in that prompt. Keep the rules short and concrete.
