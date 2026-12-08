#!/usr/bin/env -S uv run --script
# /// script
# dependencies = ["pyyaml"]
# ///
"""Check every skills/<name>/SKILL.md against the Agent Skills spec.

Spec: https://agentskills.io/specification
Exit 1 on any error. Unknown frontmatter keys only warn, because clients
ignore them (argument-hint is a Claude Code extension, for example).

Usage: scripts/validate.py [skills-dir]   (uv installs PyYAML)
"""
import re
import sys
from pathlib import Path

try:
    import yaml
except ImportError:
    sys.exit("validate.py needs PyYAML: pip install pyyaml")

SPEC_KEYS = {"name", "description", "license", "compatibility", "metadata", "allowed-tools"}
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")


def check(skill: Path) -> tuple[list[str], list[str]]:
    errs, warns = [], []
    md = skill / "SKILL.md"
    if not md.is_file():
        return [f"{skill.name}: no SKILL.md"], warns
    text = md.read_text()
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    if not m:
        return [f"{skill.name}: SKILL.md has no frontmatter"], warns
    try:
        fm = yaml.safe_load(m.group(1)) or {}
    except yaml.YAMLError as e:
        return [f"{skill.name}: frontmatter is not valid YAML: {e}"], warns

    name = fm.get("name")
    if not isinstance(name, str) or not name:
        errs.append(f"{skill.name}: missing name")
    else:
        if len(name) > 64:
            errs.append(f"{skill.name}: name is over 64 chars")
        if not NAME_RE.match(name):
            errs.append(f"{skill.name}: name {name!r} must be lowercase a-z, 0-9 and single hyphens")
        if name != skill.name:
            errs.append(f"{skill.name}: name {name!r} does not match its directory")

    desc = fm.get("description")
    if not isinstance(desc, str) or not desc.strip():
        errs.append(f"{skill.name}: missing description")
    elif len(desc) > 1024:
        errs.append(f"{skill.name}: description is {len(desc)} chars, max 1024")

    comp = fm.get("compatibility")
    if comp is not None and not (isinstance(comp, str) and 1 <= len(comp) <= 500):
        errs.append(f"{skill.name}: compatibility must be 1-500 chars")

    meta = fm.get("metadata")
    if meta is not None and not (
        isinstance(meta, dict) and all(isinstance(k, str) and isinstance(v, str) for k, v in meta.items())
    ):
        errs.append(f"{skill.name}: metadata must map strings to strings")

    for key in sorted(set(fm) - SPEC_KEYS):
        warns.append(f"{skill.name}: non-spec key {key!r} (clients ignore it)")

    lines = text.count("\n")
    if lines > 500:
        warns.append(f"{skill.name}: SKILL.md is {lines} lines, spec suggests under 500")
    return errs, warns


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parent.parent / "skills")
    skills = sorted(p for p in root.iterdir() if p.is_dir() and not p.name.startswith("."))
    errs, warns = [], []
    for s in skills:
        e, w = check(s)
        errs += e
        warns += w
    for w in warns:
        print(f"warn: {w}")
    for e in errs:
        print(f"error: {e}")
    print(f"{len(skills)} skills, {len(errs)} errors, {len(warns)} warnings")
    return 1 if errs else 0


if __name__ == "__main__":
    sys.exit(main())
