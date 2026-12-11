#!/usr/bin/env python3
"""Exercise candidate Zsh ZLE setup in a disposable home with a pseudo-terminal."""
import os
from pathlib import Path
import pty
import select
import subprocess
import tempfile

repo = Path(__file__).resolve().parent.parent
with tempfile.TemporaryDirectory() as directory:
    home = Path(directory) / 'home'
    zdir = home / '.config' / 'zsh'
    zdir.mkdir(parents=True)
    for name in ('zshenv', 'zprofile', 'zshrc'):
        (zdir / f'.{name}').symlink_to(repo / 'zsh' / name)
    env = {'HOME': str(home), 'ZDOTDIR': str(zdir), 'TERM': 'xterm-256color',
           'PATH': '/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin', 'LANG': 'C.UTF-8'}
    master, slave = pty.openpty()
    command = "bindkey '^[[A'; bindkey '^[[B'; print -r -- FIXTURE_COMPLETE"
    proc = subprocess.Popen(['/bin/zsh', '-ic', command], env=env, stdin=slave, stdout=slave, stderr=slave)
    os.close(slave)
    output = bytearray()
    while True:
        ready, _, _ = select.select([master], [], [], 15)
        if not ready:
            proc.kill()
            raise RuntimeError('Zsh PTY fixture timed out')
        try:
            chunk = os.read(master, 65536)
        except OSError:
            break
        if not chunk:
            break
        output.extend(chunk)
    os.close(master)
    if proc.wait(timeout=5) != 0:
        raise RuntimeError(output.decode(errors='replace'))
    text = output.decode(errors='replace')
    for expected in ('history-substring-search-up', 'history-substring-search-down', 'FIXTURE_COMPLETE'):
        if expected not in text:
            raise AssertionError(f'{expected} missing from PTY output: {text}')
    print('brew shell PTY fixture: ok')
