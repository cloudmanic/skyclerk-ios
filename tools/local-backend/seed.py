#
# seed.py
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Seeds two users through the real HTTP API of the local backend.
import datetime as dt, json, pathlib, subprocess, sys, urllib.request, uuid

W = pathlib.Path(__file__).resolve().parent
BASE = "http://127.0.0.1:9090"
CLIENT_ID = "abc123wootsmobile"
PASSWORD = "local-test-pass-1"
ASSETS = W / "assets"


# Send one request to the local server and decode the JSON reply.
def call(method, path, token=None, body=None, raw=None, ctype="application/json"):
    data = raw if raw is not None else (json.dumps(body).encode() if body is not None else None)
    req = urllib.request.Request(BASE + path, data=data, method=method)
    req.add_header("Content-Type", ctype)
    if token:
        req.add_header("Authorization", "Bearer " + token)
    try:
        with urllib.request.urlopen(req, timeout=60) as res:
            text = res.read()
    except urllib.error.HTTPError as err:
        sys.exit(f"{method} {path} -> {err.code} {err.read()[:300]!r}")
    return json.loads(text) if text else None


# Multipart upload with the file in the "file" field.
def upload(path, token, file, fields=None):
    boundary = uuid.uuid4().hex
    mime = "application/pdf" if file.suffix == ".pdf" else "image/jpeg"
    body = b""
    for key, value in (fields or {}).items():
        body += f'--{boundary}\r\nContent-Disposition: form-data; name="{key}"\r\n\r\n{value}\r\n'.encode()
    body += f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="{file.name}"\r\nContent-Type: {mime}\r\n\r\n'.encode()
    body += file.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    return call("POST", path, token, raw=body, ctype="multipart/form-data; boundary=" + boundary)


# Draw a simple receipt image with ImageMagick.
def receipt(name, vendor, total):
    ASSETS.mkdir(exist_ok=True)
    out = ASSETS / f"{name}.jpg"
    text = f"{vendor}\n123 Main St\nPortland, OR\n\nItem A        12.00\nItem B         8.50\nTax            1.20\n\nTOTAL   ${total:,.2f}\n\nThank you!"
    subprocess.run(["magick", "-size", "900x1400", "xc:#fdfcf7", "-font", str(W / "fonts/Roboto-Bold.ttf"),
                    "-pointsize", "56", "-fill", "#222222", "-gravity", "north", "-annotate", "+0+90", text,
                    "-quality", "85", str(out)], check=True)
    return out


# RFC 3339 timestamp a number of days in the past.
def days_ago(n):
    return (dt.datetime.now(dt.timezone.utc) - dt.timedelta(days=n)).strftime("%Y-%m-%dT%H:%M:%SZ")


# Register a user with the fixed local Turnstile token.
def register(email, first, last, company):
    return call("POST", "/register", body={"email": email, "password": PASSWORD, "first": first, "last": last, "company": company,
                                            "client_id": CLIENT_ID, "token": "", "turnstile_token": "local-test-token"})


# Create the contacts for an account up front, so ledger entries reference them by id.
def contacts(token, acct, rows):
    made = []
    for name, first, last in rows:
        made.append(call("POST", f"/api/v3/{acct}/contacts", token, {"name": name, "first_name": first, "last_name": last, "email": ""}))
    return made


# Create one ledger entry. The category goes by name and "1"/"2" type, never by id,
# because posting an id makes the server rewrite that category row.
def entry(token, acct, contact, category, income, amount, age, labels=(), note="", files=(), geo=(0, 0)):
    return call("POST", f"/api/v3/{acct}/ledger", token, {
        "date": days_ago(age), "amount": amount if income else -amount, "note": note, "lat": geo[0], "lon": geo[1],
        "contact": {k: contact[k] for k in ("id", "name", "first_name", "last_name", "email")},
        "category": {"name": category, "type": "2" if income else "1"},
        "labels": [{"name": n} for n in labels], "files": [{"id": f["id"]} for f in files]})


def main():
    # The primary user.
    user = register("tester@example.com", "Rebuild", "Tester", "Rebuild Test Co")
    token, acct = user["access_token"], user["account_id"]
    for name in ("Client A", "Marketing", "Travel", "Tax Deductible"):
        call("POST", f"/api/v3/{acct}/labels", token, {"name": name})

    people = contacts(token, acct, [
        ("Acme Design", "", ""), ("Bluebird Coffee", "", ""), ("Cascade Hosting", "", ""), ("Delta Airlines", "", ""),
        ("Office Depot", "", ""), ("Northwind Traders", "", ""), ("", "Jane", "Doe"), ("", "Marcus", "Lee"), ("", "Priya", "Patel")])
    acme, coffee, hosting, air, depot, north, jane, marcus, priya = people

    files = [upload(f"/api/v3/{acct}/files", token, receipt(f"attach-{i}", f"Attachment {i}", 20 + i)) for i in range(1, 8)]
    pdf = ASSETS / "attach-8.pdf"
    subprocess.run(["magick", str(ASSETS / "attach-1.jpg"), str(pdf)], check=True)
    files.append(upload(f"/api/v3/{acct}/files", token, pdf))

    portland, seattle = (45.5231, -122.6765), (47.6062, -122.3321)
    # 32 entries: more than one page of 25.
    entry(token, acct, acme, "Sales", True, 4200.00, 1, ["Client A"], "Website redesign, milestone 1")
    entry(token, acct, coffee, "Meals", False, 14.75, 2, ["Client A", "Tax Deductible"], "Kickoff coffee", geo=portland)
    entry(token, acct, hosting, "Software", False, 79.00, 3, ["Tax Deductible"], files=files[0:1])
    entry(token, acct, jane, "Consulting", True, 850.00, 5, ["Client A"])
    entry(token, acct, air, "Travel Costs", False, 412.60, 6, ["Travel", "Client A"], "Flight to Seattle", geo=seattle)
    entry(token, acct, depot, "Office Supplies", False, 63.18, 8, files=files[1:2])
    entry(token, acct, marcus, "Contract Labor", False, 1200.00, 9, ["Marketing"], files=[files[2], files[7]])
    entry(token, acct, north, "Sales", True, 2675.50, 11, ["Marketing", "Client A"], "Invoice 1043", files=files[3:7])
    rest = [(priya, "Consulting", True), (coffee, "Meals", False), (hosting, "Software", False), (acme, "Sales", True),
            (depot, "Office Supplies", False), (jane, "Contract Labor", False), (north, "Sales", True), (air, "Travel Costs", False)]
    for i in range(24):
        who, cat, income = rest[i % len(rest)]
        entry(token, acct, who, cat, income, round(35 + i * 47.35, 2), 13 + i * 3, ["Marketing"] if i % 5 == 0 else [],
              "Monthly recurring" if i % 4 == 0 else "")

    for i, (vendor, total, cat, labels, note) in enumerate([
            ("Bluebird Coffee", 21.70, "Meals", "Client A", "Team coffee"),
            ("Office Depot", 148.32, "Office Supplies", "Tax Deductible", ""),
            ("Shell Station", 54.09, "Travel Costs", "Travel, Tax Deductible", "Gas for client visit")], 1):
        upload(f"/api/v3/{acct}/snapclerk", token, receipt(f"snapclerk-{i}", vendor, total),
               {"category": cat, "labels": labels, "note": note, "lat": str(portland[0]), "lon": str(portland[1])})

    # A second account for the switcher.
    second = call("POST", f"/api/v3/{acct}/account/new", token, {"name": "Second Account LLC"})["id"]
    a, b = contacts(token, second, [("Harbor Supply", "", ""), ("", "Sam", "Rivera")])
    entry(token, second, a, "Office Supplies", False, 92.40, 4)
    entry(token, second, b, "Sales", True, 1500.00, 12, note="Deposit")
    entry(token, second, a, "Software", False, 19.00, 20)

    # The empty-state user.
    register("empty@example.com", "Empty", "User", "")
    print(f"seeded: tester account {acct}, second account {second}, plus empty@example.com (password {PASSWORD})")


main()
