/// Where an install came from (v0.9.7, Hitesh 6 Dec 2026: "which ad or channel brought each install").
///
/// Worked out once, on the first launch, and sent once as the `install` event (services/analytics.dart).
/// Only the channel labels that our own links and the stores put in the install link are kept, never
/// anything about the person: an invite's sender name and code are dropped here, and the server's
/// whitelist (engine/src/server/events.ts) accepts only short lowercase labels.
///
/// The sources, by platform:
/// - **Android:** Google Play hands the app the `referrer` of the Play link that led to the install
///   (Play Install Referrer). Our links fill it: sitara.today/get puts `utm_source`, `utm_medium=web`
///   and `utm_content`; an invite puts `invite=CODE&from=NAME`; an ad campaign puts its own `utm_*`
///   (Google Ads also adds `gclid`). A plain Play Store install says `utm_source=google-play&utm_medium=organic`.
/// - **iPhone:** the App Store hands the app nothing. sitara.today notes the tap on an invite or a
///   /get link for an hour, and the first open asks for it (`POST /api/claim`). Anything else counts
///   as `unknown`; Apple still reports installs per campaign link in App Store Connect, without a person.
class InstallSource {
  /// How the install arrived: a friend's invite, our own link (website, social post, share card), an
  /// ad or other tagged campaign, the store itself, or nothing to say.
  static const vias = ['invite', 'link', 'campaign', 'store', 'unknown'];

  static final _slug = RegExp(r'^[a-z0-9._-]{1,40}$');

  /// A label as the server accepts it (lowercase letters, digits, dot, dash, underscore; at most 40),
  /// or null. Encoded blobs (Meta puts encrypted JSON in `utm_content`) are dropped, not cut.
  static String? slug(String? v) {
    if (v == null) return null;
    final t = v.trim().toLowerCase();
    return _slug.hasMatch(t) ? t : null;
  }

  /// The `install` event's fields from the Play install referrer (`null` when there is none: a
  /// side-loaded APK, an emulator, or Play could not answer).
  static Map<String, Object?> fromReferrer(String? referrer) {
    final r = referrer?.trim() ?? '';
    if (r.isEmpty) return {'via': 'unknown'};
    Map<String, String> q;
    try {
      q = Uri.splitQueryString(r.contains('referrer=') ? Uri.decodeComponent(r.split('referrer=').last) : r);
    } catch (_) {
      return {'via': 'unknown'};
    }
    if (q.containsKey('invite')) return {'via': 'invite', 'source': 'invite'}; // never the code or the name
    final source = slug(q['utm_source']);
    final medium = slug(q['utm_medium']);
    final gclid = (q['gclid'] ?? '').isNotEmpty;
    final via = medium == 'organic' || (source == 'google-play' && medium == null)
        ? 'store'
        : medium == 'web'
            ? 'link'
            : (source != null || gclid)
                ? 'campaign'
                : 'unknown';
    return {
      'via': via,
      if (source != null) 'source': source else if (gclid) 'source': 'google',
      if (medium != null) 'medium': medium,
      if (slug(q['utm_campaign']) != null) 'campaign': slug(q['utm_campaign']),
      if (slug(q['utm_content']) != null) 'content': slug(q['utm_content']),
      if (gclid) 'gclid': true,
    };
  }

  /// The `install` event's fields from sitara.today's claim answer on an iPhone's first open:
  /// `{code, from}` for an invite tap, `{src: {source, medium, content}}` for a /get tap, `{}` otherwise.
  static Map<String, Object?> fromClaim(Object? json) {
    if (json is Map && json['code'] is String) return {'via': 'invite', 'source': 'invite'};
    final src = json is Map ? json['src'] : null;
    if (src is Map) {
      final source = slug(src['source']?.toString());
      if (source != null) {
        return {
          'via': 'link',
          'source': source,
          if (slug(src['medium']?.toString()) != null) 'medium': slug(src['medium']?.toString()),
          if (slug(src['content']?.toString()) != null) 'content': slug(src['content']?.toString()),
        };
      }
    }
    return {'via': 'unknown'};
  }
}
