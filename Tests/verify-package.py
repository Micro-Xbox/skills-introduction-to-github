"""Verify an extracted iPad app against the offline catalog shipped in this checkout."""
import json
import os
from pathlib import Path
import plistlib
import sys

app = Path(sys.argv[1])
with (app / 'Info.plist').open('rb') as stream:
    info = plistlib.load(stream)
assert info['CFBundleIdentifier'] == 'org.islandkit.editor'
assert info['UIDeviceFamily'] == [2]
assert os.access(app / info['CFBundleExecutable'], os.X_OK)
assert not (app / 'Resources').exists()
source = Path('Resources')
items = json.loads((source / 'catalog.json').read_text())
previews = {f"{item['id']}-{color['id']}.webp" for item in items for color in item['colors']}
assert previews == {p.name for p in (app / 'Previews').glob('*.webp')}
for path in source.rglob('*'):
    if path.is_file():
        assert (app / path.relative_to(source)).read_bytes() == path.read_bytes(), path
print(f'{len(items)} furniture items and {len(previews)} previews verified')
