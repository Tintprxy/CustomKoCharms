-- Run under the released ARM LuaJIT from inside the KindleHF koreader folder.
io.stdout:setvbuf("no")
require("setupkoenv")
local root,port,ca,scenario=unpack(arg)
package.path=root.."/customkocharms.koplugin/?.lua;"..package.path
local loaded=package.loaded
-- Match Trapper's two isolated workers, pipe serialization and child exit.
local util=require("ffi/util")
local buffer=require("string.buffer")
local ffi=require("ffi")
local function worker(_,task)
    local pid,fd=util.runInSubProcess(function(_,out)
        local status,result=task()
        util.writeToFD(out,buffer.encode({status,result}),true)
    end,true)
    assert(pid,fd)
    local raw=util.readAllFromFD(fd)
    local status=ffi.new("int[1]")
    assert(ffi.C.waitpid(pid,status,0)==pid and status[0]==0,"worker exit "..status[0])
    return true,unpack(buffer.decode(raw))
end
local message
loaded["ui/uimanager"]={show=function(_,item) message=item.text; print(message) end}
loaded["ui/widget/infomessage"]={new=function(_,t) return t end}
loaded["ui/trapper"]={
    wrap=function(_,f) f() end,
    confirm=function() return true end,
    dismissableRunInSubprocess=worker,
}
loaded["ui/network/manager"]={runWhenConnected=function(_,f) f() end}
loaded.logger={info=print,warn=print}
local socket=require("socket")
local https=require("ssl.https")
assert(require("ssl").checkhostname==nil)
if port=="live" and os.getenv("CI_RELEASE_TOKEN") then
    -- Shared runners can exhaust GitHub's anonymous API quota. This credential
    -- is CI-only and may never follow the signed asset redirect.
    local http=require("socket.http")
    local request=http.request
    http.request=function(o)
        if o.url:match("^https://api%.github%.com/repos/Tintprxy/CustomKoCharms/releases/") then
            assert(o.redirect==false)
            o.headers.authorization="Bearer "..os.getenv("CI_RELEASE_TOKEN")
        else
            assert(not o.headers.authorization)
        end
        return request(o)
    end
elseif port~="live" then
    -- Only the isolated test transport routes these connections to loopback.
    local tcp=getmetatable(socket.tcp()).__index
    local connect=tcp.connect
    tcp.connect=function(self) return connect(self,"127.0.0.1",tonumber(port)) end
    local factory=https.tcp
    https.tcp=function(opts)
        assert(opts.verify=="peer" and opts.cafile=="data/ca-bundle.crt")
        if scenario~="untrusted" then opts.cafile=ca end
        return factory(opts)
    end
end
local items={}
local U=require("ckc_updates")
local installed=false
require("ckc_install").apply=function(_,bytes,v)
    if port=="live" then
        assert(bytes:sub(1,2)=="PK" and bytes:find("customkocharms.koplugin/main.lua",1,true))
        print("Verified public ZIP",v,#bytes)
    else
        assert(#bytes==3500000 and v=="1.1.2")
    end
    installed=true
    return "test backup"
end
U.append(items,"plugins/customkocharms.koplugin","1.1.0","6.0.2",true)
items[3].callback()
if port=="live" then assert(installed,message); return end
if scenario=="valid" then assert(installed,message)
elseif scenario=="wrong" then assert(not installed and message:find("hostname mismatch"),message)
elseif scenario=="untrusted" then assert(not installed and message:lower():find("certificate"),message)
else assert(not installed and message:find(scenario,1,true),message) end
