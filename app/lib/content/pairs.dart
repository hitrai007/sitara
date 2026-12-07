import '../core/zodiac.dart';

/// How two people feel together, from their Moon signs (engine plan, "Pairs" section). A hand-written
/// bank keyed by element pair, warm or neutral only; harder pairs are framed as different rhythms.
/// Draft copy until the real pair bank lands.
const _pairLines = <String, String>{
  'fire_fire': 'You two light each other up. Plenty of energy, so plans happen fast.',
  'earth_earth': 'A steady pair. You both like things done properly, and it shows.',
  'air_air': 'You never run out of things to talk about. Ideas bounce easily between you.',
  'water_water': 'You understand each other without many words. Feelings are easy to share.',
  'fire_air': 'One sparks, the other spreads it. Good company for anything new.',
  'earth_water': 'A gentle, caring pair. One steadies, the other softens.',
  'fire_earth': 'Different rhythms: one rushes, one settles. Together you balance out.',
  'fire_water': 'Different rhythms: one is quick, one is deep. Give each other a little room.',
  'air_earth': 'Different rhythms: one talks it through, one gets it done. A useful mix.',
  'air_water': 'Different rhythms: one thinks, one feels. Patience makes this pair warm.',
};

String pairLine(String moonA, String moonB) {
  final a = signElement[moonA], b = signElement[moonB]; // an unknown sign gets the general line, never a guess
  return _pairLines['${a}_$b'] ?? _pairLines['${b}_$a'] ?? 'You two bring out different sides of each other.';
}
