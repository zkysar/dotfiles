---
name: when2meet
description: Use when Zach asks to make a When2meet, or wants a poll or link to find a time that works for a group.
---

# When2meet

Create the event by submitting the site's own form. No login or key needed.

Get the title and candidate dates from the request; ask if the dates are
missing. Work out relative dates ("next weekend") from today's date. If no
hours are given, use 9 to 21. Default time zone is America/Los_Angeles.

```sh
curl -sS -m 30 https://www.when2meet.com/SaveNewEvent.php \
  --data-urlencode "NewEventName=Band practice" \
  --data-urlencode "DateTypes=SpecificDates" \
  --data-urlencode "PossibleDates=2026-12-12|2026-12-13" \
  --data-urlencode "NoEarlierThan=18" \
  --data-urlencode "NoLaterThan=22" \
  --data-urlencode "TimeZone=America/Los_Angeles" |
  sed -nE "s#.*window\.location='\./(\?[0-9]+-[A-Za-z0-9]+)'.*#https://www.when2meet.com/\1#p"
```

- `PossibleDates`: `YYYY-MM-DD`, joined with `|`.
- Hours are whole numbers, 0 to 23. Midnight is `0`, including as an end time.

Reply with the link, plus the dates, hours, and time zone used.

Run it once per request: every call creates a public event. If no link prints,
do not retry. The form may have changed, so compare the fields against the
form on https://www.when2meet.com/ and tell Zach.
