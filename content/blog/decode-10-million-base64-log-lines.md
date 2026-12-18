---
title: "Decode 10 million base64 log lines"
date: 2026-12-18
draft: false
description: "Each line of the log is a base64-encoded JSON event. Here's how to decode, filter and count them with base64, jq, Python, Perl and Byte Baker, and how long each takes on 10 million lines."
---

You've been handed an export where every line is a base64-encoded JSON event.
Message queues, audit-log exports and some SIEM pipelines all like to do this:

```text
eyJ0cyI6MTc5NzAwMDAwMCwibGV2ZWwiOiJpbmZvIiwidXNlciI6InVzZXIxNzIzIiwibXNnIjoicmF0ZSBsaW1pdGVkIiwicmVxIjoiZjM4YzE5OTRjOGFkM2M0NyJ9
eyJ0cyI6MTc5NzAwMDAwMSwibGV2ZWwiOiJpbmZvIiwidXNlciI6InVzZXIxNDYzIiwibXNnIjoib3JkZXIgY3JlYXRlZCIsInJlcSI6IjNhNGY4YjM0Y2QyYTlkYjIifQ==
...
```

There are 10 million of them (1.3 GB), and you want three things:

1. every event decoded, one per line;
2. the message of every `error` event;
3. the ten users with the most errors.

## `base64 -d` loses the lines

The obvious first try is to decode the whole file:

```sh
$ base64 -d events.b64 | head -c 200
{"ts":1797000000,"level":"info","user":"user1723","msg":"rate limited","req":"f38c1994c8ad3c47"}{"ts":1797000001,...
```

`base64 -d` treats its input as one stream and throws the newlines away, so
the events run together. (Recent GNU coreutils copes with the `=` padding in
the middle; older versions and other platforms' `base64` may stop there.)
Because these happen to be JSON objects, jq can split them up again, since it
reads one JSON value after another whatever separates them:

```sh
base64 -d events.b64 | jq -c .
```

That trick only works because the payload is JSON. For anything else you have
to decode each line on its own, and the first thing that comes to mind is a
loop:

```sh
while read -r line; do printf '%s' "$line" | base64 -d; echo; done < events.b64
```

That's correct, and it starts a process per line. It took 9.7 seconds for the
first 10,000 lines, so the whole file would take about **two hours and forty
minutes**.

## One-liners that work

Every scripting language can do it in a line. All of these give the same
output:

```sh
perl -MMIME::Base64 -ne 'print decode_base64($_), "\n"' events.b64
jq -Rr '@base64d' events.b64
python3 -c 'import sys, base64
for l in sys.stdin.buffer: sys.stdout.buffer.write(base64.b64decode(l) + b"\n")' < events.b64
```

jq is the nicest once you need the JSON as well, because it has `@base64d`
and `fromjson` built in:

```sh
jq -Rr '@base64d | fromjson | select(.level == "error") | .msg' events.b64
jq -Rr '@base64d | fromjson | select(.level == "error") | .user' events.b64 \
  | sort | uniq -c | sort -rn | head -10
```

## Building it visually

I've been writing [Byte Baker](https://craftwork4498.github.io/byte-baker/), a
CyberChef-style workbench in Rust, for exactly this kind of job. You build a
recipe of typed steps in the browser and see each step's result as you go.
Then you run the same recipe over the real file from the command line.

Here is the "errors" recipe with a few sample lines:
**[open it in the app](https://craftwork4498.github.io/byte-baker/app/#z=jZLNbqMwFEZfJWLVSl0ACZESqYvmjzEaGyVhAFtIFRA32BgnA0kItH33MeoshlEjZeGFv-srH51737VSm2pv5aF4TeKKjkeR5NVBvh7jsqKRrDNa0sHDnp4eIk3QCxWR9jj4GNDf51hUKqNleShV9hjJr0dFtVdX7UkT2vRUnumTxrTpu3ai15P6iDaOnjZgDL3UQu1LDRfqzGuW2L5Jgpq5zDkmBbkAVrNdiETKwBhIvyUhuKIWtF2ehEgCfmBpsdLJdlbFgXHc2X7e1dLCv3Y1wuEIt0vL9TbctVc5NKGOGmcSyW8JtncSLHCPIBk6ucr3eOgIHG4EmYMKSEekW9XDUYZsPMIc6thcN9gTOeaAva2fn29QsB7FEIfO-RuKxvVg_S_FzhYnEkyM3Xym4-BaxoElwY_NBdgb1nMS4CHhJMNtxl3PYWhBBJzfdNLc5aRBXqr3nNgTGQejfWJW7OfcaUi4VP1AeQA6MlecLJYm4rkJ-a8WSP2GC3TfTrSul_dcpPbKSgL_rFzkJEBqN6z-VArcwmJdo8LhsHWY2pERLvDtqRj_7YZIpXNRBNVfgi4zUtNvVM8QdnlhtKTpCGcZDQyRyPWe2D5PbHEmwbrnBC6EQOaygSY2UJsVxHuxvpxon59_AA)**. Each step shows its result under it, so
you can see the base64 turn into bytes, then into a JSON map, before the
`where` step drops the non-errors.

The Script tab gives you the recipe as text, which is also a runnable script:

```sh
#!/usr/bin/env -S bytebaker run --lines
from_base64
json_parse
where (get("level") | equals("error"))
get("msg")
```

```sh
$ cargo install byte-baker
$ bytebaker run -l errors.bbk events.b64
```

The other two jobs are one-liners as well. `-l` makes every line a record,
and `collect` gathers the records into one list for counting:

```sh
bytebaker run -l -e 'from_base64' events.b64
bytebaker run -l -e 'from_base64 | json_parse | where (get("level") | equals("error")) | get("user")
                     | collect | frequencies | slice(end=10) | map { format("{count} {value}") }' events.b64
```

## How long each takes

I timed each command with [hyperfine](https://github.com/sharkdp/hyperfine)
(mean of 3 runs, bytebaker built from commit 5e988be) on a laptop with a 6-core, 12-thread AMD Ryzen 5 7640U, with
the 1.3 GB file already in the page cache. Every command's output was checked
against the others first. `bytebaker -t 1` is the same command limited to one
thread.

**Decode every line:**

| command | time | peak memory |
|---|---:|---:|
| `bytebaker run -l -e from_base64` | **1.3 s** | 135 MB |
| `bytebaker -t 1` | 2.7 s | 12 MB |
| `perl -MMIME::Base64` | 2.9 s | 6 MB |
| `jq -Rr '@base64d'` | 8.3 s | 3 MB |
| `base64 -d \| jq -c .` | 19.0 s | 3 MB |
| `python3` | 19.6 s | 9 MB |
| `while read` loop | about 2 h 40 min | |

**Messages of the error events:**

| command | time | peak memory |
|---|---:|---:|
| `bytebaker` | **1.4 s** | 38 MB |
| `bytebaker -t 1` | 8.0 s | 12 MB |
| `base64 -d \| jq -r 'select(...)'` | 12.7 s | 3 MB |
| `python3` | 20.1 s | 11 MB |
| `jq -Rr '@base64d \| fromjson \| select(...)'` | 21.0 s | 3 MB |
| `perl` with JSON::PP | about 6½ min | |

**Top ten users by errors:**

| command | time | peak memory |
|---|---:|---:|
| `bytebaker ... \| collect \| frequencies` | **1.5 s** | 74 MB |
| `bytebaker -t 1` | 7.8 s | 12 MB |
| `base64 -d \| jq \| sort \| uniq -c \| sort -rn` | 12.1 s | 8 MB |
| `jq -Rr ... \| sort \| uniq -c \| sort -rn` | 20.9 s | 9 MB |

(I stopped Perl's JSON::PP, a pure-Perl parser, after timing it on one million
lines: 40 seconds, so about six and a half minutes for all of them. JSON::XS
would be far quicker, but it isn't installed by default.)

## Why it's faster

Mostly because it uses every core. `bytebaker run -l` reads the file in
chunks, runs the recipe on many lines at once across all cores, and writes the
results back in their original order, so the output is the same as running
on one thread. Decoding, JSON parsing and filtering all happen in one process,
without a pipe between each stage.

It's also quicker on one thread, though that wasn't true when I started this
post. My first run had single-threaded bytebaker slower than Perl at decoding
(5.8 s) and slower than `base64 -d | jq` at filtering (14.1 s). Timing each
step on its own showed where it went:

- the base64 decoder copied each line into a cleaned-up string before
  decoding it. A single pass over a lookup table made it more than three times
  faster;
- `json_parse` built serde_json's own values and then converted them.
  It now builds Byte Baker's values directly;
- `where (get("level") | ...)` ran its condition on a copy of the whole
  record, every key and string included, just to read one field. A condition
  that starts with `get` now reads the field where it is;
- every line was read into a growing buffer and copied again on the way out.

Those changes took decoding from 5.8 s to 2.7 s, and filtering from 14.1 s
to 8.0 s, on one thread. (`base64 -d | jq` also gets two cores, one for each
process.)

It still uses more memory than the one-liners: up to 135 MB with all cores
busy, against a few MB. And on a small file none of this matters. Starting
`bytebaker` takes a couple of milliseconds, about twice as long as `grep`, so
for a few hundred lines the classic tools are just as quick.

Where it helps most is the job above: a few steps (decode, parse, filter,
count) over a file big enough to wait for, which you'd otherwise build up
from several tools and a lot of quoting. You can work the recipe out on a few
sample lines in the browser, then run it unchanged on the whole file.

## Try it yourself

The data is synthetic, generated with a seeded script so the numbers can be
reproduced. The generator and benchmark scripts are
[here](/files/base64-bench/README.txt) ([gen.py](/files/base64-bench/gen.py),
[tasks.sh](/files/base64-bench/tasks.sh), [bench.sh](/files/base64-bench/bench.sh),
[bench2.sh](/files/base64-bench/bench2.sh)); you need [hyperfine](https://github.com/sharkdp/hyperfine),
jq, Python, Perl and `bytebaker`.

Byte Baker is free software (MIT or Apache-2.0). The [web app](https://craftwork4498.github.io/byte-baker/app/)
runs entirely in your browser, the [docs](https://craftwork4498.github.io/byte-baker/book/)
translate common grep, sed, awk and jq pipelines, and the source is [on
GitHub](https://github.com/craftwork4498/byte-baker).
