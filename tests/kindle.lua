-- Run under the released ARM LuaJIT from inside the KindleHF koreader folder.
io.stdout:setvbuf("no")
require("setupkoenv")
local root,port,ca,scenario=unpack(arg)
package.path=root.."/customkocharms.koplugin/?.lua;"..package.path
local loaded=package.loaded
local message
loaded["ui/uimanager"]={show=function(_,item) message=item.text; print(message) end}
loaded["ui/widget/infomessage"]={new=function(_,t) return t end}
loaded["ui/trapper"]={
    wrap=function(_,f) f() end,
    confirm=function() return true end,
    dismissableRunInSubprocess=function(_,f) return true,f() end,
}
loaded["ui/network/manager"]={runWhenConnected=function(_,f) f() end}
loaded.logger={info=print,warn=print}
local socket=require("socket")
local https=require("ssl.https")
assert(require("ssl").checkhostname==nil)
if port~="live" then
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
        assert(bytes:sub(1,2)=="PK" and #bytes>3000000)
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
