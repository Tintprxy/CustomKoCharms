package.path=plugin:match("(.*/)").."?.lua;"..package.path
package.loaded.pluginloader={enabled_plugins={{name="bookshelf",version=version}}}
package.path=book.."/?.lua;"..package.path
local loaded=package.loaded
loaded.logger={warn=print,dbg=function() end}
loaded["lib/bookshelf_image_contrast"]={boost=function() return 0 end}
local Widget={extend=function(_,t) return t end}
loaded["ui/widget/widget"]=Widget
loaded["ui/widget/container/widgetcontainer"]=Widget
loaded["ui/uimanager"]={setDirty=function() end}
loaded["datastorage"]={getDataDir=function() return base end}
loaded["libs/libkoreader-lfs"]={
    attributes=mode,
    dir=function(p)
        local files,i=listdir(p),0
        return function() i=i+1; return files[i] end
    end
}
local B={init=function() end,_pagePxCapture=function() return true end,
         _pageAheadSafe=function() return true end}
local legacy=version=="6.0.2"
if legacy then B._pagePxCapture=nil; B._pageAheadSafe=nil end
-- Exercise the actual positioning and row transfer code for each checkout.
local function upstream(file,method,owner)
    local f=assert(io.open(book.."/lib/"..file..".lua"))
    local code=f:read("*a")
    f:close()
    local section=assert(code:match("(function "..method.."%b().-\nend)"))
    local fn=assert(loadstring("local "..owner.."={}\n"..section.."\nreturn "..owner))
    return fn()
end
local spine=upstream("bookshelf_spine_shelf","SpineShelf.ornamentY","SpineShelf")
B._hangUnder=upstream("bookshelf_widget","BookshelfWidget:_hangUnder","BookshelfWidget")._hangUnder
loaded["lib/bookshelf_widget"]=B
local O=require("lib/bookshelf_ornaments")
local saved={}
G_reader_settings={
    saveSetting=function(_,k,v) saved[k]=v end,
    readSetting=function(_,k) return saved[k] end,
}
local P=dofile(plugin)
P.path=base.."/plugins/customkocharms.koplugin"
P.version="1.1.1"
P.ui={menu={registerToMainMenu=function() end}}
P:init()
local items={}
P:addToMainMenu(items)
local menu=items.customkocharms.sub_item_table_func
local m=menu()
if version=="unsupported" then
    assert(m[4].text=="Check for updates" and type(m[4].callback)=="function")
    return
end
assert((B._pagePxCapture==nil)==legacy and (B._pageAheadSafe==nil)==legacy)
assert(m[8].text=="one (2)" and m[9].text=="two (2)")
local shelf={page=1,chip="abc"}
B.init(shelf)
local fail=false
O._disk_cache=false
O._render=function(path,w,h)
    if fail and not path:match("^native") then return nil end
    assert(w<=80 and h<=90)
    return path
end
local function show()
    local pics={}
    local bb={alphablitFrom=function(_,pic) pics[#pics+1]=pic end}
    for i=1,6 do
        local placement=O.place({path="native"..i,aspect=1},80,110,{},i)
        local w={placement=placement,dimen={}}
        O.Ornament.paintTo(w,bb,i*100,0)
    end
    local seen={}
    for _,p in ipairs(pics) do assert(not seen[p]); seen[p]=true end
    return table.concat(pics,","),#pics
end
local first,n=show()
assert(n==4 and first==show())
local changed=false
for i=2,20 do shelf.page=i; changed=changed or first~=show() end
assert(changed)
m[5].callback()
local _,count=show()
assert(count==3)
m[9].sub_item_table[1].callback()
local only,k=show()
assert(k==1 and only:find("/one/"))
assert(saved.customkocharms_v1.folders.two)
m[5].callback()
m[8].sub_item_table[2].callback()
assert(show():find("a%-%-2"))
O._cache={}
fail=true
assert(show():find("native"))
fail=false
m[7].callback()
m[1].callback()
assert((legacy or B._pageAheadSafe()) and show():find("native"))
m[#m].callback()
assert(legacy or not B._pageAheadSafe())

-- The shelf surface stays at 110, even with native overhang, lift or crop.
local function check(w,y,floor)
    local edge
    local bb={alphablitFrom=function(_,pic,x,dy,sx,sy,width,h)
        assert(not pic:match("^native"))
        edge=dy+h
    end}
    O.Ornament.paintTo(w,bb,100,y)
    assert(edge==floor,tostring(edge).." expected "..tostring(floor))
end
for _,lift in ipairs({0,0.1,-0.15}) do
    shelf.page=shelf.page+1
    local pl=O.place({path="native",aspect=1,overhang=0.25,lift=lift},80,110,{},1)
    local y=spine.ornamentY(pl,110)
    check({placement=pl,dimen={}},y,110)
    local slice=setmetatable({crop={x=0,y=0,w=80,h=111-y}},{__index=pl})
    check({placement=slice,dimen={}},y,110)
    slice.crop={x=0,y=111-y,w=80,h=pl.h-111+y}
    check({placement=slice,dimen={}},111,nil)
end
shelf.page=shelf.page+1
local pl=O.place({aspect=1,anchor="top"},80,110,{},1)
local w={placement=pl,dimen={},overlap_offset={0,-4}}
local rows={{},{_orn_list={{w=w,t=1,rh=130,gap=0}},_hanging={w}}}
B._hangUnder(shelf,rows,130)
check(w,w.overlap_offset[2],240)
