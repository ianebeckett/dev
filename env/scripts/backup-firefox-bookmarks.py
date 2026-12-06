#!/usr/bin/python3
"""Export live Firefox bookmarks and archive Firefox's native restore files."""

import argparse
from collections import defaultdict
from contextlib import closing
from datetime import date, datetime, timedelta
from html import escape
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import tempfile


def export_html(database):
    # One SELECT gives a consistent SQLite snapshot, including committed WAL data.
    with closing(sqlite3.connect(database.as_uri() + '?mode=ro', uri=True,
                                timeout=30)) as connection:
        connection.row_factory = sqlite3.Row
        rows = connection.execute('''
            SELECT b.id, b.parent, b.type, b.position, b.title, b.guid,
                   b.dateAdded, b.lastModified, p.url
            FROM moz_bookmarks AS b
            LEFT JOIN moz_places AS p ON p.id = b.fk
            ORDER BY b.parent, b.position, b.id
        ''').fetchall()

    children = defaultdict(list)
    roots = []
    for row in rows:
        children[row['parent']].append(row)
        if row['guid'] == 'root________':
            roots.append(row)
    if len(roots) != 1:
        raise ValueError('Expected one Firefox bookmarks root')

    lines = ['<!DOCTYPE NETSCAPE-Bookmark-file-1>',
             '<META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">',
             '<TITLE>Bookmarks</TITLE>', '<H1>Bookmarks</H1>', '<DL><p>']
    count = 0
    visited = set()

    def render(parent, depth):
        nonlocal count
        for row in children[parent]:
            # Tags are metadata, not a separate tree of user bookmarks.
            if row['guid'] == 'tags________':
                continue
            if row['id'] in visited:
                raise ValueError('Cycle in bookmark folders')
            visited.add(row['id'])
            indent = '    ' * depth
            dates = (f' ADD_DATE="{(row["dateAdded"] or 0) // 1000000}"'
                     f' LAST_MODIFIED="{(row["lastModified"] or 0) // 1000000}"')
            title = escape(row['title'] or '', quote=True)
            if row['type'] == 1:
                if row['url'] is None:
                    raise ValueError('Bookmark has no URL')
                url = escape(row['url'], quote=True)
                lines.append(f'{indent}<DT><A HREF="{url}"{dates}>{title}</A>')
                count += 1
            elif row['type'] == 2:
                toolbar = (' PERSONAL_TOOLBAR_FOLDER="true"'
                           if row['guid'] == 'toolbar_____' else '')
                lines.append(f'{indent}<DT><H3{dates}{toolbar}>{title}</H3>')
                lines.append(f'{indent}<DL><p>')
                render(row['id'], depth + 1)
                lines.append(f'{indent}</DL><p>')
            elif row['type'] == 3:
                lines.append(f'{indent}<HR>')
            else:
                raise ValueError(f'Unknown bookmark type: {row["type"]}')

    render(roots[0]['id'], 1)
    lines.append('</DL><p>')
    return ('\n'.join(lines) + '\n').encode('utf-8'), count


def atomic_write(destination, data):
    # Publish only complete files; mkstemp creates them with mode 0600.
    fd, temporary = tempfile.mkstemp(prefix='.backup-', dir=destination.parent)
    try:
        with os.fdopen(fd, 'wb') as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, destination)
    finally:
        Path(temporary).unlink(missing_ok=True)


# Match only files produced by this exporter or Firefox's native backup service.
HTML = re.compile(r'bookmarks-(\d{4}-\d{2}-\d{2})_\d{2}-\d{2}-\d{2}-\d{6}[+-]\d{4}\.html')
RESTORE = re.compile(r'bookmarks-(\d{4}-\d{2}-\d{2})_\d+_[A-Za-z0-9_+=-]+\.jsonlz4')


def backup_date(relative):
    pattern = {Path('.'): HTML, Path('firefox_restore'): RESTORE}.get(relative.parent)
    match = pattern and pattern.fullmatch(relative.name)
    if match:
        try:
            return date.fromisoformat(match[1])
        except ValueError:
            pass
    return None


def archive_files(output):
    for folder in (output, output / 'firefox_restore'):
        for path in folder.iterdir():
            day = backup_date(path.relative_to(output))
            if day and not path.is_symlink() and path.is_file():
                yield path, day


def push_backups(output, cutoff):
    """Commit only bookmark files, then push even if a previous push failed."""
    environment = os.environ.copy()
    environment['GIT_TERMINAL_PROMPT'] = '0'
    environment['GIT_SSH_COMMAND'] = (
        'ssh -o BatchMode=yes -o ConnectTimeout=20 '
        '-o ServerAliveInterval=15 -o ServerAliveCountMax=2')

    def git(*arguments, check=True):
        return subprocess.run(
            ['git', '-C', str(output), *arguments], env=environment,
            text=True, capture_output=True, check=check, timeout=90)

    if Path(git('rev-parse', '--show-toplevel').stdout.strip()).resolve() != output:
        raise ValueError('Backup directory must be its own Git repository')
    branch = git('branch', '--show-current').stdout.strip()
    if branch not in ('master', 'main'):
        raise ValueError('Expected backup repository branch master or main')
    current = sorted(str(path.relative_to(output)) for path, _ in archive_files(output))
    git('add', '--', *current)
    # Include expired tracked files even if an earlier run stopped after pruning.
    removed = git('diff', '--no-renames', '--diff-filter=D', '--name-only', '-z', 'HEAD').stdout
    expired = [name for name in removed.split('\0') if name and
               (day := backup_date(Path(name))) and day < cutoff]
    paths = current + expired
    diff = git('diff', '--quiet', 'HEAD', '--', *paths, check=False)
    if diff.returncode == 1:
        message = 'Back up Firefox bookmarks ' + datetime.now().astimezone().isoformat()
        git('commit', '--only', '-m', message, '--', *paths)
    elif diff.returncode != 0:
        diff.check_returncode()
    # Failed pushes leave the local commit intact for the next run to retry.
    git('push', 'origin', f'HEAD:refs/heads/{branch}')
    print(f'Bookmark backups pushed to origin/{branch}.', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--profile', type=Path, default=Path.home() /
                        'snap/firefox/common/.mozilla/firefox/rxo8naws.default')
    parser.add_argument('--output', type=Path,
                        default=Path.home() / 'bookmarks_backups')
    parser.add_argument('--push', action='store_true',
                        help='Commit bookmark files and push to the configured origin')
    args = parser.parse_args()
    profile = args.profile.expanduser().resolve()
    data, count = export_html(profile / 'places.sqlite')
    output = args.output.expanduser().resolve()
    output.mkdir(mode=0o700, parents=True, exist_ok=True)
    now = datetime.now().astimezone()
    cutoff = now.date() - timedelta(days=60)
    stamp = now.strftime('%Y-%m-%d_%H-%M-%S-%f%z')
    destination = output / f'bookmarks-{stamp}.html'
    atomic_write(destination, data)
    print(f'Saved {count} bookmarks to {destination}', flush=True)

    # Keep original dates: these files reflect Firefox's own backup schedule.
    native = output / 'firefox_restore'
    if native.is_symlink():
        raise ValueError('Restore archive must not be a symlink')
    native.mkdir(mode=0o700, exist_ok=True)
    copied = 0
    for source in sorted((profile / 'bookmarkbackups').glob('bookmarks-*.jsonlz4')):
        target = native / source.name
        day = backup_date(target.relative_to(output))
        if day and day < cutoff:
            continue
        if not target.exists():
            atomic_write(target, source.read_bytes())
            copied += 1
    deleted = 0
    for path, day in archive_files(output):
        if day < cutoff:
            path.unlink()
            deleted += 1
    print(f'Archived {copied} new Firefox restore files; pruned {deleted} expired backups.')
    if args.push:
        try:
            push_backups(output, cutoff)
        except subprocess.CalledProcessError as error:
            raise RuntimeError(f'Git backup failed: {error.stderr.strip()}') from error


if __name__ == '__main__':
    main()
