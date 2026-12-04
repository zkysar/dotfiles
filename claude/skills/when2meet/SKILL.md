---
name: when2meet
description: Use when Zach asks to make a When2meet, or wants a poll or link to find a time that works for a group.
---

# When2meet

Create the event and mark Zach's own availability from his calendar. No login
or key needed.

## 1. Get the details

Get the title and candidate dates from the request; ask if the dates are
missing. Work out relative dates ("next weekend") from today's date. If no
hours are given, use 9 to 21. Default time zone is America/Los_Angeles.

## 2. Check his calendar

Use the Google Calendar tools to list events across the candidate dates. Keep
only those that overlap the event's hours. If the calendar can't be read, say
so and ask for his busy times.

- **Blocked:** timed events on his primary calendar, unless he declined or the
  event is marked free (`transparency: transparent`).
- **Maybe:** events on the Partiful and Shared Events calendars, all-day events
  not marked free, and invites he hasn't accepted. Skip duplicates of blocked
  events. Partiful includes parties he hasn't replied to, and Shared Events
  includes other people's plans.

## 3. Confirm before creating anything

Show the title, dates, and hours, then the blocked times by day with the event
name, then the maybes. Ask if the blocked times are right and which maybes to
block. Wait for his answer, even if nothing is blocked.

## 4. Create the event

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

Run it once per request: every call creates a public event. If no link prints,
do not retry. The form may have changed, so compare the fields against the
form on https://www.when2meet.com/ and tell Zach.

## 5. Mark his availability

Pass each confirmed blocked time as `START/END`, with the UTC offset. Everything
else is marked free. Only his name and the times are sent, never event names.

```sh
python3 ~/.claude/skills/when2meet/mark_availability.py \
  "https://www.when2meet.com/?123-abc" Zach \
  2026-12-12T18:00:00-08:00/2026-12-12T20:00:00-08:00
```

To change it later, rerun with the full list of blocked times. Reply with the
link and what was blocked.
