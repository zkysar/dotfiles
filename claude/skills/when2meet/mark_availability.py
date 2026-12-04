"""Mark someone free on a When2meet, except during the busy ranges given.

python3 mark_availability.py EVENT_URL NAME [START/END ...]

START and END are ISO times with a UTC offset, as Google Calendar returns them:
2026-12-12T18:00:00-08:00/2026-12-12T20:00:00-08:00

Safe to rerun with the same NAME: it replaces what was marked before.
"""
import re
import subprocess
import sys
from datetime import datetime

SITE = "https://www.when2meet.com/"
SLOT = 15 * 60


def fetch(url, **fields):
    # curl, because macOS's built-in Python is too old for the site's TLS.
    args = [a for k, v in fields.items() for a in ("--data-urlencode", f"{k}={v}")]
    return subprocess.run(["curl", "-fsS", "-m", "30", url, *args],
                          check=True, stdout=subprocess.PIPE, text=True).stdout


def timestamp(text):
    t = datetime.fromisoformat(text)
    if t.tzinfo is None:
        sys.exit(f"{text} needs a UTC offset, like -08:00")
    return t.timestamp()


url, name, *ranges = sys.argv[1:]
busy = [tuple(timestamp(t) for t in r.split("/")) for r in ranges]
event = re.search(r"\?(\d+)-", url).group(1)
slots = [int(t) for t in re.findall(r"TimeOfSlot\[\d+\]\s*=\s*(\d+)", fetch(url))]
if not slots:
    sys.exit("No time slots found on the page. The site may have changed.")

free = [not any(t < end and t + SLOT > start for start, end in busy) for t in slots]

person = fetch(SITE + "ProcessLogin.php", id=event, name=name, password="").strip()
if not person.isdigit():
    sys.exit(f"Sign in failed: {person}")

for value in (False, True):
    changed = [str(t) for t, f in zip(slots, free) if f == value]
    if changed:
        fetch(SITE + "SaveTimes.php", person=person, event=event, slots=",".join(changed),
             availability="".join("1" if f else "0" for f in free),
             password="", ChangeToAvailable=str(value).lower())

# Read the page back so success means the site really saved it.
saved = {int(i) for i in re.findall(
    rf"AvailableAtSlot\[(\d+)\]\.push\({person}\)", fetch(url))}
if saved != {i for i, f in enumerate(free) if f}:
    sys.exit("The site did not save the availability correctly. Check the event.")
print(f"{name}: {sum(free) / 4:g} hours free, {free.count(False) / 4:g} hours blocked")
