// Dart views of the two contracts the UI reads:
//   chart contract v1 (docs/chart-contract-v1.md): NatalChart, DailyContext
//   reading contract v0 (docs/reading-contract-v0.md): Reading
// Only the fields the UI uses are typed. Parsing is tolerant: unknown birth time means
// lagna and planets.Moon are null, and windows can be empty near the poles.

typedef Json = Map<String, dynamic>;

enum TimePrecision { exact, range, unknown }

TimePrecision _precision(String? s) => switch (s) {
      'exact' => TimePrecision.exact,
      'range' => TimePrecision.range,
      _ => TimePrecision.unknown,
    };

class Place {
  final String name;
  final double lat;
  final double lon;
  final String tz;
  const Place({required this.name, required this.lat, required this.lon, required this.tz});

  Json toJson() => {'name': name, 'lat': lat, 'lon': lon, 'tz': tz};

  factory Place.fromJson(Json j) => Place(
        name: j['name'] as String,
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        tz: j['tz'] as String,
      );
}

class NatalChart {
  final String userId;
  final TimePrecision timePrecision;
  final String sunSignTropical;
  final String? moonSign; // null if truly unknown
  final String? moonNakshatra;
  final List<String>? moonSignOptions; // two signs when time is unknown and the Moon changed sign (D43)
  final String? lagnaSign;

  const NatalChart({
    required this.userId,
    required this.timePrecision,
    required this.sunSignTropical,
    required this.moonSign,
    required this.moonNakshatra,
    required this.moonSignOptions,
    required this.lagnaSign,
  });

  bool get moonIsAmbiguous => (moonSignOptions?.length ?? 0) > 1;

  factory NatalChart.fromJson(Json j) {
    final moon = j['moon'] as Json?;
    final lagna = j['lagna'] as Json?;
    final opts = (j['moon_sign_options'] as List?)?.cast<String>();
    return NatalChart(
      userId: j['user_id'] as String,
      timePrecision: _precision((j['birth'] as Json)['time_precision'] as String?),
      sunSignTropical: j['sun_sign_tropical'] as String,
      moonSign: moon?['sign'] as String?,
      moonNakshatra: moon?['nakshatra'] as String?,
      moonSignOptions: opts,
      lagnaSign: lagna?['sign'] as String?,
    );
  }
}

class TimeWindow {
  final String start; // ISO, city-local offset
  final String end;
  const TimeWindow(this.start, this.end);

  static TimeWindow? maybe(Object? j) {
    if (j is! Json || j['start'] == null || j['end'] == null) return null;
    return TimeWindow(j['start'] as String, j['end'] as String);
  }
}

class DailyContext {
  final String userId;
  final String date;
  final Place city;
  final String? sunrise;
  final String moonSign;
  final String moonNakshatra;
  final TimeWindow? rahuKaal;
  final bool hasWindows;

  const DailyContext({
    required this.userId,
    required this.date,
    required this.city,
    required this.sunrise,
    required this.moonSign,
    required this.moonNakshatra,
    required this.rahuKaal,
    required this.hasWindows,
  });

  factory DailyContext.fromJson(Json j) {
    final p = j['panchang'] as Json;
    final w = (j['windows'] as Json?) ?? const {};
    return DailyContext(
      userId: j['user_id'] as String,
      date: j['date'] as String,
      city: Place.fromJson(j['city'] as Json),
      sunrise: (j['sun'] as Json?)?['sunrise'] as String?,
      moonSign: p['moon_sign'] as String,
      moonNakshatra: p['moon_nakshatra'] as String,
      rahuKaal: TimeWindow.maybe(w['rahu_kaal']),
      hasWindows: ((w['hora'] as List?) ?? const []).isNotEmpty,
    );
  }
}

enum Band { rough, careful, steady, good, strong }

Band bandFrom(String? s) => Band.values.firstWhere((b) => b.name == s, orElse: () => Band.steady);

extension BandLabel on Band {
  String get label => switch (this) {
        Band.rough => 'Low',
        Band.careful => 'Slow',
        Band.steady => 'Even',
        Band.good => 'Good',
        Band.strong => 'Great',
      };
}

/// One area of life that moved today. Only 2 or 3 are ever shown.
class AreaLine {
  final String area; // work | money | love | feel
  final Band band;
  final bool lean; // true: lean into it; false: go easy on it
  final String text; // one specific sentence
  const AreaLine(this.area, this.band, this.lean, this.text);
}

/// The day in three parts: before your hour, your hour, after it.
class Chapter {
  final String label;
  final String text;
  const Chapter(this.label, this.text);
}

class WindowLine {
  final TimeWindow window;
  final String text;
  const WindowLine(this.window, this.text);

  WindowLine mapText(String Function(String) f) => WindowLine(window, f(text));

  static WindowLine? maybe(Object? j) {
    final w = TimeWindow.maybe(j);
    if (w == null) return null;
    return WindowLine(w, (j as Json)['text'] as String);
  }
}

class Segment {
  final TimeWindow window;
  final Band band;
  const Segment(this.window, this.band);
}

class WhyItem {
  final String reasonId;
  final String title;
  final String text;
  const WhyItem(this.reasonId, this.title, this.text);
}

class Remedy {
  final String planet;
  final String kind; // mantra | water | colour | habit
  final String title;
  final String text;
  final String why;
  const Remedy(this.planet, this.kind, this.title, this.text, this.why);
}

/// One small thing (D101, 5 Dec 2026): one easy, free action tied to a planet in today's sky.
/// `until` is set for a daylight-only item: after it (local sunset) show the after-dark one instead.
class SmallThing {
  final String id;
  final String planet;
  final String kind; // action | wear | kindness | mantra
  final String text;
  final String why;
  final String? until;
  const SmallThing(this.id, this.planet, this.kind, this.text, this.why, this.until);

  static SmallThing? maybe(Object? j) {
    if (j is! Json || j['text'] is! String) return null;
    return SmallThing(j['id'] as String? ?? '', j['planet'] as String? ?? '', j['kind'] as String? ?? 'action',
        j['text'] as String, j['why'] as String? ?? '', j['until'] as String?);
  }
}

/// A line from the good wish bank (engine/src/wishlines.ts). Person lines may hold `{name}`.
class WishLine {
  final String id;
  final String text;
  final String tag; // starters only: any | day | afternoon | evening | night
  const WishLine(this.id, this.text, [this.tag = 'any']);
  static WishLine from(Json j) => WishLine(j['id'] as String, j['text'] as String, j['tag'] as String? ?? 'any');
  bool get hasName => text.contains('{name}');
  String withName(String name) => text.replaceAll('{name}', name);
}

/// Today's good wish block (`home.wish`, 6 Dec 2026, docs/good-wish.md): Jupiter's hours the card may
/// suggest, and the lines picked for this person. Null on days with no suitable hour.
class WishBlock {
  final List<TimeWindow> hours;
  final bool thursday;
  final WishLine story;
  final List<WishLine> persons;
  final WishLine open;
  final List<WishLine> starters;
  const WishBlock(this.hours, this.thursday, this.story, this.persons, this.open, this.starters);

  static WishBlock? maybe(Object? j) {
    if (j is! Json || j['hours'] is! List || j['story'] is! Json || j['open'] is! Json) return null;
    final hours = [
      for (final h in (j['hours'] as List).cast<Json>()) TimeWindow(h['start'] as String, h['end'] as String),
    ];
    if (hours.isEmpty) return null;
    return WishBlock(
      hours,
      j['thursday'] == true,
      WishLine.from(j['story'] as Json),
      [for (final x in (j['persons'] as List? ?? const []).cast<Json>()) WishLine.from(x)],
      WishLine.from(j['open'] as Json),
      [for (final x in (j['starters'] as List? ?? const []).cast<Json>()) WishLine.from(x)],
    );
  }

  /// Every line id the card shows, for the no-repeat memory (sent as `wish_shown`).
  List<String> shownIds({WishLine? person}) => [story.id, if (person != null) person.id else open.id];
}

class Reading {
  final String userId;
  final String firstName; // the persona's name in mocks; swapped for the user's name in the UI
  final String date;
  final String confidence; // high | medium | low
  final String tone;
  final String headlineArea;
  final String notification;
  final String headline;
  final String summary;
  final List<Chapter> chapters;
  final List<AreaLine> areas;
  final WindowLine? best;
  final WindowLine? avoid;
  final List<Segment> segments;
  final List<Segment> dayShape; // hour by hour across waking hours
  final List<WhyItem> why;
  final List<Remedy> remedies;
  final String? remedyCallback;
  final String remedyHeading; // bridge into "what can you do", e.g. "To make the heavy part lighter"
  final String remedyIntro; // one plain line that names the cause
  final String? during; // shown while the user is inside the good hour
  final String? laterHeadline; // shown once the good hour has passed
  final String? laterSummary;
  final ReadingV5? v5; // the time-aware layout layer, when the engine provides it
  final SmallThing? smallThing;
  final SmallThing? smallThingAfterDark;
  final WishBlock? wish;

  const Reading({
    required this.userId,
    required this.firstName,
    required this.date,
    required this.confidence,
    required this.tone,
    required this.headlineArea,
    required this.notification,
    required this.headline,
    required this.summary,
    required this.chapters,
    required this.areas,
    required this.best,
    required this.avoid,
    required this.segments,
    required this.dayShape,
    required this.why,
    required this.remedies,
    required this.remedyCallback,
    this.remedyHeading = 'To make the most of it',
    this.remedyIntro = '',
    this.during,
    this.laterHeadline,
    this.laterSummary,
    this.v5,
    this.smallThing,
    this.smallThingAfterDark,
    this.wish,
  });

  /// `thirdPerson`: use the `home_third` copy, written about someone else ("it isn't {name}").
  factory Reading.fromJson(Json j, {bool thirdPerson = false}) {
    final h = thirdPerson && j['home_third'] is Json
        ? {...(j['home'] as Json), ...(j['home_third'] as Json)}
        : j['home'] as Json;
    final windows = (h['window_lines'] as Json? ?? const {});
    return Reading(
      userId: j['user_id'] as String,
      firstName: (j['first_name'] as String?) ?? '',
      date: j['date'] as String,
      confidence: j['confidence'] as String? ?? 'high',
      tone: j['tone'] as String? ?? 'steady',
      headlineArea: j['headline_area'] as String? ?? 'mind',
      notification: j['notification'] as String? ?? '',
      headline: h['headline'] as String,
      summary: h['summary'] as String? ?? '',
      chapters: [
        for (final c in (h['chapters'] as List? ?? const []).cast<Json>()) Chapter(c['label'] as String, c['text'] as String),
      ],
      areas: [
        for (final a in (h['areas'] as List? ?? const []).cast<Json>())
          AreaLine(a['area'] as String, bandFrom(a['band'] as String?), a['lean'] as bool? ?? true, a['text'] as String),
      ],
      best: WindowLine.maybe(windows['best']),
      avoid: WindowLine.maybe(windows['avoid']),
      segments: [
        for (final s in (h['segments'] as List? ?? const []).cast<Json>())
          Segment(TimeWindow(s['start'] as String, s['end'] as String), bandFrom(s['band'] as String?)),
      ],
      dayShape: [
        for (final s in (h['day_shape'] as List? ?? const []).cast<Json>())
          Segment(TimeWindow(s['start'] as String, s['end'] as String), bandFrom(s['band'] as String?)),
      ],
      why: [
        for (final w in (h['why'] as List? ?? const []).cast<Json>())
          WhyItem(w['reason_id'] as String, w['title'] as String, w['text'] as String),
      ],
      remedies: [
        for (final r in (h['remedies'] as List? ?? const []).cast<Json>())
          Remedy(r['planet'] as String, r['kind'] as String, r['title'] as String, r['text'] as String, r['why'] as String),
      ],
      remedyCallback: h['remedy_callback'] as String?,
      remedyHeading: h['remedy_heading'] as String? ?? 'To make the most of it',
      remedyIntro: h['remedy_intro'] as String? ?? '',
      during: h['during'] as String?,
      laterHeadline: (h['later'] as Json?)?['headline'] as String?,
      laterSummary: (h['later'] as Json?)?['summary'] as String?,
      v5: h['parts'] is List ? ReadingV5.fromHome(h) : null,
      smallThing: SmallThing.maybe(h['small_thing']),
      smallThingAfterDark: SmallThing.maybe(h['small_thing_after_dark']),
      // Your own day only: never in someone else's (home_third has none either).
      wish: thirdPerson ? null : WishBlock.maybe(h['wish']),
    );
  }

  /// Mocks are written for a persona; put the user's own name in (D38).
  Reading personalised(String name) {
    String swap(String s) {
      var out = s.replaceAll('{name}', name.isEmpty ? 'they' : name);
      if (firstName.isNotEmpty && name.isNotEmpty) out = out.replaceAll(firstName, name);
      return out;
    }
    return Reading(
      userId: userId,
      firstName: name,
      date: date,
      confidence: confidence,
      tone: tone,
      headlineArea: headlineArea,
      notification: swap(notification),
      headline: swap(headline),
      summary: swap(summary),
      chapters: [for (final c in chapters) Chapter(c.label, swap(c.text))],
      areas: areas,
      best: best?.mapText(swap),
      avoid: avoid?.mapText(swap),
      segments: segments,
      dayShape: dayShape,
      why: [for (final w in why) WhyItem(w.reasonId, swap(w.title), swap(w.text))],
      remedies: remedies,
      remedyCallback: remedyCallback,
      remedyHeading: remedyHeading,
      remedyIntro: swap(remedyIntro),
      during: during == null ? null : swap(during!),
      laterHeadline: laterHeadline == null ? null : swap(laterHeadline!),
      laterSummary: laterSummary == null ? null : swap(laterSummary!),
      v5: v5?.mapText(swap),
      smallThing: smallThing,
      smallThingAfterDark: smallThingAfterDark,
      // Not swapped: its {name} is the person a wish is for, filled in on the card.
      wish: wish,
    );
  }
}

const areaLabel = {
  'work': 'Work',
  'money': 'Money',
  'love': 'Love and family',
  'health': 'Health and energy',
  'mind': 'Mind and mood',
  'feel': 'How you feel',
};

// ---- v0.5.0 reading layout (approved mocks, 2 Dec 2026) ----

/// One part of the day: Morning, Afternoon, Evening, and Night only when something happens.
class DayPart {
  final String id;
  final String name;
  final String range; // "12 to 5pm"
  final String start; // ISO, city offset
  final String end;
  final String feel; // "Patchy, then clear"
  final String line;
  /// The engine's band for this part (v0.9.3). The feel words can repeat with "Still" in front, so
  /// code that needs to know whether a part is easy reads the band, never the words. Null in the
  /// preview data, which falls back to the words.
  final Band? band;
  const DayPart(this.id, this.name, this.range, this.start, this.end, this.feel, this.line, [this.band]);

  static const _hardFeels = {'Slow to get going', 'Low and slow', 'Patchy', 'Slow and quiet', 'Low-key', 'Unsettled', 'A slow patch'};

  /// A slower part of the day.
  bool get hard => band == null ? _hardFeels.contains(feel) : band == Band.careful || band == Band.rough;
}

/// An area that moved today: name, a short italic word, one sentence.
class MovedArea {
  final String area;
  final String name; // People, Work, Money, How you feel
  final String word; // warm, slow start
  final String text;
  final bool lean;
  const MovedArea(this.area, this.name, this.word, this.text, this.lean);
}

/// A "Why this" line, tagged with the part of the reading it explains.
class TaggedWhy {
  final String tag;
  final String text;
  const TaggedWhy(this.tag, this.text);
}

/// The time-aware layer of a reading. Parsed from the same `home` object.
class ReadingV5 {
  final String theme;
  final Map<String, String> headlines; // before | during | after
  final Map<String, String> unders;
  final WindowLine? tomorrow;
  final List<DayPart> parts;
  final List<MovedArea> areasNow;
  final List<MovedArea> areasEvening;
  final List<TaggedWhy> why;
  final String? partsSummary; // "Even all day" when the three parts share one label, else null
  /// Yesterday's line about this day ("We read it as another people day."), from the engine since
  /// 6 Dec 2026; older readings work it out from [theme] instead.
  final String? themePast;
  const ReadingV5(this.theme, this.headlines, this.unders, this.tomorrow, this.parts, this.areasNow,
      this.areasEvening, this.why, [this.partsSummary, this.themePast]);

  static List<MovedArea> _areas(Object? l) => [
        for (final a in (l as List? ?? const []).cast<Json>())
          MovedArea(a['area'] as String, a['name'] as String, a['word'] as String, a['text'] as String,
              a['lean'] as bool? ?? true),
      ];

  factory ReadingV5.fromHome(Json h) => ReadingV5(
        h['theme'] as String? ?? '',
        ((h['headlines'] as Json?) ?? const {}).cast<String, String>(),
        ((h['unders'] as Json?) ?? const {}).cast<String, String>(),
        WindowLine.maybe(h['tomorrow']),
        [
          for (final p in (h['parts'] as List? ?? const []).cast<Json>())
            DayPart(p['id'] as String, p['name'] as String, p['range'] as String, p['start'] as String,
                p['end'] as String, p['feel'] as String, p['line'] as String,
                p['band'] == null ? null : bandFrom(p['band'] as String)),
        ],
        _areas(h['areas_now']),
        _areas(h['areas_evening']),
        [for (final w in (h['why_tagged'] as List? ?? const []).cast<Json>()) TaggedWhy(w['tag'] as String, w['text'] as String)],
        h['parts_summary'] as String?,
        h['theme_past'] as String?,
      );

  ReadingV5 mapText(String Function(String) f) => ReadingV5(
        f(theme),
        headlines.map((k, v) => MapEntry(k, f(v))),
        unders.map((k, v) => MapEntry(k, f(v))),
        tomorrow?.mapText(f),
        [for (final p in parts) DayPart(p.id, p.name, p.range, p.start, p.end, f(p.feel), f(p.line), p.band)],
        [for (final a in areasNow) MovedArea(a.area, a.name, a.word, f(a.text), a.lean)],
        [for (final a in areasEvening) MovedArea(a.area, a.name, a.word, f(a.text), a.lean)],
        [for (final w in why) TaggedWhy(w.tag, f(w.text))],
        partsSummary == null ? null : f(partsSummary!),
        themePast == null ? null : f(themePast!),
      );
}
