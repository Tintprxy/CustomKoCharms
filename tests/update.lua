package.path = (old and path or source).."/?.lua;"..base.."/?.lua;"..package.path
local ffi=require("ffi")
ffi.libc="gnu"
ffi.loadlib=function(name,v)
    return ffi.load("lib"..name..".so."..(name=="crypto" and "3" or v))
end
local loaded=package.loaded
loaded["libs/libkoreader-lfs"]={
    attributes=attr,symlinkattributes=attr,mkdir=mkdir,
    dir=function(p)
        local entries,n=files(p),0
        return function() n=n+1; return entries[n] end
    end,
}
loaded["ffi/util"]={purgeDir=purge}
local function read(p)
    local f=assert(io.open(p,"rb"))
    local s=f:read("*a")
    f:close()
    return s
end
local function widget() return {new=function(_,t) return t end} end
local message,confirm,requests
loaded["ui/uimanager"]={show=function(_,item) message=item.text end}
loaded["ui/widget/infomessage"]=widget()
loaded["ui/trapper"]={
    wrap=function(_,f) f() end,
    confirm=function() return confirm end,
    dismissableRunInSubprocess=function(_,f) return true,f() end,
}
loaded["ui/network/manager"]={runWhenConnected=function(_,f) f() end}
loaded.ssl={}
local logs={}
loaded.logger={dbg=function() end,info=function(_,msg) logs[#logs+1]=msg end}
loaded.logger.warn=loaded.logger.info
local open=io.open
io.open=function(p,mode) return open(p=="data/ca-bundle.crt" and ca or p,mode) end

local zip=read(archive)
local release={tag_name="v1.1.4",body="Bookshelf: 7.0.x. Bookshelf: 6.0.2.",
    assets={{name="CustomKoCharms.zip",id=20,size=#zip,digest="sha256:"..digest}}}
loaded.json={decode=function() return release end}
loaded["ssl.https"]={tcp=function(opts)
    assert(opts.verify=="peer" and opts.cafile=="data/ca-bundle.crt")
    return function() error("mock HTTP transport") end
end}
local redirect="https://release-assets.githubusercontent.com/foo"
loaded["socket.http"]={request=function(o)
    requests=requests+1
    assert(o.create and not o.redirect)
    if o.url:match("/latest$") then o.sink("{}")
    elseif o.url:match("/assets/20$") then
        return 1,302,{location=redirect}
    else
        assert(not o.headers.authorization)
        o.sink(zip)
    end
    return 1,200
end}
local U=require("ckc_updates")
local I=require("ckc_install")
assert(U.compatible("7.0.2") and U.compatible("7.0.10"))
assert(not U.compatible("7.0.1") and not U.compatible("7.1.0") and not U.compatible("missing"))
assert(U.selectRelease(release,"1.1.4","7.0.2")~="ok")
assert(U.selectRelease(release,"1.0.0","7.1.0")~="ok")
local initial=read(path.."/main.lua")
local current=type(old)=="string" and old or "1.1.0"
if current=="1.1.0" or current=="1.1.1" then
    local original={}
    U.append(original,path,current,shelf,U.compatible(shelf))
    original[3].callback()
    assert(message:find("Secure update unavailable",1,true))
    loaded.sort={natsort_cmp=function() return function(a,b) return a<b end end}
    loaded.datastorage={getPatchesDir=function() return bridge:match("(.+)/") end}
    loaded["libs/libkoreader-lfs"].currentdir=function() return path end
    loaded.pluginloader={createPluginInstance=function() return true,{} end}
    loaded.userpatch=dofile(ko.."/frontend/userpatch.lua")
    loaded.userpatch.applyPatches("2")
    loaded.pluginloader:createPluginInstance({name="customkocharms",version=current})
    assert(U.recovery112)
end
local items={}
U.append(items,path,current,shelf,U.compatible(shelf))
local update=items[3].callback
confirm,requests=false,0
update()
assert(requests==1 and not I.latest(path))
confirm=true
local allowed=redirect
redirect="https://example.org/?secret=private"
update()
assert(message:find("Redirect") and not table.concat(logs):find("secret"))
redirect=allowed
local decode=loaded.json.decode
loaded.json.decode=function() error("malformed") end
update()
assert(message:find("invalid JSON") and not I.latest(path))
loaded.json.decode=decode
local valid=ca
ca=ca..".missing"
update()
assert(message:find("CA bundle") and not I.latest(path))
ca=valid
release.assets[1].digest="sha256:"..string.rep("0",64)
update()
assert(message:find("verification failed"),message)
assert(not I.latest(path))
release.assets[1].digest="sha256:"..digest
assert(not pcall(I.apply,path,read(unsafe),"1.1.4"))
assert(not pcall(I.apply,path,zip,"1.4.0"))
local rename=os.rename
local failed=false
os.rename=function(from,to)
    if from:match("%.stage$") then failed=true; return nil end
    return rename(from,to)
end
local ok,err=pcall(I.apply,path,zip,"1.1.4")
os.rename=rename
assert(failed and not ok and not I.latest(path),err)
assert(read(path.."/main.lua")==initial)
update()
assert(I.latest(path),message)
assert(read(I.latest(path).."/main.lua")==initial)
assert(read(path.."/main.lua")==read(source.."/main.lua"))
assert(read(path.."/collections/avatar/avatar--01.png")=="edited")
assert(read(path.."/collections/custom/own.png")=="mine")
-- Simulate a full restart and run the new stock migration and rollback.
package.loaded.ckc_install=nil
local art=require("ckc_art")
art.refresh(path.."/collections")
art.refresh(path.."/collections")
check_art()
local backup=assert(I.latest(path))
local previous=read(backup.."/collections/legends/legends-02--02.png")
require("ckc_install").apply(path)
assert(read(path.."/collections/legends/legends-02--02.png")==previous)
assert(read(path.."/main.lua")==initial)
assert(read(path.."/collections/custom/own.png")=="mine")
