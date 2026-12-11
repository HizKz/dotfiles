#!/usr/bin/env python3
"""Link shared instructions into Codex and Pi, without replacing user files."""
import argparse
import os
from pathlib import Path
import tempfile

SOURCE = Path(__file__).resolve().parent / "AGENTS.md"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--dry-run", action="store_true")
    modes.add_argument("--remove", action="store_true")
    parser.add_argument("--migrate-codex", action="store_true",
                        help="back up an existing regular Codex AGENTS.md before linking")
    parser.add_argument("--agent-dir", type=Path,
                        default=Path(os.environ.get("PI_CODING_AGENT_DIR", Path.home() / ".pi/agent")))
    parser.add_argument("--codex-dir", type=Path,
                        default=Path(os.environ.get("CODEX_HOME", Path.home() / ".codex")))
    args = parser.parse_args()
    if args.remove and args.migrate_codex:
        parser.error("--migrate-codex cannot be used with --remove")
    codex = args.codex_dir.absolute() / "AGENTS.md"
    pi = args.agent_dir.absolute() / "AGENTS.md"
    if codex == pi:
        raise ValueError("Codex and Pi instruction paths must differ")
    if not SOURCE.is_file():
        raise ValueError(f"Missing source: {SOURCE}")
    actions = []
    for target in (codex, pi):
        if target.parent.is_symlink() or (target.parent.exists() and not target.parent.is_dir()):
            raise ValueError(f"Conflicting directory: {target.parent}")
        linked = target.is_symlink() and os.readlink(target) == str(SOURCE)
        if linked:
            action = "remove" if args.remove else "unchanged"
        elif target.exists() or target.is_symlink():
            if not args.remove and target == codex and args.migrate_codex and not target.is_symlink() and target.is_file():
                action = "backup and link"
            else:
                raise ValueError(f"Conflicting path: {target}; preserve or move it before setup")
        else:
            action = "absent" if args.remove else "link"
        actions.append((target, action))
    for target, action in actions:
        print(f"{action}: {target} -> {SOURCE}")
    if args.dry_run:
        return
    created = []
    backup = None
    try:
        for target, action in actions:
            if action == "remove":
                target.unlink()
            elif action in ("link", "backup and link"):
                target.parent.mkdir(parents=True, exist_ok=True)
                if action == "backup and link":
                    backup_dir = Path(tempfile.mkdtemp(prefix="dotfiles-agents-backup.", dir=target.parent))
                    backup = backup_dir / "AGENTS.md"
                    target.rename(backup)
                    print(f"backup: {backup}")
                target.symlink_to(SOURCE)
                created.append(target)
    except OSError:
        for target in reversed(created):
            if target.is_symlink() and os.readlink(target) == str(SOURCE):
                target.unlink()
        if backup and backup.exists() and not (codex.exists() or codex.is_symlink()):
            backup.rename(codex)
        raise


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError) as error:
        raise SystemExit(f"agent setup: {error}") from error
