"""Run after catalog.py. Use NHSE's sprite archive and fill missing images from ACNHCDN."""
import concurrent.futures, io, json, sys, urllib.request, zipfile
from pathlib import Path
from PIL import Image
archive = zipfile.ZipFile(sys.argv[1])
entries = set(archive.namelist())
def convert(entry):
    key,url = entry
    target = Path('Resources/Previews') / (key+'.webp')
    if target.exists(): return
    item, body = key.split('-')
    name = f'{int(item):05}_{body}.png'
    try:
        if name in entries:
            data = archive.read(name)
        else:
            with urllib.request.urlopen(url, timeout=15) as response:
                data = response.read()
        with Image.open(io.BytesIO(data)) as img:
            img.thumbnail((128,128))
            img.save(target, 'WEBP', quality=84)
    except Exception as exc:
        print(key, exc, flush=True)
with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
    list(pool.map(convert,json.loads(Path('/tmp/island-images.json').read_text()).items()))
