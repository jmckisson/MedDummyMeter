-----------------------------------------------------------------------------------------------
-- MedDummyMeter Report - Text report generation for console output
-----------------------------------------------------------------------------------------------

local format = string.format

local function colorTag(color)
    local hex = color and color.start
    if not hex then return "" end
    local r, g, b = tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
    return format("<%d,%d,%d>", r, g, b)
end

local function reset()
    return "<r>"
end

local function separator()
    decho("<100,100,120>" .. string.rep("-", 60) .. reset() .. "\n")
end

local function statLine(label, value)
    decho(format("  <200,200,200>%-22s" .. reset() .. "<255,255,200>%s" .. reset() .. "\n",
        label, value))
end


-----------------------------------------------------------------------------------------------
-- Overall Report
-----------------------------------------------------------------------------------------------
function MedDummyMeter:ReportOverall()
    local log = self:GetLog()
    if not log or log.start == 0 then
        decho("\n<255,128,0>No combat data to report.\n")
        return
    end

    local tList, nTotal = self:GetOverallList()
    if #tList == 0 then
        decho("\n<255,128,0>No damage recorded.\n")
        return
    end

    local nTime = log:GetCombatLength()
    local timeStr = self:SecondsToString(nTime)

    decho("\n<255,255,255><b>--- Damage Report: " .. (log.name or "Unknown") .. " (" .. timeStr .. ") ---</b>" .. reset() .. "\n")
    decho(format("<200,200,200>  Total Damage: %s  |  Group DPS: %s/s" .. reset() .. "\n",
        self:FormatAmount(nTotal), self:FormatAmount(self:PerSecond(nTotal, nTime))))
    separator()

    for rank, entry in ipairs(tList) do
        local player = log.players[entry.playerName]
        local classColor = (player and player.strClass and self.kClassColor[player.strClass]) or self.kColorSelf
        local classTag = player and player.strClass or ""
        local pct = nTotal > 0 and (entry.amount / nTotal * 100) or 0

        decho(format("  <200,200,200>%d. " .. colorTag(classColor) .. "<b>%-14s</b>" .. reset()
            .. "<200,200,200>  %8s  (%s/s)  %5.1f%%  %s" .. reset() .. "\n",
            rank,
            entry.playerName,
            self:FormatAmount(entry.amount),
            self:FormatAmount(entry.dps),
            pct,
            classTag))

        local skillList = self:GetSkillBreakdown(entry.playerName)
        for _, skill in ipairs(skillList) do
            local dmgColor = self.kDamageTypeColor[skill.skill and skill.skill.dmgType] or self.kColorDefault
            local skillPct = entry.amount > 0 and (skill.amount / entry.amount * 100) or 0
            decho(format("     " .. colorTag(dmgColor) .. "%-12s" .. reset()
                .. "<160,160,160>  %7s  (%s/s)  %5.1f%%" .. reset() .. "\n",
                skill.name,
                self:FormatAmount(skill.amount),
                self:FormatAmount(skill.dps),
                skillPct))
        end
    end

    separator()
end


-----------------------------------------------------------------------------------------------
-- Skills Report - single player skill breakdown
-----------------------------------------------------------------------------------------------
function MedDummyMeter:ReportSkills(playerName)
    local log = self:GetLog()
    if not log or not playerName then return self:ReportOverall() end

    local tList, nTotal = self:GetSkillBreakdown(playerName)
    if #tList == 0 then
        decho("\n<255,128,0>No skills recorded for " .. playerName .. ".\n")
        return
    end

    local player = log.players[playerName]
    local classColor = (player and player.strClass and self.kClassColor[player.strClass]) or self.kColorSelf
    local nActorTime = player and player:GetActiveTime() or log:GetCombatLength()
    local timeStr = self:SecondsToString(log:GetCombatLength())

    decho("\n<255,255,255><b>--- Skill Report: " .. colorTag(classColor) .. playerName .. reset()
        .. "<255,255,255><b> (" .. timeStr .. ") ---</b>" .. reset() .. "\n")
    decho(format("<200,200,200>  Total Damage: %s  |  DPS: %s/s" .. reset() .. "\n",
        self:FormatAmount(nTotal), self:FormatAmount(self:PerSecond(nTotal, nActorTime))))
    separator()

    for rank, entry in ipairs(tList) do
        local dmgColor = self.kDamageTypeColor[entry.skill and entry.skill.dmgType] or self.kColorDefault
        local pct = nTotal > 0 and (entry.amount / nTotal * 100) or 0
        decho(format("  <200,200,200>%d. " .. colorTag(dmgColor) .. "<b>%-14s</b>" .. reset()
            .. "<200,200,200>  %8s  (%s/s)  %5.1f%%" .. reset() .. "\n",
            rank,
            entry.name,
            self:FormatAmount(entry.amount),
            self:FormatAmount(entry.dps),
            pct))
    end

    separator()
end


-----------------------------------------------------------------------------------------------
-- Skill Detail Report
-----------------------------------------------------------------------------------------------
function MedDummyMeter:ReportSkillDetail(playerName, skillName)
    if not playerName or not skillName then return self:ReportSkills(playerName) end

    local tList = self:GetSkillDetail(playerName, skillName)
    if #tList == 0 then
        decho("\n<255,128,0>No " .. skillName .. " recorded for " .. playerName .. ".\n")
        return
    end

    decho("\n<255,255,255><b>--- Skill Detail: " .. skillName .. " (" .. playerName .. ") ---</b>" .. reset() .. "\n")
    separator()

    for _, row in ipairs(tList) do
        statLine(row.name, row.text)
    end

    separator()
end


-----------------------------------------------------------------------------------------------
-- Rounds Report - per-round breakdown
-----------------------------------------------------------------------------------------------
function MedDummyMeter:ReportRounds(playerName)
    local log = self:GetLog()
    if not log or not playerName then return self:ReportOverall() end

    local tList, nTotal = self:GetRoundBreakdown(playerName)
    if #tList == 0 then
        decho("\n<255,128,0>No round data for " .. playerName .. ".\n")
        return
    end

    local player = log.players[playerName]
    local classColor = (player and player.strClass and self.kClassColor[player.strClass]) or self.kColorSelf
    local timeStr = self:SecondsToString(log:GetCombatLength())

    decho("\n<255,255,255><b>--- Round Breakdown: " .. colorTag(classColor) .. playerName .. reset()
        .. "<255,255,255><b> (" .. timeStr .. ") ---</b>" .. reset() .. "\n")
    decho(format("<200,200,200>  Total Damage: %s  |  Rounds: %d" .. reset() .. "\n",
        self:FormatAmount(nTotal), log.totalRounds))
    separator()

    for _, entry in ipairs(tList) do
        local color = entry.color or self.kColorDefault
        local pct = nTotal > 0 and (entry.amount / nTotal * 100) or 0
        decho(format("  " .. colorTag(color) .. "<b>%-14s</b>" .. reset()
            .. "<200,200,200>  %8s  %d hits  %5.1f%%" .. reset() .. "\n",
            entry.name,
            self:FormatAmount(entry.amount),
            entry.roundEntry.hits,
            pct))
    end

    separator()
end


-----------------------------------------------------------------------------------------------
-- Round Detail Report
-----------------------------------------------------------------------------------------------
function MedDummyMeter:ReportRoundDetail(playerName, roundNum)
    if not playerName or not roundNum then return self:ReportRounds(playerName) end

    local tList = self:GetRoundDetail(playerName, roundNum)
    if #tList == 0 then
        decho("\n<255,128,0>No data for this round.\n")
        return
    end

    local label = roundNum == 0 and "Pre-round" or format("Round %d", roundNum)
    decho("\n<255,255,255><b>--- " .. label .. ": " .. playerName .. " ---</b>" .. reset() .. "\n")
    separator()

    for _, row in ipairs(tList) do
        statLine(row.name, row.text)
    end

    separator()
end


-----------------------------------------------------------------------------------------------
-- Round Stats Report
-----------------------------------------------------------------------------------------------
function MedDummyMeter:ReportRoundStats(playerName)
    if not playerName then return self:ReportOverall() end

    local tList = self:GetRoundStats(playerName)
    if #tList == 0 then
        decho("\n<255,128,0>No round stats for " .. playerName .. ".\n")
        return
    end

    local player = self:GetLog().players[playerName]
    local classColor = (player and player.strClass and self.kClassColor[player.strClass]) or self.kColorSelf

    decho("\n<255,255,255><b>--- Round Statistics: " .. colorTag(classColor) .. playerName .. reset()
        .. "<255,255,255><b> ---</b>" .. reset() .. "\n")
    separator()

    for _, row in ipairs(tList) do
        statLine(row.name, row.text)
    end

    separator()
end


-----------------------------------------------------------------------------------------------
-- Fight History Report - one-line summary per fight
-----------------------------------------------------------------------------------------------
function MedDummyMeter:ReportFightHistory()
    local fights = self:GetFightList()
    if #fights == 0 then
        decho("\n<255,128,0>No fights recorded.\n")
        return
    end

    decho("\n<255,255,255><b>--- Fight History (" .. #fights .. ") ---</b>" .. reset() .. "\n")
    separator()

    for i, log in ipairs(fights) do
        local nTotal = 0
        local topPlayer, topDmg = nil, 0
        for _, player in pairs(log.players) do
            nTotal = nTotal + player.damageDone
            if player.damageDone > topDmg then
                topDmg = player.damageDone
                topPlayer = player
            end
        end

        local timeStr = log.startTime and os.date("%m/%d %H:%M", log.startTime) or "--/-- --:--"
        local durStr = self:SecondsToString(log:GetCombatLength())
        local viewedMark = (log == self.viewedLog) and "*" or " "
        local liveMark = (log == self.log) and "  (Live)" or ""

        local topName = topPlayer and topPlayer.strName or ""
        local topClass = topPlayer and topPlayer.strClass
        local classColor = (topClass and self.kClassColor[topClass]) or self.kColorSelf

        decho(format("  <200,200,200>%s %d. <255,255,200>%-16s" .. reset()
            .. "<160,160,160>  %s  %7s  " .. reset()
            .. "<255,255,200>%8s" .. reset()
            .. "  " .. colorTag(classColor) .. "%-12s" .. reset()
            .. "<160,160,160>%s" .. reset() .. "\n",
            viewedMark, i, log.name or "Unknown",
            timeStr, durStr,
            self:FormatAmount(nTotal),
            topName,
            liveMark))
    end

    separator()
end


-----------------------------------------------------------------------------------------------
-- Context-aware report dispatch based on Window state
-----------------------------------------------------------------------------------------------
function MedDummyMeter:Report()
    local win = self.Window
    local mode = win and win.mode or "overall"

    if mode == "fight_history" then
        self:ReportFightHistory()
        decho("\n")
        return
    end

    local log = self:GetLog()
    if not log or log.start == 0 then
        decho("\n<255,128,0>No combat data to report.\n\n")
        return
    end

    if mode == "skill_detail" then
        self:ReportSkillDetail(win.selectedPlayerName, win.selectedSkillName)
    elseif mode == "skills" then
        self:ReportSkills(win.selectedPlayerName)
    elseif mode == "round_detail" then
        self:ReportRoundDetail(win.selectedPlayerName, win.selectedRoundNum)
    elseif mode == "rounds" then
        self:ReportRounds(win.selectedPlayerName)
    elseif mode == "round_stats" then
        self:ReportRoundStats(win.selectedPlayerName)
    else
        self:ReportOverall()
    end

    decho("\n")
end
