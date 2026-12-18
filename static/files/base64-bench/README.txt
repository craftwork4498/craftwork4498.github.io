Benchmarks for "Decode 10 million base64 log lines".

  python3 gen.py 10000000 > events.b64     # 1.3 GB, seeded, takes ~35 s
  head -10000 events.b64 > k10.b64         # for the while-read loop
  ./bench.sh                               # bytebaker, perl, jq, python
  ./bench2.sh                              # base64 -d | jq, and the loop

Needs hyperfine, jq, python3, perl and bytebaker (cargo install byte-baker)
on PATH. Results are written next to the scripts as res-*.md and res-*.json.
