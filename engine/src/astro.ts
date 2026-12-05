// Sidereal (Lahiri) positions on top of astronomy-engine.
//
// Matches Swiss Ephemeris's SIDM_LAHIRI output to about 2 arcseconds for the Moon (checked on the
// 53 charts in tools/api-eval, see test/natal.test.ts). Two details make that work:
//  1. Lahiri ayanamsa = 23.857092° at J2000 plus IAU 2006 general precession in longitude.
//  2. Swiss sidereal positions are measured from the mean equinox, so nutation in longitude is
//     removed from astronomy-engine's true-of-date longitudes.

import * as A from "astronomy-engine";
import { NAK, SIGNS, NAKSHATRAS } from "./constants.ts";

const D2R = Math.PI / 180;
export const norm = (x: number) => ((x % 360) + 360) % 360;

/** Julian centuries of TT since J2000 for an astronomy-engine time. */
const centuries = (t: A.AstroTime) => t.tt / 36525;

export function ayanamsa(t: A.AstroTime): number {
  const T = centuries(t);
  return 23.857092 + (5028.796195 * T + 1.1054348 * T * T) / 3600;
}

/** Nutation in longitude, degrees (IAU 1980 short series, good to about 0.5"). */
export function nutationLon(t: A.AstroTime): number {
  const T = centuries(t);
  const om = (125.04452 - 1934.136261 * T) * D2R;
  const L = (280.4665 + 36000.7698 * T) * D2R;
  const Lp = (218.3165 + 481267.8813 * T) * D2R;
  return (-17.2 * Math.sin(om) - 1.32 * Math.sin(2 * L) - 0.23 * Math.sin(2 * Lp) + 0.21 * Math.sin(2 * om)) / 3600;
}

/** Mean lunar node (Rahu), tropical mean-of-date longitude (Meeus 47.7). */
function meanNode(t: A.AstroTime): number {
  const T = centuries(t);
  return norm(125.04452 - 1934.136261 * T + 0.0020708 * T * T + (T * T * T) / 450000);
}

function tropicalTrue(body: string, t: A.AstroTime): number {
  if (body === "Sun") return A.SunPosition(t).elon;
  if (body === "Moon") return A.EclipticGeoMoon(t).lon;
  return A.Ecliptic(A.GeoVector(body as A.Body, t, true)).elon;
}

/** Sidereal longitude in degrees for Sun..Saturn, Rahu or Ketu. */
export function siderealLon(body: string, date: Date): number {
  const t = A.MakeTime(date);
  const ay = ayanamsa(t);
  if (body === "Rahu") return norm(meanNode(t) - ay);
  if (body === "Ketu") return norm(meanNode(t) + 180 - ay);
  return norm(tropicalTrue(body, t) - nutationLon(t) - ay);
}

/** Sidereal ascendant (lagna). Uses the Swiss convention at polar latitudes: the ascendant is the
 *  eastern intersection, so it always lies within 180° after the MC. */
export function siderealLagna(date: Date, lat: number, lon: number): number {
  const t = A.MakeTime(date);
  const T = centuries(t);
  const ramc = norm(A.SiderealTime(t) * 15 + lon) * D2R;
  const eps = (23.4392911 - 0.0130042 * T) * D2R;
  let asc = norm(Math.atan2(Math.cos(ramc), -(Math.sin(ramc) * Math.cos(eps) + Math.tan(lat * D2R) * Math.sin(eps))) / D2R);
  const mc = norm(Math.atan2(Math.sin(ramc), Math.cos(ramc) * Math.cos(eps)) / D2R);
  if (norm(asc - mc) > 180) asc = norm(asc + 180);
  return norm(asc - ayanamsa(t));
}

/** True if the body moves backwards around this moment (mean nodes are always retrograde). */
export function isRetro(body: string, date: Date): boolean {
  if (body === "Rahu" || body === "Ketu") return true;
  if (body === "Sun" || body === "Moon") return false;
  const h = 6 * 3600e3;
  const a = siderealLon(body, new Date(date.getTime() - h));
  const b = siderealLon(body, new Date(date.getTime() + h));
  return ((b - a + 540) % 360) - 180 < 0;
}

export function signOf(lon: number): string {
  return SIGNS[Math.floor(norm(lon) / 30)];
}

export function describe(lon: number) {
  const L = norm(lon);
  const n = Math.floor(L / NAK);
  return {
    sign: SIGNS[Math.floor(L / 30)],
    lon: Math.round(L * 1e5) / 1e5,
    nakshatra: NAKSHATRAS[n],
    pada: Math.floor((L % NAK) / (NAK / 4)) + 1,
  };
}

/** Tropical Sun sign (Western), for the "Sun sign" label. */
export function tropicalSunSign(date: Date): string {
  return SIGNS[Math.floor(norm(A.SunPosition(A.MakeTime(date)).elon) / 30)];
}
