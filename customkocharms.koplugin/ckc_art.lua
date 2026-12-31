-- SPDX-License-Identifier: AGPL-3.0-only
-- The 1.1.2 installer restores every local file after unpacking. Deliver
-- stock under temporary names so we can compare the originals on restart.
local fs = require("libs/libkoreader-lfs")
local M = {}
local manifest = require("ckc_stock")
local crypto

local function digest(path)
    if fs.symlinkattributes(path,"mode")~="file" then return end
    local size=fs.attributes(path,"size")
    if not size or size>1024*1024 then return end
    local ffi=require("ffi")
    if not crypto then
        ffi.cdef[[unsigned char *SHA256(const unsigned char *, size_t, unsigned char *);]]
        crypto=ffi.loadlib("crypto","57")
    end
    local f=assert(io.open(path,"rb"))
    local bytes=f:read("*a")
    f:close()
    if not bytes or #bytes~=size then return end
    local out=ffi.new("unsigned char[32]")
    assert(crypto.SHA256(bytes,#bytes,out)~=nil)
    return (ffi.string(out,32):gsub(".",function(c) return ("%02x"):format(c:byte()) end))
end

function M.refresh(root)
    if fs.symlinkattributes(root,"mode")~="directory" then return end
    for id,pair in pairs(manifest) do
        local dir,file=id:match("^([^/]+)/([^/]+)$")
        local base=root.."/"..dir
        local incoming=base.."/ckc114_"..file
        if fs.symlinkattributes(base,"mode")=="directory" and digest(incoming)==pair.current then
            local target=root.."/"..id
            local mode,_,errno=fs.symlinkattributes(target,"mode")
            local existing=digest(target)
            if (not mode and errno==2) or (existing~=pair.current and pair.prior[existing]) then
                -- Same directory, atomic replacement. Never unlink the original first.
                assert(os.rename(incoming,target))
            elseif mode=="file" then
                -- Only discard the verified incoming copy, never a user's image.
                assert(os.remove(incoming))
            end
        end
    end
end

function M.keepBackup(src,dst,id)
    local pair=manifest[id]
    return pair and digest(src)==pair.current and pair.prior[digest(dst)]
end
return M
