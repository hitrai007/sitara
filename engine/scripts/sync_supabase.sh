#!/bin/sh
# Copies the engine source into supabase/functions/_shared/engine so the Edge Functions can import
# it when deployed (the Supabase CLI bundles only what is under supabase/functions). Run before every
# deploy, from the repo root: sh engine/scripts/sync_supabase.sh
set -e
root="$(cd "$(dirname "$0")/../.." && pwd)"
rm -rf "$root/supabase/functions/_shared/engine"
mkdir -p "$root/supabase/functions/_shared/engine"
cp -R "$root/engine/src/." "$root/supabase/functions/_shared/engine/"
echo "engine copied to supabase/functions/_shared/engine"
