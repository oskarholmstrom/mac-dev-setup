#!/usr/bin/env python3
"""Merge portable Codex defaults and MCP server blocks into ~/.codex/config.toml.

Preserves all machine-specific sections (node_repl, marketplaces, plugins,
hooks.state, projects) and comments.

Modes:
  default : only insert missing top-level keys, missing [tui]/[desktop], and
            missing [mcp_servers.<name>] blocks.
  --sync  : replace repo-managed top-level keys, [tui]/[desktop], and
            repo-managed [mcp_servers.<name>] blocks with the repo's copies,
            while keeping all other sections intact.
"""

import os
import re
import sys

SECTION_RE = re.compile(r"^\[([^\]]+)\]\s*$")
KEY_RE = re.compile(r"^([A-Za-z0-9_-]+)\s*=")


def split_toml(text: str):
    """Return (top_lines, list of (header, block_lines))."""
    top = []
    sections = []
    cur_header = None
    cur_lines = []
    for line in text.splitlines(keepends=True):
        m = SECTION_RE.match(line.strip())
        if m:
            if cur_header is None:
                top = cur_lines
            else:
                sections.append((cur_header, cur_lines))
            cur_header = m.group(1).strip()
            cur_lines = [line]
        else:
            cur_lines.append(line)
    if cur_header is None:
        top = cur_lines
    else:
        sections.append((cur_header, cur_lines))
    return top, sections


def server_name(header: str):
    if header.startswith("mcp_servers."):
        rest = header[len("mcp_servers."):]
        return rest.split(".", 1)[0]
    return None


def main():
    args = sys.argv[1:]
    sync = False
    if "--sync" in args:
        sync = True
        args.remove("--sync")
    if len(args) != 2:
        sys.exit(f"usage: {sys.argv[0]} [--sync] <src-config.toml> <dst-config.toml>")

    src_path, dst_path = args
    src_text = open(src_path, encoding="utf-8").read()

    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    if not os.path.exists(dst_path):
        with open(dst_path, "w", encoding="utf-8") as f:
            f.write(src_text)
        print("installed")
        return

    dst_text = open(dst_path, encoding="utf-8").read()
    src_top, src_sections = split_toml(src_text)
    dst_top, dst_sections = split_toml(dst_text)

    src_top_map = {}
    for line in src_top:
        m = KEY_RE.match(line.strip())
        if m:
            src_top_map[m.group(1)] = line

    src_servers = {server_name(h) for h, _ in src_sections if server_name(h)}
    src_managed_tables = {h for h, _ in src_sections if h in ("tui", "desktop")}

    if sync:
        # Replace managed top-level keys in place and append any missing ones.
        seen_keys = set()
        new_top_lines = []
        for line in dst_top:
            m = KEY_RE.match(line.strip())
            if m and m.group(1) in src_top_map:
                new_top_lines.append(src_top_map[m.group(1)])
                seen_keys.add(m.group(1))
            else:
                new_top_lines.append(line)
        for k, line in src_top_map.items():
            if k not in seen_keys:
                if new_top_lines and not new_top_lines[-1].endswith("\n"):
                    new_top_lines[-1] += "\n"
                new_top_lines.append(line)

        # Keep all non-repo-managed sections intact; replace managed ones cleanly.
        kept_sections = [
            (h, lines)
            for h, lines in dst_sections
            if h not in src_managed_tables and server_name(h) not in src_servers
        ]
        managed_blocks = ["".join(lines).rstrip("\n") for _, lines in src_sections]

        new_top = "".join(new_top_lines)
        if kept_sections or managed_blocks:
            if new_top and not new_top.endswith("\n"):
                new_top += "\n"
            if new_top and not new_top.endswith("\n\n"):
                new_top += "\n"

        kept_text = "".join("".join(lines) for _, lines in kept_sections)
        if kept_text and not kept_text.endswith("\n"):
            kept_text += "\n"
        if kept_text and managed_blocks and not kept_text.endswith("\n\n"):
            kept_text += "\n"

        out = new_top + kept_text + "\n\n".join(managed_blocks) + "\n"
        if out == dst_text:
            print("unchanged")
            return
        label = "synced"
    else:
        existing_keys = {
            KEY_RE.match(l.strip()).group(1)
            for l in dst_top
            if KEY_RE.match(l.strip())
        }
        existing_headers = {h for h, _ in dst_sections}
        existing_servers = {
            server_name(h) for h, _ in dst_sections if server_name(h)
        }

        added = []
        missing_top = []
        for k, line in src_top_map.items():
            if k not in existing_keys:
                missing_top.append(line)
                added.append(k)

        append_blocks = []
        added_servers = set()
        for header, lines in src_sections:
            srv = server_name(header)
            if srv:
                if srv in existing_servers:
                    continue
                append_blocks.append("".join(lines).rstrip("\n"))
                if srv not in added_servers:
                    added_servers.add(srv)
                    added.append(f"mcp_servers.{srv}")
            elif header in ("tui", "desktop"):
                if header not in existing_headers:
                    append_blocks.append("".join(lines).rstrip("\n"))
                    added.append(header)

        if not added:
            print("unchanged")
            return

        new_top = "".join(dst_top)
        if missing_top:
            if new_top and not new_top.endswith("\n"):
                new_top += "\n"
            new_top += "".join(missing_top)
            if dst_sections and not new_top.endswith("\n\n"):
                new_top += "\n"

        rest = "".join("".join(lines) for _, lines in dst_sections)
        out = new_top + rest
        if append_blocks:
            if out and not out.endswith("\n"):
                out += "\n"
            if out and not out.endswith("\n\n"):
                out += "\n"
            out += "\n\n".join(append_blocks) + "\n"
        label = "merged:" + ",".join(added)

    # Validate TOML if Python 3.11+ tomllib is available
    try:
        import tomllib  # type: ignore
        tomllib.loads(out)
    except ImportError:
        pass

    tmp = f"{dst_path}.tmp.{os.getpid()}"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(out)
    os.replace(tmp, dst_path)
    print(label)


if __name__ == "__main__":
    main()
