import 'dart:convert';

import 'package:flutter/services.dart';

/// The glossary behind tappable planet and sign names (website plan, 2 Dec 2026). Bundled from
/// `assets/content/glossary.json`, which is generated with the sitara.today pages, so the in-app
/// sheet and the "Read more" page always say the same thing. Each entry has a permanent URL:
/// sitara.today/planets/<id> or sitara.today/signs/<id>, already tagged utm_source=app.
class GlossaryEntry {
  final String id;
  final String kind; // planet | sign
  final String name;
  final List<String> aliases;
  final String line;
  final String body;
  final Uri url;
  const GlossaryEntry(this.id, this.kind, this.name, this.aliases, this.line, this.body, this.url);
}

class Glossary {
  Glossary._(this.entries);
  final List<GlossaryEntry> entries;

  static Glossary _instance = Glossary._(const []);
  static Glossary get instance => _instance;

  /// Load once at startup. If the asset is missing the app still works, just without tappable names.
  static Future<void> load() async {
    try {
      final j = jsonDecode(await rootBundle.loadString('assets/content/glossary.json')) as Map<String, dynamic>;
      _instance = Glossary._([
        for (final e in (j['items'] as List).cast<Map<String, dynamic>>())
          GlossaryEntry(
            e['id'] as String,
            e['kind'] as String,
            e['name'] as String,
            ((e['aliases'] as List?) ?? const []).cast<String>(),
            e['line'] as String? ?? '',
            e['body'] as String? ?? '',
            Uri.parse(e['url'] as String),
          ),
      ]);
    } catch (_) {}
  }

  /// Every name and alias, mapped to its entry.
  Map<String, GlossaryEntry> get byTerm => {
        for (final e in entries) ...{
          e.name: e,
          for (final a in e.aliases) a: e,
        },
      };
}
