#!/usr/bin/env bash
# Sanitize a device configuration before committing it to a public repository.
# Masks password, key and community lines, IPv4 addresses and MAC addresses.
# Works on macOS and Linux (uses perl, which ships with both).
# Usage: ./scripts/sanitize-config.sh <file>.raw.txt   ->   writes <file>.txt
set -euo pipefail

in="${1:?usage: $0 <file>.raw.txt}"
case "$in" in
  *.raw.txt) out="${in%.raw.txt}.txt" ;;
  *) echo "Input should end in .raw.txt so the unsanitized copy stays out of git" >&2; exit 1 ;;
esac

perl -pe '
  s/^(\s*(?:password|secret|key|snmp-server community|radius-server key|tacacs-server key)\b).*/$1 <REDACTED>/i;
  s/\b(plaintext|sha1|sha256|encrypted-password)\s+\S+/$1 <REDACTED>/gi;
  s/\b(?:\d{1,3}\.){3}\d{1,3}(?:\/\d{1,2})?\b/<IP>/g;
  s/\b(?:[0-9a-f]{2}[:-]){5}[0-9a-f]{2}\b/<MAC>/gi;
  s/\b[0-9a-f]{6}-[0-9a-f]{6}\b/<MAC>/gi;
' "$in" > "$out"

echo "Wrote $out"
echo "Lines still containing likely secrets (review these):"
grep -inE 'password|secret|key|community' "$out" | grep -v '<REDACTED>' || echo "  none found"
