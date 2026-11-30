/// Western (tropical) Sun sign from a date of birth. This is what users already know (D28).
/// Boundaries are the common newspaper dates; a birth on a cusp day can differ by a day in reality,
/// and the real engine's `sun_sign_tropical` wins once a chart is computed.
String tropicalSunSign(DateTime dob) {
  final m = dob.month, d = dob.day;
  if ((m == 3 && d >= 21) || (m == 4 && d <= 19)) return 'Aries';
  if ((m == 4 && d >= 20) || (m == 5 && d <= 20)) return 'Taurus';
  if ((m == 5 && d >= 21) || (m == 6 && d <= 20)) return 'Gemini';
  if ((m == 6 && d >= 21) || (m == 7 && d <= 22)) return 'Cancer';
  if ((m == 7 && d >= 23) || (m == 8 && d <= 22)) return 'Leo';
  if ((m == 8 && d >= 23) || (m == 9 && d <= 22)) return 'Virgo';
  if ((m == 9 && d >= 23) || (m == 10 && d <= 22)) return 'Libra';
  if ((m == 10 && d >= 23) || (m == 11 && d <= 21)) return 'Scorpio';
  if ((m == 11 && d >= 22) || (m == 12 && d <= 21)) return 'Sagittarius';
  if ((m == 12 && d >= 22) || (m == 1 && d <= 19)) return 'Capricorn';
  if ((m == 1 && d >= 20) || (m == 2 && d <= 18)) return 'Aquarius';
  return 'Pisces';
}

const signElement = {
  'Aries': 'fire', 'Leo': 'fire', 'Sagittarius': 'fire',
  'Taurus': 'earth', 'Virgo': 'earth', 'Capricorn': 'earth',
  'Gemini': 'air', 'Libra': 'air', 'Aquarius': 'air',
  'Cancer': 'water', 'Scorpio': 'water', 'Pisces': 'water',
};

const signGlyph = {
  'Aries': '♈', 'Taurus': '♉', 'Gemini': '♊', 'Cancer': '♋',
  'Leo': '♌', 'Virgo': '♍', 'Libra': '♎', 'Scorpio': '♏',
  'Sagittarius': '♐', 'Capricorn': '♑', 'Aquarius': '♒', 'Pisces': '♓',
};
