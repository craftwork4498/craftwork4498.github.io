#!/bin/bash
set -e
cd "$(dirname "$0")"
F=${F:-events.b64}
cat "$F" > /dev/null
run() { hyperfine --runs 3 --style basic --export-json "res-$1.json" --export-markdown "res-$1.md" "${@:2}"; }
run decode \
  -n 'bytebaker' "bash -c '. ./tasks.sh; decode_bb $F'" \
  -n 'bytebaker -t 1' "bash -c '. ./tasks.sh; bytebaker run -t 1 -l -e from_base64 $F'" \
  -n 'perl' "bash -c '. ./tasks.sh; decode_perl $F'" \
  -n 'jq' "bash -c '. ./tasks.sh; decode_jq $F'" \
  -n 'python' "bash -c '. ./tasks.sh; decode_py $F'" --output=null
run errors \
  -n 'bytebaker' "bash -c '. ./tasks.sh; errors_bb $F'" \
  -n 'bytebaker -t 1' "bash -c '. ./tasks.sh; bytebaker run -t 1 -l -e \"from_base64 | json_parse | where (get(\\\"level\\\") | equals(\\\"error\\\")) | get(\\\"msg\\\")\" $F'" \
  -n 'jq' "bash -c '. ./tasks.sh; errors_jq $F'" \
  -n 'python' "bash -c '. ./tasks.sh; errors_py $F'" --output=null
run top \
  -n 'bytebaker' "bash -c '. ./tasks.sh; top_bb $F'" \
  -n 'jq | sort | uniq -c' "bash -c '. ./tasks.sh; top_jq $F'" --output=null
