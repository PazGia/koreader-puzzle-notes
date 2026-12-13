--[[--
Custom-painted widgets for the Murdoku game screen:
  * Board      – the crime scene grid

All drawing is done straight onto the blitbuffer with greys only, so it stays
crisp on e-ink.
--]]

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local Font = require("ui/font")
local T = require("murdoku_i18n")
local TextWidget = require("ui/widget/textwidget")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local RenderText = require("ui/rendertext")
local Size = require("ui/size")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local Puzzle = require("murdoku_puzzle")
local Textures = require("murdoku_textures")
local Screen = Device.screen

local C = Blitbuffer
-- Squares nobody can stand on: dark fill, white icon/label. The fill is inset
-- so the room's floor still shows around it.
local BLOCKED = C.Color8(0x77)

-- Each area gets its own floor pattern, as on murdoku.com, so rooms can be told
-- apart at a glance even in greys. Neighbouring areas never share a pattern.
-- bg = floor grey, ink = pattern grey (kept light so icons and marks stay crisp).
local FLOORS = {
    checker = { bg = 0xFF, ink = 0xE3 },
    planks  = { bg = 0xF3, ink = 0xB4 },
    hatch   = { bg = 0xFF, ink = 0xC4 },
    dots    = { bg = 0xEC, ink = 0x9C },
    grid    = { bg = 0xF7, ink = 0xC8 },
    plain   = { bg = 0xE0, ink = nil },
    -- only for water and grass areas, so they read as what they are
    waves   = { bg = 0xEE, ink = 0xCC },
    tufts   = { bg = 0xF6, ink = 0x99 },
    pebbles = { bg = 0xF0, ink = 0xA0 },
}
local FLOOR_ORDER = { "checker", "planks", "hatch", "dots", "grid", "plain" }
-- murdoku.com texture ids -> the closest pattern
local FLOOR_BY_TEXTURE = {
    [1] = "checker", [4] = "checker", [8] = "checker", [15] = "checker", [16] = "checker", [29] = "checker",
    [3] = "planks", [7] = "hatch", [10] = "dots", [11] = "dots", [19] = "dots", [12] = "hatch",
    [2] = "grid", [21] = "grid", [22] = "grid",
}
local FLOOR_BY_WORD = { tiles = "checker", wood = "planks", sand = "dots", cobble = "grid" }

local WATER_NAMES = { "water", "river", "lake", "pond", "pool", "sea", "ocean", "lagoon", "fountain",
    "agua", "río", "lago", "laguna", "estanque", "pileta", "piscina", "fuente", "mar" }
local GRASS_NAMES = { "grass", "lawn", "garden", "park", "woods", "forest", "meadow", "yard",
    "pasto", "césped", "jardín", "parque", "bosque", "prado" }

-- paths are textured like grass on the site, but the clues call them paths
local PATH_NAMES = { "path", "walkway", "trail", "pasarela", "sendero", "camino" }

local function hasWord(name, words)
    name = " " .. (name or ""):lower():gsub("[%p%s]+", " ") .. " "
    for _, w in ipairs(words) do
        if name:find(" " .. w .. " ", 1, true) then return true end
    end
    return false
end

local function hexColor(hex)
    local r, g, b = hex:match("^#(%x%x)(%x%x)(%x%x)$")
    if not r then return nil end
    return tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)
end

-- Water and grass, so they read as what they are: the site's textures (11/12
-- are also sand and paths, told apart by a bluish colour), or the area's name.
local function naturalFloor(room)
    local red, _g, blue = hexColor(room.color or "")
    if hasWord(room.name, PATH_NAMES) then return nil end
    if room.texture == 10 then return "tufts" end
    if (room.texture == 11 or room.texture == 12) and red and blue > red then return "waves" end
    if not room.texture or room.texture == 0 then
        if hasWord(room.name, WATER_NAMES) then return "waves" end
        if hasWord(room.name, GRASS_NAMES) then return "tufts" end
    end
end

-- Mix an RGB triple towards black (k > 0) or white (k < 0).
local function shade(r, g, b, k)
    local t = k > 0 and 0 or 255
    k = math.abs(k)
    return math.floor(r + (t - r) * k), math.floor(g + (t - g) * k), math.floor(b + (t - b) * k)
end

local function rgb(r, g, b) return C.ColorRGB32(r, g, b, 0xFF) end

local function useColor()
    return Screen.isColorEnabled and Screen:isColorEnabled() or false
end

-- Font:getFace() scales sizes by DPI; we want exact pixel sizes.
local function face(name, px)
    local unit = Screen:scaleBySize(1000) / 1000
    return Font:getFace(name, math.max(5, math.floor(px / unit)))
end

local function textWidth(f, text, bold)
    return RenderText:sizeUtf8Text(0, Screen:getWidth(), f, text, true, bold).x
end

-- Shrink text (by abbreviating) until it fits in max_w.
local function fitText(f, text, max_w, bold)
    if textWidth(f, text, bold) <= max_w then return text end
    -- try abbreviations: "Lily Pad" -> "Lily", then first letters
    local first = text:match("^(%S+)")
    if first and first ~= text and textWidth(f, first, bold) <= max_w then return first end
    for n = #text - 1, 2, -1 do
        local s = text:sub(1, n):gsub("[%s%p]+$", "") .. "…"
        if textWidth(f, s, bold) <= max_w then return s end
    end
    return ""
end

-- Draw text centred at (cx, cy).
local function drawCentered(bb, f, text, cx, cy, color, bold)
    if text == "" then return end
    local w = textWidth(f, text, bold)
    local h, asc = f.ftsize:getHeightAndAscender()
    local baseline = math.floor(cy - h / 2 + asc)
    RenderText:renderUtf8Text(bb, math.floor(cx - w / 2), baseline, f, text, true, bold, color)
end

local function drawLeft(bb, f, text, x, top, color, bold)
    if text == "" then return end
    local _, asc = f.ftsize:getHeightAndAscender()
    RenderText:renderUtf8Text(bb, x, math.floor(top + asc), f, text, true, bold, color)
end

local function drawCross(bb, x, y, size, thick, color)
    for i = 0, size - thick do
        bb:paintRect(x + i, y + i, thick, thick, color)
        bb:paintRect(x + size - thick - i, y + i, thick, thick, color)
    end
end

--------------------------------------------------------------------------------
-- Board
--------------------------------------------------------------------------------

local Board = InputContainer:extend{
    puzzle = nil,
    game = nil,      -- owner, provides state & callbacks
    width = nil,     -- max width available
    height = nil,    -- max height available
}

function Board:init()
    local p = self.puzzle
    -- Edge labels read "F1".."Fn" ("R" in English) down the side and "C1".."Cn" across the top.
    local lsz = math.floor(math.min(self.width, self.height) * 0.022)
    lsz = math.max(lsz, Screen:scaleBySize(8))
    -- keep "C16" inside its column on big boards
    local approx = math.min(self.width / (p.w + 0.6), self.height / (p.h + 0.4))
    lsz = math.min(lsz, math.floor(approx * 0.36))
    self.f_label = face("NotoSans-Regular.ttf", lsz)
    local lh = self.f_label.ftsize:getHeightAndAscender()
    self.label_h = lh
    self.label_w = textWidth(self.f_label, T.rowLetter() .. p.h) + math.floor(lsz * 0.35)
    local cell = math.floor(math.min(
        (self.width - self.label_w) / p.w,
        (self.height - self.label_h) / p.h))
    self.cell = cell
    self.grid_w = cell * p.w
    self.grid_h = cell * p.h
    self.dimen = Geom:new{ x = 0, y = 0, w = self.grid_w + self.label_w, h = self.grid_h + self.label_h }

    -- heavy walls between areas, like murdoku.com
    self.thick = math.max(4, math.floor(cell / 9))
    self.thin = 1
    self.f_letter = face("NotoSans-Bold.ttf", cell * 0.62)
    self.f_object = face("NotoSans-Regular.ttf", math.max(10, cell * 0.2))
    self.f_object_small = face("NotoSans-Regular.ttf", math.max(9, cell * 0.15))
    -- on the big maps the squares are small: keep the area names readable
    self.f_room = face("NotoSans-Bold.ttf", math.max(10, cell * 0.2, math.min(cell * 0.3, 17)))
    self.f_room_small = face("NotoSans-Bold.ttf", math.max(9, cell * 0.155, math.min(cell * 0.24, 14)))
    self.f_note = face("NotoSans-Bold.ttf", math.max(9, cell * 0.21))

    self:computeFloors()
    self:computeRoomLabels()

    local range = function() return self.dimen end
    self.ges_events = {
        TapBoard = { GestureRange:new{ ges = "tap", range = range } },
        HoldBoard = { GestureRange:new{ ges = "hold", range = range } },
        SwipeBoard = { GestureRange:new{ ges = "swipe", range = range } },
    }
end

-- In the lively style each kind of animal takes turns looking left and right.
local ANIMALS = { [26] = true, [47] = true, [52] = true, [53] = true, [55] = true }
local function mirroredAnimals(p)
    local seen, mirror = {}, {}
    local function visit(obj, r, c)
        seen[obj] = (seen[obj] or 0) + 1
        if seen[obj] % 2 == 0 then mirror[r .. "," .. c] = true end
    end
    for r = 1, p.h do
        for c = 1, p.w do
            local obj = p.cells[r][c].obj
            if ANIMALS[obj] then visit(obj, r, c) end
        end
    end
    for _, b in ipairs(p.big or {}) do visit(b.obj, b.r, b.c) end
    return mirror
end

-- Greedy colouring so neighbouring areas get different floors: the pattern the
-- site uses for that room when it is free, else the first one no neighbour has.
function Board:computeFloors()
    local p = self.puzzle
    self.vivo = true -- the lively style, on every case
    self.mirror = self.vivo and mirroredAnimals(p) or {}
    local neighbours = {}
    for r = 1, p.h do
        for c = 1, p.w do
            local a = p.cells[r][c].area
            neighbours[a] = neighbours[a] or {}
            for _, d in ipairs({ { 0, 1 }, { 1, 0 } }) do
                local n = p.cells[r + d[1]] and p.cells[r + d[1]][c + d[2]]
                if n and n.area ~= a then
                    neighbours[a][n.area] = true
                    neighbours[n.area] = neighbours[n.area] or {}
                    neighbours[n.area][a] = true
                end
            end
        end
    end
    local areas = {}
    for a in pairs(p.rooms) do table.insert(areas, a) end
    table.sort(areas)
    self.floor = {}
    for _, a in ipairs(areas) do
        local used = {}
        for n in pairs(neighbours[a] or {}) do
            if self.floor[n] then used[self.floor[n]] = true end
        end
        local room = p.rooms[a]
        local natural = naturalFloor(room)
        local want = FLOOR_BY_TEXTURE[room.texture or -1]
        if not want then
            local painter = Textures.forName(room.name)
            for word, pattern in pairs(FLOOR_BY_WORD) do
                if painter and Textures[word] == painter then want = pattern end
            end
        end
        -- 1) the site's pattern if no other room has it yet, 2) any pattern no
        -- room has yet, 3) the site's pattern if no neighbour has it, 4) any
        -- pattern no neighbour has
        local taken = {}
        for _, f in pairs(self.floor) do taken[f] = true end
        local function first(skip)
            for _, name in ipairs(FLOOR_ORDER) do
                if not skip[name] then return name end
            end
        end
        local pick
        if want and not taken[want] then pick = want
        else pick = first(taken) end
        if not pick then
            if want and not used[want] then pick = want else pick = first(used) or "plain" end
        end
        if self.vivo and not natural and (room.texture == 2 or room.texture == 12) then natural = "pebbles" end
        self.floor[a] = natural or pick
    end

    -- Paint colours per area: greys on e-ink, the site's room colours on colour screens.
    self.paint = {}
    local color = useColor()
    for _, a in ipairs(areas) do
        local f = FLOORS[self.floor[a]]
        local kind_checker = self.floor[a] == "checker"
        local rr, gg, bb = hexColor(p.rooms[a].color or "")
        local entry = {}
        if color and rr then
            entry.bg = rgb(rr, gg, bb)
            local strength = kind_checker and 0.07 or 0.14
            if self.floor[a] == "tufts" then strength = 0.45 end
            if f.ink then entry.ink = rgb(shade(rr, gg, bb, strength)) end
            entry.rug = rgb(shade(rr, gg, bb, 0.22))
            entry.rug_edge = rgb(shade(rr, gg, bb, 0.55))
        else
            entry.bg = C.Color8(f.bg)
            entry.ink = f.ink and C.Color8(f.ink)
            entry.rug = C.Color8(0xC8)
            entry.rug_edge = C.Color8(0x40)
        end
        self.paint[a] = entry
    end

    -- Patches of water or grass inside an area (the site's sub-rooms).
    self.patch = {}
    for code, sub in pairs(p.subrooms or {}) do
        local natural = naturalFloor(sub)
        if natural and natural ~= self.floor[sub.main] then
            local key, f = "sub" .. code, FLOORS[natural]
            local entry = { bg = C.Color8(f.bg), ink = C.Color8(f.ink) }
            local rr, gg, bb = hexColor(sub.color or "")
            if color and rr then
                entry.bg = rgb(rr, gg, bb)
                entry.ink = rgb(shade(rr, gg, bb, natural == "tufts" and 0.45 or 0.14))
            end
            self.floor[key], self.paint[key], self.patch[code] = natural, entry, key
        end
    end

    if self.vivo and not color then
        -- each area in a grey as light or dark as its colour on the site
        local function tone(key, hex)
            local rr, gg, bb = hexColor(hex or "")
            if not rr then return end
            local lum = 0.3 * rr + 0.59 * gg + 0.11 * bb
            local bg = math.floor(math.max(0xC8, math.min(0xF4, 0xC8 + (lum - 135) * 0.5)))
            local kind, ink = self.floor[key], nil
            if kind == "waves" then bg = math.min(bg, 0xD6); ink = 0xFC
            elseif kind == "tufts" then bg = math.min(0xF8, bg + 0x10); ink = bg - 0x3A
            elseif kind == "pebbles" then ink = bg - 0x20
            elseif kind == "checker" then ink = bg - 0x12
            else ink = bg - 0x24 end
            self.paint[key].bg, self.paint[key].ink = C.Color8(bg), C.Color8(ink)
        end
        for _, a in ipairs(areas) do tone(a, p.rooms[a].color) end
        for code, key in pairs(self.patch) do tone(key, p.subrooms[code].color) end
    end
end

-- Floor pattern for one square, aligned to the grid so it flows across squares.
-- clip = { x, y, w, h } repaints only that part of the square.
function Board:paintFloor(bb, cell, cx, cy, cs, ox, oy, clip)
    local key = self.patch[cell.room] or cell.area
    local pt = self.paint[key]
    clip = clip or { cx, cy, cs, cs }
    bb:paintRect(clip[1], clip[2], clip[3], clip[4], pt.bg)
    if not (self.game.options.textures and pt.ink) then return end
    local ink, kind = pt.ink, self.floor[key]
    local function rect(x, y, w, h)
        local x0, y0 = math.max(x, clip[1]), math.max(y, clip[2])
        local x1, y1 = math.min(x + w, clip[1] + clip[3]), math.min(y + h, clip[2] + clip[4])
        if x1 > x0 and y1 > y0 then bb:paintRect(x0, y0, x1 - x0, y1 - y0, ink) end
    end
    local lx, ly = cx - ox, cy - oy -- square position inside the grid
    if kind == "checker" then
        -- three tiles per square, like the site's tiled floors
        local s = cs / 3
        for j = 0, 2 do
            for i = 0, 2 do
                local gi = math.floor((lx + i * s) / s + 0.5)
                local gj = math.floor((ly + j * s) / s + 0.5)
                if (gi + gj) % 2 == 0 then
                    local x = cx + math.floor(i * s)
                    local y = cy + math.floor(j * s)
                    rect(x, y, cx + math.floor((i + 1) * s) - x, cy + math.floor((j + 1) * s) - y)
                end
            end
        end
    elseif kind == "planks" then
        local ph = cs / 4
        local t = math.max(1, math.floor(cs / 70))
        for j = 0, 3 do
            local y = cy + math.floor(j * ph)
            rect(cx, y, cs, t)
            -- staggered board ends
            local row = math.floor((ly + j * ph) / ph + 0.5)
            local off = ((row * 37) % 5) / 5
            local jx = cx + math.floor(((off - lx / cs) % 1) * cs)
            rect(jx, y, t, math.ceil(ph))
        end
    elseif kind == "hatch" then
        local s = math.max(8, math.floor(cs / 6))
        local t = math.max(2, math.floor(cs / 60))
        for y = 0, cs - 1, t do
            local gy = ly + y
            -- one diagonal line every s pixels: x + y = k * s
            local start = (s - ((lx + gy) % s)) % s
            for x = start, cs - 1, s do rect(cx + x, cy + y, t, t) end
        end
    elseif kind == "dots" then
        local s = cs / 5
        local d = math.max(3, math.floor(cs / 28))
        for j = 0, 4 do
            for i = 0, 4 do
                local row = math.floor((ly + j * s) / s + 0.5)
                local x = cx + math.floor(i * s + s / 2 + ((row % 2 == 0) and s / 4 or -s / 4))
                rect(x - math.floor(d / 2), cy + math.floor(j * s + s / 2) - math.floor(d / 2), d, d)
            end
        end
    elseif kind == "waves" then
        -- soft, broken, wavy slanted streaks, like the site's water
        local gap = cs / 3.5
        local t = math.max(3, math.floor(cs / 16))
        local amp, period = cs / 18, cs / 2.6
        for y = 0, cs - 1 do
            local gy = ly + y
            local shift = gy * 0.8 + amp * math.sin(gy / period * 2 * math.pi)
            for k = math.floor((lx + shift - t) / gap), math.ceil((lx + cs + shift) / gap) do
                -- each streak has its breaks at a different height
                if (gy + (k % 5) * cs * 0.23) % (cs * 0.75) < cs * 0.5 then
                    rect(cx + math.floor(k * gap - shift - lx), cy + y, t, 1)
                end
            end
        end
    elseif kind == "tufts" then
        -- little clumps of three blades
        local len = math.max(5, math.floor(cs * 0.17))
        local t = math.max(2, math.floor(cs / 30))
        for _, at in ipairs({ { 0.24, 0.34 }, { 0.72, 0.22 }, { 0.5, 0.64 }, { 0.14, 0.86 }, { 0.84, 0.78 } }) do
            local x, y = cx + math.floor(at[1] * cs), cy + math.floor(at[2] * cs)
            rect(x, y - len, t, len)
            for k = 0, math.floor(len * 0.7) do
                rect(x - math.floor(k * 0.7) - t, y - k, t, t)
                rect(x + math.floor(k * 0.7) + t, y - k, t, t)
            end
        end
    elseif kind == "pebbles" then
        -- rounded stones in three staggered rows
        local t = math.max(1, math.floor(cs / 36))
        for _, stone in ipairs({ { .04, .06, .40, .24 }, { .50, .03, .30, .28 }, { .84, .08, .14, .22 },
                { .03, .38, .22, .26 }, { .31, .37, .42, .25 }, { .78, .39, .19, .24 },
                { .06, .70, .36, .25 }, { .48, .68, .27, .28 }, { .80, .70, .17, .24 } }) do
            local w, h = math.floor(stone[3] * cs), math.floor(stone[4] * cs)
            local x, y = cx + math.floor(stone[1] * cs), cy + math.floor(stone[2] * cs)
            bb:paintBorder(x, y, w, h, t, ink, math.floor(math.min(w, h) * 0.38))
        end
    elseif kind == "grid" then
        local s = cs / 2
        local t = math.max(1, math.floor(cs / 80))
        for k = 0, 1 do
            rect(cx + math.floor(k * s), cy, t, cs)
            rect(cx, cy + math.floor(k * s), cs, t)
        end
    end
end

function Board:isRug(r, c)
    local p = self.puzzle
    local n = p.cells[r] and p.cells[r][c]
    return n and n.carpet and not n.void and Puzzle.standable(p, r, c) or false
end

-- Rugs are drawn as one piece spanning their squares (as on the site), so "on a
-- carpet" is easy to see; the rug icon is no longer needed.
function Board:paintRug(bb, r, c, cx, cy, cs, ox, oy)
    local p = self.puzzle
    local cell = p.cells[r][c]
    local function same(rr, cc)
        local n = p.cells[rr] and p.cells[rr][cc]
        return n and n.area == cell.area and self:isRug(rr, cc)
    end
    local m = math.max(3, math.floor(cs * 0.1))
    local e = math.max(2, math.floor(cs / 40))
    local L = same(r, c - 1) and 0 or m
    local R = same(r, c + 1) and 0 or m
    local T = same(r - 1, c) and 0 or m
    local B = same(r + 1, c) and 0 or m
    local pt = self.paint[cell.area]
    local x, y, w, h = cx + L, cy + T, cs - L - R, cs - T - B
    bb:paintRect(x, y, w, h, pt.rug)
    -- outer edge plus a thin inner line, like a bordered rug
    local inner = math.max(2, math.floor(cs * 0.05))
    if L > 0 then bb:paintRect(x, y, e, h, pt.rug_edge); bb:paintRect(x + e + inner, y + (T > 0 and e + inner or 0), 1, h - (T > 0 and e + inner or 0) - (B > 0 and e + inner or 0), pt.rug_edge) end
    if R > 0 then bb:paintRect(x + w - e, y, e, h, pt.rug_edge); bb:paintRect(x + w - e - inner - 1, y + (T > 0 and e + inner or 0), 1, h - (T > 0 and e + inner or 0) - (B > 0 and e + inner or 0), pt.rug_edge) end
    if T > 0 then bb:paintRect(x, y, w, e, pt.rug_edge); bb:paintRect(x + (L > 0 and e + inner or 0), y + e + inner, w - (L > 0 and e + inner or 0) - (R > 0 and e + inner or 0), 1, pt.rug_edge) end
    if B > 0 then bb:paintRect(x, y + h - e, w, e, pt.rug_edge); bb:paintRect(x + (L > 0 and e + inner or 0), y + h - e - inner - 1, w - (L > 0 and e + inner or 0) - (R > 0 and e + inner or 0), 1, pt.rug_edge) end
    -- where an L-shaped rug turns, the border has to turn the inner corner too
    for _, v in ipairs({ -1, 1 }) do
        for _, u in ipairs({ -1, 1 }) do
            if same(r + v, c) and same(r, c + u) and not same(r + v, c + u) then
                -- position and length measured from this corner of the square
                local function fill(dx, dy, fw, fh, color)
                    local px = u < 0 and cx + dx or cx + cs - dx - fw
                    local py = v < 0 and cy + dy or cy + cs - dy - fh
                    bb:paintRect(px, py, fw, fh, color)
                end
                self:paintFloor(bb, cell, cx, cy, cs, ox, oy,
                    { u < 0 and cx or cx + cs - m, v < 0 and cy or cy + cs - m, m, m })
                fill(0, m, m + e, e, pt.rug_edge)
                fill(m, 0, e, m + e, pt.rug_edge)
                fill(0, m + e + inner, m + e + inner + 1, 1, pt.rug_edge)
                fill(m + e + inner, 0, 1, m + e + inner + 1, pt.rug_edge)
            end
        end
    end
end

-- Each area's name goes low in the area, like on the site: among the rows wide
-- enough, the one where it hides fewest objects, then the lowest.
function Board:computeRoomLabels()
    local p = self.puzzle
    self.room_label = {}
    local fits, widest = {}, {}
    for r = 1, p.h do
        local c = 1
        while c <= p.w do
            local cell = p.cells[r][c]
            local run = 1
            while c + run <= p.w and p.cells[r][c + run].area == cell.area do run = run + 1 end
            local room = not cell.void and p.rooms[cell.area]
            if room then
                local b = { r = r, c = c, span = run }
                local need = textWidth(self.f_room_small, Puzzle.roomLabel(room), true) + self.thick + 4
                if run * self.cell >= need then
                    -- how many objects the name would sit on, in the middle of the run
                    local n = math.min(run, math.ceil(need / self.cell))
                    local from = c + math.floor((run - n) / 2)
                    local hidden = 0
                    for k = from, from + n - 1 do
                        if (p.cells[r][k].obj or 0) ~= 0 then hidden = hidden + 1 end
                    end
                    b.hidden = hidden
                    local f = fits[cell.area]
                    -- fewest objects first, then the lowest row
                    if not f or hidden < f.hidden or (hidden == f.hidden and (r > f.r or run > f.span)) then
                        fits[cell.area] = b
                    end
                end
                local w = widest[cell.area]
                if not w or run >= w.span then widest[cell.area] = b end
            end
            c = c + run
        end
    end
    self.under_label = {}
    for area, w in pairs(widest) do
        local b = fits[area] or w
        self.room_label[b.r .. "," .. b.c] = { name = Puzzle.roomLabel(p.rooms[area]), span = b.span }
        for c = b.c, b.c + b.span - 1 do self.under_label[b.r .. "," .. c] = true end
    end
end

-- Pick the biggest font that fits the whole name, else abbreviate.
function Board:objectLabel(name, max_w)
    if textWidth(self.f_object, name) <= max_w then return self.f_object, name end
    if textWidth(self.f_object_small, name) <= max_w then return self.f_object_small, name end
    return self.f_object_small, fitText(self.f_object_small, name, max_w)
end

function Board:cellAt(x, y)
    local gx = x - self.dimen.x - self.label_w
    local gy = y - self.dimen.y - self.label_h
    if gx < 0 or gy < 0 or gx >= self.grid_w or gy >= self.grid_h then return nil end
    return math.floor(gy / self.cell) + 1, math.floor(gx / self.cell) + 1
end

function Board:cellRect(r, c)
    return self.dimen.x + self.label_w + (c - 1) * self.cell,
           self.dimen.y + self.label_h + (r - 1) * self.cell
end

-- Object on a square: an icon filling most of it (white on the dark fill for
-- obstacles, black on light for things you can stand on). Falls back to the
-- object's name if there is no icon.
local lfs = require("libs/libkoreader-lfs")
-- Tables of the livelier look: neighbouring squares make one top, as on the site.
function Board:paintTable(bb, r, c, cx, cy, cs)
    local p = self.puzzle
    local area = p.cells[r][c].area
    local function same(rr, cc)
        local n = p.cells[rr] and p.cells[rr][cc]
        return n and n.area == area and n.obj == p.cells[r][c].obj
    end
    local m = math.max(4, math.floor(cs * 0.11))
    local e = math.max(2, math.floor(cs / 22))
    local L, R = same(r, c - 1) and 0 or m, same(r, c + 1) and 0 or m
    local Tp, B = same(r - 1, c) and 0 or m, same(r + 1, c) and 0 or m
    local x, y, w, h = cx + L, cy + Tp, cs - L - R, cs - Tp - B
    local top, side = C.Color8(0xE6), C.Color8(0x9A)
    bb:paintRect(x, y, w, h, top)
    if L > 0 then bb:paintRect(x, y, e, h, C.COLOR_BLACK) end
    if R > 0 then bb:paintRect(x + w - e, y, e, h, C.COLOR_BLACK) end
    if Tp > 0 then bb:paintRect(x, y, w, e, C.COLOR_BLACK) end
    if B > 0 then
        -- the front edge of the top, and a leg at each free corner
        local th = math.max(3, math.floor(cs * 0.09))
        bb:paintRect(x, y + h - th, w, th, side)
        bb:paintRect(x, y + h - th, w, e, C.COLOR_BLACK)
        bb:paintRect(x, y + h - e, w, e, C.COLOR_BLACK)
        local lw, lh = math.max(3, math.floor(cs * 0.08)), m - 1
        if L > 0 then bb:paintRect(x + e, y + h, lw, lh, C.COLOR_BLACK) end
        if R > 0 then bb:paintRect(x + w - e - lw, y + h, lw, lh, C.COLOR_BLACK) end
    end
    -- the inner corner of an L
    for _, v in ipairs({ -1, 1 }) do
        for _, u in ipairs({ -1, 1 }) do
            if same(r + v, c) and same(r, c + u) and not same(r + v, c + u) then
                local px = u < 0 and cx or cx + cs - m
                local py = v < 0 and cy or cy + cs - m
                self:paintFloor(bb, p.cells[r][c], cx, cy, cs, self.ox, self.oy, { px, py, m, m })
                bb:darkenRect(px, py, m, m, 0.16)
                bb:paintRect(u < 0 and cx or cx + cs - m - e, v < 0 and cy + m or cy + cs - m - e, m + e, e, C.COLOR_BLACK)
                bb:paintRect(u < 0 and cx + m or cx + cs - m - e, v < 0 and cy or cy + cs - m - e, e, m + e, C.COLOR_BLACK)
            end
        end
    end
end

local ICON_DIR = (debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or ".") .. "/icons/"

function Board:icon(id, white, size, mirror, height)
    self.icons = self.icons or {}
    local key = id .. (white and "w" or "b") .. size .. "x" .. (height or size) .. (mirror and "m" or "")
    local w = self.icons[key]
    if w == nil then
        local fn = ICON_DIR .. (white and "w/" or "") .. id .. ".svg"
        if self.vivo and lfs.attributes(ICON_DIR .. "vivo/" .. id .. ".svg", "mode") == "file" then
            fn = ICON_DIR .. "vivo/" .. id .. ".svg"
            local other = ICON_DIR .. "vivo/" .. id .. "_m.svg"
            if mirror and lfs.attributes(other, "mode") == "file" then fn = other end
        end
        if self.vivo then
            -- pictures the player keeps on the device, outside the plugin, win
            local own = require("datastorage"):getDataDir() .. "/murdoku-dibujos/" .. id
            if mirror and lfs.attributes(own .. "_m.png", "mode") == "file" then
                fn = own .. "_m.png"
            elseif lfs.attributes(own .. ".png", "mode") == "file" then
                fn = own .. ".png"
            end
        end
        if lfs.attributes(fn, "mode") == "file" then
            local ImageWidget = require("ui/widget/imagewidget")
            w = ImageWidget:new{ file = fn, width = size, height = height or size, alpha = true, is_icon = true }
        else
            w = false
        end
        self.icons[key] = w
    end
    return w
end

function Board:paintObject(bb, id, obj, blocked, cx, cy, cs, marked, mirror)
    local pad = math.max(2, math.floor(cs * 0.08))
    local size = math.floor(cs * (blocked and 0.72 or 0.62))
    if self.vivo then size = math.floor(cs * (blocked and 0.96 or 0.9)) end
    local img = self:icon(id, blocked, size, mirror)
    if img then
        local ix = math.floor(cx + (cs - size) / 2)
        local iy = math.floor(cy + (cs - size) / 2 + ((blocked or self.vivo) and 0 or cs * 0.06))
        img:paintTo(bb, ix, iy)
        if marked then bb:lightenRect(ix, iy, size, size, 0.65) end
        return
    end
    local f, label = self:objectLabel(obj.name, cs - 2 * pad)
    if blocked then
        drawCentered(bb, f, label, cx + cs / 2, cy + cs / 2, C.COLOR_WHITE)
    elseif not marked then
        local fh = self.f_object.ftsize:getHeightAndAscender()
        local bh = math.floor(fh + pad)
        local by = math.floor(cy + cs - pad - bh)
        bb:paintBorder(cx + pad, by, cs - 2 * pad, bh, 2, C.COLOR_GRAY_5)
        drawCentered(bb, f, label, cx + cs / 2, by + bh / 2, C.COLOR_GRAY_2)
    end
end

-- Clue highlight: a dark frame with a white edge, so it shows on any floor.
function Board:paintHighlight(bb, cx, cy, cs)
    local t = math.max(3, math.floor(cs / 16))
    local inset = math.max(2, math.floor(cs * 0.05)) + math.floor(self.thick / 2)
    local w = cs - 2 * inset
    bb:paintBorder(cx + inset - 2, cy + inset - 2, w + 4, w + 4, t + 4, C.COLOR_WHITE)
    bb:paintBorder(cx + inset, cy + inset, w, w, t, C.Color8(0x50))
end

function Board:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local p, g = self.puzzle, self.game
    local state = g.state
    local cs = self.cell
    local ox, oy = x + self.label_w, y + self.label_h
    self.ox, self.oy = ox, oy
    local opts = g.options

    bb:paintRect(x, y, self.dimen.w, self.dimen.h, C.COLOR_WHITE)

    -- row / column numbers
    for c = 1, p.w do
        drawCentered(bb, self.f_label, "C" .. c, ox + (c - 0.5) * cs, y + self.label_h * 0.45, C.COLOR_GRAY_3)
    end
    for r = 1, p.h do
        drawCentered(bb, self.f_label, T.rowLetter() .. r, x + (self.label_w - self.thick) / 2, oy + (r - 0.5) * cs, C.COLOR_GRAY_3)
    end

    local occupant = {}
    for i, pos in pairs(state.placed) do
        occupant[pos[1] .. "," .. pos[2]] = i
    end
    local hl = g.highlight or {}
    local selected = g.selected
    local conflicts = g.conflicts or {}
    local wrong = g.wrong_cells or {}

    local in_big = {}
    for _, b in ipairs(p.big or {}) do
        for dr = 0, b.h - 1 do
            for dc = 0, b.w - 1 do in_big[(b.r + dr) .. "," .. (b.c + dc)] = b end
        end
    end

    -- floors and objects first, then the multi-square pictures, then the
    -- player's marks on top of everything
    for pass = 1, 2 do
    for r = 1, p.h do
        for c = 1, p.w do
            local cell = p.cells[r][c]
            local cx, cy = ox + (c - 1) * cs, oy + (r - 1) * cs
            local k = r .. "," .. c
            local standable = Puzzle.standable(p, r, c)
            local who = occupant[k]

            -- background: the room's floor everywhere; blocked squares get a dark
            -- tile inset in it, so the room still reads around obstacles
            local obj = Puzzle.objectInfo(cell.obj)
            local blocked = not cell.void and not standable
            local big = in_big[k] -- drawn once, after the single squares
            if pass == 1 then
            if cell.void then
                bb:paintRect(cx, cy, cs, cs, C.COLOR_GRAY_2)
            else
                self:paintFloor(bb, cell, cx, cy, cs, ox, oy)
                if big and blocked then -- nothing under it but the floor
                elseif blocked and self.vivo then
                    bb:darkenRect(cx, cy, cs, cs, 0.22) -- just a shade, like the site
                    if cell.obj == 4 then self:paintTable(bb, r, c, cx, cy, cs) end
                elseif blocked then
                    local m = math.max(3, math.floor(cs * 0.07))
                    bb:paintRect(cx + m, cy + m, cs - 2 * m, cs - 2 * m, BLOCKED)
                elseif cell.carpet then
                    self:paintRug(bb, r, c, cx, cy, cs, ox, oy)
                end
                if hl[k] and not blocked then self:paintHighlight(bb, cx, cy, cs) end
            end

            -- object
            if obj and not big and not cell.void and not (who and not blocked)
                    and not (self.vivo and cell.obj == 4) then
                self:paintObject(bb, cell.obj, obj, blocked, cx, cy, cs, state.marks[k] and true, self.mirror[k])
            end

            else -- player marks
            if who then
                local s = p.suspects[who]
                local box = math.floor(cs * 0.72)
                local bx, by = math.floor(cx + (cs - box) / 2), math.floor(cy + (cs - box) / 2)
                if who == selected then
                    bb:paintRect(bx, by, box, box, C.COLOR_BLACK)
                    drawCentered(bb, self.f_letter, s.letter, cx + cs / 2, cy + cs / 2, C.COLOR_WHITE, true)
                else
                    bb:paintRect(bx, by, box, box, C.COLOR_WHITE)
                    bb:paintBorder(bx, by, box, box, 2, C.COLOR_BLACK)
                    drawCentered(bb, self.f_letter, s.letter, cx + cs / 2, cy + cs / 2, C.COLOR_BLACK, true)
                end
                if (g.options.warn_conflicts and conflicts[who]) or wrong[k] then
                    -- warn: heavy frame + corner tag
                    bb:paintBorder(cx + 2, cy + 2, cs - 4, cs - 4, math.max(3, self.thick), C.COLOR_BLACK)
                    drawCentered(bb, self.f_note, "!", cx + cs * 0.88, cy + cs * 0.18, C.COLOR_BLACK, true)
                end
            elseif not cell.void and not blocked then
                if state.marks[k] then
                    local sz = math.floor(cs * 0.5)
                    drawCross(bb, math.floor(cx + (cs - sz) / 2), math.floor(cy + (cs - sz) / 2), sz,
                        math.max(2, math.floor(cs / 18)), C.COLOR_BLACK)
                end
                local notes = state.notes[k]
                if notes then
                    local letters = {}
                    for i = 1, #p.suspects do
                        if notes[i] then table.insert(letters, p.suspects[i].letter) end
                    end
                    if #letters > 0 then
                        local text = table.concat(letters, "")
                        text = fitText(self.f_note, text, cs - 6, true)
                        local w = textWidth(self.f_note, text, true)
                        local h = self.f_note.ftsize:getHeightAndAscender()
                        local ny = cy + math.floor(cs * 0.06) + math.floor(self.thick / 2)
                        -- below an X, or under an area name, the notes go at the bottom
                        if state.marks[k] and not (opts.room_names and self.under_label[k]) then
                            ny = cy + cs - h - math.floor(cs * 0.04)
                        end
                        bb:paintRect(math.floor(cx + (cs - w) / 2) - 2, ny, w + 4, h, C.COLOR_WHITE)
                        drawLeft(bb, self.f_note, text, math.floor(cx + (cs - w) / 2), ny, C.COLOR_BLACK, true)
                    end
                end
            end
            end -- pass
        end
    end
    if pass == 1 then
    -- one picture over all the squares it takes
    for _, b in ipairs(p.big or {}) do
        local x, y = ox + (b.c - 1) * cs, oy + (b.r - 1) * cs
        local info = Puzzle.objectInfo(b.obj)
        if not Puzzle.standable(p, b.r, b.c) then
            if self.vivo then
                -- floor again over the whole block, then the same shade
                for dr = 0, b.h - 1 do
                    for dc = 0, b.w - 1 do
                        self:paintFloor(bb, p.cells[b.r + dr][b.c + dc], x + dc * cs, y + dr * cs, cs, ox, oy)
                    end
                end
                bb:darkenRect(x, y, b.w * cs, b.h * cs, 0.22)
            else
                local m = math.max(3, math.floor(cs * 0.07))
                bb:paintRect(x + m, y + m, b.w * cs - 2 * m, b.h * cs - 2 * m, BLOCKED)
            end
        end
        if b.w == b.h then
            -- a touch over its squares, like on the site; the walls go on top
            local over = self.vivo and math.floor(cs * 0.1) or 0
            self:paintObject(bb, b.obj, info, true, x - over, y - over, b.w * (cs + over), nil,
                self.mirror[b.r .. "," .. b.c])
        else
            local m = math.max(1, math.floor(cs * 0.04))
            local img = self:icon(b.obj, false, b.w * cs - 2 * m, false, b.h * cs - 2 * m)
            if img then img:paintTo(bb, x + m, y + m) end
            for dr = 0, b.h - 1 do
                for dc = 0, b.w - 1 do
                    if state.marks[(b.r + dr) .. "," .. (b.c + dc)] then
                        bb:lightenRect(x + dc * cs, y + dr * cs, cs, cs, 0.65)
                    end
                end
            end
        end
    end
    end
    end -- both passes

    -- grid lines: thin inside areas, thick between areas
    for r = 1, p.h do
        for c = 1, p.w do
            local cell = p.cells[r][c]
            local cx, cy = ox + (c - 1) * cs, oy + (r - 1) * cs
            local right = p.cells[r][c + 1]
            local below = p.cells[r + 1] and p.cells[r + 1][c]
            if right then
                local same_big = in_big[r .. "," .. c] and in_big[r .. "," .. c] == in_big[r .. "," .. (c + 1)]
                if right.area ~= cell.area then
                    bb:paintRect(cx + cs - math.floor(self.thick / 2), cy, self.thick, cs, C.COLOR_BLACK)
                elseif not same_big and not (self:isRug(r, c) and self:isRug(r, c + 1)) then
                    bb:paintRect(cx + cs, cy, self.thin, cs, self.vivo and C.Color8(0x44) or C.COLOR_GRAY_9)
                end
            end
            if below then
                local same_big = in_big[r .. "," .. c] and in_big[r .. "," .. c] == in_big[(r + 1) .. "," .. c]
                if below.area ~= cell.area then
                    bb:paintRect(cx, cy + cs - math.floor(self.thick / 2), cs, self.thick, C.COLOR_BLACK)
                elseif not same_big and not (self:isRug(r, c) and self:isRug(r + 1, c)) then
                    bb:paintRect(cx, cy + cs, cs, self.thin, self.vivo and C.Color8(0x44) or C.COLOR_GRAY_9)
                end
            end
        end
    end
    -- fix the little gaps where thick lines cross
    for r = 1, p.h - 1 do
        for c = 1, p.w - 1 do
            local tl, tr = p.cells[r][c].area, p.cells[r][c + 1].area
            local bl, br = p.cells[r + 1][c].area, p.cells[r + 1][c + 1].area
            if tl ~= tr or bl ~= br or tl ~= bl or tr ~= br then
                bb:paintRect(ox + c * cs - math.floor(self.thick / 2), oy + r * cs - math.floor(self.thick / 2),
                    self.thick, self.thick, C.COLOR_BLACK)
            end
        end
    end
    -- windows / doors: draw a white gap with a thin line across thick walls
    for key, kind in pairs(p.windows_h) do
        local r, c = key:match("(%d+),(%d+)")
        r, c = tonumber(r), tonumber(c)
        local wx, wy = ox + (c - 1) * cs, oy + (r - 1) * cs - math.floor(self.thick / 2)
        bb:paintRect(wx + cs * 0.2, wy, cs * 0.6, self.thick, C.COLOR_WHITE)
        if kind == 1 then bb:paintRect(wx + cs * 0.2, wy + math.floor(self.thick / 2), cs * 0.6, 1, C.COLOR_BLACK) end
    end
    for key, kind in pairs(p.windows_v) do
        local r, c = key:match("(%d+),(%d+)")
        r, c = tonumber(r), tonumber(c)
        local wx, wy = ox + (c - 1) * cs - math.floor(self.thick / 2), oy + (r - 1) * cs
        bb:paintRect(wx, wy + cs * 0.2, self.thick, cs * 0.6, C.COLOR_WHITE)
        if kind == 1 then bb:paintRect(wx + math.floor(self.thick / 2), wy + cs * 0.2, 1, cs * 0.6, C.COLOR_BLACK) end
    end
    bb:paintBorder(ox - math.floor(self.thick / 2), oy - math.floor(self.thick / 2),
        self.grid_w + self.thick, self.grid_h + self.thick, self.thick, C.COLOR_BLACK)

    -- room names (on top of everything except placed letters)
    if opts.room_names then
        local pad = math.max(2, math.floor(cs * 0.06))
        for key, info in pairs(self.room_label) do
            local r, c = key:match("(%d+),(%d+)")
            r, c = tonumber(r), tonumber(c)
            local cx, cy = ox + (c - 1) * cs, oy + (r - 1) * cs
            local max_w = info.span * cs - 4 * pad - self.thick
            local lx, ly = cx + pad + math.floor(self.thick / 2), cy + math.floor(self.thick / 2) - 1
            -- full name at the normal size, then smaller, then on two lines,
            -- and only then shortened
            local lines, font
            for _, f in ipairs({ self.f_room, self.f_room_small }) do
                if textWidth(f, info.name, true) <= max_w then lines, font = { info.name }, f break end
            end
            if not lines then
                local a, b = info.name:match("^(.-)%s+(%S+)$")
                if a and textWidth(self.f_room_small, a, true) <= max_w
                        and textWidth(self.f_room_small, b, true) <= max_w then
                    lines, font = { a, b }, self.f_room_small
                end
            end
            if not lines then
                font = self.f_room_small
                lines = { fitText(font, info.name, max_w, true) }
            end
            local h = font.ftsize:getHeightAndAscender()
            for n, text in ipairs(lines) do
                if text ~= "" then
                    local w = textWidth(font, text, true)
                    local lx = math.floor(cx + (info.span * cs - w) / 2)
                    local y = cy + cs - math.floor(self.thick / 2) - (#lines - n + 1) * h + 1
                    -- white on black, like the site's bold outlined room names
                    local padx = math.max(3, math.floor(h * 0.25))
                    bb:paintRect(lx - padx, y, w + 2 * padx, h, C.COLOR_BLACK)
                    drawLeft(bb, font, text, lx, y, C.COLOR_WHITE, true)
                end
            end
        end
    end
end

function Board:onTapBoard(_, ges)
    local r, c = self:cellAt(ges.pos.x, ges.pos.y)
    if r then self.game:onCellTap(r, c) end
    return true
end

function Board:onHoldBoard(_, ges)
    local r, c = self:cellAt(ges.pos.x, ges.pos.y)
    if r then self.game:onCellHold(r, c) end
    return true
end

-- Swipe across cells: mark every cell on the straight line with an X.
function Board:onSwipeBoard(_, ges)
    local r1, c1 = self:cellAt(ges.pos.x, ges.pos.y)
    if not r1 or not ges.end_pos then return true end
    local ex = math.max(self.dimen.x + self.label_w, math.min(ges.end_pos.x, self.dimen.x + self.label_w + self.grid_w - 1))
    local ey = math.max(self.dimen.y + self.label_h, math.min(ges.end_pos.y, self.dimen.y + self.label_h + self.grid_h - 1))
    local r2, c2 = self:cellAt(ex, ey)
    if not r2 then return true end
    local cells = {}
    if math.abs(r2 - r1) >= math.abs(c2 - c1) then
        local step = r2 >= r1 and 1 or -1
        for r = r1, r2, step do table.insert(cells, { r, c1 }) end
    else
        local step = c2 >= c1 and 1 or -1
        for c = c1, c2, step do table.insert(cells, { r1, c }) end
    end
    self.game:onCellsSwipe(cells)
    return true
end

--------------------------------------------------------------------------------
-- Toolbar: a row of icon buttons (no text). Active tools are drawn inverted.
--------------------------------------------------------------------------------

local ImageWidget = require("ui/widget/imagewidget")
local PLUGIN_DIR = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."

local Toolbar = InputContainer:extend{
    width = nil,
    height = nil,
    items = nil, -- { { id=, icon=, callback=, active=function() } }
}

function Toolbar:init()
    local n = #self.items
    self.btn_w = math.floor(self.width / n)
    self.dimen = Geom:new{ x = 0, y = 0, w = self.width, h = self.height }
    local isz = math.floor(self.height * 0.56)
    self.isz = isz
    for _, it in ipairs(self.items) do
        if not it.text then
        it.img = ImageWidget:new{ file = PLUGIN_DIR .. "/toolbar/" .. it.icon .. ".svg",
            width = isz, height = isz, alpha = true, is_icon = true }
        it.img_w = ImageWidget:new{ file = PLUGIN_DIR .. "/toolbar/" .. it.icon .. "-w.svg",
            width = isz, height = isz, alpha = true, is_icon = true }
        end
    end
    local range = function() return self.dimen end
    self.ges_events = {
        TapTool = { GestureRange:new{ ges = "tap", range = range } },
        HoldTool = { GestureRange:new{ ges = "hold", range = range } },
    }
end

function Toolbar:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    bb:paintRect(x, y, self.dimen.w, self.dimen.h, C.COLOR_WHITE)
    local gap = Screen:scaleBySize(3)
    for i, it in ipairs(self.items) do
        local bx = x + (i - 1) * self.btn_w + gap
        local w, h = self.btn_w - 2 * gap, self.dimen.h - 2 * gap
        local active = it.active and it.active()
        local enabled = not it.enabled or it.enabled()
        if active then
            bb:paintRect(bx, y + gap, w, h, C.COLOR_BLACK)
        else
            -- the page button stands out with a heavier frame
            local frame = it.text and Size.border.thick * 2 or Size.border.thin
            bb:paintBorder(bx, y + gap, w, h, frame, enabled and C.COLOR_BLACK or C.COLOR_GRAY_9)
        end
        if it.text then
            local t, ts
            for size = 15, 8, -1 do
                if t then t:free() end
                t = TextWidget:new{ text = it.text(), face = Font:getFace("cfont", size), bold = true }
                ts = t:getSize()
                if ts.w <= w - 4 * Size.border.thick - 2 then break end
            end
            t:paintTo(bb, math.floor(bx + (w - ts.w) / 2), math.floor(y + gap + (h - ts.h) / 2))
            t:free()
        else
            local img = active and it.img_w or it.img
            img:paintTo(bb, math.floor(bx + (w - self.isz) / 2), math.floor(y + gap + (h - self.isz) / 2))
        end
        if not enabled then
            -- grey it out with a light veil
            bb:lightenRect(bx + 2, y + gap + 2, w - 4, h - 4, 0.6)
        end
    end
end

function Toolbar:itemAt(x)
    local i = math.floor((x - self.dimen.x) / self.btn_w) + 1
    return self.items[i]
end

function Toolbar:onTapTool(_, ges)
    local it = self:itemAt(ges.pos.x)
    if it and (not it.enabled or it.enabled()) then it.callback() end
    return true
end

function Toolbar:onHoldTool(_, ges)
    local it = self:itemAt(ges.pos.x)
    if it and it.label then
        UIManager:show(InfoMessage:new{ text = it.label, timeout = 2 })
    end
    return true
end

return {
    Board = Board,
    Toolbar = Toolbar,
}
