-- SPDX-License-Identifier: AGPL-3.0-only
local Plugin = require("ui/widget/container/widgetcontainer"):extend{name="customkocharms"}
local UI = require("ui/uimanager")
local fs = require("libs/libkoreader-lfs")
local root
local Updates=require("ckc_updates")
local bookshelf="missing"
local function detect()
    local loader=require("pluginloader")
    for _,module in ipairs(loader.enabled_plugins or {}) do
        if module.name=="bookshelf" then
            bookshelf=tostring(module.version or "unknown")
            return Updates.compatible(bookshelf)
        end
    end
    for _,module in ipairs(loader.disabled_plugins or {}) do
        if module.name=="bookshelf" then
            bookshelf=tostring(module.version or "unknown").." disabled"
            return false
        end
    end
end
local key = "customkocharms_v1"
local function defaults()
    return {enabled=true, opening=true, turns=true, originals=false, unique=false,
            folders={}, files={}, seed=1}
end
local cfg = G_reader_settings:readSetting(key) or defaults()
local groups, pool, page, installed
local window=setmetatable({}, {__mode="v"})
local serial = cfg.seed
local function advance(s) return s * 48271 % 2147483647 end
local function names(dir, mode)
    local out = {}
    pcall(function()
        for f in fs.dir(dir) do
            if f:sub(1,1) ~= "." and fs.attributes(dir.."/"..f,"mode")==mode then
                out[#out+1] = f
            end
        end
    end)
    table.sort(out)
    return out
end

local function selectPool()
    pool, page = {}, nil
    for _,g in ipairs(groups) do
        if not cfg.folders[g.name] then
            for _,e in ipairs(g) do
                if not cfg.files[e.name] then pool[#pool+1] = e end
            end
        end
    end
end

local function scan(O)
    groups = {}
    for _,dir in ipairs(names(root,"directory")) do
        local g = {name=dir}
        for _,file in ipairs(names(root.."/"..dir,"file")) do
            local id = dir.."/"..file
            local path = root.."/"..id
            local ext = file:lower():match("%.(%w+)$")
            local f = (ext=="png" or ext=="svg") and io.open(path,"rb")
            if f then
                local head = f:read(8192)
                f:close()
                local ok,a = pcall(ext=="png" and O.parsePngHeader or O.parseHeader, head)
                if ok and type(a)=="number" and a>0 and a<100 then
                    local stem = file:lower():sub(1,-5)
                    g[#g+1] = {name=id,file=file,path=path,aspect=a,
                        character=stem:match("^(.-)%-%-") or stem}
                end
            end
        end
        if #g>0 then groups[#groups+1]=g end
    end
    selectPool()
end

local function active() return cfg.enabled and pool and #pool>0 end
local function deal(token)
    if page and page.token==token then return page end
    if cfg.turns and page then serial=advance(serial) end
    local seed = (cfg.turns or cfg.opening) and serial or cfg.seed
    local cards = {}
    for i,e in ipairs(pool) do
        seed=advance(seed)
        local j=seed%i+1
        cards[i]=cards[j]
        cards[j]=e
    end
    page={token=token,cards=cards,slots={},used={},seed=seed}
    return page
end

local function draw(O,w,bb,x,y,focus)
    local shelf=window[1]
    local p = w.placement
    local state = deal(tostring(shelf.chip).."/"..tostring(shelf.page))
    local slot = x.."/"..(y-(p.crop and p.crop.y or 0))
    local e = state.slots[slot]
    if e==nil then
        state.seed=advance(state.seed)
        if cfg.originals and state.seed%2==0 and not state.used[p.entry.path] then
            e=p.entry
        else
            repeat e=table.remove(state.cards)
            until not e or not cfg.unique or not state.used[e.character]
        end
        if not e and cfg.originals and not state.used[p.entry.path] then e=p.entry end
        state.slots[slot]=e or false
        if e then
            state.used[e.path]=true
            if e.character then state.used[e.character]=true end
        end
    end
    if e and e.path==p.entry.path then return false end
    w.dimen.x,w.dimen.y=x,y
    if not e then return true end
    local width=math.max(1,math.min(p.w,math.floor(p.h*e.aspect)))
    local height=math.max(1,math.min(p.h,math.floor(width/e.aspect)))
    local img=O.render(e,width,height,w.night,false)
    if not img then return false end
    local top=p.h-height
    local crop=p.crop and p.crop.y or 0
    local skip=math.max(0,crop-top)
    bb:alphablitFrom(img,x+math.floor((p.w-width)/2),y+math.max(0,top-crop),
                     0,skip,width,height-skip)
    if focus and w.key_focus and w.key_focus(w) then O.paintKeyRing(bb,x,y,p) end
    return true
end

-- 6.0.2 paints each ornament directly. Only 7.x can reuse an entire
-- page bitmap and skip the paint hook during a page turn.
local function adapt7(B)
    local capture,safe=B._pagePxCapture,B._pageAheadSafe
    function B:_pagePxCapture(...)
        if not active() then return capture(self,...) end
    end
    function B:_pageAheadSafe(...)
        if active() then return false end
        return safe(self,...)
    end
end

local function install()
    if installed or not detect() then return end
    local B=require("lib/bookshelf_widget")
    local O=require("lib/bookshelf_ornaments")
    local init,paint=B.init,O.Ornament.paintTo
    local legacy=bookshelf=="6.0.2"
    if type(init)~="function" or type(paint)~="function" then return end
    for _,key in ipairs({"render","place","sizeFor","paintPlacement","parsePngHeader","parseHeader"}) do
        if type(O[key])~="function" then return end
    end
    if not legacy and (type(B._pagePxCapture)~="function" or
        type(B._pageAheadSafe)~="function" or type(O.paintKeyRing)~="function") then return end
    scan(O)
    function B:init(...)
        window[1]=self
        page=nil
        if cfg.opening then serial=advance((serial+os.time())%2147483646+1) end
        return init(self,...)
    end
    if not legacy then adapt7(B) end
    function O.Ornament:paintTo(bb,x,y)
        if active() and window[1] then
            local ok,done=pcall(draw,O,self,bb,x,y,not legacy)
            if ok and done then return end
        end
        return paint(self,bb,x,y)
    end
    installed=O
end

function Plugin:init()
    root=self.path.."/collections"
    self.ui.menu:registerToMainMenu(self)
    local ok,err=pcall(install)
    if not ok then require("logger").warn("CustomKoCharms",err) end
end

local function save()
    selectPool()
    G_reader_settings:saveSetting(key,cfg)
    local shelf=window[1]
    if shelf and not shelf._closed then UI:setDirty(shelf,"ui") end
end

local function toggle(label,t,k,inverse)
    return {text=label,keep_menu_open=true,
        checked_func=function() return (not not t[k]) ~= (inverse==true) end,
        callback=function() t[k]=not t[k] or nil; save() end}
end
local function collection(g)
    local items={toggle("Use collection",cfg.folders,g.name,true)}
    items[1].separator=true
    for _,e in ipairs(g) do
        local item=toggle(e.file,cfg.files,e.name,true)
        item.hold_callback=function()
            UI:show(require("ui/widget/imageviewer"):new{file=e.path})
        end
        items[#items+1]=item
    end
    return {text=g.name.." ("..#g..")",sub_item_table=items,
        checked_func=function() return not cfg.folders[g.name] end}
end
local function menu()
    if not installed then pcall(install) end
    if not installed then
        local items={{text="Requires Bookshelf 6.0.2 or 7.0.2–7.0.x",enabled=false}}
        Updates.append(items,Plugin.path,Plugin.version,bookshelf,false)
        return items
    end
    local previous=page
    local old=pool
    scan(installed)
    if #old==#pool then
        page=previous
        for i,e in ipairs(pool) do if e.path~=old[i].path then page=nil; break end end
    end
    local items={
        toggle("Enable CustomKoCharms",cfg,"enabled"),
        toggle("Mix in original ornaments",cfg,"originals"),
        toggle("Shuffle on new shelf window",cfg,"opening"),
        toggle("Shuffle on page change",cfg,"turns"),
        toggle("One pose per character",cfg,"unique"),
        {text="Shuffle now",callback=function()
            serial=advance(serial); cfg.seed=serial; save()
        end},
        {text="Enable all collections",callback=function() cfg.folders={}; save() end},
    }
    if #groups==0 then items[#items+1]={text="No collections found",enabled=false} end
    for _,g in ipairs(groups) do items[#items+1]=collection(g) end
    Updates.append(items,Plugin.path,Plugin.version,bookshelf,true)
    items[#items+1]={text="Restore defaults",callback=function() cfg=defaults(); save() end}
    return items
end
function Plugin:addToMainMenu(items)
    items.customkocharms={text="CustomKoCharms",sorting_hint="more_tools",sub_item_table_func=menu}
end
return Plugin
