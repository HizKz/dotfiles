#!/usr/bin/env python3
"""Temporary-home tests for the shell migration; never touches real user links."""
import contextlib
import fcntl
import importlib.util
import io
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from unittest import mock

repo = Path(__file__).resolve().parent.parent
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location('migrate_shell', repo / 'scripts/migrate-shell.py')
migration = importlib.util.module_from_spec(spec)
spec.loader.exec_module(migration)


def fixture(root):
    root = root.resolve()
    home, store = root / 'home', root / 'store'
    (home / '.local/state').mkdir(parents=True)
    for rel in migration.RELATIVE:
        old, target = store / rel, home / rel
        old.parent.mkdir(parents=True, exist_ok=True)
        old.write_text('old content: ' + rel)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.symlink_to(old)
    return home, store


with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    protected = {'local.zsh': home / '.config/zsh/local.zsh',
                 'history': home / '.config/zsh/.zsh_history'}
    for key, path in protected.items():
        path.write_text('preserve ' + key)
    with contextlib.redirect_stdout(io.StringIO()):
        migration.apply(home, store, repo, False)
    assert os.readlink(home / '.zshenv') == str(store / '.zshenv')
    with contextlib.redirect_stdout(io.StringIO()):
        migration.apply(home, store, repo, True)
    manifests = list((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
    assert len(manifests) == 1
    for rel, src in zip(migration.RELATIVE, migration.SOURCES):
        assert os.readlink(home / rel) == str(repo / src)
    (home / '.gitconfig').write_text('[user]\n email = fixture@example.invalid\n')
    environment = {'HOME': str(home), 'TERM': 'dumb',
                   'PATH': '/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin'}
    subprocess.run(['/bin/zsh', '-lc',
                    '[[ $ZDOTDIR == "$HOME/.config/zsh" ]] && '
                    '[[ $(git config user.email) == fixture@example.invalid ]] && '
                    '[[ $(git config core.pager) == delta ]] && '
                    '[[ $(git config --get-all user.email | wc -l | tr -d " ") == 1 ]]'], env=environment, check=True)
    with contextlib.redirect_stdout(io.StringIO()):
        migration.rollback(manifests[0])
    for rel in migration.RELATIVE:
        assert os.readlink(home / rel) == str(store / rel)
    for key, path in protected.items():
        assert path.read_text() == 'preserve ' + key
    assert (home / '.gitconfig').read_text() == '[user]\n email = fixture@example.invalid\n'
    with contextlib.redirect_stdout(io.StringIO()):
        migration.rollback(manifests[0])

with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    target = home / '.config/git/config'
    target.unlink()
    target.write_text('do not overwrite')
    try:
        migration.apply(home, store, repo, True)
    except RuntimeError:
        pass
    else:
        raise AssertionError('conflict accepted')
    assert target.read_text() == 'do not overwrite'
    assert not list((home / '.local/state').iterdir())

# A failed symlink creation leaves the old link and manifest recoverable.
with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    real_symlink = os.symlink
    calls = 0
    def fail_second(source, target, *args, **kwargs):
        global calls
        calls += 1
        if calls == 2:
            raise PermissionError('injected failure')
        return real_symlink(source, target, *args, **kwargs)
    with mock.patch.object(migration.os, 'symlink', side_effect=fail_second):
        try:
            with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                migration.apply(home, store, repo, True)
        except PermissionError:
            pass
        else:
            raise AssertionError('injected failure not raised')
    manifest = next((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
    with contextlib.redirect_stdout(io.StringIO()):
        migration.rollback(manifest)
    for rel in migration.RELATIVE:
        assert os.readlink(home / rel) == str(store / rel)

# Determine the number of boundaries from a successful run; do not silently
# stop covering newly added calls when the implementation changes.
def count_calls(operation):
    with tempfile.TemporaryDirectory() as directory:
        home, store = fixture(Path(directory))
        original = getattr(migration, operation)
        counter = [0]
        def count(*args, **kwargs):
            counter[0] += 1
            return original(*args, **kwargs)
        with mock.patch.object(migration, operation, side_effect=count):
            with contextlib.redirect_stdout(io.StringIO()):
                migration.apply(home, store, repo, True)
        return counter[0]

# Inject failures at each sequential step and verify recoverability from actual
# filesystem state, even if the last manifest update was interrupted.
for operation in ('exclusive_rename', 'save_manifest', 'sync_directory'):
    limit = count_calls(operation)
    for failure_at in range(1, limit + 1):
        with tempfile.TemporaryDirectory() as directory:
            home, store = fixture(Path(directory))
            original = getattr(migration, operation)
            counter = [0]
            def injected(*args, **kwargs):
                counter[0] += 1
                if counter[0] == failure_at:
                    raise OSError('injected failure')
                return original(*args, **kwargs)
            with mock.patch.object(migration, operation, side_effect=injected):
                try:
                    with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                        migration.apply(home, store, repo, True)
                except OSError:
                    pass
            assert counter[0] >= failure_at, (operation, failure_at, counter[0])
            manifests = list((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
            if manifests:
                with contextlib.redirect_stdout(io.StringIO()):
                    migration.rollback(manifests[0])
            for rel in migration.RELATIVE:
                assert os.readlink(home / rel) == str(store / rel), (operation, failure_at, rel)

# Direct file/directory fsync failures include pinned target-directory syncs.
with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    original_fsync = os.fsync
    total_fsync = [0]
    def count_fsync(descriptor):
        total_fsync[0] += 1
        return original_fsync(descriptor)
    with mock.patch.object(migration.os, 'fsync', side_effect=count_fsync):
        with contextlib.redirect_stdout(io.StringIO()):
            migration.apply(home, store, repo, True)
for failure_at in range(1, total_fsync[0] + 1):
    with tempfile.TemporaryDirectory() as directory:
        home, store = fixture(Path(directory))
        original = os.fsync
        counter = [0]
        def fail_fsync(descriptor):
            counter[0] += 1
            if counter[0] == failure_at:
                raise OSError('injected fsync failure')
            return original(descriptor)
        with mock.patch.object(migration.os, 'fsync', side_effect=fail_fsync):
            try:
                with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                    migration.apply(home, store, repo, True)
            except OSError:
                pass
        assert counter[0] >= failure_at, ('fsync injection was not reached', failure_at, counter[0])
        manifests = list((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
        if manifests:
            with contextlib.redirect_stdout(io.StringIO()):
                migration.rollback(manifests[0])
        for rel in migration.RELATIVE:
            assert os.readlink(home / rel) == str(store / rel), (failure_at, rel)

# Abrupt process death cannot run exception handlers. Recover from the
# persisted manifest and actual links after each old-link move.
for failure_at in range(1, 6):
    with tempfile.TemporaryDirectory() as directory:
        home, store = fixture(Path(directory))
        pid = os.fork()
        if pid == 0:
            original = migration.exclusive_rename
            counter = [0]
            def kill_after_move(*args, **kwargs):
                result = original(*args, **kwargs)
                counter[0] += 1
                if counter[0] == failure_at:
                    os._exit(23)
                return result
            migration.exclusive_rename = kill_after_move
            with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                migration.apply(home, store, repo, True)
            os._exit(0)
        _, status = os.waitpid(pid, 0)
        assert os.waitstatus_to_exitcode(status) == 23
        manifest = next((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
        with contextlib.redirect_stdout(io.StringIO()):
            migration.rollback(manifest)
        for rel in migration.RELATIVE:
            assert os.readlink(home / rel) == str(store / rel), (failure_at, rel)

# Likewise, die after each new link is created but before its manifest update.
for failure_at in range(1, 6):
    with tempfile.TemporaryDirectory() as directory:
        home, store = fixture(Path(directory))
        pid = os.fork()
        if pid == 0:
            original = os.symlink
            counter = [0]
            def kill_after_link(*args, **kwargs):
                result = original(*args, **kwargs)
                counter[0] += 1
                if counter[0] == failure_at:
                    os._exit(24)
                return result
            migration.os.symlink = kill_after_link
            with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                migration.apply(home, store, repo, True)
            os._exit(0)
        _, status = os.waitpid(pid, 0)
        assert os.waitstatus_to_exitcode(status) == 24
        manifest = next((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
        with contextlib.redirect_stdout(io.StringIO()):
            migration.rollback(manifest)
        for rel in migration.RELATIVE:
            assert os.readlink(home / rel) == str(store / rel), (failure_at, rel)

# Abrupt death at each rollback move must be recoverable on retry.
for failure_at in range(1, 11):
    with tempfile.TemporaryDirectory() as directory:
        home, store = fixture(Path(directory))
        with contextlib.redirect_stdout(io.StringIO()):
            migration.apply(home, store, repo, True)
        manifest = next((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
        pid = os.fork()
        if pid == 0:
            original = migration.exclusive_rename
            counter = [0]
            def kill_during_rollback(*args, **kwargs):
                result = original(*args, **kwargs)
                counter[0] += 1
                if counter[0] == failure_at:
                    os._exit(25)
                return result
            migration.exclusive_rename = kill_during_rollback
            with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                migration.rollback(manifest)
            os._exit(0)
        _, status = os.waitpid(pid, 0)
        assert os.waitstatus_to_exitcode(status) == 25
        with contextlib.redirect_stdout(io.StringIO()):
            migration.rollback(manifest)
        for rel in migration.RELATIVE:
            assert os.readlink(home / rel) == str(store / rel), (failure_at, rel)

# A candidate changed after the dry-run must be rejected before mutations.
with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    try:
        with contextlib.redirect_stdout(io.StringIO()):
            migration.apply(home, store, repo, True, 'stale-digest')
    except RuntimeError:
        pass
    else:
        raise AssertionError('stale candidate digest accepted')
    for rel in migration.RELATIVE:
        assert os.readlink(home / rel) == str(store / rel)

# Retry rollback after every direct fsync failure, preserving actual link state.
for failure_at in range(1, 21):
    with tempfile.TemporaryDirectory() as directory:
        home, store = fixture(Path(directory))
        with contextlib.redirect_stdout(io.StringIO()):
            migration.apply(home, store, repo, True)
        manifest = next((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
        original = os.fsync
        counter = [0]
        def fail_rollback_fsync(descriptor):
            counter[0] += 1
            if counter[0] == failure_at:
                raise OSError('injected rollback fsync failure')
            return original(descriptor)
        with mock.patch.object(migration.os, 'fsync', side_effect=fail_rollback_fsync):
            try:
                with contextlib.redirect_stdout(io.StringIO()):
                    migration.rollback(manifest)
            except OSError:
                pass
        assert counter[0] >= failure_at, ('rollback fsync not reached', failure_at, counter[0])
        with contextlib.redirect_stdout(io.StringIO()):
            migration.rollback(manifest)
        for rel in migration.RELATIVE:
            assert os.readlink(home / rel) == str(store / rel), (failure_at, rel)

# The real CLI lock rejects a concurrent cooperating invocation.
with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    lock = home / '.local/state/dotfiles-shell-migration.lock'
    with lock.open('w') as held:
        fcntl.flock(held.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        env = dict(os.environ, HOME=str(home))
        result = subprocess.run(['python3', str(repo / 'scripts/migrate-shell.py'), '--apply',
                                 '--expected-digest', 'not-used'], env=env, capture_output=True)
        assert result.returncode != 0 and b'BlockingIOError' in result.stderr
    for rel in migration.RELATIVE:
        assert os.readlink(home / rel) == str(store / rel)

# Rollback must never overwrite a user-created destination.
with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    with contextlib.redirect_stdout(io.StringIO()):
        migration.apply(home, store, repo, True)
    manifest = next((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
    target = home / '.zshenv'
    target.unlink()
    target.write_text('user data')
    try:
        with contextlib.redirect_stdout(io.StringIO()):
            migration.rollback(manifest)
    except RuntimeError:
        pass
    else:
        raise AssertionError('rollback accepted an occupied destination')
    assert target.read_text() == 'user data'

# A parent replaced after preflight is not used for destructive operations.
with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    original = migration.exclusive_rename
    replaced = [False]
    def replace_parent(*args, **kwargs):
        if not replaced[0]:
            replaced[0] = True
            parent = home / '.config/git'
            parent.rename(home / '.config/git-moved')
            parent.mkdir()
            (parent / 'config').write_text('unknown user data')
        return original(*args, **kwargs)
    try:
        with mock.patch.object(migration, 'exclusive_rename', side_effect=replace_parent):
            with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                migration.apply(home, store, repo, True)
    except RuntimeError as error:
        assert str(home / '.config/git-moved') in str(error), str(error)
    else:
        raise AssertionError('replaced parent not detected')
    assert (home / '.config/git/config').read_text() == 'unknown user data'
    assert list((home / '.config/git-moved').glob('*.old')) or list((home / '.config/git-moved').glob('.*.old'))

# If the parent moves and the process dies immediately after rename, the
# pre-recorded device/inode and hidden backup permit manual identification.
with tempfile.TemporaryDirectory() as directory:
    import json
    home, store = fixture(Path(directory))
    pid = os.fork()
    if pid == 0:
        original = migration.exclusive_rename
        def move_parent_and_die(src, dst, **kwargs):
            (home / '.config/git').rename(home / '.config/git-moved')
            (home / '.config/git').mkdir()
            original(src, dst, **kwargs)
            os._exit(26)
        migration.exclusive_rename = move_parent_and_die
        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            migration.apply(home, store, repo, True)
        os._exit(0)
    _, status = os.waitpid(pid, 0)
    assert os.waitstatus_to_exitcode(status) == 26
    manifest = next((home / '.local/state').glob('dotfiles-shell-migration.*/manifest.json'))
    entry = json.loads(manifest.read_text())['entries'][0]
    moved = home / '.config/git-moved'
    stat = moved.stat()
    assert (stat.st_dev, stat.st_ino) == (entry['parent_device'], entry['parent_inode'])
    assert os.readlink(moved / Path(entry['backup']).name) == entry['expected']
    assert not (home / '.config/git/config').exists()

# A target replaced after preflight but before the pinned rename must be
# preserved, not followed or overwritten.
with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    original = migration.exclusive_rename
    replaced = [False]
    def replace_target(src, dst, **kwargs):
        if not replaced[0]:
            replaced[0] = True
            os.unlink(src, dir_fd=kwargs['dir_fd'])
            fd = os.open(src, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600, dir_fd=kwargs['dir_fd'])
            os.write(fd, b'unknown data')
            os.close(fd)
        return original(src, dst, **kwargs)
    try:
        with mock.patch.object(migration, 'exclusive_rename', side_effect=replace_target):
            with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                migration.apply(home, store, repo, True)
    except RuntimeError:
        pass
    else:
        raise AssertionError('replacement of target not detected')
    preserved = list((home / '.config/git').glob('.*.old'))
    assert len(preserved) == 1 and preserved[0].read_text() == 'unknown data'

# Parent symlinks are never accepted, even if they lead inside the test home.
with tempfile.TemporaryDirectory() as directory:
    home, store = fixture(Path(directory))
    git = home / '.config/git'
    moved = home / '.config/git-real'
    git.rename(moved)
    git.symlink_to(moved, target_is_directory=True)
    try:
        migration.apply(home, store, repo, False)
    except RuntimeError:
        pass
    else:
        raise AssertionError('symlinked parent accepted')

with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    a, b = root / 'a', root / 'b'
    a.symlink_to('/one')
    b.symlink_to('/two')
    try:
        migration.exclusive_rename(a, b)
    except FileExistsError:
        pass
    else:
        raise AssertionError('exclusive rename overwrote a destination')
    assert os.readlink(a) == '/one' and os.readlink(b) == '/two'
print('shell migration fixture: ok')
