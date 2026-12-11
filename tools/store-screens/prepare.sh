#!/bin/sh
# Builds the web copy of the app that capture.js photographs. Never touches app/ itself.
# Usage: sh tools/store-screens/prepare.sh <empty work folder>     (from the repo root)
# Needs Flutter, Node and engine/ dependencies. The app code is the real one, with two changes in the
# copy only (a browser has no Platform, and): "You and Riya" reads the engine's own answer (make_data.ts) instead of the general
# preview lines, because the preview data has no server to ask.
set -e
W="$1"; [ -n "$W" ] || { echo "give a work folder"; exit 1; }
ROOT="$(pwd)"
rm -rf "$W/app"; mkdir -p "$W"
# -L: assets/mocks is a link into mocks/, and the copy must not write through it.
rsync -aL --exclude build --exclude ios --exclude android --exclude .dart_tool --exclude config app/ "$W/app/"
(cd engine && npx tsx ../tools/store-screens/make_data.ts "$W/app/assets/mocks")
python3 - "$W/app/lib/features/people/friend_screen.dart" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
def sub(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a)
    s = s.replace(a, b)
sub("import 'package:flutter/rendering.dart';", "import 'package:flutter/rendering.dart';\nimport 'package:flutter/services.dart' show rootBundle;\nimport 'dart:convert' show jsonDecode;")
start = s.index("    return SharedDay(\n      myNatal: own,\n      part: part,")
end = s.index("    );\n", start) + len("    );\n")
s = s[:start] + """    final pj = jsonDecode(await rootBundle.loadString('assets/mocks/pair_${myId}_$date.json')) as Json;
    final pt = PairDay.fromJson((pj['today'] as Map).cast<String, dynamic>())!;
    return SharedDay(
      myNatal: own,
      part: part,
      hour: pt.hasHour && ahead(pt.hourEnd!) ? pt.hourStart : null,
      hourEnd: pt.hourEnd,
      friendMoon: pj['their_moon'] as String,
      friendMoonSure: true,
      today: pt,
      tomorrow: PairDay.fromJson((pj['tomorrow'] as Map).cast<String, dynamic>()),
    );
""" + s[end:]
open(p, "w").write(s)
PY
# dart:io's Platform does not exist in a browser (it crashes to a grey screen); the copy says "not iOS".
sed -i.bak 's/Platform\.isIOS/false/g' "$W/app/lib/services/analytics.dart" "$W/app/lib/services/version_gate.dart"
cd "$W/app"
flutter create --platforms web . >/dev/null
flutter build web --release --no-web-resources-cdn
echo "Serve it: cd $W/app/build/web && python3 -m http.server 8765"
