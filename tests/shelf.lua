package.path=plugin:match("(.*/)").."?.lua;"..package.path
package.loaded.pluginloader={enabled_plugins={{name="bookshelf",version="7.0.2"}}}
package.path=book.."/?.lua;"..package.path
local loaded=package.loaded
loaded.logger={warn=print}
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
loaded["lib/bookshelf_widget"]=B
local O=require("lib/bookshelf_ornaments")
local saved={}
G_reader_settings={
    saveSetting=function(_,k,v) saved[k]=v end,
    readSetting=function(_,k) return saved[k] end,
}
local P=dofile(plugin)
P.path=base.."/plugins/customkocharms.koplugin"
P.version="1.1.0"
P.ui={menu={registerToMainMenu=function() end}}
P:init()
local items={}
P:addToMainMenu(items)
local menu=items.customkocharms.sub_item_table_func
local m=menu()
assert(m[8].text=="one (2)" and m[9].text=="two (2)")
local shelf={page=1,chip="abc"}
B.init(shelf)
local fail=false
O.render=function(e)
    if fail and e.file then return nil end
    return e.path
end
local function show()
    local pics={}
    local bb={alphablitFrom=function(_,pic) pics[#pics+1]=pic end}
    for i=1,6 do
        local w={placement={w=80,h=90,entry={path="native"..i}},dimen={}}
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
fail=true
assert(show():find("native"))
fail=false
m[7].callback()
m[1].callback()
assert(B._pageAheadSafe() and show():find("native"))
m[#m].callback()
assert(not B._pageAheadSafe())
