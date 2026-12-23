#!/usr/bin/env bash
# Fails if "Concat" is still used as Spliced's own branding in the places a
# person sees: the interface strings, the window title and icon, the
# installers and the bundle names in the workflows. Nominative credit
# ("fork of Concat", "Based on Concat") and SPDX lines are allowed.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
fail=0
report() { echo "$1"; fail=1; }

# Locale values only (keys such as settings.concat are internal).
while IFS= read -r line; do
  report "locale: $line"
done < <(grep -nE '^[[:space:]]*"[^"]+"[[:space:]]*:[[:space:]]*".*Concat' src/crates/concat/locales/*.json | grep -vE 'fork of Concat|Based on Concat')

while IFS= read -r line; do
  report "branding: $line"
done < <(grep -nE 'Concat|concat_logo|concat\.ico|app\.concat\.editor|jub0t/Concat' \
    src/crates/concat/ui/app.slint assets/windows/concat.iss assets/windows/concat.wxs \
    .github/workflows/build-app.yml .github/workflows/release.yml \
  | grep -vE 'SPDX|fork of Concat|Based on Concat|crates/concat|concat-|/concat"|concat\.iss|concat\.wxs|concat\.entitlements')

if [ "$fail" -eq 0 ]; then echo "brand-check: ok"; fi
exit "$fail"
