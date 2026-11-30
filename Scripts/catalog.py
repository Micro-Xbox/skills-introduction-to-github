"""Build catalog from pinned NHSE and Norviah checkouts (see README)."""
from pathlib import Path
import json, sys, re

nhse, ac = map(Path, sys.argv[1:3])
names = (nhse/'NHSE.Core/Resources/text/zhs/text_item_zhs.txt').read_text('utf-8-sig').splitlines()
rows = {}
images = {}
for sheet in ('Housewares', 'Miscellaneous', 'Wall-mounted', 'Ceiling Decor'):
    for item in json.loads((ac/f'json/data/{sheet}.json').read_text()):
        for v in item.get('variations', [item]):
            parts = str(v.get('variantId') or '0_0').split('_')
            if len(parts) != 2 or parts[1] != '0':
                continue
            body = int(parts[0])
            idx = v['internalId']
            if body not in range(8) or not names[idx]:
                continue
            label = (v.get('variantTranslations') or {}).get('cNzh') or v.get('variation') or '原色'
            rows.setdefault(idx, {})[body] = label
            images[f'{idx}-{body}'] = v['image']
catalog = [dict(id=i,name=names[i],colors=[dict(id=b,name=n) for b,n in sorted(opts.items())]) for i,opts in sorted(rows.items())]
Path('Resources/catalog.json').write_text(json.dumps(catalog,ensure_ascii=False,separators=(',',':')))
Path('/tmp/island-images.json').write_text(json.dumps(images))
print(len(catalog),len(images))
