import '../../core/time_format.dart';
import 'friend_screen.dart' show PairDay;

/// What "You and Riya" and the card on Riya's day say about your time together (kinder words,
/// approved by Hitesh 16 Dec 2026, mockup https://claude.ai/artifact/KY15aNsL4NFnU1iLRnzWEc).
///
/// The rule: lead with what does suit you both, never with what is missing. An hour is never made up:
/// without one, the words name a part of the day, read from the same lane the screen draws.
class PairWords {
  const PairWords({
    required this.title,
    required this.line,
    required this.cardTitle,
    required this.cardLine,
    this.isHour = false,
    this.was = false,
    this.toTomorrow = false,
  });

  /// The pair view: the big line and the one under it.
  final String title, line;

  /// The smaller card on their day (Home).
  final String cardTitle, cardLine;

  /// [title] is today's or tomorrow's own hour, still ahead or on now.
  final bool isHour;

  /// [title] looks back at an hour that has passed ("Was 6 to 7pm"), shown in grey.
  final bool was;

  /// Today has nothing more to offer, so the pair view links to Tomorrow.
  final bool toTomorrow;

  String get label => isHour || was ? 'Your hour together' : 'Your time together';
}

bool _over(String iso, DateTime now) => !DateTime.parse(iso).isAfter(now);

/// Every part of today is behind you. False when the parts are unknown.
bool pairDayOver(PairDay pd, {required bool today, DateTime? at}) {
  final now = at ?? DateTime.now();
  return today && pd.lane.isNotEmpty && pd.lane.every((x) => _over(x.end, now));
}

PairWords pairWords(PairDay pd, {required bool today, PairDay? tomorrow, DateTime? at}) {
  final now = at ?? DateTime.now();
  final dayOver = pairDayOver(pd, today: today, at: now);

  if (pd.hasHour && !(today && _over(pd.hourEnd!, now))) {
    final on = today && _over(pd.hourStart!, now);
    final title = on
        ? 'Now, until ${LocalClock.fromIso(pd.hourEnd!).format()}'
        : formatSpan(pd.hourStart!, pd.hourEnd!);
    final line = pd.suits == null ? '' : 'Good for ${pd.suits}.';
    return PairWords(title: title, line: line, cardTitle: title, cardLine: line, isHour: true);
  }

  // Today's hour is behind you, or the whole day is: look forward when there is something to name.
  if (today && (pd.hasHour || dayOver)) {
    // An hour can pass at 10 in the morning, so "Today is complete" waits for the day itself.
    final why = dayOver ? 'Today is complete.' : "Today's hour together has passed.";
    if (tomorrow != null && tomorrow.hasHour) {
      // The span stays on one line inside the sentence.
      final span = formatSpan(tomorrow.hourStart!, tomorrow.hourEnd!);
      return PairWords(
        title: 'Tomorrow, ${span.replaceAll(' ', ' ')} suits you both.',
        line: why,
        cardTitle: 'Tomorrow, $span',
        cardLine: 'Suits you both.',
        toTomorrow: true,
      );
    }
    if (pd.hasHour) {
      final was = 'Was ${formatSpan(pd.hourStart!, pd.hourEnd!)}';
      return PairWords(title: was, line: why, cardTitle: was, cardLine: why, was: true, toTomorrow: true);
    }
    final next = tomorrow?.lane ?? const [];
    final easy = next.where((x) => x.tone == 'easy').firstOrNull;
    final (title, card, cardLine) = easy != null
        ? ('Tomorrow ${easy.id} suits you both.', 'Tomorrow ${easy.id}', 'Suits you both.')
        : next.any((x) => x.tone != 'slow')
            ? ('A steady day for you both tomorrow.', 'A steady day tomorrow', 'Good for ordinary plans together.')
            : next.isNotEmpty
                ? ('A quiet day for you two tomorrow.', 'A quiet day tomorrow', 'Good for simple plans and an easy pace.')
                : ('Today is complete.', 'Today is complete', '');
    return PairWords(
        title: title, line: next.isEmpty ? '' : why, cardTitle: card, cardLine: cardLine, toTomorrow: next.isNotEmpty);
  }

  // No single hour: the best part still ahead.
  final ahead = today ? pd.lane.where((x) => !_over(x.end, now)) : pd.lane;
  final when = today ? 'today' : 'tomorrow';
  final easy = ahead.where((x) => x.tone == 'easy').firstOrNull;
  if (easy != null) {
    return PairWords(
      title: 'The ${easy.id} suits you both.',
      line: 'A good time for plans together.',
      cardTitle: 'The ${easy.id}',
      cardLine: 'Suits you both $when.',
    );
  }
  final steady = ahead.where((x) => x.tone != 'slow').firstOrNull;
  if (steady != null) {
    return PairWords(
      title: 'A steady ${steady.id} for you both.',
      line: 'Good for ordinary plans together.',
      cardTitle: 'A steady ${steady.id}',
      cardLine: 'Good for ordinary plans together.',
    );
  }
  if (pd.lane.isEmpty) {
    // Joined before 1.0.3: only the hour is shared, so nothing can be said about the day itself.
    return PairWords(
      title: 'Go with the time that works for you both.',
      line: 'No single hour stands out $when.',
      cardTitle: 'Your own time',
      cardLine: 'Go with the time that works for you both.',
    );
  }
  return const PairWords(
    title: 'A quiet day for you two.',
    line: 'A day for simple plans and an easy pace.',
    cardTitle: 'A quiet day',
    cardLine: 'Good for simple plans and an easy pace.',
  );
}
