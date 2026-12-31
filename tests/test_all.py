from pathlib import Path
import tempfile
import subprocess
import sys
import os
import shutil
import unittest
import zipfile
from PIL import Image, ImageDraw
from lupa.luajit21 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
BOOK = Path(os.environ.get("BOOKSHELF","/tmp/book")).resolve()
PLUGIN = "customkocharms.koplugin"


class Tests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)

    def run_sheet(self, im, *opts):
        im.save(self.tmp/"test.png")
        return subprocess.run([sys.executable,ROOT/"scripts/import_spritesheet.py",
                               "test.png","test",*opts],cwd=self.tmp).returncode

    def test_grid(self):
        im = Image.new("RGB",(1000,400),"white")
        d = ImageDraw.Draw(im)
        for i in range(10):
            x,y = i%5*200,i//5*200
            d.ellipse((x+20,y+20,x+180,y+180),"black")
            d.rectangle((x+60,y+60,x+140,y+140),"white")
            d.line((x,y,x,y+199),"gray")
        d.line((0,200,999,200),"gray")
        self.assertEqual(self.run_sheet(im),0)
        files=list(self.tmp.glob("collections/test/*.png"))
        self.assertEqual(len(files),10)
        for p in files:
            with Image.open(p) as art:
                self.assertEqual(art.getpixel((128,128)),(255,255,255,255))
                self.assertEqual(art.getpixel((0,0))[3],0)
                self.assertEqual(art.getpixel((40,128))[3],255)

    def test_silhouettes(self):
        im=Image.new("RGBA",(400,200))
        draw=ImageDraw.Draw(im)
        draw.rectangle((15,20,225,90),"red")
        draw.rectangle((175,100,385,170),"blue")
        opts=("--rows","1","--columns","2","--silhouettes")
        self.assertEqual(self.run_sheet(im,*opts),0)
        files=sorted(self.tmp.glob("collections/test/*.png"))
        self.assertEqual(len(files),2)
        for path,color in zip(files,("R","B")):
            with Image.open(path) as art:
                self.assertEqual(art.getchannel(color).getbbox(),art.getchannel("A").getbbox())
                self.assertEqual(art.getchannel("A").getbbox()[2],252)
        draw.line((200,80,200,110),"red",5)
        self.assertNotEqual(self.run_sheet(im,*opts),0)

    def test_stock_revision(self):
        import hashlib,json
        previous=json.loads((ROOT/"assets/stock-113.json").read_text())
        self.assertEqual(len(previous),30)
        for key,digest in previous.items():
            image=ROOT/"collections"/key
            old=subprocess.check_output(["git","show","750e1a8:collections/"+key],cwd=ROOT)
            self.assertEqual(hashlib.sha256(old).hexdigest(),digest)
            self.assertEqual(image.read_bytes()==old,key.startswith("avatar/"))

    def test_crossing(self):
        im=Image.new("RGBA",(400,200))
        ImageDraw.Draw(im).rectangle((50,50,350,150),"red")
        self.assertNotEqual(self.run_sheet(im,"--rows","1","--columns","2"),0)
        self.assertFalse((self.tmp/"collections").exists())

    def test_bookshelf6(self):
        self.check_shelf(Path(os.environ.get("BOOKSHELF6","/tmp/book6")).resolve(),"6.0.2")

    def test_bookshelf7(self):
        self.check_shelf(BOOK,"7.0.2")

    def test_inactive(self):
        self.check_shelf(BOOK,"unsupported")

    def check_shelf(self,book,version):
        folder=self.tmp/"plugins"/PLUGIN/"collections"
        for group,files in (("one",["a--1","a--2"]),("two",["b","c"])):
            (folder/group).mkdir(parents=True)
            for f in files:
                Image.new("RGBA",(40,50),"red").save(folder/group/(f+".png"))
        (folder/"one/bad.png").write_bytes(b"bad")
        lua=LuaRuntime()
        lua.globals().base=str(self.tmp)
        lua.globals().book=str(book)
        lua.globals().version=version
        if version!="unsupported":
            self.assertIn('version = "'+version+'"',(book/"_meta.lua").read_text())
            code=(book/"lib/bookshelf_widget.lua").read_text()
            for method in ("_pagePxCapture","_pageAheadSafe"):
                self.assertEqual("function BookshelfWidget:"+method in code,version=="7.0.2")
        lua.globals().plugin=str(ROOT/PLUGIN/"main.lua")
        lua.globals().listdir=lambda p: lua.table_from(os.listdir(p))
        lua.globals().mode=lambda p,_:"directory" if os.path.isdir(p) else ("file" if os.path.isfile(p) else None)
        lua.execute((ROOT/"tests/shelf.lua").read_text())

    def test_update_110_6(self):
        self.check_update("6.0.2",True)

    def test_update_110_7(self):
        self.check_update("7.0.2",True)

    def test_recovery_111(self):
        self.check_update("6.0.2","1.1.1")

    def test_update_112(self):
        self.check_update("6.0.2","1.1.2")

    def test_update_113(self):
        self.check_update("6.0.2","1.1.3")

    def check_update(self,shelf,old):
        import hashlib
        path = self.tmp/"plugins"/PLUGIN
        for folder in ("avatar","custom"):
            (path/"collections"/folder).mkdir(parents=True)
        revision={"1.1.1":"af797d2","1.1.2":"5e9c827","1.1.3":"750e1a8"}.get(old,"e30998f")
        for file in (ROOT/PLUGIN).glob("*.lua"):
            if file.name=="ckc_art.lua": continue
            data=subprocess.check_output(["git","show",revision+":"+PLUGIN+"/"+file.name],cwd=ROOT)
            (path/file.name).write_bytes(data)
        before=(path/"main.lua").read_bytes()
        for f in sorted((ROOT/"collections").glob("*/*.png")):
            dest=path/f.relative_to(ROOT)
            dest.parent.mkdir(exist_ok=True)
            dest.write_bytes(subprocess.check_output(["git","show",revision+":"+str(f.relative_to(ROOT))],cwd=ROOT))
        edited={"avatar--01.png","itachi--04.png"}
        for f in path.glob("collections/*/*.png"):
            if f.name in edited:
                f.write_text("edited")
        (path/"collections/custom/own.png").write_text("mine")
        marker = self.tmp/"settings.reader.lua"
        marker.write_text("unchanged")
        archive = ROOT/"CustomKoCharms.zip"
        unsafe = self.tmp/"bad.zip"
        with zipfile.ZipFile(archive) as src, zipfile.ZipFile(unsafe,"w") as dst:
            for name in src.namelist():
                dst.writestr(name,src.read(name))
            dst.writestr(PLUGIN+"/../../settings.reader.lua","bad")
        lua = LuaRuntime(unpack_returned_tuples=True)
        g = lua.globals()
        g.source = str(ROOT/PLUGIN)
        g.old,g.shelf = old,shelf
        patchdir=self.tmp/"patches"
        patchdir.mkdir()
        g.bridge=str(shutil.copy(ROOT/"2-customkocharms-112.lua",patchdir))
        g.ca=str(self.tmp/"ca")
        Path(g.ca).write_text("mock")
        g.ko = str(Path(os.environ.get("KOREADER","/tmp/ko")).resolve())
        g.base = str(Path(os.environ.get("KOREADER_BASE","/tmp/base")).resolve())
        g.path,g.archive,g.unsafe = map(str,(path,archive,unsafe))
        g.digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        g.files=lambda p: lua.table_from(os.listdir(p))
        g.mkdir=lambda p: os.mkdir(p) or True
        g.purge=shutil.rmtree
        def attr(p,field):
            if field=="size":
                return os.stat(p).st_size
            if os.path.islink(p):
                return "link"
            if os.path.exists(p):
                return "directory" if os.path.isdir(p) else "file"
            return None,"missing",2
        def check_art():
            for f in (ROOT/"collections").glob("*/*.png"):
                local=path/f.relative_to(ROOT)
                self.assertEqual(local.read_bytes(), b"edited" if f.name in edited else f.read_bytes())
            self.assertEqual(len(list(path.glob("collections/*/*.png"))),31)
        g.check_art=check_art
        g.attr=attr
        lua.execute((ROOT/"tests/update.lua").read_text())
        self.assertEqual(marker.read_text(),"unchanged")
        self.assertEqual((path/"main.lua").read_bytes(),before)
        self.assertEqual(len(list(path.parent.glob("*.backup-*"))),2)

    def test_package(self):
        target=self.tmp/"plugins"
        target.mkdir()
        marker=target/"bookshelf.koplugin"
        marker.mkdir()
        with zipfile.ZipFile(ROOT/"CustomKoCharms.zip") as z:
            self.assertIsNone(z.testzip())
            self.assertTrue(all(n.startswith(PLUGIN+"/") for n in z.namelist()))
            z.extractall(target)
        self.assertTrue((target/PLUGIN/"main.lua").is_file())
        for name in ("avatar","villains","legends"):
            paths=list((target/PLUGIN/"collections"/name).glob("*.png"))
            self.assertEqual(len(paths),10)
            for path in paths:
                with Image.open(path) as im:
                    im.load()
                    self.assertEqual(im.size,(256,256))
                    self.assertEqual(im.mode,"RGBA")
                    self.assertEqual(im.getextrema()[3],(0,255))
                    alpha=im.getchannel("A")
                    l,t,r,b=alpha.getbbox()
                    self.assertEqual(b,254)
                    self.assertTrue(l>=4 and r<=252 and t>=4)
                    self.assertIn(alpha.point(lambda a:255 if a>100 else 0).getbbox()[3],(253,254))
        shutil.rmtree(target/PLUGIN)
        self.assertEqual(list(target.iterdir()),[marker])

if __name__=="__main__":
    unittest.main()
