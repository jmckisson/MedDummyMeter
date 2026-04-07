-----------------------------------------------------------------------------------------------
-- MedDummyMeter Window - Geyser UI
-----------------------------------------------------------------------------------------------

local format = string.format

local Window = {}
Window.__index = Window

-- Colors
local kHeaderBg = "rgb(30,30,45)"
local kRowBgDark = "rgb(25,25,40)"
local kRowBgLight = "rgb(30,30,50)"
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
    -- Destroy previous window if re-initializing
    if self.wndMain then
        self.wndMain:hide()
        self.wndMain = nil
    end

    self:CreateWidgets()
    self:Refresh()

    self.wndMain:show()
end


-----------------------------------------------------------------------------------------------
-- Widget Creation
-----------------------------------------------------------------------------------------------
function Window:CreateWidgets()
    -- Main container
    self.wndMain = Geyser.UserWindow:new({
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

    -- Mode label (left side of footer)
    self.lblMode = Geyser.Label:new({
        name = "MedDummyMeter_Mode",
        h_stretch_factor = 2.0,
        fgColor = kTextColor,
        fontSize = 8,
    }, self.wndFooter)
    self.lblMode:setStyleSheet(format([[
        background-color: %s;
        border-top: 1px solid rgb(60,60,80);
        padding-left: 6px;
    ]], kHeaderBg))
    self.lblMode:echo("Damage Done", nil, "l8")

    -- Total label (right side of footer)
    self.lblTotal = Geyser.Label:new({
        name = "MedDummyMeter_Total",
        h_stretch_factor = 1.5,
        fgColor = kTotalColor,
        fontSize = 8,
    }, self.wndFooter)
    self.lblTotal:setStyleSheet(format([[
        background-color: %s;
        border-top: 1px solid rgb(60,60,80);
        padding-right: 6px;
    ]], kHeaderBg))
    self.lblTotal:echo("", nil, "r8")

    -- Footer right-click to go back
    self.lblMode:setReleaseCallback("MedDummyMeter_OnFooterRelease")
    self.lblTotal:setReleaseCallback("MedDummyMeter_OnFooterRelease")
end


-----------------------------------------------------------------------------------------------
-- Display Refresh
-----------------------------------------------------------------------------------------------
function Window:Refresh()
    if not self.wndMain then return end

    if self.mode == MODE_OVERALL then
        self:DisplayOverall()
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
            color = {100, 100, 140},
            text = format("%d rounds", log.totalRounds),
            navTarget = MODE_ROUNDS,
        })
        table.insert(tList, {
            name = ">> Round Statistics",
            amount = 0,
            progress = 0,
            color = {100, 100, 140},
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

    local tList = self.meter:GetSkillDetail(self.selectedSkill)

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
end


function Window:BuildGaugeRows(tList, onClickFn)
    local nNeeded = #tList
    local nExisting = #self.rows

    local goBack = function()
        MedDummyMeter.Window:PopMode()
        MedDummyMeter.Window:Refresh()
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

    for i, entry in ipairs(tList) do
        local rowName = format("MedDummyMeter_Row_%d", i)
        local color = entry.color or MedDummyMeter.kColorDefault
        local bgColor = (i % 2 == 0) and kRowBgDark or kRowBgLight
        local pct = entry.progress * 100

        local gauge = self.rows[i]

        if not gauge then
            -- Create new gauge
            gauge = Geyser.Gauge:new({
                name = rowName,
                x = 0, y = 0,
                width = "100%",
                height = kRowHeight .. "px",
                v_policy = Geyser.Fixed,
                color = format("#%02x%02x%02x", color[1], color[2], color[3]),
                strict = true,
            }, self.wndList)

            self.rows[i] = gauge
            self.rowCurrentValues[i] = 0  -- start at zero so new rows animate in
        end

        -- Style the gauge
        local frontCSS = format([[
            background-color: rgba(%d,%d,%d,180);
            border: none;
        ]], color[1], color[2], color[3])

        local backCSS = format([[
            background-color: %s;
            border: none;
        ]], bgColor)

        local textCSS = [[
            background-color: transparent;
            border: none;
        ]]

        gauge:setStyleSheet(frontCSS, backCSS, textCSS)

        -- Set target value for animation
        self.rowTargetValues[i] = pct

        -- Update text immediately (text doesn't need to lerp)
        local html = format([[
            <table width="100%%" cellpadding="0" cellspacing="0" style="color: %s; font-size: 9pt;">
            <tr>
                <td style="padding-left: 6px;">%s</td>
                <td align="right" style="padding-right: 6px;">%s</td>
            </tr></table>
        ]], kTextHighlight, entry.name, entry.text or "")
        gauge.text:rawEcho(html)

        -- Left click = drill in, Right click = go back
        if onClickFn then
            MedDummyMeter_RowLeftClickHandlers[i] = function()
                onClickFn(i)
            end
        end
        MedDummyMeter_RowRightClickHandlers[i] = goBack

        gauge.text:setClickCallback("MedDummyMeter_OnRowLeftClick", i)
        gauge.text:setReleaseCallback("MedDummyMeter_OnRowRightClick", i)
    end

    self:StartAnimation()
end


function Window:BuildStatRows(tList)
    self:ClearRows()

    local goBack = function()
        MedDummyMeter.Window:PopMode()
        MedDummyMeter.Window:Refresh()
    end

    for i, entry in ipairs(tList) do
        local rowName = format("MedDummyMeter_Row_%d", i)
        local bgColor = (i % 2 == 0) and kRowBgDark or kRowBgLight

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
        ]], bgColor))

        local html = format([[
            <table width="100%%" cellpadding="0" cellspacing="0" style="color: %s; font-size: 9pt;">
            <tr>
                <td style="padding-left: 6px;">%s</td>
                <td align="right" style="padding-right: 6px;">%s</td>
            </tr></table>
        ]], kTextColor, entry.name, entry.text or "")
        lbl:rawEcho(html)

        -- Right click goes back
        local rowIndex = i
        MedDummyMeter_RowRightClickHandlers[rowIndex] = goBack
        lbl:setReleaseCallback("MedDummyMeter_OnRowRightClick", rowIndex)

        table.insert(self.rows, lbl)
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
    self:ClearRows()
end


function Window:PopMode()
    self:ClearRows()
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
    MedDummyMeter:Clear()
end

function MedDummyMeter_OnClose()
    MedDummyMeter.Window:Hide()
end

function MedDummyMeter_OnFooterRelease(event)
    if event and event.button == "RightButton" then
        MedDummyMeter.Window:PopMode()
        MedDummyMeter.Window:Refresh()
    end
end

-----------------------------------------------------------------------------------------------
-- Attach to module
-----------------------------------------------------------------------------------------------
MedDummyMeter.Window = setmetatable({}, Window)
