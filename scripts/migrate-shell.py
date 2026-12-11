#!/usr/bin/env python3
"""Plan/apply/rollback migration of the current Home Manager shell links (macOS)."""
import argparse
import ctypes
import fcntl
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys
import tempfile
import uuid

REPO = Path(__file__).resolve().parent.parent
RELATIVE = ('.config/git/config', '.config/zsh/.zshenv', '.config/zsh/.zprofile',
            '.config/zsh/.zshrc', '.zshenv')
SOURCES = ('git/config', 'zsh/zshenv', 'zsh/zprofile', 'zsh/zshrc', 'zsh/home-zshenv')


def exclusive_rename(src, dst, *, dir_fd=None):
    # RENAME_EXCL never replaces an existing destination. With dir_fd both
    # operands refer to the same pinned directory, not mutable path components.
    libc = ctypes.CDLL(None, use_errno=True)
    if dir_fd is None:
        rename = libc.renamex_np
        rename.argtypes = (ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint)
        arguments = (os.fsencode(src), os.fsencode(dst), 4)
    else:
        rename = libc.renameatx_np
        rename.argtypes = (ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint)
        arguments = (dir_fd, os.fsencode(src), dir_fd, os.fsencode(dst), 4)
    rename.restype = ctypes.c_int
    if rename(*arguments) != 0:
        errno = ctypes.get_errno()
        raise OSError(errno, os.strerror(errno), str(src), str(dst))


def read_link(path):
    return os.readlink(path) if path.is_symlink() else None


def read_link_at(name, directory):
    try:
        return os.readlink(name, dir_fd=directory)
    except (FileNotFoundError, OSError) as exc:
        if isinstance(exc, FileNotFoundError) or exc.errno == 22:
            return None
        raise


def exists_at(name, directory):
    try:
        os.stat(name, dir_fd=directory, follow_symlinks=False)
        return True
    except FileNotFoundError:
        return False


def open_parent(home, path):
    descriptor = os.open(home, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        for part in path.relative_to(home).parts[:-1]:
            next_fd = os.open(part, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=descriptor)
            os.close(descriptor)
            descriptor = next_fd
        return descriptor
    except BaseException:
        os.close(descriptor)
        raise


def identity_at(name, directory):
    info = os.stat(name, dir_fd=directory, follow_symlinks=False)
    return (info.st_dev, info.st_ino, info.st_mode)


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def candidate_digest(source_root):
    paths = (*SOURCES, 'zsh/project-functions.zsh')
    value = hashlib.sha256()
    for rel in paths:
        value.update(rel.encode())
        value.update(b'\0')
        value.update(bytes.fromhex(digest(source_root / rel)))
    return value.hexdigest()


def describe_parent(fd):
    # Darwin F_GETPATH reports the current location even after a directory move.
    try:
        return os.fsdecode(fcntl.fcntl(fd, 50, b'\0' * 1024).split(b'\0', 1)[0])
    except OSError:
        return '<unavailable>'


def check_parent_still_named(fd, parent):
    try:
        actual, expected = os.fstat(fd), os.stat(parent, follow_symlinks=False)
        same = (actual.st_dev, actual.st_ino) == (expected.st_dev, expected.st_ino)
    except OSError:
        same = False
    if not same:
        raise RuntimeError(f'parent directory moved; preserve it at {describe_parent(fd)}; expected {parent}')


def sync_directory(path):
    descriptor = os.open(path, os.O_RDONLY)
    try:
        os.fsync(descriptor)
    finally:
        os.close(descriptor)


def save_manifest(path, manifest):
    with tempfile.NamedTemporaryFile(mode='w', dir=path.parent, delete=False) as stream:
        json.dump(manifest, stream, indent=2)
        stream.write('\n')
        stream.flush()
        os.fsync(stream.fileno())
        temp = stream.name
    os.replace(temp, path)
    sync_directory(path.parent)


def validate_parents(home, path):
    current = home
    for part in path.relative_to(home).parts[:-1]:
        current = current / part
        if current.is_symlink() or not current.is_dir():
            raise RuntimeError(f'parent must be a real directory: {current}')


def apply(home, files_root, source_root, apply_changes, approved_digest=None):
    planned_digest = candidate_digest(source_root)
    if apply_changes and approved_digest is not None and approved_digest != planned_digest:
        raise RuntimeError('candidate changed since reviewed dry-run')
    print(f'candidate sha256: {planned_digest}')
    runid = uuid.uuid4().hex
    entries = []
    for index, (rel, src) in enumerate(zip(RELATIVE, SOURCES)):
        target = home / rel
        validate_parents(home, target)
        expected = str(files_root / rel)
        source = source_root / src
        if read_link(target) != expected or not target.is_file() or not source.is_file():
            raise RuntimeError(f'conflict: expected existing link {target} -> {expected}')
        backup = target.parent / f'.dotfiles-migration-{runid}-{index}.old'
        displaced = target.parent / f'.dotfiles-migration-{runid}-{index}.new'
        if os.path.lexists(backup) or os.path.lexists(displaced):
            raise RuntimeError(f'backup name already exists: {backup}')
        entries.append(dict(target=str(target), expected=expected, source=str(source),
                            backup=str(backup), displaced=str(displaced), status='planned',
                            source_sha256=digest(source)))
        print(f'{target}: {expected} -> {source}')
    if not apply_changes:
        print('dry-run: no changes made')
        return
    state = home / '.local/state'
    validate_parents(home, state / 'manifest')
    directory = Path(tempfile.mkdtemp(prefix='dotfiles-shell-migration.', dir=state))
    os.chmod(directory, 0o700)
    sync_directory(state)
    manifest_path = directory / 'manifest.json'
    manifest = dict(home=str(home), files_root=str(files_root), entries=entries)
    save_manifest(manifest_path, manifest)
    print(f'recovery manifest: {manifest_path}', flush=True)
    try:
        for index, entry in enumerate(entries):
            target = Path(entry['target'])
            parent = open_parent(home, target)
            try:
                name, backup = target.name, Path(entry['backup']).name
                if read_link_at(name, parent) != entry['expected'] or not Path(entry['source']).is_file():
                    raise RuntimeError(f'target or source changed: {target}')
                shutil.copyfile(entry['expected'], directory / f'{index}.contents')
                with open(directory / f'{index}.contents', 'rb') as copied:
                    os.fsync(copied.fileno())
                parent_info = os.fstat(parent)
                entry['parent_device'] = parent_info.st_dev
                entry['parent_inode'] = parent_info.st_ino
                # The manifest permits manual recovery if the pinned directory
                # is renamed and the process dies before it can report F_GETPATH.
                save_manifest(manifest_path, manifest)
                original_identity = identity_at(name, parent)
                exclusive_rename(name, backup, dir_fd=parent)
                os.fsync(parent)
                if read_link_at(backup, parent) != entry['expected'] or identity_at(backup, parent) != original_identity:
                    raise RuntimeError(f'unknown object moved; preserve for inspection: {entry["backup"]}')
                entry['status'] = 'backed_up'
                save_manifest(manifest_path, manifest)
                os.symlink(entry['source'], name, dir_fd=parent)
                os.fsync(parent)
                check_parent_still_named(parent, target.parent)
                entry['status'] = 'installed'
                save_manifest(manifest_path, manifest)
            finally:
                os.close(parent)
        if candidate_digest(source_root) != planned_digest:
            raise RuntimeError('candidate changed during migration')
        for entry in entries:
            if (read_link(Path(entry['target'])) != entry['source']
                    or read_link(Path(entry['backup'])) != entry['expected']
                    or not Path(entry['source']).is_file()
                    or digest(entry['source']) != entry['source_sha256']):
                raise RuntimeError(f"post-migration validation failed: {entry['target']}")
        print('migration complete; retain the recovery manifest and original generation')
    except BaseException:
        print('migration interrupted; do not overwrite files. Inspect the recovery manifest.', file=sys.stderr)
        print(f'recovery manifest: {manifest_path}', file=sys.stderr)
        raise


def rollback(manifest_path, required_home=None):
    manifest = json.loads(manifest_path.read_text())
    home = Path(manifest['home']).resolve(strict=True)
    if required_home is not None and home != required_home:
        raise RuntimeError('manifest home differs from the locked home')
    entries = manifest['entries']
    if len(entries) != len(RELATIVE):
        raise RuntimeError('invalid recovery manifest: unexpected entry count')
    files_root = Path(manifest['files_root'])
    for index, (entry, rel, source) in enumerate(zip(entries, RELATIVE, SOURCES)):
        target = home / rel
        backup, displaced = Path(entry['backup']), Path(entry['displaced'])
        expected_prefix = '.dotfiles-migration-'
        if (entry['target'] != str(target) or entry['expected'] != str(files_root / rel)
                or entry['source'] != str(REPO / source)
                or backup.parent != target.parent or displaced.parent != target.parent
                or not backup.name.startswith(expected_prefix)
                or not backup.name.endswith(f'-{index}.old')
                or displaced.name != backup.name[:-4] + '.new'):
            raise RuntimeError(f'invalid recovery manifest entry for {rel}')
    # Always report all paths before attempting any restoration. Preserve
    # conflicts; do not proceed if the old store content is no longer usable.
    missing = []
    for entry in entries:
        target, backup, displaced = map(Path, (entry['target'], entry['backup'], entry['displaced']))
        print(f"inspect: {target} target={read_link(target)!r} backup={read_link(backup)!r} "
              f"displaced={read_link(displaced)!r}")
        if not Path(entry['expected']).is_file():
            missing.append(entry['expected'])
    if missing:
        raise RuntimeError('old Home Manager content missing: ' + ', '.join(missing))
    for entry in reversed(entries):
        target = Path(entry['target'])
        backup = Path(entry['backup'])
        displaced = Path(entry['displaced'])
        parent = open_parent(home, target)
        try:
            name, old_name, new_name = target.name, backup.name, displaced.name
            old, current = read_link_at(old_name, parent), read_link_at(name, parent)
            if not exists_at(old_name, parent) and current == entry['expected'] and Path(entry['expected']).is_file():
                continue  # never migrated or already restored
            if old != entry['expected']:
                raise RuntimeError(f'backup missing or changed; inspect {backup}')
            if current == entry['source']:
                installed_identity = identity_at(name, parent)
                exclusive_rename(name, new_name, dir_fd=parent)
                os.fsync(parent)
                if read_link_at(new_name, parent) != entry['source'] or identity_at(new_name, parent) != installed_identity:
                    raise RuntimeError(f'unexpected displaced object; inspect {displaced}')
            if exists_at(name, parent):
                raise RuntimeError(f'target occupied; preserve both and inspect {target} and {backup}')
            backup_identity = identity_at(old_name, parent)
            exclusive_rename(old_name, name, dir_fd=parent)
            os.fsync(parent)
            if (read_link_at(name, parent) != entry['expected']
                    or identity_at(name, parent) != backup_identity or not Path(entry['expected']).is_file()):
                raise RuntimeError(f'unexpected restored object; inspect {target}')
            check_parent_still_named(parent, target.parent)
            entry['status'] = 'restored'
            save_manifest(manifest_path, manifest)
            print(f'restored: {target}')
        finally:
            os.close(parent)
    print('rollback complete; displaced candidate links remain beside their targets')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apply', action='store_true', help='apply after reviewing dry-run')
    parser.add_argument('--rollback', type=Path, help='restore old links using recovery manifest')
    parser.add_argument('--expected-digest', help='candidate sha256 printed by the reviewed dry-run')
    args = parser.parse_args()
    if args.apply and args.rollback:
        parser.error('--apply and --rollback are mutually exclusive')
    if args.apply and not args.expected_digest:
        parser.error('--apply requires --expected-digest from the reviewed dry-run')
    home = Path.home().resolve(strict=True)
    if args.apply or args.rollback:
        lock_path = home / '.local/state/dotfiles-shell-migration.lock'
        validate_parents(home, lock_path)
        descriptor = os.open(lock_path, os.O_CREAT | os.O_RDWR | os.O_NOFOLLOW, 0o600)
        fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
        # Keep the descriptor open through the entire operation.
    if args.rollback:
        manifest_path = args.rollback.resolve(strict=True)
        state = (home / '.local/state').resolve(strict=True)
        if (manifest_path.name != 'manifest.json' or manifest_path.parent.parent != state
                or not manifest_path.parent.name.startswith('dotfiles-shell-migration.')):
            raise RuntimeError('recovery manifest must be in this home’s migration state directory')
        rollback(manifest_path, home)
        return
    generation = home / '.local/state/nix/profiles/home-manager/home-files'
    if not generation.is_symlink():
        raise RuntimeError(f'Home Manager generation not found: {generation}')
    root = Path(os.readlink(generation))
    if not str(root).startswith('/nix/store/') or not str(root).endswith('-home-manager-files'):
        raise RuntimeError(f'unexpected Home Manager files root: {root}')
    apply(home, root, REPO, args.apply, args.expected_digest)


if __name__ == '__main__':
    main()
