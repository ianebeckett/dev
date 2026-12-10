"""Feed Waybar a 12-hour clock and a month tooltip at each minute boundary."""

import calendar
from datetime import datetime
import json
import time

while True:
    now = datetime.now()
    month = calendar.month(now.year, now.month).rstrip()
    print(json.dumps({
        "text": now.strftime("%a %d %b  ·  %-I:%M %p"),
        "tooltip": f"<tt>{month}</tt>",
    }))
    time.sleep(60 - time.time() % 60)
