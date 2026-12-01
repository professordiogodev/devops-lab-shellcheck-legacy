#!/usr/bin/env bash
# WORKED EXAMPLE: scripts/health.sh, fixed. Compare it with the original, line by line.
# Every change has a comment that says which problem it removes. When you understand them,
# copy this file over the original:   cp examples/health.fixed.sh scripts/health.sh
# Then fix the other three scripts the same way.
#
# Pings a URL and reports ok / fail (exit code 0 / 1)
# usage: health.sh URL [RETRIES]

# FIX 1: "set -euo pipefail": stop at the first error (-e), on an unset variable (-u), on a failed pipe.
set -euo pipefail

# FIX 2: check the arguments first. Without a URL, say how to use the script and exit with code 2.
[ $# -ge 1 ] || { echo "usage: $0 URL [RETRIES]" >&2; exit 2; }

# FIX 3: lowercase names for our own variables (UPPERCASE is for environment variables like PATH).
url=$1
retries=${2:-3}

# FIX 4: a simple counting loop instead of a while with a manual counter.
for ((i = 0; i < retries; i++)); do
  # FIX 5: $( ) instead of backticks, and no temporary file in /tmp (another user could change it).
  # FIX 6: "$url" in quotes: a URL with special characters stays ONE argument.
  # FIX 7: --max-time so a hanging server cannot block the script, and "|| true" so a failed curl
  #        (with set -e on) gives an empty code instead of stopping the script.
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "$url" || true)
  # FIX 8: "$code" in quotes (an empty value no longer breaks the test) and = instead of == inside [ ].
  if [ "$code" = 200 ]; then
    echo "ok: $url"
    exit 0
  fi
  sleep 1
done
echo "fail: $url"
exit 1
