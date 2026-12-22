-- Machine settings (~/.config/machine/hypr.lua)
local dir = os.getenv("HOME") .. "/.config/machine/"

local f = io.open(dir .. "hypr.lua")
if f then
    f:close()
    package.path = dir .. "?.lua;" .. package.path
    return require("hypr")
end

return { workspaces = {}, autostart = {} }
