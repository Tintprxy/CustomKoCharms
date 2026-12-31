-- SPDX-License-Identifier: AGPL-3.0-only
-- One transition only. Never change the installed renderer or compatibility predicate.
require("userpatch").registerPatchPluginFunc("customkocharms", function(plugin)
    if plugin.version ~= "1.1.0" then return end
    local updates = package.loaded.ckc_updates
    if not updates or updates.ckc111 then return end
    local original = updates.selectRelease
    updates.ckc111 = true
    function updates.selectRelease(r, current, shelf)
        if current ~= "1.1.0" or shelf ~= "6.0.2" or r.tag_name ~= "v1.1.1" then
            return original(r, current, shelf)
        end
        if r.draft or r.prerelease or not (r.body or ""):find("Bookshelf: 6.0.2",1,true) then
            return "Release does not declare Bookshelf 6.0.2 support."
        end
        for _,a in ipairs(r.assets or {}) do
            local hash = (a.digest or ""):match("^sha256:(%x+)$")
            if a.name == "CustomKoCharms.zip" and hash and #hash == 64
                and type(a.id) == "number" and a.size > 0 and a.size <= 12*1024*1024 then
                return "ok", {name="1.1.1", hash=hash:lower(), size=a.size,
                    url="https://api.github.com/repos/Tintprxy/CustomKoCharms/releases/assets/"
                        ..string.format("%.0f",a.id)}
            end
        end
        return "Missing v1.1.1 package or GitHub SHA-256."
    end
end)
