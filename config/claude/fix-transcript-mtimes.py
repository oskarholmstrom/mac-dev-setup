#!/usr/bin/env python3
"""Reset each Claude Code transcript's mtime to its internal last-message timestamp.

The /resume picker sorts sessions by file mtime. Backups, syncs, indexers, or
Claude Code's own bookkeeping can touch mtimes and scramble the order. This
rewrites each ~/.claude/projects/*/*.jsonl mtime from the newest "timestamp"
field inside the file, so the picker reflects real last activity.

Idempotent; safe to run often. Files with no internal timestamps are skipped.
"""

import glob
import os
import re
from datetime import datetime, timezone

TS_RE = re.compile(rb'"timestamp":"(20\d{2}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z)"')
# Tolerance so we don't churn files whose mtime is already ~right (writes land
# moments after the last recorded timestamp).
SLACK_SECONDS = 120

root = os.path.expanduser("~/.claude/projects")
fixed = skipped = ok = 0

for path in glob.glob(os.path.join(root, "*", "*.jsonl")):
    try:
        with open(path, "rb") as f:
            stamps = TS_RE.findall(f.read())
    except OSError:
        skipped += 1
        continue
    if not stamps:
        skipped += 1
        continue
    # ISO-8601 UTC strings sort lexicographically.
    latest = max(stamps).decode()
    epoch = datetime.strptime(
        latest.split(".")[0], "%Y-%m-%dT%H:%M:%S"
    ).replace(tzinfo=timezone.utc).timestamp()
    st = os.stat(path)
    if abs(st.st_mtime - epoch) <= SLACK_SECONDS:
        ok += 1
        continue
    os.utime(path, (st.st_atime, epoch))
    fixed += 1

print(f"fixed={fixed} already-correct={ok} no-timestamps-skipped={skipped}")
