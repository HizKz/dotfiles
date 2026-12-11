import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

profile = Path(__file__).resolve().parents[1]

with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    bin_dir = root / "bin"
    bin_dir.mkdir()
    fake_pi = bin_dir / "pi"
    queue_package = "npm:@kaiserlich-dev/pi-queue-picker@1.0.5"
    queue_source = (
        "Press Ctrl+J (or /edit-queue) to open a popup:\n"
        "\t// --- Shortcut & Command ---\n\n"
        '\tpi.registerShortcut("ctrl+j", {\n'
        '\t\tdescription: "Edit queued messages",\n'
        '\t\thandler: (ctx) => editQueue(ctx),\n'
        '\t});\n\n'
        '\tpi.registerCommand("edit-queue", {});\n'
    )
    queue_buffer = "Ctrl+J queue editor · e edit"
    fake_pi.write_text("#!/usr/bin/env python3\n" + """
import json, sys
from pathlib import Path
path = Path(sys.argv[2]) / 'settings.json'
data = json.loads(path.read_text()) if path.exists() else {}
data.setdefault('packages', []).append(sys.argv[4])
path.write_text(json.dumps(data))
""" + f"""
if sys.argv[4] == {queue_package!r}:
    queue = path.parent / "npm/node_modules/@kaiserlich-dev/pi-queue-picker"
    (queue / "extensions").mkdir(parents=True)
    (queue / "package.json").write_text(json.dumps(dict(name="@kaiserlich-dev/pi-queue-picker", version="1.0.5")))
    (queue / "extensions/queue-picker.ts").write_text({queue_source!r})
    (queue / "extensions/buffer.ts").write_text({queue_buffer!r})
""")
    fake_pi.chmod(0o755)
    env = {**os.environ, "PATH": f"{bin_dir}:{os.environ['PATH']}"}
    agent = root / "agent"
    extension = agent / "extensions" / "dev-compact.ts"
    extension.parent.mkdir(parents=True)
    shutil.copyfile(profile / "extensions" / extension.name, extension)
    original = {"theme": "dark", "packages": ["npm:unrelated@1.0.0"], "sessions": {"other": True}}
    settings = agent / "settings.json"
    settings.write_text(json.dumps(original))
    (agent / "auth.json").write_text("fixture-auth")
    (agent / "sessions").mkdir()

    def run(mode, ok=True):
        result = subprocess.run([str(profile / "setup.sh"), mode, "--agent-dir", str(agent)],
                                env=env, capture_output=True, text=True)
        assert (result.returncode == 0) == ok, result.stderr

    run("--dry-run")
    assert json.loads(settings.read_text()) == original
    conflict = agent / "agents" / "worker.md"
    conflict.parent.mkdir()
    conflict.touch()
    run("--apply", ok=False)
    assert json.loads(settings.read_text()) == original and not extension.is_symlink()
    conflict.unlink()
    prompt_conflict = agent / "prompts" / "explain.md"
    prompt_conflict.parent.mkdir()
    prompt_conflict.write_text("user-owned prompt")
    run("--apply", ok=False)
    assert prompt_conflict.read_text() == "user-owned prompt" and not extension.is_symlink()
    prompt_conflict.unlink()
    run("--apply")
    assert extension.is_symlink()
    assert (agent / "extensions/compact-tools.ts").resolve() == profile / "extensions/compact-tools.ts"
    assert (agent / "themes/dotfiles-dark.json").resolve() == profile / "themes/dotfiles-dark.json"
    for name in ("explain", "handoff", "compare"):
        prompt = agent / "prompts" / f"{name}.md"
        assert prompt.is_symlink() and prompt.resolve() == profile / "prompts" / f"{name}.md"
    assert (agent / "extensions/auto-queue").resolve() == profile / "extensions/auto-queue"
    applied = json.loads(settings.read_text())
    assert applied["theme"] == "dark" and applied["sessions"]["other"]
    assert applied["quietStartup"] == "header"
    state = agent / "dotfiles-pi-state.json"
    previous = json.loads(state.read_text())
    for item in previous["settings"]:
        if item["path"] == ["quietStartup"]:
            item["value"] = True
    previous["links"].append("extensions/welcome.ts")
    state.write_text(json.dumps(previous))
    welcome = agent / "extensions" / "welcome.ts"
    welcome.symlink_to(profile / "extensions/welcome.ts")
    settings.write_text(json.dumps({**applied, "quietStartup": True}))
    run("--dry-run")
    assert welcome.is_symlink() and json.loads(settings.read_text())["quietStartup"] is True
    run("--apply")
    assert not welcome.is_symlink() and json.loads(settings.read_text()) == applied
    backups = list(agent.glob("dotfiles-pi-backup.*"))
    run("--apply")
    assert json.loads(settings.read_text()) == applied and list(agent.glob("dotfiles-pi-backup.*")) == backups
    # Migration unregisters only a previously managed picker and restores its patched files.
    queue = agent / "npm/node_modules/@kaiserlich-dev/pi-queue-picker"
    (queue / "extensions").mkdir(parents=True)
    (queue / "package.json").write_text(json.dumps(dict(name="@kaiserlich-dev/pi-queue-picker", version="1.0.5")))
    picker = queue / "extensions/queue-picker.ts"
    buffer = queue / "extensions/buffer.ts"
    picker.write_text(queue_source.replace("Press Ctrl+J (or /edit-queue)", "Run /edit-queue").replace(
        '\t// --- Shortcut & Command ---\n\n\tpi.registerShortcut("ctrl+j", {\n\t\tdescription: "Edit queued messages",\n\t\thandler: (ctx) => editQueue(ctx),\n\t});\n\n', '\t// --- Command ---\n\n'))
    buffer.write_text(queue_buffer.replace("Ctrl+J queue editor", "/edit-queue"))
    migrated = json.loads(settings.read_text())
    migrated["packages"].append(queue_package)
    settings.write_text(json.dumps(migrated))
    run("--apply", ok=False)  # user-owned package is not removed
    assert queue_package in json.loads(settings.read_text())["packages"]
    owned_state = json.loads(state.read_text())
    owned_state["packages"].append(queue_package)
    state.write_text(json.dumps(owned_state))
    run("--dry-run")
    assert queue_package in json.loads(settings.read_text())["packages"]
    run("--apply")
    assert queue_package not in json.loads(settings.read_text())["packages"]
    assert picker.read_text() == queue_source and buffer.read_text() == queue_buffer
    run("--remove")
    assert all(not (agent / "prompts" / f"{name}.md").exists() for name in ("explain", "handoff", "compare"))
    assert not (agent / "extensions/auto-queue").exists()
    assert not (agent / "themes/dotfiles-dark.json").exists()
    assert not (agent / "extensions/compact-tools.ts").exists()
    assert extension.is_file() and not extension.is_symlink()
    restored = json.loads(settings.read_text())
    assert restored["packages"] == original["packages"]
    assert (agent / "auth.json").read_text() == "fixture-auth" and (agent / "sessions").is_dir()
    print("Pi setup fixture passed")
