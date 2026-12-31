-- SPDX-License-Identifier: AGPL-3.0-only
local UI=require("ui/uimanager")
local Install=require("ckc_install")
local M={}
local api="https://api.github.com/repos/Tintprxy/CustomKoCharms/releases"
local filename="CustomKoCharms.zip"
local limit=12*1024*1024
local token, pending

local function info(text)
    UI:show(require("ui/widget/infomessage"):new{text=text})
end

local function version(s)
    local a,b,c=tostring(s):match("^v?(%d+)%.(%d+)%.(%d+)$")
    if a and #a<5 and #b<5 and #c<5 then return a*1e8+b*1e4+c end
end

function M.compatible(v)
    local n=version(v)
    return n and n>=version("7.0.2") and n<version("7.1.0")
end

-- Use KOReader's hostname-verifying LuaSec and force CA validation.
-- Never send the API token to a redirected asset URL.
local function get(url,asset)
    assert(require("ssl").checkhostname)
    local https=require("ssl.https")
    local headers={["user-agent"]="CustomKoCharms",accept=asset and
        "application/octet-stream" or "application/vnd.github+json"}
    if token then headers.authorization="Bearer "..token end
    for i=1,2 do
        local chunks,n={},0
        local ok,status,h=https.request{
            url=url, method="GET",headers=headers,redirect=false,
            verify="peer",cafile="data/ca-bundle.crt",
            sink=function(part)
                if part then
                    n=n+#part
                    if n>(asset and limit or 524288) then return nil,"Too large" end
                    chunks[#chunks+1]=part
                end
                return 1
            end,
        }
        if not ok then return "Secure connection failed. Check Wi-Fi and device time." end
        if status==200 then return "ok",table.concat(chunks) end
        if i==1 and (status==401 or status==404) then return "auth" end
        if not (asset and i==1 and status==302) then return "HTTP "..tostring(status) end
        url=h.location
        assert(url:match("^https://release%-assets%.githubusercontent%.com/")
            or url:match("^https://objects%.githubusercontent%.com/"))
        headers.authorization=nil
    end
end

local function sha256(bytes)
    local ffi=require("ffi")
    ffi.cdef[[unsigned char *SHA256(const unsigned char *, size_t, unsigned char *);]]
    local lib=ffi.loadlib("crypto","57")
    local digest=ffi.new("unsigned char[32]")
    assert(lib.SHA256(bytes,#bytes,digest)~=nil)
    return (ffi.string(digest,32):gsub(".",function(c) return ("%02x"):format(c:byte()) end))
end

function M.selectRelease(r,current,bookshelf)
    local v=version(r.tag_name)
    if not v or r.draft or r.prerelease then return "Invalid stable release." end
    if v<=assert(version(current)) then return "CustomKoCharms is up to date." end
    local family=(r.body or ""):match("Bookshelf: (%d+%.%d+%.x)")
    if not M.compatible(bookshelf) or family~="7.0.x" then
        return "No compatible update for Bookshelf "..tostring(bookshelf).."."
    end
    for _,a in ipairs(r.assets or {}) do
        if a.name==filename and a.size>0 and a.size<=limit then
            local hash=(a.digest or ""):match("^sha256:(%x+)$")
                or r.body:match("SHA256: (%x+)")
            if hash and #hash==64 and type(a.id)=="number" then
                return "ok",{name=r.tag_name:gsub("^v",""),hash=hash:lower(),
                    size=a.size,url=api.."/assets/"..string.format("%.0f",a.id)}
            end
        end
    end
    return "Missing package or checksum."
end

local function apply(path,bytes,v)
    if pending then return info("Restart KOReader first.") end
    local ok,result=pcall(Install.apply,path,bytes,v)
    if not ok then
        return info("Installation failed. "..tostring(result))
    end
    pending=true
    info("Restart KOReader to finish. Backup saved at "..result)
end

local function askToken(retry)
    local dialog
    dialog=require("ui/widget/inputdialog"):new{
        title="Private GitHub release",text_type="password",
        input_hint="Read-only GitHub token (this session)",
        buttons={{
            {text="Cancel",callback=function() UI:close(dialog) end},
            {text="Check",callback=function()
                local value=dialog:getInputText()
                UI:close(dialog)
                if not value:match("^[%w_]+$") then return info("Invalid token format.") end
                token=value
                retry()
            end},
        }},
    }
    UI:show(dialog)
    dialog:onShowKeyboard()
end

local function run(task,label)
    local trap=require("ui/trapper")
    local done,status,value=trap:dismissableRunInSubprocess(function()
        local ok,s,v=pcall(task)
        if ok then return s,v end
        return "Secure update unavailable. Check KOReader version, Wi-Fi and release metadata."
    end,label)
    if not done then return "cancel" end
    return status or "Update service unavailable.",value
end

local function check(path,current,bookshelf)
    if pending then return info("Restart KOReader first.") end
    require("ui/network/manager"):runWhenConnected(function()
        local trap=require("ui/trapper")
        trap:wrap(function()
            local status,release=run(function()
                local s,json=get(api.."/latest",false)
                if s~="ok" then return s end
                return M.selectRelease(require("json").decode(json),current,bookshelf)
            end,"Checking GitHub Releases…")
            if status=="cancel" then return end
            if status=="auth" then
                if token then
                    token=nil
                    return info("Release unavailable. Check token access and try again.")
                end
                return askToken(function() check(path,current,bookshelf) end)
            end
            if status~="ok" then return info(status) end
            if not trap:confirm("Download and install CustomKoCharms "..release.name..
                "? A backup will be kept. Restart required.","Cancel","Install") then return end
            local result,bytes=run(function()
                local s,data=get(release.url,true)
                if s~="ok" then return s end
                if #data~=release.size or sha256(data)~=release.hash then
                    return "Package verification failed."
                end
                return "ok",data
            end,"Downloading and verifying…")
            if result=="cancel" then return end
            if result~="ok" then return info("Download failed: "..result) end
            apply(path,bytes,release.name)
        end)
    end)
end

function M.append(items,path,current,bookshelf,ready)
    items[#items+1]={text="CustomKoCharms "..current,enabled=false}
    items[#items+1]={text="Bookshelf "..bookshelf..(ready and " (compatible)" or " (inactive)"),enabled=false}
    items[#items+1]={text="Check for updates",callback=function() check(path,current,bookshelf) end}
    local ok,backup=pcall(Install.latest,path)
    if ok and backup then
        items[#items+1]={text="Roll back",callback=function()
            UI:show(require("ui/widget/confirmbox"):new{
                text="Restore "..backup.." and keep current artwork? Restart required.",
                ok_text="Restore",ok_callback=function() apply(path) end})
        end}
    end
end
return M
