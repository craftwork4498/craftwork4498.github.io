import base64, json, random, sys
random.seed(4498)
n = int(sys.argv[1])
levels = ["info"] * 85 + ["warn"] * 10 + ["error"] * 5
msgs = ["login ok", "cache miss", "payment declined", "timeout talking to db", "rate limited", "order created", "token expired"]
out = sys.stdout
for i in range(n):
    ev = {"ts": 1797000000 + i, "level": random.choice(levels), "user": f"user{random.randrange(5000)}",
          "msg": random.choice(msgs), "req": f"{random.getrandbits(64):016x}"}
    out.write(base64.b64encode(json.dumps(ev, separators=(",", ":")).encode()).decode() + "\n")
