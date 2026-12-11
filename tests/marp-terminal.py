#!/usr/bin/env python3
"""Smoke test terminal cleanup using fake slide renderer and image viewer."""
import fcntl
import os
from pathlib import Path
import pty
import select
import struct
import subprocess
import tempfile
import termios

script = Path(__file__).resolve().parent.parent / 'scripts' / 'marp-terminal'
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    (root / 'slides.md').write_text('# slides\n')
    bindir = root / 'bin'
    bindir.mkdir()
    (bindir / 'marp').write_text('#!/bin/sh\nwhile [ "$1" != -o ]; do shift; done\ntouch "${2%.png}.001.png"\n')
    (bindir / 'timg').write_text('#!/bin/sh\nprintf IMAGE_RENDERED\n')
    for path in bindir.iterdir():
        path.chmod(0o755)
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack('HHHH', 24, 80, 0, 0))
    before = termios.tcgetattr(slave)
    env = dict(os.environ, PATH=f'{bindir}:/usr/bin:/bin:/usr/sbin:/sbin', TMPDIR=directory)
    proc = subprocess.Popen([str(script), str(root / 'slides.md')], stdin=slave, stdout=slave, stderr=slave, env=env)
    output = b''
    while b'Esc / q exit' not in output:
        if not select.select([master], [], [], 10)[0]:
            proc.kill()
            raise RuntimeError(f'render timeout, exit={proc.poll()}, output={output!r}')
        output += os.read(master, 4096)
    os.write(master, b'q')
    code = proc.wait(timeout=10)
    after = termios.tcgetattr(slave)
    os.close(master)
    os.close(slave)
    assert code == 0, (code, output)
    # Darwin can set PENDIN transiently when canonical input is restored.
    after[3] &= ~getattr(termios, 'PENDIN', 0x20000000)
    before[3] &= ~getattr(termios, 'PENDIN', 0x20000000)
    assert before == after, f'terminal settings not restored: before={before!r} after={after!r}'
    assert not list(root.glob('tmp.*')), 'temporary slide directory remains'
    print('marp terminal PTY fixture: ok')
