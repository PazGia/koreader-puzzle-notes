--[[--
The Murdoku game screen.

Finger-friendly controls (no stylus needed), matching murdoku.com:
  * Tap a suspect to select them (tap again to deselect).
  * With a suspect selected: tap a square to toggle a note, hold a square to
    place them there (their row and column get X marks, and the selection
    is cleared).
  * With nobody selected: tap a square to toggle an X; tap a placed person
    to select them.
  * Toolbar: X (mark mode), eraser, undo, hint, check, menu.
  * Swipe across squares to X out a whole line at once.
  * Hold a square (with nobody selected) or a suspect for details.
--]]

local Blitbuffer = require("ffi/blitbuffer")
local ButtonDialog = require("ui/widget/buttondialog")
local ButtonTable = require("ui/widget/buttontable")
local ConfirmBox = require("ui/widget/confirmbox")
local Device = require("device")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Event = require("ui/event")
local Geom = require("ui/geometry")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local GestureRange = require("ui/gesturerange")
local CenterContainer = require("ui/widget/container/centercontainer")
local InfoMessage = require("ui/widget/infomessage")
local InputContainer = require("ui/widget/container/inputcontainer")
local Size = require("ui/size")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextViewer = require("ui/widget/textviewer")
local OverlapGroup = require("ui/widget/overlapgroup")
local TextWidget = require("ui/widget/textwidget")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Puzzle = require("murdoku_puzzle")
local Store = require("murdoku_store")
local Log = require("murdoku_log")
local Widgets = require("murdoku_board")
local Html = require("murdoku_html")
local Cards = require("murdoku_cards")
local Parse = require("murdoku_clueparse")
local T = require("murdoku_i18n")
local Screen = Device.screen


local function deepcopy(t)
    if type(t) ~= "table" then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = deepcopy(v) end
    return o
end

local function fmtTime(secs)
    secs = math.floor(secs or 0)
    local h = math.floor(secs / 3600)
    local m = math.floor(secs % 3600 / 60)
    local s = secs % 60
    if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
    return string.format("%d:%02d", m, s)
end

local GC_PAUSE = 110

local Game = InputContainer:extend{
    puzzle = nil,
    entry = nil,      -- catalogue entry (title, difficulty...)
    on_close = nil,
    covers_fullscreen = true,
}

function Game:init()
    local p = self.puzzle
    self.dimen = Geom:new{ x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    self.options = {
        room_names = Store.getOption("room_names", true),
        highlight = Store.getOption("highlight", true),
        textures = Store.getOption("textures", true),
        auto_cross = Store.getOption("auto_cross", true),
        warn_conflicts = Store.getOption("warn_conflicts", false),
    }
    local saved = Store.loadState(p.id)
    self.state = {
        placed = {}, marks = {}, notes = {}, history = {},
        solved = false, elapsed = 0, hints_shown = 0,
    }
    if type(saved) == "table" then
        for k, v in pairs(saved) do self.state[k] = v end
        -- LuaSettings may turn integer keys into strings; normalise.
        local placed = {}
        for k, v in pairs(self.state.placed or {}) do placed[tonumber(k)] = v end
        self.state.placed = placed
        local notes = {}
        for k, set in pairs(self.state.notes or {}) do
            notes[k] = {}
            for i, on in pairs(set) do notes[k][tonumber(i)] = on end
        end
        self.state.notes = notes
    end
    -- state.done keeps the list tick even when the board is cleared again.
    self:markDone()
    if self.state.solved and not Store.getOption("show_answers", false) then
        self.state = { placed = {}, marks = {}, notes = {}, history = {},
            solved = false, elapsed = 0, hints_shown = 0, done = self.state.done }
        -- don't overwrite the saved answer unless something gets played
        self.untouched_replay = true
    end
    self.state.history = self.state.history or {}
    self.tool = nil      -- nil | "mark" | "erase"
    self.selected = nil
    self.started_at = Game.now()
    self:updateConflicts()

    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
    end
    self:buildLayout()
end

function Game:buildLayout()
    local p = self.puzzle
    local sw, sh = Screen:getWidth(), Screen:getHeight()
    local margin = Size.padding.default

    local diff = self.entry and self.entry.difficulty and T(Store.DIFFICULTY_LABEL[self.entry.difficulty])
    -- one-line header: difficulty on the left, title and clock centred
    local level = diff and TextWidget:new{ text = diff, face = Font:getFace("cfont", 14) }
    self.title_bar = TitleBar:new{
        width = sw,
        fullscreen = true,
        title = self:titleText(),
        -- keep the title clear of the label (the close button side already reserves some room)
        title_h_padding = level and math.max(Size.padding.large,
            level:getSize().w + 2 * Size.padding.large - Screen:scaleBySize(34)) or nil,
        title_shrink_font_to_fit = true,
        title_face = Font:getFace("smalltfont", 19),
        title_top_padding = Screen:scaleBySize(6),
        bottom_v_padding = Screen:scaleBySize(6),
        with_bottom_line = true,
        close_callback = function() self:onClose() end,
    }

    self.landscape = sw > sh
    self.built_w, self.built_h = sw, sh
    self.dimen = Geom:new{ x = 0, y = 0, w = sw, h = sh }
    self.clue_face = Font:getFace("cfont", 19)
    local line_h = self.clue_face.ftsize:getHeightAndAscender()
    local header = self.title_bar
    if level then
        local size = self.title_bar:getSize()
        level.overlap_offset = { Size.padding.large, math.floor((size.h - level:getSize().h) / 2) }
        header = OverlapGroup:new{
            dimen = Geom:new{ w = sw, h = self.title_bar:getHeight() },
            self.title_bar,
            level,
        }
    end
    local body_h = sh - self.title_bar:getHeight() - margin

    local paged = Cards.isPaged(p)
    local function makeToolbar(width)
        local function toolActive(t) return function() return self.tool == t end end
        local bar = {
            width = width,
            height = Screen:scaleBySize(40),
            items = {
                { id = "mark", icon = "x", label = T("X: each tap crosses a square out (or back in)."),
                  active = toolActive("mark"), callback = function() self:setTool("mark") end },
                { id = "erase", icon = "eraser", label = T("Eraser: each tap clears a square."),
                  active = toolActive("erase"), callback = function() self:setTool("erase") end },
                { id = "undo", icon = "undo-2", label = T("Undo"), callback = function() self:undo() end },
                { id = "hint", icon = "lightbulb", label = T("Hint"),
                  enabled = function() return #p.hints > 0 end, callback = function() self:showHint() end },
                { id = "check", icon = "check", label = T("Check"), callback = function() self:check() end },
                { id = "menu", icon = "menu", label = T("Menu"), callback = function() self:showMenu() end },
            },
        }
        if paged then -- the page button: always in the same place
            table.insert(bar.items, 1, { id = "page", label = T("Next page"),
                text = function() return string.format("%d/%d ›", self.panel.page, self.panel.pages) end,
                callback = function() self.panel:turn(1) end })
        end
        return Widgets.Toolbar:new(bar)
    end

    -- General clues (only some cases have them) get a box above the board.
    local general = Puzzle.generalClues(p)
    local function generalBox(width)
        if not general or #general == 0 then return nil, 0 end
        local text = table.concat(general, " ")
        local box = Cards.generalWidget(p, T("General: "), text, width)
        return box, box:getSize().h + Size.padding.large
    end

    -- The board and the general clue sit right against each other: the clue
    -- goes under the board in portrait and above it in landscape.
    local function stacked(box, board_area, box_below)
        local group = VerticalGroup:new{ align = "center" }
        table.insert(group, board_area)
        if box then
            -- a bit of air between the map and a clue under it
            local gap = VerticalSpan:new{ width = box_below and Size.padding.large or Size.padding.small }
            if box_below then
                table.insert(group, gap)
                table.insert(group, box)
            else
                table.insert(group, 1, gap)
                table.insert(group, 1, box)
            end
        end
        return group
    end

    local content
    if not self.landscape then
        -- Portrait: board, general clue under it, suspect cards, toolbar.
        local w = sw - 2 * margin
        self.button_table = makeToolbar(w)
        local tb_h = self.button_table:getSize().h
        local general_box, general_h = generalBox(w)
        local room = body_h - tb_h - general_h
        local below = general_box and Size.padding.small or margin
        local gaps = 2 * margin + below
        local board_max = math.floor(room * 0.6)
        local wanted = Cards.pagedHeight(p, w)
        if wanted then
            -- the board takes all the cards don't need
            board_max = math.max(math.floor(room * 0.48), room - wanted - gaps)
        else
            local need = Cards.compactHeight(p, w, room - board_max - gaps)
            if need then
                board_max = math.min(board_max, math.max(math.floor(room * 0.48), room - need - gaps))
            end
        end
        self.board = Widgets.Board:new{ puzzle = p, game = self, width = w, height = board_max }
        local board_h = self.board.dimen.h
        local panel_h = room - board_h - gaps
        self.panel = Cards.SuspectPanel:new{ puzzle = p, game = self, width = w, height = panel_h }
        content = VerticalGroup:new{
            align = "center",
            VerticalSpan:new{ width = margin },
            stacked(general_box, CenterContainer:new{ dimen = Geom:new{ w = sw, h = board_h }, self.board }, true),
            VerticalSpan:new{ width = below },
            self.panel,
            VerticalSpan:new{ width = margin },
            self.button_table,
        }
    else
        -- Landscape: general clue under the board; cards and toolbar on the right.
        local panel_min = math.max(math.floor(sw * 0.32), Screen:scaleBySize(240))
        if Cards.compactHeight(p, panel_min, body_h - Screen:scaleBySize(40) - margin) then
            panel_min = math.max(math.floor(sw * 0.38), panel_min)
        end
        local general_box, general_h = generalBox(math.min(sw - panel_min - 3 * margin,
            body_h - margin - Screen:scaleBySize(40)))
        local board_h = body_h - margin - general_h
        -- a square board stopped by the width leaves a gap below: give it
        -- that width, as long as the cards stay readable
        local spare = board_h - (sw - panel_min - 3 * margin)
        if spare > 0 then
            panel_min = math.max(math.floor(sw * 0.33), panel_min - spare)
        end
        self.board = Widgets.Board:new{ puzzle = p, game = self,
            width = sw - panel_min - 3 * margin, height = board_h }
        local left_w = math.max(self.board.dimen.w, general_box and general_box:getSize().w or 0)
        local panel_w = sw - left_w - 3 * margin
        self.button_table = makeToolbar(panel_w)
        local panel_h = body_h - self.button_table:getSize().h - 2 * margin
        self.panel = Cards.SuspectPanel:new{ puzzle = p, game = self, width = panel_w, height = panel_h }
        content = HorizontalGroup:new{
            align = "top",
            HorizontalSpan:new{ width = margin },
            VerticalGroup:new{
                VerticalSpan:new{ width = margin },
                stacked(general_box, CenterContainer:new{
                    dimen = Geom:new{ w = left_w, h = general_box and self.board.dimen.h or board_h }, self.board }, true),
            },
            HorizontalSpan:new{ width = margin },
            VerticalGroup:new{
                align = "left",
                VerticalSpan:new{ width = margin },
                self.panel,
                VerticalSpan:new{ width = margin },
                self.button_table,
            },
        }
    end
    self:updateClue()

    self[1] = FrameContainer:new{
        width = sw,
        height = sh,
        padding = 0,
        margin = 0,
        bordersize = 0,
        background = Blitbuffer.COLOR_WHITE,
        VerticalGroup:new{
            align = "left",
            header,
            content,
        },
    }
end

-- Re-layout if the screen was rotated while we were open.
function Game:paintTo(bb, x, y)
    if Screen:getWidth() ~= self.built_w or Screen:getHeight() ~= self.built_h then
        self:buildLayout()
    end
    InputContainer.paintTo(self, bb, x, y)
end

-- Rotation requested while the game is the top widget (e.g. by the
-- accelerometer): let the main UI rotate so everything underneath re-lays out
-- too, then rebuild ourselves.
function Game:onSetRotationMode(mode)
    if mode == nil or mode == Screen:getRotationMode() then return true end
    if self.ui then
        self.ui:handleEvent(Event:new("SetRotationMode", mode))
    else
        Screen:setRotationMode(mode)
    end
    self:buildLayout()
    UIManager:setDirty("all", "full")
    return true
end

function Game:onScreenResize()
    self:buildLayout()
    UIManager:setDirty(self, "full")
    return false
end

function Game:rotate()
    local rota = Screen:getRotationMode()
    -- portrait modes are even, landscape odd
    local target = (rota % 2 == 0) and ((rota + 1) % 4) or ((rota + 3) % 4)
    self:onSetRotationMode(target)
end

function Game:titleText()
    local t = (self.state.elapsed or 0) + (self.runningSpan and self:runningSpan() or 0)
    return string.format("%s   %s", self.puzzle.title, fmtTime(t))
end

function Game:updateTitle()
    if self.title_bar then self.title_bar:setTitle(self:titleText(), true) end
end

function Game:setTool(tool)
    if self.tool == tool then tool = nil end
    self.tool = tool
    if tool then self.selected = nil end
    self:updateHighlight()
    self:updateClue()
    self:refresh()
end

function Game:updateClue()
    if self.panel then
        self.panel:showSuspect(self.selected)
        self.panel:build()
    end
end

function Game:refresh()
    UIManager:setDirty(self, function() return "ui", self.dimen end)
end

-- State changes ---------------------------------------------------------------

-- Undo history: unlimited, and saved with the case. Each entry is the list of
-- {field, key, old_value} changes one action made, so it stays small.
function Game:change(field, key, value)
    local t = self.state[field]
    local old = t[key]
    if old == value then return end
    table.insert(self.tx, { field, key, deepcopy(old) })
    t[key] = value
end

-- Run fn as a single undoable action.
function Game:action(fn)
    self.tx = {}
    fn()
    if #self.tx > 0 then table.insert(self.state.history, self.tx) end
    self.tx = nil
    self:afterChange()
end

function Game:undo()
    if self.state.solved then
        UIManager:show(InfoMessage:new{ text = T("This case is closed. Use Restart case to play it again."), timeout = 2 })
        return
    end
    local h = table.remove(self.state.history)
    if not h then
        UIManager:show(InfoMessage:new{ text = T("Nothing to undo."), timeout = 1 })
        return
    end
    for i = #h, 1, -1 do
        local field, key, old = h[i][1], h[i][2], h[i][3]
        self.state[field][key] = old
    end
    self:afterChange()
end

function Game:updateConflicts()
    self.conflicts = Puzzle.conflicts(self.puzzle, self.state.placed)
end

function Game:occupantAt(r, c)
    for i, pos in pairs(self.state.placed) do
        if pos[1] == r and pos[2] == c then return i end
    end
end

function Game:afterChange()
    self.wrong_cells = nil
    self:updateConflicts()
    self:save()
    self:updateHighlight()
    self:updateClue()
    self:updateTitle()
    self:refresh()
end

function Game:onSuspectTap(i)
    Log.add("toque sospechoso %d", i)
    if self.selected == i then
        self.selected = nil
    else
        self.selected = i
        self.tool = nil
    end
    self:updateHighlight()
    self:updateClue()
    self:refresh()
end

function Game:onSuspectHold(i)
    Cards.showSuspectPopup(self.puzzle, i, self.state.placed)
end

function Game:select(i)
    self.selected = i
    self:updateHighlight()
    self:updateClue()
    self:refresh()
end

-- Clear a square: the person on it, its X and its notes (one undo step).
function Game:erase(r, c)
    local k = r .. "," .. c
    local who = self:occupantAt(r, c)
    if not who and not self.state.marks[k] and not self.state.notes[k] then return end
    self:action(function()
        if who then self:clearAutoMarks(who); self:change("placed", who, nil) end
        self:change("marks", k, nil)
        self:change("notes", k, nil)
    end)
end

function Game:toggleMark(r, c)
    local k = r .. "," .. c
    if self:occupantAt(r, c) or not Puzzle.standable(self.puzzle, r, c) then return end
    self:action(function() self:change("marks", k, not self.state.marks[k] or nil) end)
end

function Game:toggleNote(i, r, c)
    local k = r .. "," .. c
    local notes = deepcopy(self.state.notes[k] or {})
    notes[i] = not notes[i] or nil
    if next(notes) == nil then notes = nil end
    self:action(function() self:change("notes", k, notes) end)
end

-- Remove the automatic X marks a placed person put on their row and column,
-- keeping hand-made X marks and squares still crossed by someone else.
function Game:clearAutoMarks(i)
    local pos = self.state.placed[i]
    if not pos then return end
    local p, r, c = self.puzzle, pos[1], pos[2]
    local function covered(rr, cc)
        for j, q in pairs(self.state.placed) do
            if j ~= i and (q[1] == rr or q[2] == cc) then return true end
        end
    end
    local function un(rr, cc)
        local k = rr .. "," .. cc
        if self.state.marks[k] == "auto" and not covered(rr, cc) then self:change("marks", k, nil) end
    end
    for cc = 1, p.w do un(r, cc) end
    for rr = 1, p.h do un(rr, c) end
end

-- Place suspect i on (r, c). The rest of their row and column get real X
-- marks (undoable along with the placement). The selection is cleared.
function Game:place(i, r, c)
    local p = self.puzzle
    local k = r .. "," .. c
    local who = self:occupantAt(r, c)
    self.selected = nil
    if who == i then
        -- holding your own square again takes the person back off the board
        self:action(function() self:clearAutoMarks(i); self:change("placed", i, nil) end)
        return
    end
    self:action(function()
        if who then self:clearAutoMarks(who); self:change("placed", who, nil) end
        self:clearAutoMarks(i)
        self:change("placed", i, { r, c })
        self:change("marks", k, nil)
        self:change("notes", k, nil)
        local function cross(rr, cc)
            if not self.options.auto_cross then return end
            local mk = rr .. "," .. cc
            if (rr ~= r or cc ~= c) and Puzzle.standable(p, rr, cc) and not self:occupantAt(rr, cc)
                    and not self.state.marks[mk] then
                self:change("marks", mk, "auto")
            end
        end
        for cc = 1, p.w do cross(r, cc) end
        for rr = 1, p.h do cross(rr, c) end
    end)
end

function Game:onCellTap(r, c)
    Log.add("toque casilla %d,%d", r, c)
    if self.state.solved then return end
    local p = self.puzzle
    if p.cells[r][c].void then return end
    local who = self:occupantAt(r, c)

    if self.tool == "erase" then return self:erase(r, c) end
    if self.tool == "mark" then return self:toggleMark(r, c) end

    if who then
        -- tapping someone on the board selects them (hold elsewhere to move)
        self:select(self.selected ~= who and who or nil)
        return
    end
    if not Puzzle.standable(p, r, c) then
        UIManager:show(InfoMessage:new{ text = T("You can't stand here."), timeout = 1 })
        return
    end
    if self.selected then
        self:toggleNote(self.selected, r, c)
    else
        self:toggleMark(r, c)
    end
end

function Game:onCellHold(r, c)
    Log.add("mantener casilla %d,%d", r, c)
    local p = self.puzzle
    if self.selected and not self.state.solved and not self.tool
            and Puzzle.standable(p, r, c) then
        return self:place(self.selected, r, c)
    end
    self:showCellCard(r, c)
end

function Game:showCellCard(r, c)
    local x, y = self.board:cellRect(r, c)
    local who = self:occupantAt(r, c)
    Cards.showCellCard(self.puzzle, r, c, { x = x, y = y, w = self.board.cell, h = self.board.cell },
        who and self.puzzle.suspects[who])
end

-- Squares the selected suspect's clue refers to (an option, on by default).
function Game:updateHighlight()
    self.highlight = nil
    if self.options.highlight and self.selected and not self.state.solved then
        local ok, set = pcall(Parse.cells, self.puzzle, self.selected, self.state.placed)
        if ok then self.highlight = set end
    end
end

function Game:onCellsSwipe(cells)
    if self.state.solved then return end
    local p = self.puzzle
    -- if every empty square on the line is already crossed, uncross them instead
    local all_marked = true
    for _, rc in ipairs(cells) do
        local k = rc[1] .. "," .. rc[2]
        if Puzzle.standable(p, rc[1], rc[2]) and not self:occupantAt(rc[1], rc[2]) and not self.state.marks[k] then
            all_marked = false
        end
    end
    self:action(function()
        for _, rc in ipairs(cells) do
            local k = rc[1] .. "," .. rc[2]
            if Puzzle.standable(p, rc[1], rc[2]) and not self:occupantAt(rc[1], rc[2]) then
                self:change("marks", k, (not all_marked) or nil)
            end
        end
    end)
end

-- Checking --------------------------------------------------------------------

function Game:check()
    Log.add("verificar")
    local p = self.puzzle
    if not p.has_solution then
        UIManager:show(InfoMessage:new{ text = T("This case has no solution data, so it can't be checked.") })
        return
    end
    local res = Puzzle.check(p, self.state.placed)
    if res.solved then
        if not self.state.solved then
            self:bankTime()
            self.state.solved = true
            -- a clean final board: no notes, no X marks
            self.state.marks = {}
            self.state.notes = {}
            self.selected = nil
            self.tool = nil
            self.highlight = nil
            self:save()
        end
        self:updateTitle()
        self:updateClue()
        self:refresh()
        local m = p.murderer and p.suspects[p.murderer]
        local v = p.suspects[p.victim]
        UIManager:show(InfoMessage:new{
            text = string.format(T("Case closed!\n\n%s was alone with %s.\n%s is the murderer!\n\nTime: %s"),
                m and m.name or "?", v.name, m and m.name or "?", fmtTime(self.state.elapsed)),
        })
        return
    end
    local conflicts = 0
    for _ in pairs(self.conflicts) do conflicts = conflicts + 1 end
    if res.placed == 0 then
        UIManager:show(InfoMessage:new{ text = T("Place some suspects first."), timeout = 2 })
        return
    end
    self.wrong_cells = {}
    for _, i in ipairs(res.wrong) do
        local pos = self.state.placed[i]
        self.wrong_cells[pos[1] .. "," .. pos[2]] = true
    end
    self:refresh()
    local msg
    if #res.wrong == 0 then
        msg = string.format(T("So far so good: all %d placed suspects are in the right spot."), res.placed)
    else
        if T.es() then
            msg = string.format("%d de %d sospechosos colocados %s mal (marcados con !).",
                #res.wrong, res.placed, #res.wrong == 1 and "está" or "están")
        else
            msg = string.format("%d of %d placed suspects %s in the wrong spot (marked with !).",
                #res.wrong, res.placed, #res.wrong == 1 and "is" or "are")
        end
    end
    if conflicts > 0 and self.options.warn_conflicts then
        msg = msg .. T("\n\nSome suspects share a row or column.")
    end
    UIManager:show(InfoMessage:new{ text = msg })
end

-- Menu ------------------------------------------------------------------------

function Game:showHint()
    Log.add("pista")
    local p = self.puzzle
    if #p.hints == 0 then
        UIManager:show(InfoMessage:new{ text = T("This case has no hints.") })
        return
    end
    local function show()
        local n = math.min(self.state.hints_shown, #p.hints)
        local parts = {}
        for i = 1, n do table.insert(parts, string.format(T("Hint %d/%d\n%s"), i, #p.hints, p.hints[i])) end
        UIManager:show(TextViewer:new{
            title = T("Hints"),
            text = table.concat(parts, "\n\n"),
        })
    end
    if self.state.hints_shown >= #p.hints then
        show()
        return
    end
    UIManager:show(ConfirmBox:new{
        text = string.format(T("Reveal hint %d of %d?"), self.state.hints_shown + 1, #p.hints),
        ok_text = T("Reveal"),
        ok_callback = function()
            self.state.hints_shown = self.state.hints_shown + 1
            self:save()
            show()
        end,
    })
end

function Game:showQuickTips()
    UIManager:show(InfoMessage:new{
        text = T.es() and ("Consejos rápidos\n\n"
            .. "• Tocá un sospechoso y después tocá casillas para anotar dónde podría estar.\n"
            .. "• Mantené presionada una casilla para colocar ahí al sospechoso elegido.\n"
            .. "• Sin nadie elegido, un toque tacha la casilla.\n"
            .. "• Las casillas oscuras son obstáculos: ahí no puede estar nadie.\n"
            .. "• Mantené presionada una casilla o un sospechoso para ver los detalles.\n\n"
            .. "Reglas completas: Menú › Cómo jugar.") or ("Quick tips\n\n"
            .. "• Tap a suspect, then tap squares to note where they might be.\n"
            .. "• Hold a square to place the selected suspect there.\n"
            .. "• With nobody selected, a tap crosses a square out.\n"
            .. "• Dark squares are obstacles: nobody can stand there.\n"
            .. "• Hold a square or a suspect for details.\n\n"
            .. "Full rules: Menu › How to play."),
    })
end

function Game:showMenu()
    Log.add("menu del caso")
    local p = self.puzzle
    local dialog
    local function close() UIManager:close(dialog) end
    local function toggle(name)
        self.options[name] = not self.options[name]
        Store.setOption(name, self.options[name])
        close()
        self:refresh()
    end
    dialog = ButtonDialog:new{
        title = p.title,
        buttons = {
            { { text = string.format(T("Hint (%d/%d)"), math.min(self.state.hints_shown, #p.hints), #p.hints),
                enabled = #p.hints > 0,
                callback = function() close(); self:showHint() end } },
            { { text = T("How to play"), callback = function()
                    close()
                    Html.show(T("How to play"), T.es() and T.HOW_TO_PLAY_ES or Html.HOW_TO_PLAY)
                end },
              { text = string.format(T("Time: %s"), fmtTime((self.state.elapsed or 0) + self:runningSpan())),
                enabled = false } },
            { { text = (self.options.highlight and "☑" or "☐") .. " " .. T("Highlight clue squares"),
                callback = function() toggle("highlight"); self:updateHighlight(); self:refresh() end },
              { text = (self.options.room_names and "☑" or "☐") .. " " .. T("Show area names"),
                callback = function() toggle("room_names") end } },
            { { text = (self.options.textures and "☑" or "☐") .. " " .. T("Room floor patterns"),
                callback = function() toggle("textures") end },
              { text = T("Quick tips"), callback = function() close(); self:showQuickTips() end } },
            { { text = (self.options.auto_cross and "☑" or "☐") .. " " .. T("Auto X on row and column"),
                callback = function() toggle("auto_cross") end },
              { text = (self.options.warn_conflicts and "☑" or "☐") .. " " .. T("Warn on shared row"),
                callback = function() toggle("warn_conflicts") end } },
            { { text = T("Clear X marks & notes"), callback = function()
                    close()
                    self:action(function()
                        for k in pairs(deepcopy(self.state.marks)) do self:change("marks", k, nil) end
                        for k in pairs(deepcopy(self.state.notes)) do self:change("notes", k, nil) end
                    end)
                end },
              { text = T("Restart case"), callback = function()
                    close()
                    UIManager:show(ConfirmBox:new{
                        text = T("Clear the whole board and start this case again?"),
                        ok_text = T("Restart"),
                        ok_callback = function()
                            self:markDone()
                            self.state = { placed = {}, marks = {}, notes = {}, history = {},
                                solved = false, elapsed = 0, hints_shown = 0, done = self.state.done }
                            self.untouched_replay = nil
                            self.started_at = Game.now()
                            self.selected = nil
                            self.tool = nil
                            self:afterChange()
                        end,
                    })
                end } },
            { { text = T("Reveal solution"), enabled = p.has_solution, callback = function()
                    close()
                    UIManager:show(ConfirmBox:new{
                        text = T("Show the full solution? This fills in the board."),
                        ok_text = T("Reveal"),
                        ok_callback = function()
                            self.state.revealed = true
                            self:action(function()
                                for i, s in ipairs(p.suspects) do self:change("placed", i, { s.sol[1], s.sol[2] }) end
                            end)
                        end,
                    })
                end },
              { text = T("Rotate screen"), callback = function() close(); self:rotate() end } },
            { { text = T("Back to cases"), callback = function() close(); self:onClose() end } },
        },
    }
    UIManager:show(dialog)
end

-- Lifecycle -------------------------------------------------------------------

-- The clock only counts time spent playing. It runs on the monotonic clock,
-- which stops while the Kindle sleeps (wall-clock time kept counting if a
-- Suspend event went astray). Each stretch without a tap is also capped, so
-- a game left open on the screen doesn't run up the time.
local MAX_SPAN = 300
local ok_time, ktime = pcall(require, "ui/time")

local function now()
    if ok_time and ktime and ktime.monotonic then return ktime.to_s(ktime.monotonic()) end
    return os.time()
end
Game.now = now

function Game:runningSpan()
    if self.state.solved or self.paused then return 0 end
    local d = now() - (self.started_at or now())
    if d < 0 then return 0 end
    return math.floor(math.min(d, MAX_SPAN))
end

function Game:bankTime()
    self.state.elapsed = (self.state.elapsed or 0) + self:runningSpan()
    self.started_at = now()
end

function Game:markDone()
    if not self.state.solved or self.state.done == "solved" then return end
    self.state.done = self.state.revealed and "revealed" or "solved"
end

function Game:save()
    if self.untouched_replay then
        local s = self.state
        if not (s.solved or next(s.placed) or next(s.marks) or next(s.notes)) then return end
        self.untouched_replay = nil
    end
    self:markDone()
    self:bankTime()
    local s = deepcopy(self.state)
    -- string keys survive serialisation reliably
    local placed = {}
    for i, pos in pairs(s.placed) do placed[tostring(i)] = pos end
    s.placed = placed
    s.updated = os.time()
    Store.saveState(self.puzzle.id, s)
end

function Game:onClose()
    self:save()
    UIManager:close(self, "full")
    if self.on_close then self.on_close() end
    return true
end

function Game:onSuspend()
    Log.add("la Kindle se duerme")
    self:save()
    self.paused = true
end

function Game:onResume()
    self.paused = false
    self.started_at = now()
end

function Game:onCloseWidget()
    if self.gc_pause then
        collectgarbage("setpause", self.gc_pause)
        self.gc_pause = nil
    end
    -- the rendered clues hold memory outside Lua: give it back right away
    for _, widget in pairs(self.panel and self.panel.clue_cache or {}) do
        if widget.free then pcall(widget.free, widget) end
    end
    if self.panel then self.panel.clue_cache = nil end
    UIManager:setDirty(nil, "full")
end

function Game:onShow()
    -- The Kindle has very little free memory: while playing, start cleaning up
    -- as soon as Lua grows a bit (by default it waits until it doubles).
    if not self.gc_pause then
        self.gc_pause = collectgarbage("setpause", GC_PAUSE)
    end
    UIManager:setDirty(self, "full")
    if not Store.getOption("seen_quick_tips", false) then
        Store.setOption("seen_quick_tips", true)
        UIManager:nextTick(function() self:showQuickTips() end)
    end
end

return Game
