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


-----------------------------------------------------------------------------------------------
-- Row click handlers (global for Mudlet callback system)
-----------------------------------------------------------------------------------------------
MedDummyMeter_RowLeftClickHandlers = MedDummyMeter_RowLeftClickHandlers or {}
MedDummyMeter_RowRightClickHandlers = MedDummyMeter_RowRightClickHandlers or {}

function MedDummyMeter_OnRowLeftClick(index)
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
    self.eventHandlers = {}
    self.meter = meter
    self.mode = MODE_OVERALL
    self.modeStack = {}
    self.rows = {}
    self.rowCurrentValues = {}
    self.rowTargetValues = {}
    self.animTimerId = nil
    self.selectedPlayerName = nil
    self.selectedSkill = nil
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

    self:RegisterEvents()

    self:CreateWidgets()
    self:Refresh()

    self.wndMain:show()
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
    self.btnClear:setToolTip("Clear all combat data", 0)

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
        height = "-" .. (kHeaderHeight + kFooterHeight) .. "px",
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
    self.lblMode:setReleaseCallback("MedDummyMeter_OnFooterRelease")
    self.lblTotal:setReleaseCallback("MedDummyMeter_OnFooterRelease")

    self.wndMain:setTitle("Dummy Damage Meter")

    self:UpdatePageControls()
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
    local nTime = log:GetCombatLength()
    if nTotal > 0 then
        self.lblTotal:echo(self.meter:FormatAmountDPS(nTotal, nTime), nil, "r8")
    else
        self.lblTotal:echo("", nil, "r8")
    end

    -- Update encounter name
    self.lblEncounter:echo(log.name or "MedDummyMeter", nil, "l9")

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
    self.lblTotal:echo("", nil, "r8")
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

    local nTime = log:GetCombatLength()
    if nTotal > 0 then
        self.lblTotal:echo(self.meter:FormatAmountDPS(nTotal, nTime), nil, "r8")
    else
        self.lblTotal:echo("", nil, "r8")
    end

    self.lblEncounter:echo(self.selectedPlayerName .. " - Skills", nil, "l9")

    self:BuildGaugeRows(tList, function(index)
        local entry = tList[index]
        if entry and entry.navTarget then
            -- Navigate to round views
            self:PushMode(entry.navTarget)
            self:Refresh()
        elseif entry and entry.skill then
            -- Left click drills into skill detail
            self.selectedSkill = entry.skill
            self:PushMode(MODE_SKILL_DETAIL)
            self:Refresh()
        end
    end)
end


function Window:DisplaySkillDetail()
    if not self.selectedSkill then
        self:PopMode()
        self:Refresh()
        return
    end

    local tList = self.meter:GetSkillDetail(self.selectedSkill, self.selectedPlayerName)

    self.lblMode:echo("Skill Detail", nil, "l8")
    self.lblTotal:echo("", nil, "r8")
    self.lblEncounter:echo(self.selectedSkill.name, nil, "l9")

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

    local log = self.meter:GetLog()
    local nTime = log:GetCombatLength()
    if nTotal > 0 then
        self.lblTotal:echo(self.meter:FormatAmountDPS(nTotal, nTime), nil, "r8")
    else
        self.lblTotal:echo("", nil, "r8")
    end

    self.lblEncounter:echo(self.selectedPlayerName .. " - Rounds", nil, "l9")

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
    self.lblTotal:echo("", nil, "r8")

    local label = self.selectedRoundNum == 0 and "Pre-round" or format("Round %d", self.selectedRoundNum)
    self.lblEncounter:echo(self.selectedPlayerName .. " - " .. label, nil, "l9")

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
    self.lblTotal:echo("", nil, "r8")
    self.lblEncounter:echo(self.selectedPlayerName .. " - Round Stats", nil, "l9")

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
        availHeight = kWindowHeight - kHeaderHeight - kFooterHeight
    end
    return math.max(1, math.floor(availHeight / kRowHeight))
end


function Window:UpdatePagination()
    local total = self.pageData and #self.pageData or 0
    local perPage = self:GetVisibleRowCount()
    self.totalPages = math.max(1, math.ceil(total / perPage))
    self.currentPage = math.max(1, math.min(self.currentPage, self.totalPages))
    self:UpdatePageControls()
end


function Window:UpdatePageControls()
    if not self.lblPage then return end
    if self.totalPages > 1 then
        self.lblPage:echo(format("%d/%d", self.currentPage, self.totalPages), nil, "c8")

        if self.currentPage > 1 then
            self.btnPrev:echo("&lt;", nil, "c8")
            self.btnPrev:disableClickthrough()
        else
            self.btnPrev:echo(" ", nil, "c8")
            self.btnPrev:enableClickthrough()
        end

        if self.currentPage < self.totalPages then
            self.btnNext:echo("&gt;", nil, "c8")
            self.btnNext:disableClickthrough()
        else
            self.btnNext:echo(" ", nil, "c8")
            self.btnNext:enableClickthrough()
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


function Window:RenderGaugeSlice(startIdx, endIdx)
    local tList = self.pageData
    local onClickFn = self.pageClickFn
    local nNeeded = endIdx - startIdx + 1
    local nExisting = #self.rows

    local goBack = function()
        MedDummyMeter.Window:GoBack()
    end

    -- Remove excess rows
    for i = nExisting, nNeeded + 1, -1 do
        self.rows[i]:hide()
        self.rows[i]:delete()
        self.rows[i] = nil
        self.rowCurrentValues[i] = nil
        self.rowTargetValues[i] = nil
        MedDummyMeter_RowLeftClickHandlers[i] = nil
        MedDummyMeter_RowRightClickHandlers[i] = nil
    end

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
        ]], kTextHighlight, entry.name, entry.text or "")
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
    -- Save page state before ClearRows wipes it
    local tList = self.pageData
    local pageType = self.pageType
    self:ClearRows()
    self.pageData = tList
    self.pageType = pageType

    local goBack = function()
        MedDummyMeter.Window:GoBack()
    end

    for row = 1, endIdx - startIdx + 1 do
        local dataIdx = startIdx + row - 1
        local entry = tList[dataIdx]
        local rowName = format("MedDummyMeter_Row_%d", row)
        local bgColor = (row % 2 == 0) and kRowBgDark or kRowBgLight

        local lbl = Geyser.Label:new({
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

        local html = format([[
            <table width="100%%" cellpadding="0" cellspacing="0" style="color: %s; font-size: 9pt;">
            <tr>
                <td style="padding-left: 6px;">%s</td>
                <td align="right" style="padding-right: 6px;">%s</td>
            </tr></table>
        ]], kTextColor, entry.name, entry.text or "")
        lbl:rawEcho(html)

        MedDummyMeter_RowRightClickHandlers[row] = goBack
        lbl:setReleaseCallback("MedDummyMeter_OnRowRightClick", row)

        table.insert(self.rows, lbl)
    end
end


function Window:PagePrev()
    if self.currentPage > 1 then
        self.currentPage = self.currentPage - 1
        self:UpdatePageControls()
        self:RenderCurrentPage()
    end
end


function Window:PageNext()
    if self.currentPage < self.totalPages then
        self.currentPage = self.currentPage + 1
        self:UpdatePageControls()
        self:RenderCurrentPage()
    end
end


-----------------------------------------------------------------------------------------------
-- Gauge Animation
-----------------------------------------------------------------------------------------------
function Window:StartAnimation()
    if self.animTimerId then return end  -- already running
    self.animTimerId = tempTimer(kAnimFrameRate, function()
        MedDummyMeter.Window:AnimationTick()
    end, true) -- repeating
end

function Window:StopAnimation()
    if self.animTimerId then
        killTimer(self.animTimerId)
        self.animTimerId = nil
    end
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
    self.selectedSkill = nil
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
            self.selectedSkill = nil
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
        self.selectedSkill = nil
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


-----------------------------------------------------------------------------------------------
-- Show / Hide / Toggle
-----------------------------------------------------------------------------------------------
function Window:Show()
    if self.wndMain then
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
function MedDummyMeter_OnClear()
    local bAll = (MedDummyMeter.Window.mode == MODE_FIGHT_HISTORY)
    MedDummyMeter:Clear(bAll)
end

function MedDummyMeter_OnReport()
    MedDummyMeter:Report()
end

function MedDummyMeter_OnClose()
    MedDummyMeter.Window:Hide()
end

function MedDummyMeter_OnPagePrev()
    MedDummyMeter.Window:PagePrev()
end

function MedDummyMeter_OnPageNext()
    MedDummyMeter.Window:PageNext()
end

function MedDummyMeter_OnFooterRelease(event)
    if event and event.button == "RightButton" then
        MedDummyMeter.Window:GoBack()
    end
end

function Window.EventHandler(event, ...)
    if event == "sysUninstallPackage" and arg[1] == "MedDummyMeter" then
        -- or MedUI's next reinstall would put the icon back (MedUI removes it now)
        stopNamedEventHandler("MedDummyMeter", "MDMCompanionBar")
        if MedDummyMeter and MedDummyMeter.Window and MedDummyMeter.Window.wndMain then
            MedDummyMeter.Window.wndMain:delete()
        end
    end
end


function Window:RegisterEvents()
    -- Clean up old handlers
    for _, id in ipairs(self.eventHandlers) do
        killAnonymousEventHandler(id)
    end
    self.eventHandlers = {}

    local id = registerAnonymousEventHandler("sysUninstallPackage", "MedDummyMeter.Window.EventHandler")
    
    table.insert(self.eventHandlers, id)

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
    w.wndList:resize("100%", "-" .. (kHeaderHeight + kFooterHeight) .. "px")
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

        layout  = function() stackBoxes(MedDummyMeter.Window) end,

        restore = function()
            local w = MedDummyMeter.Window
            local home = w.wndMain
            if not (home and home.Inside) then return end
            for _, box in ipairs({w.wndHeader, w.wndList, w.wndFooter}) do
                box:changeContainer(home.Inside)
            end
            stackBoxes(w)
            home:show()
        end,
    })
end

registerNamedEventHandler("MedDummyMeter", "MDMMedUIReady", "MedUIMuxReady", MedDummyMeter.registerWithMedUI)
MedDummyMeter.registerWithMedUI()


-----------------------------------------------------------------------------------------------
-- MedUI Companion Bar
-----------------------------------------------------------------------------------------------
-- An icon on MedUI's Companion Bar (the bar at the top of the screen) that
-- opens and closes the meter. Soft dependency like the Muxlet pane above:
-- guarded, and registered again whenever MedUI raises MedUICompanionBarReady.
local function hostedInMux()
    return MedUI and MedUI.Mux and MedUI.Mux.hosted and MedUI.Mux.hosted["meddummymeter"] ~= nil
end

function MedDummyMeter.addToCompanionBar()
    if not (MedUI and MedUI.CompanionBar and MedUI.CompanionBar.register) then return end
    MedUI.CompanionBar.register({
        key     = "meddummymeter",
        name    = "Damage Meter",
        package = "MedDummyMeter",
        icon    = getMudletHomeDir() .. "/MedDummyMeter/icons/meter.png",
        order   = 10,
        toggle  = function()
            if hostedInMux() then
                cecho("\n<DeepSkyBlue>MedDummyMeter: the meter is in a Muxlet pane.\n")
                return
            end
            MedDummyMeter.Window:Toggle()
        end,
        isOpen  = function()
            if hostedInMux() then return true end
            local w = MedDummyMeter.Window and MedDummyMeter.Window.wndMain
            return w ~= nil and not w.hidden and not w.auto_hidden
        end,
    })
end

registerNamedEventHandler("MedDummyMeter", "MDMCompanionBar", "MedUICompanionBarReady", MedDummyMeter.addToCompanionBar)
MedDummyMeter.addToCompanionBar()
