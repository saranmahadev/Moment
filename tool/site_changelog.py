#!/usr/bin/env python3
"""Writes site/changelog.html from CHANGELOG.md, and the newest version into
site/index.html. The Site workflow runs it before every deploy, so a new entry
in CHANGELOG.md reaches the site by itself. Entries below "## Before 1.0.0"
are development history and stay off the site."""
import html
import pathlib
import re

root = pathlib.Path(__file__).resolve().parent.parent
site = root / 'site'


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', text)
    text = re.sub(r'`([^`]+)`', r'\1', text)
    return re.sub(r'\[([^\]]+)\]\((https?://[^)\s]+)\)', r'<a href="\2">\1</a>', text)


def block(markdown):
    out, items, words = [], [], []

    def flush():
        if items:
            out.append('  <ul>\n%s\n  </ul>' % '\n'.join(f'    <li>{inline(i)}</li>' for i in items))
        if words:
            out.append(f'  <p>{inline(" ".join(words))}</p>')
        items.clear()
        words.clear()

    for line in markdown.splitlines():
        if line.startswith('- '):
            if words:
                flush()
            items.append(line[2:].strip())
        elif line.startswith('  ') and items:
            items[-1] += ' ' + line.strip()
        elif not line.strip():
            flush()
        else:
            if items:
                flush()
            words.append(line.strip())
    flush()
    return '\n'.join(out)


log = (root / 'CHANGELOG.md').read_text(encoding='utf-8').split('\n## Before 1.0.0')[0]
releases = re.findall(r'^## (\d+\.\d+\.\d+)[^\n]*\n(.*?)(?=^## |\Z)', log, flags=re.M | re.S)
assert releases, 'CHANGELOG.md has no "## x.y.z" entry'

# The privacy page is the template: same head, header and style.
page = (site / 'privacy.html').read_text(encoding='utf-8')
name = re.search(r'<title>(.+?) privacy policy</title>', page).group(1)
body = '\n'.join(f'  <h2>{version}</h2>\n{block(text)}' for version, text in releases)
tag = re.search(r'<(article|main)>', page).group(1)
back = '  <p><a href="index.html">← %s</a></p>\n' % name if '← ' in page else ''
page = re.sub(
    rf'<{tag}>.*</{tag}>',
    lambda _: f'<{tag}>\n{back}  <h1>Changelog</h1>\n{body}\n</{tag}>',
    page,
    flags=re.S,
)
page = re.sub(r'<title>.*?</title>', f'<title>{name} changelog</title>', page)
page = re.sub(r'(<meta name="description" content=")[^"]*', rf'\1What changed in each version of {name}.', page)
page = page.replace('/privacy.html">', '/changelog.html">')
(site / 'changelog.html').write_text(page, encoding='utf-8')

index = site / 'index.html'
index.write_text(
    re.sub(r'(<span data-version>)[^<]*', rf'\g<1>{releases[0][0]}', index.read_text(encoding='utf-8')),
    encoding='utf-8',
)
