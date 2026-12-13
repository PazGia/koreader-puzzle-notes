--[[--
A short diary of what the plugin was doing, to find out where it gets stuck:
murdoku/diario.txt, one line per step with the time and the free memory.
--]]--

local DataStorage = require("datastorage")

local M = {}

M.proc = "/proc"
local LOW_MB = 60 -- under this, say again who holds the memory

local function read(path)
    local f = io.open(path)
    if not f then return "" end
    local text = f:read("*a") or ""
    f:close()
    return text
end

local function mb(text, field)
    local kb = text:match(field .. ":%s*(%d+)")
    return kb and math.floor(kb / 1024)
end

local function freeMB()
    local text = read(M.proc .. "/meminfo")
    return mb(text, "MemAvailable") or mb(text, "MemFree")
end

local function write(line)
    local path = DataStorage:getDataDir() .. "/murdoku/diario.txt"
    local f = io.open(path, "a")
    if not f then return end
    if f:seek("end") > 200000 then
        f:close()
        os.rename(path, path .. ".viejo")
        f = io.open(path, "a")
    end
    f:write(os.date("%d %H:%M:%S "), line, "\n")
    f:close()
end

-- The programs that hold the most memory right now, KOReader among them.
local last_report = 0
function M.report()
    pcall(function()
        last_report = os.time()
        local list = {}
        for pid in require("libs/libkoreader-lfs").dir(M.proc) do
            if pid:match("^%d+$") then
                local status = read(M.proc .. "/" .. pid .. "/status")
                local used = mb(status, "VmRSS")
                if used and used > 0 then
                    local name = status:match("Name:%s*([^\n]+)") or "?"
                    table.insert(list, { name = name, used = used })
                end
            end
        end
        table.sort(list, function(x, y) return x.used > y.used end)
        local top = {}
        for i = 1, math.min(8, #list) do
            table.insert(top, list[i].name .. " " .. list[i].used)
        end
        local total = mb(read(M.proc .. "/meminfo"), "MemTotal")
        write(string.format("memoria: total %s MB, libre %s MB; los que más ocupan (MB): %s",
            tostring(total or "?"), tostring(freeMB() or "?"), table.concat(top, ", ")))
    end)
end

function M.add(fmt, ...)
    pcall(function(...)
        local free = freeMB()
        local own = mb(read(M.proc .. "/self/status"), "VmRSS")
        write(string.format(fmt, ...) .. string.format("  [libre %s MB, KOReader %s MB, lua %d MB]",
            tostring(free or "?"), tostring(own or "?"), collectgarbage("count") / 1024))
        if free and free < LOW_MB and os.time() - last_report >= 60 then M.report() end
    end, ...)
end

return M
