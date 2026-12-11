import os
from pathlib import Path
import subprocess
import sys
import tempfile

setup = Path(__file__).resolve().parent / "setup.py"
source = setup.parent / "AGENTS.md"

with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    codex = root / "codex"
    pi = root / "custom-pi"
    codex.mkdir()
    pi.mkdir()
    original = codex / "AGENTS.md"
    original.write_text("original instructions", encoding="utf-8")
    env = {**os.environ, "CODEX_HOME": str(codex), "PI_CODING_AGENT_DIR": str(pi)}

    def run(*args, ok=True):
        result = subprocess.run([sys.executable, str(setup), *args], env=env,
                                capture_output=True, text=True)
        assert (result.returncode == 0) == ok, (result.stdout, result.stderr)
        return result

    run("--dry-run", ok=False)
    run("--dry-run", "--migrate-codex")
    assert original.read_text() == "original instructions" and not list(codex.glob("dotfiles-agents-backup.*"))
    conflict = pi / "AGENTS.md"
    conflict.write_text("pi instructions")
    run("--migrate-codex", ok=False)
    assert original.read_text() == "original instructions" and conflict.read_text() == "pi instructions"
    conflict.unlink()
    run("--migrate-codex")
    assert original.is_symlink() and original.resolve() == source
    assert conflict.is_symlink() and conflict.resolve() == source
    backups = list(codex.glob("dotfiles-agents-backup.*/AGENTS.md"))
    assert len(backups) == 1 and backups[0].read_text() == "original instructions"
    run()
    assert list(codex.glob("dotfiles-agents-backup.*/AGENTS.md")) == backups
    run("--remove")
    assert not original.exists() and not conflict.exists() and backups[0].is_file()
    other = root / "other"
    conflict.symlink_to(other)
    run(ok=False)
    assert conflict.is_symlink() and not original.exists()
    conflict.unlink()
    run("--agent-dir", str(root / "alternative"), "--codex-dir", str(root / "other-codex"))
    assert (root / "alternative/AGENTS.md").resolve() == source
    assert (root / "other-codex/AGENTS.md").resolve() == source
    print("Shared agent setup fixture passed")
