import '../core/zodiac.dart';

/// How two people feel together, from their Moon signs (engine plan, "Pairs" section). A hand-written
/// bank keyed by element pair, warm only: pairs whose elements differ are framed by what each one brings.
/// Draft copy until the real pair bank lands.
const _pairLines = <String, String>{
  'fire_fire': 'You two light each other up. Plenty of energy, so plans happen fast.',
  'earth_earth': 'A steady pair. You both like things done properly, and it shows.',
  'air_air': 'You never run out of things to talk about. Ideas bounce easily between you.',
  'water_water': 'You understand each other without many words. Feelings are easy to share.',
  'fire_air': 'One sparks, the other spreads it. Good company for anything new.',
  'earth_water': 'A gentle, caring pair. One steadies, the other softens.',
  // Pairs whose elements differ say what each brings, never "different rhythms" or advice that
  // implies friction (Hitesh, 16 Dec 2026: the old lines read like a verdict on the relationship).
  'fire_earth': 'One of you gets things moving, the other keeps them steady. A good balance.',
  'fire_water': 'One of you brings the spark, the other brings the calm. A warm mix.',
  'air_earth': 'One of you talks it through, the other gets it done. Good for making plans together.',
  'air_water': 'One of you thinks it through, the other feels it through. Together you see the whole picture.',
};

String pairLine(String moonA, String moonB) {
  final a = signElement[moonA], b = signElement[moonB]; // an unknown sign gets the general line, never a guess
  return _pairLines['${a}_$b'] ?? _pairLines['${b}_$a'] ?? 'You two bring out different sides of each other.';
}
