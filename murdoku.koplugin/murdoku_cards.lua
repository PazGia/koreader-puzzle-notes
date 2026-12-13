--[[--
Suspect cards and popups for the game screen:
  * SuspectPanel – paged cards (face, letter badge + name, clue) under the
                   board in portrait and beside it in landscape
  * showSuspectPopup – XRay-style bottom sheet for a held suspect
  * showCellCard  – compact floating card for a held square
--]]

local Blitbuffer = require("ffi/blitbuffer")
local Device = require("device")
local CenterContainer = require("ui/widget/container/centercontainer")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local ImageWidget = require("ui/widget/imagewidget")
local InputContainer = require("ui/widget/container/inputcontainer")
local LineWidget = require("ui/widget/linewidget")
local Size = require("ui/size")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local lfs = require("libs/libkoreader-lfs")
local Faces = require("murdoku_faces")
local Puzzle = require("murdoku_puzzle")
local Parse = require("murdoku_clueparse")
local T = require("murdoku_i18n")
local Screen = Device.screen

local C = Blitbuffer
local PLUGIN_DIR = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."

-- Letter badge: white letter on a black square (outlined when placed).
local function badge(letter, face, inverted, tight)
    local tw = TextWidget:new{ text = letter, face = face, bold = true,
        fgcolor = inverted and C.COLOR_BLACK or C.COLOR_WHITE }
    local hp = tight and Screen:scaleBySize(2) or Size.padding.small
    return FrameContainer:new{
        bordersize = Size.border.thick, color = C.COLOR_BLACK, margin = 0,
        padding = 0, padding_left = hp, padding_right = hp,
        background = inverted and C.COLOR_WHITE or C.COLOR_BLACK,
        tw,
    }
end

-- A person's name with its first letter shown as the badge: "[A]ndy".
-- If the badge letter isn't the name's first letter, badge then full name.
local function nameBadge(s, name_face, inverted, max_w)
    local first = s.name:sub(1, 1)
    if first:upper() == s.letter then
        -- the initial sits in a box exactly one text line tall, so it lines
        -- up with the rest of the name: [A]ndy. Placed people get a grey box.
        local hp = Screen:scaleBySize(2)
        local bdg = FrameContainer:new{
            bordersize = 0, margin = 0, padding = 0, padding_left = hp, padding_right = hp,
            background = inverted and C.COLOR_LIGHT_GRAY or C.COLOR_BLACK,
            TextWidget:new{ text = s.letter, face = name_face, bold = true,
                fgcolor = inverted and C.COLOR_BLACK or C.COLOR_WHITE },
        }
        return HorizontalGroup:new{ align = "center",
            bdg,
            HorizontalSpan:new{ width = Screen:scaleBySize(1) },
            TextWidget:new{ text = s.name:sub(2), face = name_face, bold = true,
                max_width = max_w and (max_w - bdg:getSize().w) or nil },
        }
    end
    local bdg = badge(s.letter, name_face, inverted)
    return HorizontalGroup:new{ align = "center",
        bdg,
        HorizontalSpan:new{ width = Size.padding.small },
        TextWidget:new{ text = s.name, face = name_face, bold = true,
            max_width = max_w and (max_w - bdg:getSize().w - Size.padding.small) or nil },
    }
end

local function faceImage(s, size)
    local fn = Faces.file(s)
    if not fn then return HorizontalSpan:new{ width = size } end
    return ImageWidget:new{ file = fn, width = size, height = size, alpha = true }
end

--------------------------------------------------------------------------------
-- SuspectPanel
--------------------------------------------------------------------------------

-- Card heights: the regular minimum, and the compact cards used instead of
-- paging when everyone doesn't fit.
local MIN_CARD, COMPACT_CARD, COMPACT_MIN = 72, 58, 30
-- from INLINE_FROM people on, compact cards read "Name: clue" in one paragraph;
-- with more than FACES_UP_TO they also drop the face
local INLINE_FROM, FACES_UP_TO = 10, 10
-- with more than PAGE_ABOVE people, show PAGE_SIZE per page
local PAGE_ABOVE, PAGE_SIZE = 13, 11
-- held upright the cards go on pages sooner, which leaves room for the board
local PORTRAIT_PAGE = 10
-- upright, a card only needs room for a short two or three line clue
local PORTRAIT_CARD = 52
local BIG_CASE, BIG_PAGE = 13, 8

-- pages are used above this many suspects, with this many on each
local function pageLimits(n)
    if Screen:getWidth() < Screen:getHeight() then
        -- on the biggest boards the map comes first: a row of cards less
        return PORTRAIT_PAGE, n >= BIG_CASE and BIG_PAGE or PORTRAIT_PAGE
    end
    return PAGE_ABOVE, PAGE_SIZE
end


local function columnsFor(width) return width >= Screen:scaleBySize(500) and 2 or 1 end

--- If regular cards wouldn't all fit in `height`, the height compact cards need
-- to show everyone on one page; nil when regular cards already fit.
local function compactHeight(puzzle, width, height)
    local n, cols = #puzzle.suspects, columnsFor(width)
    local above, size = pageLimits(n)
    if n > above then n = size end
    if n <= math.max(1, math.floor(height / Screen:scaleBySize(MIN_CARD))) * cols then return nil end
    return math.ceil(n / cols) * Screen:scaleBySize(COMPACT_CARD)
end

--- Height the panel wants when it is paged upright (nil otherwise).
local function pagedHeight(puzzle, width)
    if Screen:getWidth() >= Screen:getHeight() or #puzzle.suspects <= 8 then return nil end
    local _, size = pageLimits(#puzzle.suspects)
    local n = math.min(#puzzle.suspects, size)
    return math.ceil(n / columnsFor(width)) * Screen:scaleBySize(PORTRAIT_CARD)
end

local SuspectPanel = InputContainer:extend{
    puzzle = nil,
    game = nil,
    width = nil,
    height = nil,
}

function SuspectPanel:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = self.width, h = self.height }
    self.f_name = Font:getFace("cfont", 13)
    self.f_clue = Font:getFace("cfont", 14)
    self.f_badge = Font:getFace("cfont", 12)
    local n = #self.puzzle.suspects
    self.cols = columnsFor(self.width)
    self.strip_h = 0
    local avail = self.height
    self.compact = compactHeight(self.puzzle, self.width, self.height) ~= nil
    local min_h = Screen:scaleBySize(self.compact and COMPACT_MIN or MIN_CARD)
    self.rows = math.max(1, math.floor(avail / min_h))
    -- don't make more rows than needed
    self.rows = math.min(self.rows, math.ceil(n / self.cols))
    self.per_page = self.rows * self.cols
    self.pages = math.ceil(n / self.per_page)
    if self.pages > 1 then -- leave room for the page arrows
        self.strip_h = Screen:scaleBySize(30)
        avail = self.height - self.strip_h
        self.rows = math.max(1, math.min(self.rows, math.floor(avail / min_h)))
        self.per_page = self.rows * self.cols
        self.pages = math.ceil(n / self.per_page)
    end
    local above, size = pageLimits(n)
    if n > above then
        -- the arrows may live next to the board instead of above the cards
        self.strip_h = self.no_strip and 0 or Screen:scaleBySize(30)
        avail = self.height - self.strip_h
        self.per_page = size
        self.rows = math.ceil(size / self.cols)
        self.pages = math.ceil(n / size)
    end
    self.card_w = math.floor(self.width / self.cols)
    self.card_h = math.min(math.floor(avail / self.rows), Screen:scaleBySize(self.compact and 80 or 130))
    self.page = 1
    local range = function() return self.dimen end
    self.ges_events = {
        TapPanel = { GestureRange:new{ ges = "tap", range = range } },
        HoldPanel = { GestureRange:new{ ges = "hold", range = range } },
        SwipePanel = { GestureRange:new{ ges = "swipe", range = range } },
    }
    self:build()
end

function SuspectPanel:showSuspect(i)
    if not i then return end
    local pg = math.floor((i - 1) / self.per_page) + 1
    if pg ~= self.page then
        self.page = pg
    end
end

function SuspectPanel:build()
    local p, g = self.puzzle, self.game
    local gap = Size.padding.small
    self.cards = {}
    local first = (self.page - 1) * self.per_page + 1
    for i = first, math.min(#p.suspects, first + self.per_page - 1) do
        if self.compact then
            table.insert(self.cards, { i = i, w = self:compactCard(i), female = p.suspects[i].female })
        else
        local s = p.suspects[i]
        local selected = g.selected == i
        local pos = g.state.placed[i]
        local bw = selected and Size.border.thick * 2 or Size.border.thin
        local w, h = self.card_w - 2 * gap, self.card_h - 2 * gap
        local bw_max = Size.border.thick * 2
        local pad = Size.padding.small + (bw_max - bw)
        local inner_h = h - 2 * bw - 2 * pad
        -- left column: face with the letter badge and name under it
        local col_w = self:leftColumnWidth(w)
        local head = nameBadge(s, self.f_name, pos ~= nil, col_w)
        local fsz = math.max(10, math.min(col_w, inner_h - head:getSize().h))
        local left = VerticalGroup:new{ align = "center",
            faceImage(s, fsz),
            head,
        }
        left = CenterContainer:new{ dimen = Geom:new{ w = col_w, h = inner_h }, left }
        local text_w = w - 2 * bw - 2 * pad - col_w - Size.padding.default
        local clue = Puzzle.clueText(s)
        if pos then clue = clue .. string.format(" [R%d\u{00A0}C%d]", pos[1], pos[2]) end
        local body = CenterContainer:new{ dimen = Geom:new{ w = text_w, h = inner_h },
            self:clueWidget(i, clue, text_w, inner_h) }
        local card = FrameContainer:new{
            width = w, height = h, bordersize = bw, padding = pad, margin = 0,
            color = selected and C.COLOR_BLACK or C.COLOR_DARK_GRAY,
            background = C.COLOR_WHITE,
            HorizontalGroup:new{ align = "top",
                left,
                HorizontalSpan:new{ width = Size.padding.default },
                body,
            },
        }
        table.insert(self.cards, { i = i, w = card, female = s.female })
        end
    end
end

-- Compact card. With room: small face, name, clue below. When there are many
-- people: no face, "Name: clue" in one paragraph. The size never changes with
-- the selection (the thick frame is painted around the card in paintTo).
function SuspectPanel:compactCard(i)
    local g = self.game
    local s = self.puzzle.suspects[i]
    local gap = Size.padding.small
    local pos = g.state.placed[i]
    local bw = Size.border.thin
    local w, h = self.card_w - 2 * gap, self.card_h - 2 * gap
    local pad = math.max(0, Size.border.thick - bw)
    local inner_h = h - 2 * bw - 2 * pad
    -- room for the ♀/♂ mark in the top left corner
    local mark_w = Screen:scaleBySize(13)
    local one_line = #self.puzzle.suspects > FACES_UP_TO
    local clue = Puzzle.clueText(s)
    if pos then clue = clue .. string.format(" [R%d\u{00A0}C%d]", pos[1], pos[2]) end
    local row = HorizontalGroup:new{ align = "top", HorizontalSpan:new{ width = mark_w } }
    local n = #self.puzzle.suspects
    local function centred(width, widget)
        return CenterContainer:new{ dimen = Geom:new{ w = width, h = inner_h }, widget }
    end
    local fsz = math.max(10, math.min(inner_h, Screen:scaleBySize(34)))
    if one_line then
        -- one extra space between the ♀/♂ mark and the name
        row[1].width = mark_w + Screen:scaleBySize(4)
        local text_w = w - 2 * bw - 2 * pad - row[1].width
        table.insert(row, centred(text_w, self:clueWidget(i, clue, text_w, inner_h, 13, true)))
    else
        local text_w = w - 2 * bw - 2 * pad - mark_w - fsz - gap
        table.insert(row, centred(fsz, faceImage(s, fsz)))
        table.insert(row, HorizontalSpan:new{ width = gap })
        if n >= INLINE_FROM or (n > 8 and Screen:getWidth() < Screen:getHeight()) then
            table.insert(row, centred(text_w, self:clueWidget(i, clue, text_w, inner_h, 13, true)))
        else
            local head = nameBadge(s, self.f_badge, pos ~= nil, text_w)
            local body = self:clueWidget(i, clue, text_w, inner_h - head:getSize().h, 13)
            if (body.text_size or 13) < 11 then
                -- a long clue would get tiny under the name: run it after the name
                body = self:clueWidget(i, clue, text_w, inner_h, 13, true)
            else
                body = VerticalGroup:new{ align = "left", head, body }
            end
            table.insert(row, centred(text_w, body))
        end
    end
    return FrameContainer:new{
        width = w, height = h, bordersize = bw, padding = pad, margin = 0,
        color = C.COLOR_DARK_GRAY,
        background = C.COLOR_WHITE,
        row,
    }
end

-- Same width for every card's face/name column, so the clues line up.
function SuspectPanel:leftColumnWidth(w)
    if self.col_w then return self.col_w end
    local widest = 0
    for _, s in ipairs(self.puzzle.suspects) do
        local hg = nameBadge(s, self.f_name, false)
        widest = math.max(widest, hg:getSize().w)
        hg:free()
    end
    self.col_w = math.floor(math.min(math.max(widest, Screen:scaleBySize(60)), w * (self.cols == 1 and 0.44 or 0.36)))
    return self.col_w
end

-- Clue with bold keywords, rendered once per suspect and reused.
local CLUE_CSS = [[
@font-face { font-family: 'MurdokuSans'; src: url('fonts/noto/NotoSans-Regular.ttf') }
@font-face { font-family: 'MurdokuSans'; src: url('fonts/noto/NotoSans-Bold.ttf'); font-weight: bold }
@font-face { font-family: 'MurdokuSans'; src: url('fonts/noto/NotoSans-Italic.ttf'); font-style: italic }
@page { margin: 0; }
body { margin: 0; padding: 0; line-height: 1.15; text-align: left; font-family: 'MurdokuSans'; }
p { margin: 0; text-indent: 0; orphans: 1; widows: 1; }
]]

-- The clue at the largest size (up to max_size) at which all of it fits in
-- w x h; the widget is only as tall as its text, so it can be centred.
-- With `named`, the paragraph starts with the suspect's name (boxed initial).
function SuspectPanel:clueWidget(i, clue, w, h, max_size, named)
    max_size = max_size or 14
    local s = self.puzzle.suspects[i]
    local placed = self.game.state.placed[i] ~= nil
    self.clue_cache = self.clue_cache or {}
    local key = table.concat({ i, w, h, max_size, named and tostring(placed) or "", clue }, ":")
    local wd = self.clue_cache[key]
    if wd then return wd end
    local ok, HtmlBoxWidget = pcall(require, "ui/widget/htmlboxwidget")
    if ok then
        for size = max_size, 7, -1 do
            local face = Font:getFace("cfont", size)
            local px = math.floor(face.size)
            local open = "<p>"
            if named then
                -- "Name: clue", with the initial boxed like on the other cards
                local name, initial = s.name, s.name:sub(1, 1)
                local rest = name:sub(2)
                if initial:upper() ~= s.letter then initial, rest = s.letter, " " .. name end
                open = string.format('<p><b><span style="background-color: %s; color: %s">&#8201;%s&#8201;</span>%s:</b> ',
                    placed and "#cccccc" or "#000000", placed and "#000000" or "#ffffff", initial, rest)
            end
            -- lay it out on a tall page first, to measure the real height
            local box = HtmlBoxWidget:new{ dimen = Geom:new{ w = w, h = h * 4 + px * 8 } }
            if not pcall(box.setContent, box, open .. Parse.html(self.puzzle, clue) .. "</p>", CLUE_CSS, px) then break end
            local used = box:getSinglePageHeight() or (h + 1)
            if used <= h or size == 7 then
                box.dimen.h = math.min(h, used + math.floor(px * 0.12))
                wd = box
                wd.text_size = size
                break
            end
            box:free()
        end
    end
    if not wd then
        wd = TextBoxWidget:new{ text = (named and (s.name .. ": ") or "") .. clue, face = Font:getFace("cfont", 10),
            width = w, height = h, height_overflow_show_ellipsis = true }
    end
    self.clue_cache[key] = wd
    return wd
end

function SuspectPanel:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    bb:paintRect(x, y, self.dimen.w, self.dimen.h, C.COLOR_WHITE)
    local gap = Size.padding.small
    if self.pages > 1 and self.strip_h > 0 then -- pager on the right, above the cards
        local pager_w = Screen:scaleBySize(90)
        local t = TextWidget:new{ text = string.format("‹ %d/%d ›", self.page, self.pages),
            face = self.f_name, bold = true }
        local ts = t:getSize()
        bb:paintBorder(x + self.width - pager_w + gap, y + gap, pager_w - 2 * gap, self.strip_h - 2 * gap,
            Size.border.thin, C.COLOR_BLACK)
        t:paintTo(bb, math.floor(x + self.width - pager_w / 2 - ts.w / 2), math.floor(y + (self.strip_h - ts.h) / 2))
        t:free()
    end
    self.rects = {}
    for k, c in ipairs(self.cards) do
        local col = (k - 1) % self.cols
        local row = math.floor((k - 1) / self.cols)
        local cx = x + col * self.card_w + gap
        local cy = y + self.strip_h + row * self.card_h + gap
        c.w:paintTo(bb, cx, cy)
        -- compact cards mark the selection with a frame around the card
        if self.compact and self.game.selected == c.i then
            bb:paintBorder(cx - gap, cy - gap, self.card_w, self.card_h, Size.border.thick * 2, C.COLOR_BLACK)
        end
        -- woman / man mark in the top left corner
        local mark = TextWidget:new{ text = c.female and "♀" or "♂", face = self.f_name, bold = true }
        mark:paintTo(bb, cx + Size.border.thick * 2, cy + Size.border.thick)
        mark:free()
        -- someone already on the board: fade their card (back to normal when taken off)
        if self.game.state.placed[c.i] and self.game.selected ~= c.i then
            bb:lightenRect(cx, cy, self.card_w - 2 * gap, self.card_h - 2 * gap, 0.6)
        end
        self.rects[k] = { i = c.i, x = cx, y = cy, w = self.card_w - 2 * gap, h = self.card_h - 2 * gap }
    end
end

function SuspectPanel:hit(pos)
    for _, r in ipairs(self.rects or {}) do
        if pos.x >= r.x and pos.x < r.x + r.w and pos.y >= r.y and pos.y < r.y + r.h then return r.i end
    end
end

function SuspectPanel:turn(delta)
    local pg = math.max(1, math.min(self.pages, self.page + delta))
    if pg == self.page then
        pg = delta > 0 and 1 or self.pages -- wrap around
    end
    self.page = pg
    self:build()
    UIManager:setDirty(self.game, function() return "ui", self.dimen end)
end

function SuspectPanel:onTapPanel(_, ges)
    local i = self:hit(ges.pos)
    if i then
        self.game:onSuspectTap(i)
    elseif self.pages > 1 and ges.pos.y < self.dimen.y + self.strip_h
            and ges.pos.x > self.dimen.x + self.width - Screen:scaleBySize(90) then
        local mid = self.dimen.x + self.width - Screen:scaleBySize(45)
        self:turn(ges.pos.x < mid and -1 or 1)
    end
    return true
end

function SuspectPanel:onHoldPanel(_, ges)
    local i = self:hit(ges.pos)
    if i then self.game:onSuspectHold(i) end
    return true
end

function SuspectPanel:onSwipePanel(_, ges)
    if self.pages > 1 and (ges.direction == "west" or ges.direction == "east") then
        self:turn(ges.direction == "west" and 1 or -1)
    end
    return true
end

--------------------------------------------------------------------------------
-- Popups: dismissed by a tap (or hold) anywhere.
--------------------------------------------------------------------------------

local Popup = InputContainer:extend{
    content = nil,
    pos_x = 0,
    pos_y = 0,
    on_close = nil,
}

function Popup:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    local sz = self.content:getSize()
    self.region = Geom:new{ x = self.pos_x, y = self.pos_y, w = sz.w, h = sz.h }
    local range = function() return self.dimen end
    self.ges_events = {
        TapClose = { GestureRange:new{ ges = "tap", range = range } },
        HoldClose = { GestureRange:new{ ges = "hold", range = range } },
    }
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
end

function Popup:paintTo(bb)
    self.content:paintTo(bb, self.region.x, self.region.y)
end

function Popup:onShow()
    UIManager:setDirty(self, function() return "ui", self.region end)
end

function Popup:close()
    UIManager:close(self, "ui", self.region)
    if self.on_close then self.on_close() end
    return true
end
-- a popup laid out for the old screen size is useless after a rotation
function Popup:onSetRotationMode() self:close() end
function Popup:onScreenResize() self:close() end
Popup.onTapClose = Popup.close
Popup.onHoldClose = Popup.close
Popup.onClose = Popup.close

local M = { SuspectPanel = SuspectPanel, compactHeight = compactHeight, pagedHeight = pagedHeight }

local function htmlEscape(s)
    return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- the whole general clue, in a box over the screen; any tap closes it
local function showGeneral(label, text, at_y)
    local sw, sh = Screen:getWidth(), Screen:getHeight()
    local pad = Size.padding.large
    local content = FrameContainer:new{
        bordersize = Size.border.thick * 2, padding = pad, margin = 0, background = C.COLOR_WHITE,
        TextBoxWidget:new{ text = label .. text, face = Font:getFace("cfont", 18),
            width = sw - 6 * pad },
    }
    local sz = content:getSize()
    UIManager:show(Popup:new{ content = content, pos_x = math.floor((sw - sz.w) / 2),
        pos_y = math.max(0, math.min(at_y, sh - sz.h - pad)) })
end

--- General clues next to the board: plain text, only the label in bold, at
-- most two lines. A longer one is cut with "…" and a tap shows all of it.
function M.generalWidget(p, label, text, width)
    local f = Font:getFace("cfont", 13)
    local px = math.floor(f.size)
    local ok, HtmlBoxWidget = pcall(require, "ui/widget/htmlboxwidget")
    local css = CLUE_CSS .. "body { text-align: center; }"
    local function layout(html)
        local wd = HtmlBoxWidget:new{ dimen = Geom:new{ w = width, h = px * 40 } }
        if not pcall(wd.setContent, wd, html, css, px) then return nil end
        return wd, wd:getSinglePageHeight() or px * 40
    end
    local function clueLayout(str)
        return layout("<p><b>" .. label .. "</b>" .. htmlEscape(str) .. "</p>")
    end
    local probe, two
    if ok then probe, two = layout("<p><b>Ág</b><br/>Ág</p>") end
    if probe then
        probe:free()
        two = two + 2
        local box, used = clueLayout(text)
        local truncated = box and used > two
        if truncated then
            box:free()
            local words = {}
            for word in text:gmatch("%S+") do table.insert(words, word) end
            local lo, hi = 1, #words -- most words that still fit
            while lo < hi do
                local mid = math.ceil((lo + hi) / 2)
                local try, th = clueLayout(table.concat(words, " ", 1, mid) .. "…")
                if try then try:free() end
                if try and th <= two then lo = mid else hi = mid - 1 end
            end
            box, used = clueLayout((table.concat(words, " ", 1, lo):gsub("[%.,;:]+$", "")) .. "…")
        end
        if box then
            box.dimen.h = used + math.floor(px * 0.15)
            if not truncated then return box end
            local holder = InputContainer:new{ dimen = Geom:new{ w = width, h = box.dimen.h }, box }
            holder.ges_events = {
                TapGeneral = { GestureRange:new{ ges = "tap", range = function() return holder.dimen end } },
            }
            holder.onTapGeneral = function()
                showGeneral(label, text, holder.dimen.y)
                return true
            end
            return holder
        end
    end
    return TextBoxWidget:new{ text = label .. text, face = f, width = width, alignment = "center" }
end

-- Small "‹ 1/2 ›" button, placed by the board.
local Pager = InputContainer:extend{ game = nil }
function Pager:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = Screen:scaleBySize(56), h = Screen:scaleBySize(28) }
    self.face = Font:getFace("cfont", 13)
    self.ges_events = { TapPager = { GestureRange:new{ ges = "tap", range = function() return self.dimen end } } }
end
function Pager:getSize() return self.dimen end
function Pager:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    local panel = self.game.panel
    bb:paintBorder(x, y, self.dimen.w, self.dimen.h, Size.border.thin, C.COLOR_BLACK)
    local t = TextWidget:new{ text = string.format("‹ %d/%d ›", panel.page, panel.pages), face = self.face, bold = true }
    local ts = t:getSize()
    t:paintTo(bb, x + math.floor((self.dimen.w - ts.w) / 2), y + math.floor((self.dimen.h - ts.h) / 2))
    t:free()
end
function Pager:onTapPager(_, ges)
    self.game.panel:turn(ges.pos.x < self.dimen.x + self.dimen.w / 2 and -1 or 1)
    return true
end

--- True when the suspects don't fit on one page.
local function isPaged(puzzle) return #puzzle.suspects > (pageLimits(#puzzle.suspects)) end

M.Pager, M.isPaged = Pager, isPaged

local function popupClue(p, clue, w)
    local f = Font:getFace("cfont", 21)
    local probe = TextBoxWidget:new{ text = clue, face = f, width = w }
    local h = probe:getSize().h + math.floor(f.size * 0.6)
    probe:free()
    local ok, HtmlBoxWidget = pcall(require, "ui/widget/htmlboxwidget")
    if ok then
        local wd = HtmlBoxWidget:new{ dimen = Geom:new{ w = w, h = h } }
        if pcall(wd.setContent, wd, "<p>" .. Parse.html(p, clue) .. "</p>", CLUE_CSS, math.floor(f.size)) then
            return wd
        end
    end
    return TextBoxWidget:new{ text = clue, face = f, width = w }
end

--- XRay-style bottom sheet for a held suspect.
function M.showSuspectPopup(p, i, placed)
    local s = p.suspects[i]
    local sw, sh = Screen:getWidth(), Screen:getHeight()
    local pad = Size.padding.large * 2
    local inner_w = sw - 2 * pad
    local face_sz = math.floor(math.min(sw, sh) * 0.17)
    local text_w = inner_w - face_sz - pad
    local who = T(s.is_victim and "The victim" or (s.female and "Woman" or "Man"))
    local traits = Faces.traits(s)
    table.insert(traits, 1, who)
    local pos = placed[i]
    local lines = VerticalGroup:new{ align = "left",
        nameBadge(s, Font:getFace("cfont", 24), pos ~= nil, text_w),
        TextWidget:new{ text = table.concat(traits, " · ") .. (pos and string.format(T("  ·  placed at R%d C%d"), pos[1], pos[2]) or ""),
            face = Font:getFace("cfont", 16), fgcolor = C.COLOR_DARK_GRAY, max_width = text_w },
        VerticalSpan:new{ width = Size.padding.large },
        popupClue(p, Puzzle.clueText(s), text_w),
    }
    local content = VerticalGroup:new{ align = "left",
        LineWidget:new{ dimen = Geom:new{ w = sw, h = Size.line.thick }, background = C.COLOR_DARK_GRAY },
        FrameContainer:new{
            background = C.COLOR_WHITE, bordersize = 0, width = sw,
            padding = pad, padding_top = Size.padding.large, padding_bottom = pad,
            HorizontalGroup:new{ align = "top",
                FrameContainer:new{ bordersize = Size.border.thick, radius = Size.radius.window, padding = 0,
                    faceImage(s, face_sz) },
                HorizontalSpan:new{ width = pad },
                lines,
            },
        },
    }
    local h = content:getSize().h
    UIManager:show(Popup:new{ content = content, pos_x = 0, pos_y = sh - h })
end

--- Compact floating card for a held square, placed next to it.
-- rect = { x, y, w, h } of the square on screen.
function M.showCellCard(p, r, c, rect, occupant)
    local cell = Puzzle.cell(p, r, c)
    if not cell then return end
    local o = Puzzle.objectInfo(cell.obj)
    local name
    if cell.void then name = T("Not part of the scene")
    elseif o and cell.obj ~= 0 then name = T.object(o.name) end
    if cell.carpet and not cell.void then name = name and (name .. T(" on a carpet")) or T("Carpet") end
    name = name or T("Empty floor")
    local can = cell.void and "" or T(Puzzle.standable(p, r, c) and "You can stand here." or "You can't stand here.")
    local area = cell.void and "" or (Puzzle.roomLabel(p.rooms[cell.area]) .. " · ")
    local isz = Screen:scaleBySize(48)
    local icon
    local fn = PLUGIN_DIR .. "/icons/" .. tostring(cell.obj) .. ".svg"
    if o and cell.obj ~= 0 and lfs.attributes(fn, "mode") == "file" then
        icon = ImageWidget:new{ file = fn, width = isz, height = isz, alpha = true, is_icon = true }
    end
    local texts = VerticalGroup:new{ align = "left",
        TextWidget:new{ text = name, face = Font:getFace("cfont", 22), bold = true },
        TextWidget:new{ text = area .. string.format("R%d C%d", r, c), face = Font:getFace("cfont", 17),
            fgcolor = C.COLOR_DARK_GRAY },
    }
    if can ~= "" then
        table.insert(texts, TextWidget:new{ text = can, face = Font:getFace("cfont", 17), bold = true })
    end
    if occupant then
        table.insert(texts, TextWidget:new{ text = T("Placed here: ") .. occupant.name, face = Font:getFace("cfont", 17) })
    end
    local row = HorizontalGroup:new{ align = "center" }
    if icon then
        table.insert(row, icon)
        table.insert(row, HorizontalSpan:new{ width = Size.padding.large })
    end
    table.insert(row, texts)
    local content = FrameContainer:new{
        bordersize = Size.border.thick, radius = Size.radius.window, padding = Size.padding.large,
        background = C.COLOR_WHITE, row,
    }
    local sz = content:getSize()
    local sw, sh = Screen:getWidth(), Screen:getHeight()
    local x = math.floor(rect.x + rect.w / 2 - sz.w / 2)
    x = math.max(Size.padding.default, math.min(x, sw - sz.w - Size.padding.default))
    local y = rect.y - sz.h - Size.padding.default
    if y < Size.padding.default then y = rect.y + rect.h + Size.padding.default end
    y = math.min(y, sh - sz.h - Size.padding.default)
    UIManager:show(Popup:new{ content = content, pos_x = x, pos_y = y })
end

return M
