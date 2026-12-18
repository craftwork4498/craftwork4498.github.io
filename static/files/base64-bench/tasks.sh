# name | bytebaker | jq | python | perl
B=${B:-bytebaker}
decode_bb()   { $B run -l -e 'from_base64' "$@"; }
decode_jq()   { jq -Rr '@base64d' "$@"; }
decode_py()   { python3 -c 'import sys,base64
w=sys.stdout.buffer.write
for l in sys.stdin.buffer: w(base64.b64decode(l)+b"\n")' < "$1"; }
decode_perl() { perl -MMIME::Base64 -ne 'print decode_base64($_), "\n"' "$@"; }

errors_bb()   { $B run -l -e 'from_base64 | json_parse | where (get("level") | equals("error")) | get("msg")' "$@"; }
errors_jq()   { jq -Rr '@base64d | fromjson | select(.level == "error") | .msg' "$@"; }
errors_py()   { python3 -c 'import sys,base64,json
w=sys.stdout.write
for l in sys.stdin.buffer:
    e=json.loads(base64.b64decode(l))
    if e["level"]=="error": w(e["msg"]+"\n")' < "$1"; }
errors_perl() { perl -MMIME::Base64 -MJSON::PP -ne '$e=decode_json(decode_base64($_)); print "$e->{msg}\n" if $e->{level} eq "error"' "$@"; }

top_bb()      { $B run -l -e 'from_base64 | json_parse | where (get("level") | equals("error")) | get("user") | collect | frequencies | slice(end=10) | map { format("{count} {value}") }' "$@"; }
top_jq()      { jq -Rr '@base64d | fromjson | select(.level == "error") | .user' "$@" | sort | uniq -c | sort -rn | head -10; }
