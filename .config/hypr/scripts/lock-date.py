#!/usr/bin/env python3
import datetime

now = datetime.datetime.now()
day = now.day

if 4 <= day <= 20 or 24 <= day <= 30:
    suffix = "th"
else:
    suffix = ["st", "nd", "rd"][day % 10 - 1]

# Format: Tuesday, 03rd of November 2026
formatted = now.strftime(f"%A, %d{suffix} of %B %Y")
print(formatted)
