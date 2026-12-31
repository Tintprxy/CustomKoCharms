-- SPDX-License-Identifier: AGPL-3.0-only
-- Only touch the installed plugin and fresh siblings on its filesystem.
local fs = require("libs/libkoreader-lfs")
local M = {}
local folder = "customkocharms.koplugin"
local function mode(path)
    return fs.symlinkattributes(path, "mode")
end

local function directory(path)
    if not mode(path) then assert(fs.mkdir(path)) end
    assert(mode(path) == "directory")
end

local function write(path, bytes)
    assert(not mode(path))
    local f = assert(io.open(path, "wb"))
    local ok = f:write(bytes)
    assert(f:close() and ok)
    assert(fs.attributes(path,"size") == #bytes)
end

local function copyTree(src, dst, replace, rollback, prefix)
    assert(mode(src) == "directory")
    directory(dst)
    for name in fs.dir(src) do
        if name ~= "." and name ~= ".." then
            local a,b = src.."/"..name, dst.."/"..name
            if mode(a) == "directory" then
                copyTree(a,b,replace,rollback,(prefix or "")..name.."/")
            else
                assert(mode(a) == "file")
                local stock=rollback and rollback.keepBackup(a,b,(prefix or "")..name)
                if not stock and (replace or not mode(b)) then
                    if mode(b) then
                        assert(mode(b) == "file")
                        assert(os.remove(b)) -- staging only
                    end
                    local input = assert(io.open(a,"rb"))
                    local out = assert(io.open(b,"wb"))
                    local ok = true
                    while true do
                        local chunk=input:read(65536)
                        if not chunk then break end
                        if not out:write(chunk) then ok=false; break end
                    end
                    input:close()
                    assert(out:close() and ok)
                    assert(fs.attributes(a,"size") == fs.attributes(b,"size"))
                end
            end
        end
    end
end

local function unpack(zip, dst, version)
    local reader = require("ffi/archiver").Reader:new()
    assert(reader:open(zip))
    local seen, total, count = {},0,0
    local ok,err = pcall(function()
        for e in reader:iterate() do
            local file = e.path:match("^customkocharms%.koplugin/(.+)$")
            assert(file and e.mode == "file" and not seen[file:lower()])
            seen[file:lower()] = true
            local group = file:match("^collections/([%w_-]+)/[%w_-]+%.png$")
            assert(group or file:match("^[%w_-]+%.lua$") or file=="LICENSE"
                or file=="README.md" or file=="CHANGELOG.md")
            local size = tonumber(e.size)
            total, count = total+size, count+1
            assert(size>0 and size<=4194304 and total<=33554432 and count<=1000)
            if group then
                directory(dst.."/collections")
                directory(dst.."/collections/"..group)
            end
            local bytes = assert(reader:extractToMemory(e.index))
            assert(#bytes==size)
            if file:match("%.lua$") then
                assert(bytes:byte(1)~=27 and loadstring(bytes,"@"..file))
            end
            if file=="_meta.lua" then
                assert(bytes:match('version%s*=%s*"([%d.]+)"')==version)
            end
            write(dst.."/"..file,bytes)
        end
        assert(not reader.err and seen["main.lua"] and seen["_meta.lua"]
            and seen["ckc_install.lua"] and seen["ckc_updates.lua"])
    end)
    reader:close()
    assert(ok,err)
end

local function validate(path)
    assert(path:sub(-#folder-1)=="/"..folder and mode(path)=="directory")
end

function M.latest(path)
    local newest
    local parent = path:match("^(.*)/customkocharms%.koplugin$")
    if not parent or not fs.symlinkattributes then return end
    for file in fs.dir(parent) do
        if file:match("^customkocharms%.koplugin%.backup%-%d+$") then
            local full=parent.."/"..file
            if mode(full)=="directory" and (not newest or newest<full) then newest=full end
        end
    end
    return newest
end

function M.apply(path, data, version)
    validate(path)
    local previous=M.latest(path)
    local id=math.max(os.time(),1+(tonumber(previous and previous:match("(%d+)$")) or 0))
    local backup=path..".backup-"..string.format("%012d",id)
    local stage=backup..".stage"
    while mode(stage) do stage=stage.."-" end
    assert(not mode(backup))
    assert(fs.mkdir(stage))
    local ok,err=pcall(function()
        if data then
            local zip=stage.."/update.zip"
            write(zip,data)
            unpack(zip,stage,version)
            assert(os.remove(zip))
        else
            copyTree(assert(previous),stage,false)
        end
        -- Preserve edits. On rollback restore superseded stock from the backup.
        if mode(path.."/collections") then
            copyTree(path.."/collections",stage.."/collections",true,not data and package.loaded.ckc_art)
        end
        for _,name in ipairs({"main.lua","_meta.lua"}) do
            assert(mode(stage.."/"..name)=="file" and loadfile(stage.."/"..name))
        end
        assert(os.rename(path,backup))
        if not os.rename(stage,path) then
            if not os.rename(backup,path) then
                error("USB recovery required: "..backup)
            end
            error("Install failed. Previous version restored.")
        end
    end)
    if not ok then
        pcall(function() require("ffi/util").purgeDir(stage) end)
        error(err)
    end
    return backup
end
return M
