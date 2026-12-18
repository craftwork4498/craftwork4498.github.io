---
title: "Decode 10 million base64 log lines"
date: 2026-12-18
draft: true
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

That's correct, and it starts a process per line. TODO_LOOP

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
**[open it in the app](TODO_LINK)**. Each step shows its result under it, so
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

TODO_RESULTS

## Why it's faster

TODO_WHY

## Try it yourself

The data is synthetic, generated with a seeded script so the numbers can be
reproduced. The [generator and benchmark script are in this
gist](TODO_GIST); you need [hyperfine](https://github.com/sharkdp/hyperfine),
jq, Python, Perl and `bytebaker`.

Byte Baker is free software (MIT or Apache-2.0). The [web app](https://craftwork4498.github.io/byte-baker/app/)
runs entirely in your browser, the [docs](https://craftwork4498.github.io/byte-baker/book/)
translate common grep, sed, awk and jq pipelines, and the source is [on
GitHub](https://github.com/craftwork4498/byte-baker).
