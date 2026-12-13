--[[--
A short diary of what the plugin was doing, to find out where it gets stuck:
murdoku/diario.txt, one line per step with the time and the free memory.
--]]--

local DataStorage = require("datastorage")

local M = {}

local function freeMB()
    local f = io.open("/proc/meminfo")
    if not f then return "?" end
    local text = f:read("*a")
    f:close()
    local kb = text:match("MemAvailable:%s*(%d+)") or text:match("MemFree:%s*(%d+)")
    return kb and math.floor(kb / 1024) or "?"
end

function M.add(fmt, ...)
    pcall(function(...)
        local path = DataStorage:getDataDir() .. "/murdoku/diario.txt"
        local f = io.open(path, "a")
        if not f then return end
        if f:seek("end") > 200000 then
            f:close()
            os.rename(path, path .. ".viejo")
            f = io.open(path, "a")
        end
        f:write(os.date("%d %H:%M:%S "), string.format(fmt, ...),
            string.format("  [libre %s MB, lua %d MB]\n", tostring(freeMB()), collectgarbage("count") / 1024))
        f:close()
    end, ...)
end

return M
