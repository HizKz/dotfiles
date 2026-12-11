#!/usr/bin/env python3
"""Apply the versioned Pi profile without replacing user-owned settings."""
import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

SOURCE = Path(__file__).resolve().parent
MISSING = object()
QUEUE_PICKER = "npm:@kaiserlich-dev/pi-queue-picker@1.0.5"
QUEUE_SHORTCUT = (
    '\t// --- Shortcut & Command ---\n\n'
    '\tpi.registerShortcut("ctrl+j", {\n'
    '\t\tdescription: "Edit queued messages",\n'
    '\t\thandler: (ctx) => editQueue(ctx),\n'
    '\t});\n\n'
)
QUEUE_PICKER_EDITS = {
    "queue-picker.ts": [
        (QUEUE_SHORTCUT, '\t// --- Command ---\n\n'),
        ("Press Ctrl+J (or /edit-queue)", "Run /edit-queue"),
    ],
    "buffer.ts": [("Ctrl+J queue editor", "/edit-queue")],
}
LINKS = [
    "extensions/dev-compact.ts", "extensions/plan-mode", "extensions/delegation.ts",
    "extensions/codex-usage.ts", "extensions/compact-tools.ts", "extensions/auto-queue", "themes/dotfiles-dark.json",
    "extensions/subagent/config.json", "agents/scout.md", "agents/reviewer.md",
    "agents/worker.md", "support/worker-files.ts",
    "prompts/explain.md", "prompts/handoff.md", "prompts/compare.md",
]


def atomic_json(path, data):
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8",
                                     dir=path.parent, delete=False) as stream:
        temporary = Path(stream.name)
        try:
            json.dump(data, stream, indent=2, ensure_ascii=False)
            stream.write("\n")
            stream.close()
            temporary.replace(path)
        finally:
            temporary.unlink(missing_ok=True)


def queue_picker_updates(root, remove=False):
    package = root / "npm/node_modules/@kaiserlich-dev/pi-queue-picker"
    if not package.exists() and remove:
        return []
    manifest = json.loads((package / "package.json").read_text())
    if f'npm:{manifest["name"]}@{manifest["version"]}' != QUEUE_PICKER:
        if remove:
            return []
        raise ValueError("Unexpected queue picker version")
    updates = []
    for filename, edits in QUEUE_PICKER_EDITS.items():
        path = package / "extensions" / filename
        original = path.read_bytes()
        updated = original
        for before, after in edits:
            old, new = (after, before) if remove else (before, after)
            old, new = old.encode(), new.encode()
            if updated.count(old) == 1:
                updated = updated.replace(old, new, 1)
            elif updated.count(new) != 1:
                raise ValueError(f"Unrecognized queue picker source: {path}")
        if updated != original:
            updates.append((path, original, updated))
    return updates


def write_updates(updates):
    changed = []
    try:
        for path, original, updated in updates:
            changed.append((path, original))
            path.write_bytes(updated)
    except OSError:
        for path, original in reversed(changed):
            path.write_bytes(original)
        raise


def leaves(settings, prefix=()):
    for key, value in settings.items():
        path = (*prefix, key)
        if isinstance(value, dict):
            yield from leaves(value, path)
        else:
            yield path, value


def parent_for(settings, path, create=False):
    parent = settings
    for key in path[:-1]:
        parent = parent.setdefault(key, {}) if create else parent.get(key, {})
        if not isinstance(parent, dict):
            raise ValueError(f"Setting {'.'.join(path)} has a non-object parent")
    return parent, path[-1]


def package_id(source):
    if isinstance(source, dict):
        source = source["source"]
    return re.sub(r"(?<=\w)@[^/@]+$", "", source)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group(required=True)
    for mode in ("dry-run", "apply", "remove"):
        modes.add_argument("--" + mode, action="store_const", const=mode, dest="mode")
    parser.add_argument("--agent-dir", type=Path,
                        default=Path(os.environ.get("PI_CODING_AGENT_DIR", Path.home() / ".pi/agent")))
    args = parser.parse_args()
    root = args.agent_dir.absolute()
    profile = json.loads((SOURCE / "profile.json").read_text())
    settings_path = root / "settings.json"
    state_path = root / "dotfiles-pi-state.json"

    if any(path.is_symlink() for path in (root, root.parent, settings_path, state_path)):
        raise ValueError("Expected real Pi directories and settings files")
    original = settings_path.read_bytes() if settings_path.exists() else None
    settings = json.loads(original) if original is not None else {}
    tracked = json.loads(state_path.read_text()) if state_path.exists() else {}
    packages = settings.get("packages", [])
    if not isinstance(packages, list):
        raise ValueError("Expected a Pi packages array")
    desired = set(profile["packages"])
    owned = set(tracked.get("packages", []))
    managed_values = dict(leaves(profile["settings"]))
    previous_values = {tuple(item["path"]): item["value"] for item in tracked.get("settings", [])}
    managed_links = set(tracked.get("links", []))
    adopted_files = tracked.get("adopted", {})
    remove = args.mode == "remove"
    retiring_queue = not remove and QUEUE_PICKER in packages
    if retiring_queue and QUEUE_PICKER not in owned:
        raise ValueError(f"User-managed queue picker conflicts with auto queue: {QUEUE_PICKER}")
    if not remove and any(package_id(item) == package_id(QUEUE_PICKER) and item != QUEUE_PICKER for item in packages):
        raise ValueError("User-managed queue picker conflicts with auto queue")
    welcome_name = "extensions/welcome.ts"
    welcome_link = root / welcome_name
    retire_welcome = (
        welcome_name in managed_links and welcome_link.is_symlink()
        and welcome_link.readlink() == SOURCE / welcome_name
    )
    managed_links.discard(welcome_name)
    targets = []
    for name in LINKS:
        destination, source = root / name, SOURCE / name
        for parent in destination.parents:
            if parent == root:
                break
            if parent.is_symlink() or (parent.exists() and not parent.is_dir()):
                raise ValueError(f"Conflicting directory: {parent}")
        linked = destination.is_symlink() and destination.readlink() == source
        if remove:
            if name in managed_links and linked:
                targets.append((name, destination, source, False))
            continue
        if linked:
            continue
        adopt = (
            name == "extensions/dev-compact.ts" and not destination.is_symlink()
            and destination.is_file() and destination.read_bytes() == source.read_bytes()
        )
        if not adopt and (destination.exists() or destination.is_symlink()):
            raise ValueError(f"Conflicting path: {destination}")
        targets.append((name, destination, source, adopt))

    new_values = dict(previous_values)
    if remove:
        for path, value in previous_values.items():
            parent, key = parent_for(settings, path)
            if parent.get(key, MISSING) == value:
                del parent[key]
        settings["packages"] = [item for item in packages if not isinstance(item, str) or item not in owned]
    else:
        by_id = {package_id(item): item for item in packages}
        for source in profile["packages"]:
            existing = by_id.get(package_id(source))
            if existing is not None and existing != source:
                raise ValueError(f"Conflicting package declaration: {existing}")
        for path, value in managed_values.items():
            parent, key = parent_for(settings, path, create=True)
            actual = parent.get(key, MISSING)
            if actual is not MISSING and actual != value and actual != previous_values.get(path, MISSING):
                raise ValueError(f"Conflicting setting: {'.'.join(path)}")
            if actual != value:
                new_values[path] = value
                parent[key] = value

    to_install = [source for source in profile["packages"] if source not in packages]
    queue_updates = []
    if (remove or retiring_queue) and tracked and QUEUE_PICKER in packages:
        queue_updates = queue_picker_updates(root, remove=True)
    if retiring_queue:
        print(f"unregister managed {QUEUE_PICKER}")
        settings["packages"] = [item for item in packages if item != QUEUE_PICKER]
    if retire_welcome:
        print(f"remove retired link {welcome_link}")
    if queue_updates or QUEUE_PICKER in to_install:
        print(f"{'restore' if remove else 'configure'} queue picker shortcut")
    for _, destination, source, adopt in targets:
        print(f"{'remove' if remove else 'adopt' if adopt else 'link'} {destination} -> {source}")
    for source in (sorted(owned) if remove else to_install):
        print(f"{'unregister' if remove else 'install'} {source}")
    if args.mode == "dry-run" or (remove and not tracked) or (
        not remove and not targets and not to_install and not retire_welcome and not retiring_queue and new_values == previous_values
    ):
        if args.mode == "apply":
            write_updates(queue_updates)
        return

    root.mkdir(parents=True, exist_ok=True)
    changed = []
    if not remove:
        backup = None
        try:
            if original is not None or any(adopt for _, _, _, adopt in targets):
                backup = Path(tempfile.mkdtemp(prefix="dotfiles-pi-backup.", dir=root))
                if original is not None:
                    shutil.copy2(settings_path, backup / "settings.json")
            for source in to_install:
                subprocess.run(["pi", "--agent-dir", str(root), "install", source, "--no-approve"],
                               cwd=SOURCE, check=True)
            updated = json.loads(settings_path.read_text()) if settings_path.exists() else {}
            if to_install:
                settings["packages"] = [item for item in updated["packages"] if not (retiring_queue and item == QUEUE_PICKER)]
            for name, destination, source, adopt in targets:
                destination.parent.mkdir(parents=True, exist_ok=True)
                saved = backup / destination.name if adopt else None
                if saved is not None:
                    destination.rename(saved)
                    adopted_files[name] = str(saved.relative_to(root))
                changed.append((destination, source, saved))
                destination.symlink_to(source)
                managed_links.add(name)

            if QUEUE_PICKER in to_install:
                queue_updates = queue_picker_updates(root)
            write_updates(queue_updates)
            if retire_welcome:
                welcome_link.unlink()
            atomic_json(settings_path, settings)
            atomic_json(state_path, {
                "packages": sorted((owned | set(to_install)) & desired),
                "links": sorted(managed_links),
                "adopted": adopted_files,
                "settings": [{"path": path, "value": value} for path, value in new_values.items()],
            })
        except Exception:
            if retire_welcome and not (welcome_link.exists() or welcome_link.is_symlink()):
                welcome_link.symlink_to(SOURCE / welcome_name)
            for path, before, after in queue_updates:
                if path.read_bytes() == after:
                    path.write_bytes(before)
            for destination, source, saved in reversed(changed):
                if destination.is_symlink() and destination.readlink() == source:
                    destination.unlink()
                if saved is not None and not (destination.exists() or destination.is_symlink()):
                    saved.rename(destination)
            if original is None:
                settings_path.unlink(missing_ok=True)
            else:
                settings_path.write_bytes(original)
            raise
    else:
        write_updates(queue_updates)
        atomic_json(settings_path, settings)
        for name, destination, _, _ in targets:
            destination.unlink()
            if name in adopted_files:
                saved = root / adopted_files[name]
                if saved.is_file():
                    shutil.copy2(saved, destination)
        if retire_welcome:
            welcome_link.unlink()
        state_path.unlink()


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"pi setup: {error}") from error
