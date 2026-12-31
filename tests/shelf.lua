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
