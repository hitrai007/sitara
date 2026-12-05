// Shared names and tables. Spellings match tools/api-eval/vedic_baseline.py so outputs diff cleanly.

export const SIGNS = [
  "Aries", "Taurus", "Gemini", "Cancer", "Leo", "Virgo",
  "Libra", "Scorpio", "Sagittarius", "Capricorn", "Aquarius", "Pisces",
] as const;

export const NAKSHATRAS = [
  "Ashwini", "Bharani", "Krittika", "Rohini", "Mrigashira", "Ardra", "Punarvasu", "Pushya",
  "Ashlesha", "Magha", "Purva Phalguni", "Uttara Phalguni", "Hasta", "Chitra", "Swati",
  "Vishakha", "Anuradha", "Jyeshtha", "Mula", "Purva Ashadha", "Uttara Ashadha", "Shravana",
  "Dhanishta", "Shatabhisha", "Purva Bhadrapada", "Uttara Bhadrapada", "Revati",
] as const;

/** Width of one nakshatra in degrees (13°20'). */
export const NAK = 360 / 27;

/** Vimshottari order, starting from Ashwini's lord. Nakshatra n is ruled by DASHA_LORDS[n % 9]. */
export const DASHA_LORDS = ["Ketu", "Venus", "Sun", "Moon", "Mars", "Rahu", "Jupiter", "Saturn", "Mercury"] as const;
export const DASHA_YEARS: Record<string, number> = {
  Ketu: 7, Venus: 20, Sun: 6, Moon: 10, Mars: 7, Rahu: 18, Jupiter: 16, Saturn: 19, Mercury: 17,
};

/** Classical planets in the order the contract lists them. */
export const PLANETS = ["Sun", "Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn"] as const;

/** Sign lords, Aries first. */
export const SIGN_LORDS = [
  "Mars", "Venus", "Mercury", "Moon", "Sun", "Mercury",
  "Venus", "Mars", "Jupiter", "Saturn", "Saturn", "Jupiter",
] as const;

/** Weekday lords, Monday = 0 (matches Python's weekday()). */
export const WEEKDAY_LORD = ["Moon", "Mars", "Mercury", "Jupiter", "Venus", "Saturn", "Sun"] as const;

/** Chaldean order used for horas. */
export const CHALDEAN = ["Saturn", "Jupiter", "Mars", "Sun", "Venus", "Mercury", "Moon"] as const;

export const ENGINE_INFO = {
  source: "sitara-engine",
  ephemeris: "astronomy-engine 2.1.19",
  ayanamsa: "lahiri",
  node: "mean",
  dasha_year_days: 365.25,
  house_system: "whole_sign",
} as const;

export const DASHA_YEAR_DAYS = 365.25;
