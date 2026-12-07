#!/usr/bin/env python3
"""Report Antigravity (agy) session resume info to Rex via OSC 7577."""

import base64
import hashlib
import json
import os
import stat
import subprocess
import sys
import time


def find_agy_ancestor():
    """Walk up the process tree to find the owning agy process and its TTY."""
    try:
        out = subprocess.check_output(
            ["ps", "-axo", "pid=,ppid=,tty=,comm="],
            text=True,
            stderr=subprocess.DEVNULL,
            timeout=2,
        )
    except Exception:
        return None, None

    procs = {}
    for line in out.splitlines():
        parts = line.strip().split(None, 3)
        if len(parts) < 4:
            continue
        try:
            pid = int(parts[0])
            ppid = int(parts[1])
        except ValueError:
            continue
        procs[pid] = (ppid, parts[2], parts[3])

    pid = os.getpid()
    seen = set()
    while pid > 1 and pid not in seen:
        seen.add(pid)
        info = procs.get(pid)
        if not info:
            break
        ppid, tty, comm = info
        if os.path.basename(comm) == "agy":
            return pid, tty
        pid = ppid

    return None, None


def b64(value: str) -> str:
    return base64.b64encode(value.encode("utf-8")).decode("ascii")


def main():
    try:
        raw = sys.stdin.read()
        payload = json.loads(raw) if raw.strip() else {}
    except Exception:
        payload = {}

    token = os.environ.get("OSC7577_TOKEN", "")
    conv_id = payload.get("conversationId") or ""
    cwd = payload.get("cwd") or ""
    if not cwd:
        workspaces = payload.get("workspacePaths") or []
        if workspaces and isinstance(workspaces[0], str):
            cwd = workspaces[0]

    if token and conv_id:
        agy_pid, tty = find_agy_ancestor()
        if agy_pid and tty and tty not in ("??", "?"):
            tty_path = tty if tty.startswith("/dev/") else f"/dev/{tty}"
            try:
                st = os.stat(tty_path)
                if stat.S_ISCHR(st.st_mode):
                    argv = ["agy", "--resume", conv_id]
                    argv_enc = ",".join(b64(a) for a in argv)
                    parts = [
                        f"pid={agy_pid}",
                        f"time={int(time.time())}",
                        f"argv={argv_enc}",
                    ]
                    if cwd and os.path.isabs(cwd):
                        parts.append(f"cwd={b64(cwd)}")
                    body = ":".join(parts)
                    mac = hashlib.sha256(f"{body}:{token}".encode("utf-8")).hexdigest()
                    seq = f"\x1b]7577;{body}:mac={mac}\x1b\\".encode("ascii")

                    fd = os.open(tty_path, os.O_WRONLY | os.O_NOCTTY | os.O_NONBLOCK)
                    try:
                        os.write(fd, seq)
                    finally:
                        os.close(fd)
            except Exception:
                pass

    sys.stdout.write("{}\n")


if __name__ == "__main__":
    main()
