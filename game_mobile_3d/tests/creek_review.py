"""Review console for a Creek sweep. Read and write only in an external capture folder.

The index keys are stable, regardless of camera travel direction and partial capture.
A sheet assembles 24 native Godot thumbnails for inspection. Inspect source JPGs
for occlusions and suspect details. Only an explicit assessment changes a cell's
status. Never infer artwork acceptance from a successful render or test.
"""
import json
import sys
from collections import Counter
from pathlib import Path

PAGE = 24


def batch(root, layer):
    return {item[0]: item for item in sorted(json.loads((root/f'{layer}.json').read_text(encoding='utf-8-sig')))}


def sheets(root, layer, rows, count):
    from PIL import Image, ImageDraw, ImageFont
    folder = root / 'sheets'
    folder.mkdir(exist_ok=True)
    for start in range(0, len(rows), PAGE):
        ids = list(rows)[start:start+PAGE]
        page = folder / f'{layer}{start//PAGE:03}.jpg'
        files = [root / layer / f'{i}.jpg' for i in ids]
        if not all(p.is_file() for p in files):
            continue
        if page.is_file() and all(p.stat().st_mtime_ns < page.stat().st_mtime_ns for p in files):
            continue
        canvas = Image.new('RGB', (4*count, (count*9//16+20)*6), '#15202b')
        draw = ImageDraw.Draw(canvas)
        font = ImageFont.truetype('consola.ttf', 15)
        for n, (key, source) in enumerate(zip(ids, files)):
            _, x, z, _ = rows[key]
            size = (count, count*9//16)
            at = n%4*count, n//4*(size[1]+20)
            draw.text((at[0]+6, at[1]+1), f'{key}    {x:6.0f} {z:6.0f}', font=font, fill='#ffdfa1')
            with Image.open(source) as im:
                im.thumbnail(size, Image.Resampling.LANCZOS)
                canvas.paste(im, (at[0], at[1]+20))
        canvas.save(page, quality=93, subsampling=0)
    print('Ready', len(list(folder.glob(layer+'???.jpg'))), 'sheets')


def notes(root):
    # One stream per reviewer to avoid conflicting writes. Newer rechecks
    # supersede earlier observations, but preserve all evidence.
    items = []
    for f in root.glob('observations-*.jsonl'):
        items += [json.loads(line) for line in f.read_text(encoding='utf8').splitlines() if line]
    return {k: [status, comment, reader] for _, reader, status, comment, ids in sorted(items) for k in ids}


def record(root, rows, args):
    import time
    reader, status, keys, comment = args
    assert reader.isidentifier() and status in ['seen', 'check', 'fix', 'verified', 'cleared']
    assert len(comment.strip()) > 8
    ids = set()
    for token in keys.split(','):
        if token.startswith('#'):
            index = int(token[1:])
            assert index >= 0 and index*PAGE < len(rows)
            ids.update(list(rows)[index*PAGE:index*PAGE+PAGE])
        else:
            ids.add(token)
    assert ids and ids <= rows.keys()
    state = notes(root)
    for k in ids:
        assert (root / k[0] / (k+'.jpg')).is_file(), k
        if status=='seen':
            assert k not in state or state[k][0]=='seen', k
        if status=='verified':
            assert (root / 'after' / (k+'.jpg')).is_file(), k
    with (root / f'observations-{reader}.jsonl').open('a', encoding='utf8') as f:
        print(json.dumps([time.time_ns(), reader, status, comment, sorted(ids)], ensure_ascii=False), file=f)
    print(status, len(ids))


def check(root, layer, rows):
    actual = {f.stem for f in (root/layer).glob('*.jpg') if f.stat().st_size > 512}
    known = notes(root)
    print(layer, len(actual & rows.keys()), '/', len(rows), Counter(known.get(k, ('unseen',))[0] for k in rows))
    pending = [v for k,v in rows.items() if k not in actual]
    if pending:
        (root/f'resume{layer}.json').write_text(json.dumps(pending), encoding='utf8')


if __name__ == '__main__':
    base, action, layer, *options = sys.argv[1:]
    root = Path(base)
    rows = batch(root, layer)
    if action == 'sheets':
        sheets(root, layer, rows, int(options[0]) if options else 320)
    elif action == 'note':
        record(root, rows, options)
    elif action == 'check':
        check(root, layer, rows)
    else:
        raise ValueError(action)

