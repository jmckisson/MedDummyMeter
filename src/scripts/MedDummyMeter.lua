-----------------------------------------------------------------------------------------------
-- MedDummyMeter - Damage Meter for Medievia
-- Receives combat events via GMCP and tracks damage done per skill/target
-----------------------------------------------------------------------------------------------

-- Wall-clock seconds (with milliseconds). os.clock is CPU time on Linux and
-- macOS, which would shrink fight lengths and inflate DPS there.
local clock = getEpoch
local format = string.format
local max = math.max
local pairs = pairs
local table = table

-----------------------------------------------------------------------------------------------
-- Module Definition
-----------------------------------------------------------------------------------------------
MedDummyMeter = MedDummyMeter or {}

MedDummyMeter.version = "__VERSION__"

-- Damage type constants and colors
MedDummyMeter.eDamageType = {
    melee     = "melee",
    spell     = "spell",
    ranged    = "ranged",
    elemental = "elemental",
}

-- 50% to 80% lighter gradient
MedDummyMeter.kDamageTypeColor = {
    melee     = {start="#ff8000", stop="#ffcc99"},  -- orange
    spell     = {start="#0080ff", stop="#99ccff"},  -- blue
    ranged    = {start="#00ff66", stop="#99ffc2"},  -- green
    elemental = {start="#cc33cc", stop="#ebadeb"}   -- purple
}

MedDummyMeter.kColorSelf    = {start="#ffc000", stop="#ffc000"}  -- gold, for totals
MedDummyMeter.kColorDefault = {start="#808080", stop="#808080"}  -- grey fallback

-- Class color gradients
MedDummyMeter.kClassColor = {
    Warrior   = {start="#ff0000", stop="#ff9999"},  -- red
    Cleric    = {start="#40ff00", stop="#b3ff99"},  -- green
    Mage      = {start="#00ccff", stop="#99ebff"},  -- blue
    Thief     = {start="#ffff00", stop="#ffff99"}   -- yellow
}


-----------------------------------------------------------------------------------------------
-- Skill Entry
-----------------------------------------------------------------------------------------------
local function NewSkillEntry(name)
    return {
        name = name,
        total = 0,
        castCount = 0,   -- every use, misses included
        hitCount = 0,    -- uses that did damage
        critCount = 0,
        totalCrit = 0,
        avg = 0,
        avgCrit = 0,
        max = 0,
        min = nil,
        dmgType = nil,
    }
end


-----------------------------------------------------------------------------------------------
-- Round Entry (per-player, per-round stats)
-----------------------------------------------------------------------------------------------
local function NewRoundEntry(roundNum)
    return {
        round = roundNum,
        hits = 0,
        damage = 0,
        skills = {},   -- [skillName] = {count, damage}
    }
end


-----------------------------------------------------------------------------------------------
-- Player (simplified ActorProto)
-----------------------------------------------------------------------------------------------
local Player = {}
Player.__index = Player

function Player:new(strName)
    local o = setmetatable({}, self)
    o.strName = strName
    o.damageDone = 0
    o.damageOut = {}       -- [skillName] = SkillEntry
    o.damaged = {}         -- [targetName] = totalDamage
    o.rounds = {}          -- [roundNum] = RoundEntry
    o.firstAction = nil
    o.lastAction = nil
    return o
end

function Player:GetActiveTime()
    local t = 0
    if self.firstAction then
        t = self.lastAction - self.firstAction
    end
    return max(1, t)
end

function Player:UpdateActiveTime()
    local now = clock()
    if not self.firstAction then
        self.firstAction = now
    end
    self.lastAction = now
end

function Player:GetSkill(skillName)
    if not self.damageOut[skillName] then
        self.damageOut[skillName] = NewSkillEntry(skillName)
    end
    return self.damageOut[skillName]
end

function Player:GetRound(roundNum)
    if not self.rounds[roundNum] then
        self.rounds[roundNum] = NewRoundEntry(roundNum)
    end
    return self.rounds[roundNum]
end

function Player:RecordRoundHit(roundNum, skillName, nAmount)
    local rd = self:GetRound(roundNum)
    -- the game reports a miss as a 0 damage event: a cast, but not a hit
    if nAmount > 0 then
        rd.hits = rd.hits + 1
    end
    rd.damage = rd.damage + nAmount
    if not rd.skills[skillName] then
        rd.skills[skillName] = {count = 0, damage = 0}
    end
    -- casts, so misses count here
    rd.skills[skillName].count = rd.skills[skillName].count + 1
    rd.skills[skillName].damage = rd.skills[skillName].damage + nAmount
end

MedDummyMeter.Player = Player


-----------------------------------------------------------------------------------------------
-- Log (combat session)
-----------------------------------------------------------------------------------------------
local Log = {}
Log.__index = Log

function Log:new(name)
    local o = setmetatable({}, self)
    o.name = name or "Current"
    o.start = 0
    o.stop = 0
    o.startTime = nil    -- wall-clock os.time() when combat began
    o.combat_length = 0
    o.players = {}    -- [strName] = Player
    o.currentRound = 0   -- 0 = before first Round message
    o.totalRounds = 0
    return o
end

function Log:Start()
    self.start = clock()
    self.stop = 0
    self.startTime = os.time()
end

function Log:Stop()
    if self.start > 0 then
        self.stop = clock()
        self.combat_length = self.stop - self.start
    end
end

function Log:IsActive()
    return self.start > 0 and self.stop == 0
end

function Log:GetCombatLength()
    if self:IsActive() then
        return clock() - self.start
    end
    return max(1, self.combat_length)
end

function Log:GetTimeString()
    return MedDummyMeter:SecondsToString(self:GetCombatLength())
end

function Log:GetPlayer(strName)
    if not self.players[strName] then
        self.players[strName] = Player:new(strName)
    end
    return self.players[strName]
end

MedDummyMeter.Log = Log


-----------------------------------------------------------------------------------------------
-- State
-----------------------------------------------------------------------------------------------
MedDummyMeter.log = nil           -- current Log (write target for combat events)
MedDummyMeter.viewedLog = nil     -- Log shown in the UI (may be current or historical)
MedDummyMeter.logHistory = {}     -- past logs (most recent first)
MedDummyMeter.bCombatEnded = false  -- set on Combat.End, cleared on next event (lazy rollover)

-- Event handlers and timers are registered by name under this owner, so a
-- reload or reinstall replaces them instead of stacking duplicates (which
-- would count every hit twice), and uninstall can remove them all at once.
local kOwner = "MedDummyMeter"


-----------------------------------------------------------------------------------------------
-- Initialization
-----------------------------------------------------------------------------------------------
function MedDummyMeter:Init()

    -- Fresh log
    self:NewLog()
    self.viewedLog = self.log

    -- Register GMCP event handlers
    self:RegisterEvents()

    -- Create the UI window
    if self.Window then
        self.Window:Init(self)
    else
        echo("\nError, self.Window not defined\n")
    end
end


function MedDummyMeter:NewLog()
    self.log = Log:new("Current")
end


-- Archive the current log into history and start a fresh one.
-- If the current log has no players recorded, reuse it in place instead of
-- archiving an empty fight.
function MedDummyMeter:RolloverLog()
    self.bCombatEnded = false

    if not self.log or self.log.start == 0 then
        return
    end

    local hasData = false
    for _ in pairs(self.log.players) do
        hasData = true
        break
    end

    if not hasData then
        self.log.start = 0
        self.log.stop = 0
        self.log.startTime = nil
        self.log.combat_length = 0
        self.log.currentRound = 0
        self.log.totalRounds = 0
        self.log.name = "Current"
        return
    end

    local wasTrackingLive = (self.viewedLog == self.log)
    table.insert(self.logHistory, 1, self.log)
    while #self.logHistory > 30 do
        -- drop the oldest fight, but never the one on screen
        local oldest = #self.logHistory
        if self.logHistory[oldest] == self.viewedLog then
            oldest = oldest - 1
        end
        table.remove(self.logHistory, oldest)
    end
    self:NewLog()
    if wasTrackingLive then
        self.viewedLog = self.log
        -- don't leave the old fight's rows up under the new fight's clock
        if self.Window then
            self.Window:Refresh()
        end
    end
end


function MedDummyMeter:GetLog()
    return self.viewedLog
end


function MedDummyMeter:GetCurrentLog()
    return self.log
end


function MedDummyMeter:SetViewedLog(log)
    if log then
        self.viewedLog = log
    end
end


-- Returns ordered list of fights for the history view: current first (if it
-- has data), then archived logs newest-first.
function MedDummyMeter:GetFightList()
    local list = {}
    if self.log and self.log.start > 0 then
        table.insert(list, self.log)
    end
    for _, log in ipairs(self.logHistory) do
        table.insert(list, log)
    end
    return list
end


function MedDummyMeter:GetFightListEntries()
    local fights = self:GetFightList()
    local tList = {}
    local nMax = 0

    local totals = {}
    for i, log in ipairs(fights) do
        local nTotal = 0
        for _, player in pairs(log.players) do
            nTotal = nTotal + player.damageDone
        end
        totals[i] = nTotal
        if nTotal > nMax then nMax = nTotal end
    end

    for i, log in ipairs(fights) do
        local nTotal = totals[i]
        local nTime = log:GetCombatLength()
        local isLive = log:IsActive()
        local isViewed = (log == self.viewedLog)

        local label = log.name or "Current"
        if isLive then label = label .. " (Live)" end
        if isViewed then label = "* " .. label end

        local color = isViewed and self.kColorSelf or self.kColorDefault

        local timeStr = log.startTime and os.date("%m/%d %H:%M", log.startTime) or "--/-- --:--"

        table.insert(tList, {
            name = label,
            amount = nTotal,
            progress = nMax > 0 and (nTotal / nMax) or 0,
            color = color,
            text = format("%s  %s  %s", timeStr, self:SecondsToString(nTime), self:FormatAmount(nTotal)),
            log = log,
        })
    end

    return tList, #fights
end


function MedDummyMeter:RegisterEvents()
    registerNamedEventHandler(kOwner, "MDMCombatDamage", "gmcp.Event.Combat.Damage", function()
        MedDummyMeter:OnCombatDamage()
    end)
    registerNamedEventHandler(kOwner, "MDMCombatRound", "gmcp.Event.Combat.Round", function()
        MedDummyMeter:OnCombatRound()
    end)
    registerNamedEventHandler(kOwner, "MDMCombatStart", "gmcp.Event.Combat.Start", function()
        MedDummyMeter:OnCombatStart()
    end)
    registerNamedEventHandler(kOwner, "MDMCombatEnd", "gmcp.Event.Combat.End", function()
        MedDummyMeter:OnCombatEnd()
    end)
    -- no Combat.End arrives if the connection drops mid-fight
    registerNamedEventHandler(kOwner, "MDMDisconnect", "sysDisconnectionEvent", function()
        MedDummyMeter:EndFight()
    end)
end


-----------------------------------------------------------------------------------------------
-- GMCP Event Handlers
-----------------------------------------------------------------------------------------------
function MedDummyMeter:OnCombatStart()
    local data = gmcp.Event.Combat.Start
    if not data then return end

    if self.bCombatEnded then
        self:RolloverLog()
    end

    if not self.log:IsActive() then
        self.log:Start()
        self:StartUpdateTimer()
    end
end


function MedDummyMeter:OnCombatRound()
    if self.bCombatEnded then
        self:RolloverLog()
    end

    -- Auto-start combat if not already active
    if not self.log:IsActive() then
        self.log:Start()
        self:StartUpdateTimer()
    end

    self.log.currentRound = self.log.currentRound + 1
    self.log.totalRounds = self.log.currentRound

    if self.Window then
        self.Window:Refresh()
    end
end


function MedDummyMeter:OnCombatEnd()
    local data = gmcp.Event.Combat.End
    if not data then return end

    self:EndFight()
end


function MedDummyMeter:EndFight()
    if self.log:IsActive() then
        self.log:Stop()
        self.bCombatEnded = true
        self:StopUpdateTimer()

        if self.Window then
            self.Window:Refresh()
        end
    end
end


function MedDummyMeter:OnCombatDamage()
    local data = gmcp.Event.Combat.Damage
    if not data then return end

    local strSource = data.s or "Unknown"
    local strTarget = data.tg or "Unknown"
    local strSkill  = data.sk or "Unknown"
    local nAmount   = tonumber(data.d) or 0
    local strType   = data.t or "melee"
    local bCritical = data.crit or false
    --local nOverkill = tonumber(data.okill) or 0
    local strClass  = data.sc

    if self.bCombatEnded then
        self:RolloverLog()
    end

    -- Auto-start combat if not already active
    if not self.log:IsActive() then
        self.log:Start()
        self:StartUpdateTimer()
    end

    -- Set encounter name from first target
    if self.log.name == "Current" then
        self.log.name = strTarget
    end

    -- Get or create player
    local player = self.log:GetPlayer(strSource)
    player:UpdateActiveTime()

    if strClass then
        player.strClass = strClass
    end

    -- Update totals
    player.damageDone = player.damageDone + nAmount
    player.damaged[strTarget] = (player.damaged[strTarget] or 0) + nAmount

    -- Update skill entry
    local skill = player:GetSkill(strSkill)
    self:TallySkill(skill, nAmount, strType, bCritical)

    -- Track per-round data
    player:RecordRoundHit(self.log.currentRound, strSkill, nAmount)

    if self.Window then
        self.Window:Refresh()
    end
end


-----------------------------------------------------------------------------------------------
-- Skill Tallying
-----------------------------------------------------------------------------------------------
function MedDummyMeter:TallySkill(skill, nAmount, strType, bCritical)
    skill.castCount = skill.castCount + 1

    if not skill.dmgType then
        skill.dmgType = strType
    end

    -- A miss arrives as 0 damage. The average is how hard the skill hits when it
    -- lands, so misses stay out of it (and out of min / max).
    if nAmount > 0 then
        skill.hitCount = skill.hitCount + 1
        skill.total = skill.total + nAmount
        skill.avg = skill.total / skill.hitCount

        if bCritical then
            skill.critCount = skill.critCount + 1
            skill.totalCrit = skill.totalCrit + nAmount
            skill.avgCrit = skill.totalCrit / skill.critCount
        end

        if nAmount > skill.max then
            skill.max = nAmount
        end

        if not skill.min or nAmount < skill.min then
            skill.min = nAmount
        end
    end
end


-----------------------------------------------------------------------------------------------
-- Display Timer
-----------------------------------------------------------------------------------------------
function MedDummyMeter:StartUpdateTimer()
    registerNamedTimer(kOwner, "MDMUpdate", 0.1, function()
        MedDummyMeter:OnUpdateTimer()
    end, true) -- repeating
end

function MedDummyMeter:StopUpdateTimer()
    deleteNamedTimer(kOwner, "MDMUpdate")
end

function MedDummyMeter:OnUpdateTimer()
    -- Update the elapsed time and the DPS that depends on it
    if self.Window and self.Window.wndMain then
        self.Window:UpdateTimer()
        self.Window:UpdateTotal()
        self.Window:UpdateHistory()
    end
end


-----------------------------------------------------------------------------------------------
-- List Generators (return display data for Window)
-----------------------------------------------------------------------------------------------

--- Get overall damage done list (one entry per player in the form)
-- @return tList, nTotal
function MedDummyMeter:GetOverallList()
    local log = self:GetLog()
    if not log then return {}, 0 end

    local tList = {}
    local nMax = 0
    local nTotal = 0

    -- Find max for bar scaling and sum total
    for _, player in pairs(log.players) do
        if player.damageDone > nMax then nMax = player.damageDone end
        nTotal = nTotal + player.damageDone
    end

    -- Build list entries
    for _, player in pairs(log.players) do
        local nActorTime = player:GetActiveTime()
        local color = (player.strClass and self.kClassColor[player.strClass]) or self.kColorSelf
        local pct = nTotal > 0 and (player.damageDone / nTotal * 100) or 0
        table.insert(tList, {
            name = player.strName,
            amount = player.damageDone,
            dps = player.damageDone / nActorTime,
            progress = nMax > 0 and (player.damageDone / nMax) or 0,
            color = color,
            text = format("%s  %.1f%%", self:FormatAmountDPS(player.damageDone, nActorTime), pct),
            playerName = player.strName,
        })
    end

    -- Sort descending by amount
    table.sort(tList, function(a, b) return a.amount > b.amount end)

    return tList, nTotal
end


--- Get skill breakdown list for a specific player
-- @param strPlayerName The player name to show skills for
-- @return tList, nTotal
function MedDummyMeter:GetSkillBreakdown(strPlayerName)
    local log = self:GetLog()
    if not log then return {}, 0 end

    local player = log.players[strPlayerName]
    if not player then return {}, 0 end

    local nTime = player:GetActiveTime()
    local tList = {}
    local nMax = 0

    -- Find max for bar scaling
    for skillName, skill in pairs(player.damageOut) do
        if skill.total > nMax then nMax = skill.total end
    end

    -- Build list entries
    for skillName, skill in pairs(player.damageOut) do
        local color = self.kDamageTypeColor[skill.dmgType] or self.kColorDefault
        local pct = player.damageDone > 0 and (skill.total / player.damageDone * 100) or 0
        table.insert(tList, {
            name = skillName,
            amount = skill.total,
            dps = skill.total / nTime,
            progress = nMax > 0 and (skill.total / nMax) or 0,
            color = color,
            text = format("%s  %.1f%%", self:FormatAmountDPS(skill.total, nTime), pct),
            skill = skill,
        })
    end

    -- Sort descending by amount
    table.sort(tList, function(a, b) return a.amount > b.amount end)

    return tList, player.damageDone
end


--- Get skill detail for a single skill in the viewed fight
-- @param strPlayerName The player name
-- @param strSkillName The skill name
-- @return tList of stat rows, empty if the player hasn't used the skill in this fight
function MedDummyMeter:GetSkillDetail(strPlayerName, strSkillName)
    local log = self:GetLog()
    local player = log and log.players[strPlayerName]
    local skill = player and player.damageOut[strSkillName]
    if not skill then return {} end

    local tList = {}
    local pctCrit = skill.castCount > 0 and (skill.critCount / skill.castCount * 100) or 0

    table.insert(tList, {name = "Total Damage", text = self:FormatAmount(skill.total)})
    table.insert(tList, {name = "Cast Count", text = format("%d", skill.castCount)})
    table.insert(tList, {name = "Average Hit", text = format("%.1f", skill.avg)})
    table.insert(tList, {name = "Crit Count / Rate", text = format("%d (%.1f%%)", skill.critCount, pctCrit)})

    if skill.critCount > 0 then
        table.insert(tList, {name = "Crit Avg", text = format("%.1f", skill.avgCrit)})
    end

    if skill.min and skill.max then
        table.insert(tList, {name = "Min / Max", text = format("%s / %s",
            self:FormatAmount(skill.min), self:FormatAmount(skill.max))})
    end

    -- Per-round cast and damage stats (only across rounds where this skill was
    -- used; pre-round hits, kept as round 0, are not part of any round)
    local roundCount = 0
    local totalCasts = 0
    local totalDmg = 0
    local maxCasts = 0
    local minCasts = nil

    for roundNum, rd in pairs(player.rounds) do
        local info = rd.skills[skill.name]
        if roundNum > 0 and info and info.count > 0 then
            roundCount = roundCount + 1
            totalCasts = totalCasts + info.count
            totalDmg = totalDmg + info.damage
            if info.count > maxCasts then maxCasts = info.count end
            if not minCasts or info.count < minCasts then minCasts = info.count end
        end
    end

    if roundCount > 0 then
        table.insert(tList, {name = "Rounds Used", text = format("%d", roundCount)})
        table.insert(tList, {name = "Avg Casts/Round", text = format("%.1f", totalCasts / roundCount)})
        table.insert(tList, {name = "Max Casts/Round", text = format("%d", maxCasts)})
        table.insert(tList, {name = "Min Casts/Round", text = format("%d", minCasts or 0)})
        table.insert(tList, {name = "Avg Dmg/Round", text = self:FormatAmount(totalDmg / roundCount)})
    end

    return tList
end


--- Get per-round breakdown for a specific player
-- @param strPlayerName The player name
-- @return tList, nTotal
function MedDummyMeter:GetRoundBreakdown(strPlayerName)
    local log = self:GetLog()
    if not log then return {}, 0 end

    local player = log.players[strPlayerName]
    if not player then return {}, 0 end

    local tList = {}
    local nMax = 0

    -- Find max damage in any round for bar scaling
    for roundNum, rd in pairs(player.rounds) do
        if rd.damage > nMax then nMax = rd.damage end
    end

    -- Build list entries
    for roundNum, rd in pairs(player.rounds) do
        local label = roundNum == 0 and "Pre-round" or format("Round %d", roundNum)
        local color = roundNum == 0 and self.kColorDefault or self.kColorSelf
        local pct = player.damageDone > 0 and (rd.damage / player.damageDone * 100) or 0
        table.insert(tList, {
            name = label,
            amount = rd.damage,
            progress = nMax > 0 and (rd.damage / nMax) or 0,
            color = color,
            text = format("%s (%dh)  %.1f%%", self:FormatAmount(rd.damage), rd.hits, pct),
            roundNum = roundNum,
            roundEntry = rd,
            playerName = strPlayerName,
        })
    end

    -- Sort by round number
    table.sort(tList, function(a, b) return a.roundNum < b.roundNum end)

    return tList, player.damageDone
end


--- Get detail for a single round (skills used in that round)
-- @param strPlayerName The player name
-- @param roundNum The round number
-- @return tList of stat rows
function MedDummyMeter:GetRoundDetail(strPlayerName, roundNum)
    local log = self:GetLog()
    if not log then return {} end

    local player = log.players[strPlayerName]
    if not player then return {} end

    local rd = player.rounds[roundNum]
    if not rd then return {} end

    local tList = {}

    local label = roundNum == 0 and "Pre-round" or format("Round %d", roundNum)
    table.insert(tList, {name = label, text = format("%d hits, %s damage", rd.hits, self:FormatAmount(rd.damage))})

    -- List each skill used in this round
    for skillName, info in pairs(rd.skills) do
        table.insert(tList, {
            name = "  " .. skillName,
            text = format("%dx  %s", info.count, self:FormatAmount(info.damage)),
        })
    end

    return tList
end


--- Get round summary stats for a player (avg hits/round, avg damage/round, etc.)
-- Covers every round of the fight, including those where the player landed
-- nothing. Pre-round hits (round 0) are listed on their own, outside the averages.
-- @param strPlayerName The player name
-- @return tList of stat rows
function MedDummyMeter:GetRoundStats(strPlayerName)
    local log = self:GetLog()
    if not log then return {} end

    local player = log.players[strPlayerName]
    if not player then return {} end

    local tList = {}
    local totalHits = 0
    local totalDmg = 0
    local roundCount = log.totalRounds
    local maxHits = 0
    local maxDmg = 0
    local minHits = nil
    local multiHitRounds = 0

    for roundNum = 1, roundCount do
        local rd = player.rounds[roundNum]   -- nil if nothing landed that round
        local hits = rd and rd.hits or 0
        local damage = rd and rd.damage or 0
        totalHits = totalHits + hits
        totalDmg = totalDmg + damage
        if hits > maxHits then maxHits = hits end
        if damage > maxDmg then maxDmg = damage end
        if not minHits or hits < minHits then minHits = hits end
        if hits > 1 then multiHitRounds = multiHitRounds + 1 end
    end

    table.insert(tList, {name = "Rounds Tracked", text = format("%d", roundCount)})

    if roundCount > 0 then
        table.insert(tList, {name = "Avg Hits/Round", text = format("%.1f", totalHits / roundCount)})
        table.insert(tList, {name = "Avg Damage/Round", text = self:FormatAmount(totalDmg / roundCount)})
        table.insert(tList, {name = "Max Hits in Round", text = format("%d", maxHits)})
        table.insert(tList, {name = "Max Damage in Round", text = self:FormatAmount(maxDmg)})
        table.insert(tList, {name = "Min Hits in Round", text = format("%d", minHits or 0)})
        local multiPct = multiHitRounds / roundCount * 100
        table.insert(tList, {name = "Multi-hit Rounds", text = format("%d (%.0f%%)", multiHitRounds, multiPct)})
    end

    -- Include pre-round if it exists
    local preRound = player.rounds[0]
    if preRound then
        table.insert(tList, {name = "Pre-round Hits", text = format("%d (%s)", preRound.hits, self:FormatAmount(preRound.damage))})
    end

    return tList
end


-----------------------------------------------------------------------------------------------
-- Formatters
-----------------------------------------------------------------------------------------------
-- The limits are where the smaller unit would round up to 1000 (or 60 seconds)
function MedDummyMeter:FormatAmount(n)
    if n >= 999950 then
        return format("%.2fM", n / 1000000)
    elseif n >= 999.5 then
        return format("%.1fK", n / 1000)
    else
        -- averages and DPS are fractional; %d needs a whole number
        return format("%d", math.floor(n + 0.5))
    end
end


-- Per-second rate. A live fight can be a few milliseconds old at its first
-- hit, so the time is held to at least one second (as it is once a fight ends).
function MedDummyMeter:PerSecond(nAmount, nTime)
    return nAmount / max(1, nTime or 0)
end


function MedDummyMeter:FormatAmountDPS(nAmount, nTime)
    return format("%s (%s/s)", self:FormatAmount(nAmount), self:FormatAmount(self:PerSecond(nAmount, nTime)))
end


function MedDummyMeter:SecondsToString(nSec)
    if nSec >= 59.95 then
        -- round once, so 119.7s reads 2m:0s rather than 1m:60s
        local whole = math.floor(nSec + 0.5)
        return format("%dm:%ds", math.floor(whole / 60), whole % 60)
    else
        return format("%.1fs", nSec)
    end
end


-----------------------------------------------------------------------------------------------
-- Clear / Reset
-----------------------------------------------------------------------------------------------
-- bAll=true: clear current log and all history (invoked from fight history view).
-- bAll=false/nil: clear only the currently viewed fight.
function MedDummyMeter:Clear(bAll)
    if bAll or self.viewedLog == self.log then
        -- the live fight is being thrown away, so its clock stops too
        self:StopUpdateTimer()
        self.bCombatEnded = false
        if bAll then
            self.logHistory = {}
        end
        self:NewLog()
    else
        -- only an archived fight goes; a fight in progress keeps running
        for i, log in ipairs(self.logHistory) do
            if log == self.viewedLog then
                table.remove(self.logHistory, i)
                break
            end
        end
    end
    self.viewedLog = self.log

    if self.Window then
        self.Window:ResetToOverall()
        self.Window:Refresh()
        self.Window:UpdateTimer()
    end
end


-----------------------------------------------------------------------------------------------
-- Uninstall
-----------------------------------------------------------------------------------------------
-- Stops the timers, removes the window and drops every named handler (combat
-- events, the MedUI hooks), so nothing keeps running after the package is gone.
function MedDummyMeter.OnUninstall(_, packageName)
    if packageName ~= "MedDummyMeter" then return end
    -- In a Muxlet pane the meter's parts belong to the pane, and deleting the
    -- window would leave them behind. Bring them home first. MedUI does this
    -- too, but its handler may run after this one.
    if MedUI and MedUI.Mux and MedUI.Mux.unregisterExternal then
        pcall(MedUI.Mux.unregisterExternal, "meddummymeter")
    end
    local win = MedDummyMeter.Window
    if win and win.wndMain then
        -- The window's place and open/closed state are otherwise only saved
        -- when Mudlet exits; save now so an upgrade puts it back as it was.
        local wndMain = win.wndMain
        wndMain:save()
        win.wndMain = nil
        wndMain:delete()
    end
    -- after the window, as bringing it home can redraw it and start a timer
    deleteAllNamedTimers(kOwner)
    deleteAllNamedEventHandlers(kOwner)
end

registerNamedEventHandler(kOwner, "MDMUninstall", "sysUninstallPackage", MedDummyMeter.OnUninstall)


-----------------------------------------------------------------------------------------------
-- Bootstrap
-----------------------------------------------------------------------------------------------
-- The Window script loads after this one; give it a moment to define itself
-- before we initialize.
tempTimer(0.1, function() MedDummyMeter:Init() end)
