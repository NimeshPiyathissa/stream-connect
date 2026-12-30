"""A pretend command line of the platform: the same words and the same output lines, with made-up data."""
import json
import os
import pathlib
import secrets
import sys
import time

STATE = pathlib.Path(os.environ["SC_STATE"])
ROOT = pathlib.Path(os.environ["SC_ROOT"])
args = sys.argv[3:]                                          # after: -m app.cli
with open(STATE / "calls", "a") as fh:
    fh.write("app.cli " + " ".join(args) + "\n")
if f'"{args[0]}"' not in (ROOT / "home/dashboard/app/app/cli.py").read_text():
    (STATE / "danger").write_text(f"an old version was asked for {args[0]}: it would change a password\n")
    sys.exit(1)
if (STATE / "app-broken").exists():
    sys.exit(1)

file = STATE / "app.json"
data = json.loads(file.read_text()) if file.exists() else {"rows": []}
now = time.time()


def stamp(ts):
    return time.strftime("%Y-%m-%d %H:%M:%SZ", time.gmtime(ts)) if ts else "-"


def new_row(minutes):
    seconds = float((STATE / "lifetime").read_text()) if (STATE / "lifetime").exists() else minutes * 60
    data["rows"].append({"id": len(data["rows"]) + 1, "created": now, "expires": now + seconds, "used": None, "revoked": None})


def remember(secret):                                        # so that the test can look for it everywhere
    with open(STATE / "secrets", "a") as fh:
        fh.write(secret + "\n")
    return secret


command = " ".join(args[:2])
if args[0] == "connect-code":
    for row in data["rows"]:
        if not row["used"] and not row["revoked"]:
            row["revoked"] = now
    new_row(30)
    print(remember("ZSC1." + secrets.token_urlsafe(90) + "." + secrets.token_hex(3)))
elif command == "pair-code create":
    new_row(int(args[3]))
    code = remember("ZS-" + "-".join("".join(secrets.choice("ABCDEFGH234567") for _ in range(4)) for _ in range(3)))
    print(f"Pairing code (id {len(data['rows'])}) created. Copy it now:\n\n  {code}\n")
elif command == "pair-code list":
    if not data["rows"]:
        print("No pairing codes.")
    for r in data["rows"]:
        state = "used " + stamp(r["used"]) if r["used"] else "revoked " + stamp(r["revoked"]) if r["revoked"] else "unused"
        print(f"{r['id']:>3}  created {stamp(r['created'])}  expires {stamp(r['expires'])}  {state}")
elif command == "webhook show":
    url = "https://app.example.com/hooks" if (STATE / "connected").exists() else "-"
    print(f"configured: False   url: {url}   secret set: False")
elif command == "webhook deliveries":
    if (STATE / "delivery").exists():
        print((STATE / "delivery").read_text())
elif command == "api-key list":
    if (STATE / "connected").exists():
        print(f"  1  zsk_abcdefgh...  {'old portal':<24} created {stamp(now)}  last used {stamp(now)}  revoked {stamp(now)}")
        print(f"  2  zsk_ijklmnop...  {'admin-portal':<24} created {stamp(now)}  last used 2030-01-02 03:04:05Z  active")
    else:
        print("No API keys.")
elif command == "settings-backup status":
    made = "2030-01-01T02:03:04Z" if (STATE / "backup").exists() else None
    print(json.dumps({"configured": bool(made), "settings_id": "0" * 32, "created_at": made, "size": 1}))
else:
    (STATE / "danger").write_text(f"unknown command {args}\n")
    sys.exit(1)
file.write_text(json.dumps(data))
