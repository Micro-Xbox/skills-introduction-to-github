"""Fetch only the upstream example island into a temporary test directory."""
import concurrent.futures, pathlib, sys, urllib.request
commit = '65d422ae1df0c5f0054da184496e5df212466454'
url = f'https://raw.githubusercontent.com/marcsphd/Animal-Crossing-Save-Editor-for-Mac/{commit}/ACNH-Save-Editor/macOS/Sources/ACNHMac/ExampleSave/Save/'
dest = pathlib.Path(sys.argv[1])
def fetch(name):
    path = dest/name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(urllib.request.urlopen(url+name,timeout=90).read())
files = ['landname.dat']
for stem in ['main', *('Villager0/'+s for s in ['personal','photo_studio_island','postbox','profile'])]:
    files.extend([stem+'.dat',stem+'Header.dat'])
with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
    list(pool.map(fetch, files))
