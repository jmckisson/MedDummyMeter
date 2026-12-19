-----------------------------------------------------------------------------------------------
-- MedDummyMeter Window - Geyser UI
-----------------------------------------------------------------------------------------------

local format = string.format

local Window = {}
Window.__index = Window

-- Colors
local kHeaderBg = "rgb(30,30,45)"
local kRowBgDark = {start="#191928", stop="#31314e"}
local kRowBgLight = {start="#1e1e32", stop="#393960"}
local kTextColor = "#cccccc"
local kTextHighlight = "#ffffff"
local kTotalColor = "#ffc000"

-- Layout
local kWindowWidth = 350
local kWindowHeight = 300
local kHeaderHeight = 28
local kFooterHeight = 24
local kRowHeight = 22

-- Mode constants
local MODE_OVERALL = "overall"
local MODE_FIGHT_HISTORY = "fight_history"
local MODE_SKILLS = "skills"
local MODE_SKILL_DETAIL = "skill_detail"
local MODE_ROUNDS = "rounds"
local MODE_ROUND_DETAIL = "round_detail"
local MODE_ROUND_STATS = "round_stats"

-- Named handlers and timers belong to this owner (see MedDummyMeter.lua)
local kOwner = "MedDummyMeter"

-- Title bar for the window, as MedUI draws its own: a gradient of the theme
-- accent. This is MedUI's default (Warrior) palette, used when MedUI is not
-- installed or has not loaded its options yet.
local kFallbackTitleStyle = [[
    background-color: qlineargradient(x1:0, y1:0, x2:0, y2:1,
      stop:0 #681313, stop:1 #370a0a);
    border: 1px solid #8b1a1a;
    padding: 1px;]]


-----------------------------------------------------------------------------------------------
-- Helpers
-----------------------------------------------------------------------------------------------

-- Label text is rich text; names from the game go through this so a stray
-- '<' or '&' shows as itself instead of breaking the row.
local function esc(s)
    return (tostring(s or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

-- True while MedUI has the meter in a Muxlet pane (its own window is hidden)
local function hostedInMux()
    return MedUI and MedUI.Mux and MedUI.Mux.hosted and MedUI.Mux.hosted["meddummymeter"] ~= nil
end

local function sayHostedInMux()
    cecho("\n<DeepSkyBlue>MedDummyMeter: the meter is in a Muxlet pane.\n")
end

-- Click callbacks fire for every mouse button
local function notLeftClick(event)
    return event and event.button ~= "LeftButton"
end

-- MedUI's theme can only be read once MedUI has loaded its options
local function meduiThemeReady()
    return MedUI and MedUI.options and MedUI.getTheme and MedUI.applyThemeToAdjContainer and true or false
end


-----------------------------------------------------------------------------------------------
-- Row click handlers (global for Mudlet callback system)
-----------------------------------------------------------------------------------------------
MedDummyMeter_RowLeftClickHandlers = MedDummyMeter_RowLeftClickHandlers or {}
MedDummyMeter_RowRightClickHandlers = MedDummyMeter_RowRightClickHandlers or {}

-- A right-click belongs to the release handler below; drilling in here first
-- would delete the row under it.
function MedDummyMeter_OnRowLeftClick(index, event)
    if notLeftClick(event) then return end
    local handler = MedDummyMeter_RowLeftClickHandlers[index]
    if handler then handler() end
end

function MedDummyMeter_OnRowRightClick(index, event)
    if event and event.button == "RightButton" then
        local handler = MedDummyMeter_RowRightClickHandlers[index]
        if handler then handler() end
    end
end


-----------------------------------------------------------------------------------------------
-- Init
-----------------------------------------------------------------------------------------------
function Window:Init(meter)
    self.meter = meter
    self.mode = MODE_OVERALL
    self.modeStack = {}
    self.rows = {}
    self.rowCurrentValues = {}
    self.rowTargetValues = {}
    self.animating = false
    self.themeAccent = nil
    self.footerTotal = 0
    self.footerTime = nil
    self.rowsPerPage = nil
    self.selectedPlayerName = nil
    self.selectedSkillName = nil
    self.selectedRoundNum = nil
    self.currentPage = 1
    self.totalPages = 1
    self.pageData = nil
    self.pageClickFn = nil
    self.pageType = nil
    -- Destroy previous window if re-initializing
    if self.wndMain then
        self.wndMain:hide()
        self.wndMain = nil
    end

    -- No show() here: the container reloads the open/closed state it was left
    -- in, and with nothing saved yet (a first install) it starts open.
    self:CreateWidgets()
    self:ApplyTheme()
    self:Refresh()
end


-----------------------------------------------------------------------------------------------
-- Widget Creation
-----------------------------------------------------------------------------------------------
function Window:CreateWidgets()
    -- Main container
    self.wndMain = Adjustable.Container:new({
        name = "Dummy Damage Meter",
        x = "50%", y = "20%",
        width = kWindowWidth .. "px",
        height = kWindowHeight .. "px",
        adjLabelstyle = kFallbackTitleStyle,
    })

    -- Header bar
    self.wndHeader = Geyser.HBox:new({
        name = "MedDummyMeter_Header",
        x = 0, y = 0,
        width = "100%",
        height = kHeaderHeight .. "px",
        v_policy = Geyser.Fixed,
    }, self.wndMain)

    -- Encounter name label (stretches)
    self.lblEncounter = Geyser.Label:new({
        name = "MedDummyMeter_Encounter",
        h_stretch_factor = 3.0,
        fgColor = kTextHighlight,
        fontSize = 9,
        message = "MedDummyMeter",
    }, self.wndHeader)
    self.lblEncounter:setStyleSheet(format([[
        background-color: %s;
        border-bottom: 1px solid rgb(60,60,80);
        padding-left: 6px;
    ]], kHeaderBg))
    self.lblEncounter:setAlignment("l")
    self.lblEncounter:echo("MedDummyMeter", nil, "l9")

    -- Timer label
    self.lblTimer = Geyser.Label:new({
        name = "MedDummyMeter_Timer",
        h_stretch_factor = 1.0,
        fgColor = kTextColor,
        fontSize = 9,
    }, self.wndHeader)
    self.lblTimer:setStyleSheet(format([[
        background-color: %s;
        border-bottom: 1px solid rgb(60,60,80);
    ]], kHeaderBg))
    self.lblTimer:echo("0.0s", nil, "c9")

    -- Report button
    self.btnReport = Geyser.Label:new({
        name = "MedDummyMeter_BtnReport",
        h_stretch_factor = 0.4,
        fgColor = kTextColor,
        fontSize = 9,
    }, self.wndHeader)
    self.btnReport:setStyleSheet(format([[
        background-color: %s;
        border-bottom: 1px solid rgb(60,60,80);
        border-left: 1px solid rgb(60,60,80);
    ]], kHeaderBg))
    self.btnReport:echo("Rpt", nil, "c9")
    self.btnReport:setClickCallback("MedDummyMeter_OnReport")
    self.btnReport:setToolTip("Report current encounter to terminal", 0)

    -- Clear button
    self.btnClear = Geyser.Label:new({
        name = "MedDummyMeter_BtnClear",
        h_stretch_factor = 0.4,
        fgColor = kTextColor,
        fontSize = 9,
    }, self.wndHeader)
    self.btnClear:setStyleSheet(format([[
        background-color: %s;
        border-bottom: 1px solid rgb(60,60,80);
        border-left: 1px solid rgb(60,60,80);
    ]], kHeaderBg))
    self.btnClear:echo("Clr", nil, "c9")
    self.btnClear:setClickCallback("MedDummyMeter_OnClear")
    self.btnClear:setToolTip("Clear the fight you are viewing (in Fight History: all fights)", 0)

    -- Close button
    self.btnClose = Geyser.Label:new({
        name = "MedDummyMeter_BtnClose",
        h_stretch_factor = 0.4,
        fgColor = "#ff6666",
        fontSize = 9,
    }, self.wndHeader)
    self.btnClose:setStyleSheet(format([[
        background-color: %s;
        border-bottom: 1px solid rgb(60,60,80);
        border-left: 1px solid rgb(60,60,80);
    ]], kHeaderBg))
    self.btnClose:echo("X", nil, "c9")
    self.btnClose:setClickCallback("MedDummyMeter_OnClose")
    self.btnClose:setToolTip("Close window", 0)

    -- List area (VBox for rows)
    self.wndList = Geyser.VBox:new({
        name = "MedDummyMeter_List",
        x = 0, y = kHeaderHeight .. "px",
        width = "100%",
        height = "-" .. kFooterHeight .. "px",   -- down to the footer
    }, self.wndMain)

    -- Footer bar
    self.wndFooter = Geyser.HBox:new({
        name = "MedDummyMeter_Footer",
        x = 0, y = "-" .. kFooterHeight .. "px",
        width = "100%",
        height = kFooterHeight .. "px",
    }, self.wndMain)

    local footerCSS = format([[
        background-color: %s;
        border-top: 1px solid rgb(60,60,80);
    ]], kHeaderBg)

    local footerBtnCSS = format([[
        background-color: %s;
        border-top: 1px solid rgb(60,60,80);
        border-left: 1px solid rgb(60,60,80);
    ]], kHeaderBg)

    -- Mode label (left side of footer)
    self.lblMode = Geyser.Label:new({
        name = "MedDummyMeter_Mode",
        h_stretch_factor = 2.0,
        fgColor = kTextColor,
        fontSize = 8,
    }, self.wndFooter)
    self.lblMode:setStyleSheet(footerCSS .. "padding-left: 6px;")
    self.lblMode:echo("Damage Done", nil, "l8")
    self.lblMode:setToolTip("Current view, right-click to go back", 0)

    -- Page prev button
    self.btnPrev = Geyser.Label:new({
        name = "MedDummyMeter_BtnPrev",
        h_stretch_factor = 0.3,
        fgColor = kTextColor,
        fontSize = 8,
    }, self.wndFooter)
    self.btnPrev:setStyleSheet(footerBtnCSS)
    self.btnPrev:echo("&lt;", nil, "c8")
    self.btnPrev:setClickCallback("MedDummyMeter_OnPagePrev")
    self.btnPrev:setToolTip("Previous page", 0)

    -- Page indicator
    self.lblPage = Geyser.Label:new({
        name = "MedDummyMeter_Page",
        h_stretch_factor = 0.5,
        fgColor = kTextColor,
        fontSize = 8,
    }, self.wndFooter)
    self.lblPage:setStyleSheet(footerBtnCSS)
    self.lblPage:echo("", nil, "c8")

    -- Page next button
    self.btnNext = Geyser.Label:new({
        name = "MedDummyMeter_BtnNext",
        h_stretch_factor = 0.3,
        fgColor = kTextColor,
        fontSize = 8,
    }, self.wndFooter)
    self.btnNext:setStyleSheet(footerBtnCSS)
    self.btnNext:echo("&gt;", nil, "c8")
    self.btnNext:setClickCallback("MedDummyMeter_OnPageNext")
    self.btnNext:setToolTip("Next page", 0)

    -- Total label (right side of footer)
    self.lblTotal = Geyser.Label:new({
        name = "MedDummyMeter_Total",
        h_stretch_factor = 1.5,
        fgColor = kTotalColor,
        fontSize = 8,
    }, self.wndFooter)
    self.lblTotal:setStyleSheet(footerCSS .. "padding-right: 6px;")
    self.lblTotal:echo("", nil, "r8")

    -- Footer right-click to go back
    for _, lbl in ipairs({self.lblMode, self.btnPrev, self.lblPage, self.btnNext, self.lblTotal}) do
        lbl:setReleaseCallback("MedDummyMeter_OnFooterRelease")
    end

    self.wndMain:setTitle("Dummy Damage Meter")

    self:UpdatePageControls()
end


-----------------------------------------------------------------------------------------------
-- MedUI theme
-----------------------------------------------------------------------------------------------
-- Dresses the window like MedUI's own: the theme's title bar and MedUI's
-- tighter frame. Without MedUI the window keeps the default-theme title bar.
-- MedUI raises no event when its theme changes, so this runs again when MedUI
-- loads and whenever the window is shown; it does nothing if the accent is
-- unchanged.
function Window:ApplyTheme()
    local cont = self.wndMain
    if not cont then return end

    if meduiThemeReady() then
        local accent = MedUI.getTheme().accent
        if accent ~= self.themeAccent then
            self.themeAccent = accent
            MedUI.applyThemeToAdjContainer(cont)
        end
    end

    -- MedUI's lock style sets the frame insets for locked and unlocked
    -- windows alike. It leaves the window locked, and a floating meter has
    -- to stay draggable, so put back whatever lock state it had.
    if MedUI and MedUI.applyMedUILockStyle and not cont._meduiUnlockPatched then
        local wasLocked = cont.locked
        MedUI.applyMedUILockStyle(cont)
        if not wasLocked then
            cont:unlockContainer()
        end
    end
end


-----------------------------------------------------------------------------------------------
-- Display Refresh
-----------------------------------------------------------------------------------------------
function Window:Refresh()
    if not self.wndMain then return end

    if self.mode == MODE_OVERALL then
        self:DisplayOverall()
    elseif self.mode == MODE_FIGHT_HISTORY then
        self:DisplayFightHistory()
    elseif self.mode == MODE_SKILLS then
        self:DisplaySkills()
    elseif self.mode == MODE_SKILL_DETAIL then
        self:DisplaySkillDetail()
    elseif self.mode == MODE_ROUNDS then
        self:DisplayRounds()
    elseif self.mode == MODE_ROUND_DETAIL then
        self:DisplayRoundDetail()
    elseif self.mode == MODE_ROUND_STATS then
        self:DisplayRoundStats()
    else
        self:DisplayOverall()
    end

    self:UpdateTimer()
end


function Window:DisplayOverall()
    local tList, nTotal = self.meter:GetOverallList()

    self.lblMode:echo("Damage Done", nil, "l8")

    local log = self.meter:GetLog()
    self:SetTotal(nTotal)

    -- Update encounter name
    self.lblEncounter:echo(esc(log.name or "MedDummyMeter"), nil, "l9")

    self:BuildGaugeRows(tList, function(index)
        -- Left click drills into this player's skill breakdown
        local entry = tList[index]
        if entry and entry.playerName then
            self.selectedPlayerName = entry.playerName
            self:PushMode(MODE_SKILLS)
            self:Refresh()
        end
    end)
end


function Window:DisplayFightHistory()
    local tList, nFights = self.meter:GetFightListEntries()

    self.lblMode:echo(format("Fights (%d)", nFights), nil, "l8")
    self:SetTotal(0)
    self.lblEncounter:echo("Fight History", nil, "l9")

    if #tList == 0 then
        self:ClearRows()
        self:UpdatePagination()
        return
    end

    self:BuildGaugeRows(tList, function(index)
        local entry = tList[index]
        if entry and entry.log then
            self.meter:SetViewedLog(entry.log)
            self:PopMode()
            self:Refresh()
        end
    end)
end


function Window:DisplaySkills()
    if not self.selectedPlayerName then
        self:PopMode()
        self:Refresh()
        return
    end

    local tList, nTotal = self.meter:GetSkillBreakdown(self.selectedPlayerName)

    -- Add round navigation entries at the end
    local log = self.meter:GetLog()
    if log.totalRounds > 0 then
        table.insert(tList, {
            name = ">> Per-Round Breakdown",
            amount = 0,
            progress = 0,
            color = {start="#64648c", stop="#64648c"},
            text = format("%d rounds", log.totalRounds),
            navTarget = MODE_ROUNDS,
        })
        table.insert(tList, {
            name = ">> Round Statistics",
            amount = 0,
            progress = 0,
            color = {start="#64648c", stop="#64648c"},
            text = "",
            navTarget = MODE_ROUND_STATS,
        })
    end

    self.lblMode:echo("Skill Breakdown", nil, "l8")

    local player = log.players[self.selectedPlayerName]
    self:SetTotal(nTotal, player and player:GetActiveTime())

    self.lblEncounter:echo(esc(self.selectedPlayerName .. " - Skills"), nil, "l9")

    self:BuildGaugeRows(tList, function(index)
        local entry = tList[index]
        if entry and entry.navTarget then
            -- Navigate to round views
            self:PushMode(entry.navTarget)
            self:Refresh()
        elseif entry and entry.skill then
            -- Left click drills into skill detail
            self.selectedSkillName = entry.skill.name
            self:PushMode(MODE_SKILL_DETAIL)
            self:Refresh()
        end
    end)
end


function Window:DisplaySkillDetail()
    if not self.selectedSkillName then
        self:PopMode()
        self:Refresh()
        return
    end

    local tList = self.meter:GetSkillDetail(self.selectedPlayerName, self.selectedSkillName)

    self.lblMode:echo("Skill Detail", nil, "l8")
    self:SetTotal(0)
    self.lblEncounter:echo(esc(self.selectedSkillName), nil, "l9")

    self:BuildStatRows(tList)
end


function Window:DisplayRounds()
    if not self.selectedPlayerName then
        self:PopMode()
        self:Refresh()
        return
    end

    local tList, nTotal = self.meter:GetRoundBreakdown(self.selectedPlayerName)

    self.lblMode:echo("Per-Round", nil, "l8")

    local player = self.meter:GetLog().players[self.selectedPlayerName]
    self:SetTotal(nTotal, player and player:GetActiveTime())

    self.lblEncounter:echo(esc(self.selectedPlayerName .. " - Rounds"), nil, "l9")

    self:BuildGaugeRows(tList, function(index)
        local entry = tList[index]
        if entry then
            self.selectedRoundNum = entry.roundNum
            self:PushMode(MODE_ROUND_DETAIL)
            self:Refresh()
        end
    end)
end


function Window:DisplayRoundDetail()
    if not self.selectedPlayerName or not self.selectedRoundNum then
        self:PopMode()
        self:Refresh()
        return
    end

    local tList = self.meter:GetRoundDetail(self.selectedPlayerName, self.selectedRoundNum)

    self.lblMode:echo("Round Detail", nil, "l8")
    self:SetTotal(0)

    local label = self.selectedRoundNum == 0 and "Pre-round" or format("Round %d", self.selectedRoundNum)
    self.lblEncounter:echo(esc(self.selectedPlayerName .. " - " .. label), nil, "l9")

    self:BuildStatRows(tList)
end


function Window:DisplayRoundStats()
    if not self.selectedPlayerName then
        self:PopMode()
        self:Refresh()
        return
    end

    local tList = self.meter:GetRoundStats(self.selectedPlayerName)

    self.lblMode:echo("Round Stats", nil, "l8")
    self:SetTotal(0)
    self.lblEncounter:echo(esc(self.selectedPlayerName .. " - Round Stats"), nil, "l9")

    self:BuildStatRows(tList)
end


-----------------------------------------------------------------------------------------------
-- Row Building
-----------------------------------------------------------------------------------------------

-- Animation constants
local kLerpSpeed = 5        -- higher = snappier (units per second)
local kLerpEpsilon = 0.5    -- stop animating when within this distance
local kAnimFrameRate = 0.033 -- ~30 fps

function Window:ClearRows()
    self:StopAnimation()
    for _, row in ipairs(self.rows) do
        row:hide()
        row:delete()
    end
    self.rows = {}
    self.rowCurrentValues = {}
    self.rowTargetValues = {}
    MedDummyMeter_RowLeftClickHandlers = {}
    MedDummyMeter_RowRightClickHandlers = {}
    self.pageData = nil
    self.pageClickFn = nil
    self.pageType = nil
end


function Window:BuildGaugeRows(tList, onClickFn)
    self.pageData = tList
    self.pageClickFn = onClickFn
    self.pageType = "gauge"
    self:UpdatePagination()
    self:RenderCurrentPage()
end


function Window:BuildStatRows(tList)
    self.pageData = tList
    self.pageClickFn = nil
    self.pageType = "stat"
    self:UpdatePagination()
    self:RenderCurrentPage()
end


-----------------------------------------------------------------------------------------------
-- Pagination
-----------------------------------------------------------------------------------------------
function Window:GetVisibleRowCount()
    local availHeight = self.wndList:get_height()
    if availHeight <= 0 then
        -- minimized: keep the rows as they were for when it is restored
        if self.rowsPerPage then return self.rowsPerPage end
        availHeight = kWindowHeight - kHeaderHeight - kFooterHeight
    end
    return math.max(1, math.floor(availHeight / kRowHeight))
end


function Window:UpdatePagination()
    local total = self.pageData and #self.pageData or 0
    local perPage = self:GetVisibleRowCount()
    self.rowsPerPage = perPage
    self.totalPages = math.max(1, math.ceil(total / perPage))
    self.currentPage = math.max(1, math.min(self.currentPage, self.totalPages))
    self:UpdatePageControls()
end


-- Called whenever the window or its Muxlet pane changes size; redraws only if
-- a different number of rows fits now.
function Window:OnResize()
    if self.wndMain and self.rowsPerPage and self:GetVisibleRowCount() ~= self.rowsPerPage then
        self:Refresh()
    end
end


function Window:UpdatePageControls()
    if not self.lblPage then return end
    if self.totalPages > 1 then
        self.lblPage:echo(format("%d/%d", self.currentPage, self.totalPages), nil, "c8")

        if self.currentPage > 1 then
            self.btnPrev:echo("&lt;", nil, "c8")
        else
            self.btnPrev:echo(" ", nil, "c8")
        end

        if self.currentPage < self.totalPages then
            self.btnNext:echo("&gt;", nil, "c8")
        else
            self.btnNext:echo(" ", nil, "c8")
        end
    else
        self.lblPage:echo("", nil, "c8")
        self.btnPrev:echo("", nil, "c8")
        self.btnNext:echo("", nil, "c8")
    end
end


function Window:RenderCurrentPage()
    if not self.pageData then return end

    local perPage = self:GetVisibleRowCount()
    local startIdx = (self.currentPage - 1) * perPage + 1
    local endIdx = math.min(startIdx + perPage - 1, #self.pageData)

    if self.pageType == "gauge" then
        self:RenderGaugeSlice(startIdx, endIdx)
    else
        self:RenderStatSlice(startIdx, endIdx)
    end
end


-- Rows are reused from one refresh to the next, as replacing them on every hit
-- flickers and loses a click in progress. Every change of view goes through
-- ClearRows, so gauges and stat labels never mix.
function Window:TrimRows(nNeeded)
    for i = #self.rows, math.max(0, nNeeded) + 1, -1 do
        self.rows[i]:hide()
        self.rows[i]:delete()
        self.rows[i] = nil
        self.rowCurrentValues[i] = nil
        self.rowTargetValues[i] = nil
        MedDummyMeter_RowLeftClickHandlers[i] = nil
        MedDummyMeter_RowRightClickHandlers[i] = nil
    end
end


function Window:RenderGaugeSlice(startIdx, endIdx)
    local tList = self.pageData
    local onClickFn = self.pageClickFn
    local nNeeded = endIdx - startIdx + 1

    local goBack = function()
        MedDummyMeter.Window:GoBack()
    end

    self:TrimRows(nNeeded)

    for row = 1, nNeeded do
        local dataIdx = startIdx + row - 1
        local entry = tList[dataIdx]
        local rowName = format("MedDummyMeter_Row_%d", row)
        local color = entry.color or MedDummyMeter.kColorDefault
        local bgColor = (row % 2 == 0) and kRowBgDark or kRowBgLight
        local pct = entry.progress * 100

        local gauge = self.rows[row]

        if not gauge then
            gauge = Geyser.Gauge:new({
                name = rowName,
                x = 0, y = 0,
                width = "100%",
                height = kRowHeight .. "px",
                v_policy = Geyser.Fixed,
            }, self.wndList)

            gauge:setValue(0)   -- grows from empty; a new gauge starts out full
            self.rows[row] = gauge
            self.rowCurrentValues[row] = 0
        end

        local frontCSS = format([[
            background-color: QLinearGradient( x1: 0, y1: 0, x2: 0, y2: 1, stop: 0 %s, stop: 1 %s);
            border: none;
        ]], color.start, color.stop)

        local backCSS = format([[
            background-color: QLinearGradient( x1: 0, y1: 0, x2: 0, y2: 1, stop: 0 %s, stop: 1 %s);
            border: none;
        ]], bgColor.start, bgColor.stop)

        local textCSS = [[
            background-color: transparent;
            border: none;
            background-color: rgba(0,0,0,80);
        ]]

        gauge:setStyleSheet(frontCSS, backCSS, textCSS)

        self.rowTargetValues[row] = pct

        local html = format([[
            <table width="100%%" cellpadding="0" cellspacing="0" style="color: %s; font-size: 9pt;">
            <tr>
                <td style="padding-left: 6px;">%s</td>
                <td align="right" style="padding-right: 6px;">%s</td>
            </tr></table>
        ]], kTextHighlight, esc(entry.name), esc(entry.text))
        gauge.text:rawEcho(html)

        if onClickFn then
            MedDummyMeter_RowLeftClickHandlers[row] = function()
                onClickFn(dataIdx)
            end
        end
        MedDummyMeter_RowRightClickHandlers[row] = goBack

        gauge.text:setClickCallback("MedDummyMeter_OnRowLeftClick", row)
        gauge.text:setReleaseCallback("MedDummyMeter_OnRowRightClick", row)
    end

    self:StartAnimation()
end


function Window:RenderStatSlice(startIdx, endIdx)
    local tList = self.pageData
    local nNeeded = endIdx - startIdx + 1

    local goBack = function()
        MedDummyMeter.Window:GoBack()
    end

    self:TrimRows(nNeeded)

    for row = 1, nNeeded do
        local dataIdx = startIdx + row - 1
        local entry = tList[dataIdx]
        local rowName = format("MedDummyMeter_Row_%d", row)
        local bgColor = (row % 2 == 0) and kRowBgDark or kRowBgLight

        local lbl = self.rows[row]
        if not lbl then
            lbl = Geyser.Label:new({
                name = rowName,
                x = 0, y = 0,
                width = "100%",
                height = kRowHeight .. "px",
                v_policy = Geyser.Fixed,
                fgColor = kTextColor,
                fontSize = 9,
            }, self.wndList)

            lbl:setStyleSheet(format([[
                background-color: %s;
                border: none;
            ]], bgColor.start))
            lbl:setReleaseCallback("MedDummyMeter_OnRowRightClick", row)
            self.rows[row] = lbl
        end

        local html = format([[
            <table width="100%%" cellpadding="0" cellspacing="0" style="color: %s; font-size: 9pt;">
            <tr>
                <td style="padding-left: 6px;">%s</td>
                <td align="right" style="padding-right: 6px;">%s</td>
            </tr></table>
        ]], kTextColor, esc(entry.name), esc(entry.text))
        lbl:rawEcho(html)

        MedDummyMeter_RowRightClickHandlers[row] = goBack
    end
end


function Window:PagePrev()
    if self.currentPage > 1 then
        self.currentPage = self.currentPage - 1
        self:UpdatePagination()
        self:RenderCurrentPage()
    end
end


function Window:PageNext()
    if self.currentPage < self.totalPages then
        self.currentPage = self.currentPage + 1
        self:UpdatePagination()
        self:RenderCurrentPage()
    end
end


-----------------------------------------------------------------------------------------------
-- Gauge Animation
-----------------------------------------------------------------------------------------------
function Window:StartAnimation()
    if self.animating then return end
    self.animating = true
    registerNamedTimer(kOwner, "MDMAnimate", kAnimFrameRate, function()
        MedDummyMeter.Window:AnimationTick()
    end, true) -- repeating
end

-- Deletes the timer even when this table didn't start it: after a reload the
-- previous load's timer is still ticking against the new window.
function Window:StopAnimation()
    self.animating = false
    deleteNamedTimer(kOwner, "MDMAnimate")
end

function Window:AnimationTick()
    local allSettled = true
    local dt = kAnimFrameRate

    for i, gauge in ipairs(self.rows) do
        local current = self.rowCurrentValues[i] or 0
        local target = self.rowTargetValues[i] or 0
        local diff = target - current

        if math.abs(diff) > kLerpEpsilon then
            current = current + diff * kLerpSpeed * dt
            allSettled = false
        else
            current = target
        end

        self.rowCurrentValues[i] = current
        gauge:setValue(math.floor(current + 0.5))
    end

    if allSettled then
        self:StopAnimation()
    end
end


-----------------------------------------------------------------------------------------------
-- Mode Navigation
-----------------------------------------------------------------------------------------------
function Window:PushMode(newMode)
    table.insert(self.modeStack, self.mode)
    self.mode = newMode
    self.currentPage = 1
    self:ClearRows()
end


-- Right-click / back gesture. From MODE_OVERALL this pushes up to fight history;
-- from anywhere else it pops back through the mode stack.
function Window:GoBack()
    if self.mode == MODE_OVERALL then
        self:PushMode(MODE_FIGHT_HISTORY)
    else
        self:PopMode()
    end
    self:Refresh()
end


function Window:ResetToOverall()
    self:ClearRows()
    self.mode = MODE_OVERALL
    self.modeStack = {}
    self.selectedPlayerName = nil
    self.selectedSkillName = nil
    self.selectedRoundNum = nil
    self.currentPage = 1
end


function Window:PopMode()
    self:ClearRows()
    self.currentPage = 1
    if #self.modeStack > 0 then
        local prevMode = table.remove(self.modeStack)
        -- Clear selection state for the mode we're leaving
        if self.mode == MODE_SKILL_DETAIL then
            self.selectedSkillName = nil
        elseif self.mode == MODE_SKILLS then
            self.selectedPlayerName = nil
        elseif self.mode == MODE_ROUND_DETAIL then
            self.selectedRoundNum = nil
        elseif self.mode == MODE_ROUNDS or self.mode == MODE_ROUND_STATS then
            -- selectedPlayerName stays, we go back to skills
        end
        self.mode = prevMode
    else
        self.mode = MODE_OVERALL
        self.selectedPlayerName = nil
        self.selectedSkillName = nil
        self.selectedRoundNum = nil
    end
end


-----------------------------------------------------------------------------------------------
-- Timer
-----------------------------------------------------------------------------------------------
function Window:UpdateTimer()
    if not self.wndMain then return end

    local log = self.meter:GetLog()
    if log and log.start > 0 then
        self.lblTimer:echo(log:GetTimeString(), nil, "c9")
    else
        self.lblTimer:echo("0.0s", nil, "c9")
    end
end


-- Damage total shown in the footer with its DPS; 0 leaves the footer blank.
-- nTime is a single player's active time (first hit to latest), which that
-- player's rows and reports use too. Without it, DPS covers the whole fight.
function Window:SetTotal(nTotal, nTime)
    self.footerTotal = nTotal
    self.footerTime = nTime
    self:UpdateTotal()
end


-- Group DPS falls as a live fight runs on, so this is redrawn along with the
-- clock and not only when a hit lands.
function Window:UpdateTotal()
    if not self.wndMain then return end

    local log = self.meter:GetLog()
    if log and self.footerTotal > 0 then
        local nTime = self.footerTime or log:GetCombatLength()
        self.lblTotal:echo(self.meter:FormatAmountDPS(self.footerTotal, nTime), nil, "r8")
    else
        self.lblTotal:echo("", nil, "r8")
    end
end


-- The live fight's row in the history shows its length, so keep that moving
-- too. Once a second is enough, as it redraws the whole list.
function Window:UpdateHistory()
    if self.mode ~= MODE_FIGHT_HISTORY then return end
    local now = os.time()
    if now ~= self.historyDrawnAt then
        self.historyDrawnAt = now
        self:Refresh()
    end
end


-----------------------------------------------------------------------------------------------
-- Show / Hide / Toggle
-----------------------------------------------------------------------------------------------
function Window:Show()
    if self.wndMain then
        self:ApplyTheme()
        self.wndMain:show()
        self:Refresh()
    end
end

function Window:Hide()
    if self.wndMain then
        self:StopAnimation()
        self.wndMain:hide()
    end
end

function Window:Toggle()
    -- In a Muxlet pane the window's own frame is empty; showing it would
    -- only put a blank box on screen.
    if hostedInMux() then
        sayHostedInMux()
        return
    end
    if self.wndMain then
        if self.wndMain.hidden then
            self:Show()
        else
            self:Hide()
        end
    end
end


-----------------------------------------------------------------------------------------------
-- Global Button Callbacks
-----------------------------------------------------------------------------------------------
function MedDummyMeter_OnClear(event)
    if notLeftClick(event) then return end
    local bAll = (MedDummyMeter.Window.mode == MODE_FIGHT_HISTORY)
    MedDummyMeter:Clear(bAll)
end

function MedDummyMeter_OnReport(event)
    if notLeftClick(event) then return end
    MedDummyMeter:Report()
end

function MedDummyMeter_OnClose(event)
    if notLeftClick(event) then return end
    -- the pane holds the meter, so there is no window to close
    if hostedInMux() then
        sayHostedInMux()
        return
    end
    MedDummyMeter.Window:Hide()
end

function MedDummyMeter_OnPagePrev(event)
    if notLeftClick(event) then return end
    MedDummyMeter.Window:PagePrev()
end

function MedDummyMeter_OnPageNext(event)
    if notLeftClick(event) then return end
    MedDummyMeter.Window:PageNext()
end

function MedDummyMeter_OnFooterRelease(event)
    if event and event.button == "RightButton" then
        MedDummyMeter.Window:GoBack()
    end
end

-----------------------------------------------------------------------------------------------
-- Attach to module
-----------------------------------------------------------------------------------------------
MedDummyMeter.Window = setmetatable({}, Window)


-----------------------------------------------------------------------------------------------
-- MedUI / Muxlet integration
-----------------------------------------------------------------------------------------------
-- Contribute the damage-meter window as a Muxlet pane content type via MedUI's
-- bridge. Embeds the three child boxes (header/list/footer) and hides the
-- floating wndMain while hosted; re-stacks them with their original geometry on
-- restore. MedUI is a soft dependency: guard every call, and re-register on
-- MedUIMuxReady (idempotent) so every load order and MedUI reload is covered.
local function stackBoxes(w)
    w.wndHeader:move(0, 0)
    w.wndHeader:resize("100%", kHeaderHeight .. "px")
    w.wndList:move(0, kHeaderHeight .. "px")
    w.wndList:resize("100%", "-" .. kFooterHeight .. "px")
    w.wndFooter:move(0, "-" .. kFooterHeight .. "px")
    w.wndFooter:resize("100%", kFooterHeight .. "px")
end

function MedDummyMeter.registerWithMedUI()
    if not (MedUI and MedUI.Mux and MedUI.Mux.registerExternal) then return end
    MedUI.Mux.registerExternal({
        key         = "meddummymeter",
        contentId   = "meddummymeter",
        name        = "Damage Meter",
        description = "MedDummyMeter combat damage meter",
        package     = "MedDummyMeter",

        ready   = function()
            local w = MedDummyMeter.Window
            return (w and w.wndMain and w.wndHeader and w.wndList and w.wndFooter) and true or false
        end,
        widgets = function()
            local w = MedDummyMeter.Window
            return {w.wndHeader, w.wndList, w.wndFooter}
        end,
        home    = function() return MedDummyMeter.Window.wndMain end,

        layout  = function()
            stackBoxes(MedDummyMeter.Window)
            MedDummyMeter.Window:OnResize()
        end,
        resize  = function() MedDummyMeter.Window:OnResize() end,

        restore = function()
            local w = MedDummyMeter.Window
            local home = w.wndMain
            if not (home and home.Inside) then return end
            for _, box in ipairs({w.wndHeader, w.wndList, w.wndFooter}) do
                box:changeContainer(home.Inside)
            end
            stackBoxes(w)
            home:show()
            w:OnResize()
        end,
    })
end

registerNamedEventHandler(kOwner, "MDMResize", "AdjustableContainerReposition", function(_, name)
    local win = MedDummyMeter.Window
    if win and win.wndMain and name == win.wndMain.name then win:OnResize() end
end)

registerNamedEventHandler(kOwner, "MDMMedUIReady", "MedUIMuxReady", MedDummyMeter.registerWithMedUI)
MedDummyMeter.registerWithMedUI()

-- MedUI raises MedUIReady once it has loaded its options (and so its theme)
registerNamedEventHandler(kOwner, "MDMMedUITheme", "MedUIReady", function()
    if MedDummyMeter.Window then MedDummyMeter.Window:ApplyTheme() end
end)


-----------------------------------------------------------------------------------------------
-- MedUI Companion Bar
-----------------------------------------------------------------------------------------------
-- An icon on MedUI's Companion Bar (the bar at the top of the screen) that
-- opens and closes the meter. Soft dependency like the Muxlet pane above:
-- guarded, and registered again whenever MedUI raises MedUICompanionBarReady.
function MedDummyMeter.addToCompanionBar()
    if not (MedUI and MedUI.CompanionBar and MedUI.CompanionBar.register) then return end
    MedUI.CompanionBar.register({
        key     = "meddummymeter",
        name    = "Damage Meter",
        package = "MedDummyMeter",
        icon    = getMudletHomeDir() .. "/MedDummyMeter/icons/meter.png",
        order   = 10,
        toggle  = function() MedDummyMeter.Window:Toggle() end,
        isOpen  = function()
            if hostedInMux() then return true end
            local w = MedDummyMeter.Window and MedDummyMeter.Window.wndMain
            return w ~= nil and not w.hidden and not w.auto_hidden
        end,
    })
end

registerNamedEventHandler(kOwner, "MDMCompanionBar", "MedUICompanionBarReady", MedDummyMeter.addToCompanionBar)
MedDummyMeter.addToCompanionBar()
