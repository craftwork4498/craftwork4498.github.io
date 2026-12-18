#!/bin/bash
set -e
cd "$(dirname "$0")"
F=${F:-events.b64}
cat "$F" > /dev/null
hyperfine --runs 3 --style basic --output=null --shell=bash --export-json res-stream.json --export-markdown res-stream.md \
  -n 'base64 -d | jq -c .' "base64 -d $F | jq -c ." \
  -n 'base64 -d | jq (errors)' "base64 -d $F | jq -r 'select(.level == \"error\") | .msg'" \
  -n 'base64 -d | jq | sort | uniq -c (top)' "base64 -d $F | jq -r 'select(.level == \"error\") | .user' | sort | uniq -c | sort -rn | head -10"
hyperfine --runs 3 --style basic --output=null --shell=bash --export-json res-loop.json --export-markdown res-loop.md \
  -n 'while read loop, 10k lines' "while read -r line; do printf %s \"\$line\" | base64 -d; echo; done < k10.b64"
