from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

root = Path(__file__).resolve().parents[1]
plugin = root/"customkocharms.koplugin"
with ZipFile(root/"CustomKoCharms.zip","w",compression=ZIP_DEFLATED) as z:
    for path in sorted(plugin.glob("*.lua")):
        z.write(path,plugin.name+"/"+path.name)
    for path in sorted((root/"collections").glob("*/*")):
        if path.suffix.lower() in (".png",".svg"):
            z.write(path,plugin.name+"/"+path.relative_to(root).as_posix())
    for doc in ("LICENSE","README.md","CHANGELOG.md"):
        z.write(root/doc,plugin.name+"/"+doc)
