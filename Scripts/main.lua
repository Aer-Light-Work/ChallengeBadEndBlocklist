-- =====================================================================
-- ChallengeBadEndBlocklist (Unofficial Fan Mod) v0.1.0
-- 99 Showdowns in Hell: suppress BAD END resolutions, emulate candle-loss retry.
-- Story-mode endings are never touched (suppressIn99Only = true).
-- This mod never opens game save files for writing.
-- =====================================================================
local PF = require("PukeyFramework")
PF.Log.SetLogFile("ue4ss/PukeyFramework.log")
local config = require("config.config")
local anchors = require("config.anchors")

local MOD = "ChallengeBadEndBlocklist"
local TAG = MOD
local VER = "0.1.0"

local function L(msg) PF.Log.Info(TAG, tostring(msg)) end
local function W(msg) PF.Log.Warn(TAG, tostring(msg)) end
local function D(msg) if config.debugLog then PF.Log.Debug(TAG, tostring(msg)) end end

local state = {
  warnedMode = false,
  in99 = false,
  round = 0,
  appliedTripDeath = false,
  ruleFullName = nil,
  rulePath = nil,
  origTripDeathChance = nil,
  origTripDeathAfterAchieved = nil,
}

local function unwrap(v)
  if v ~= nil and type(v) == "userdata" then
    local ok, inner = pcall(function() return v:get() end)
    if ok and inner ~= nil then return inner end
  end
  return v
end

L(string.format("=== %s v%s (Unofficial) loading ===", MOD, VER))

-- Build semantic-name -> EndingID and blocked-ID set from config
local blockedSet = {}
local function rebuildBlockedSet()
  blockedSet = {}
  for _, sem in ipairs(config.blockBadEnds or {}) do
    local id = (config.endingIdMap or {})[sem]
    if id ~= nil then
      blockedSet[id] = sem
    else
      W("blockEnds entry has no endingIdMap: " .. tostring(sem))
    end
  end
  local parts = {}
  for id, sem in pairs(blockedSet) do parts[#parts + 1] = string.format("%s=%s", tostring(id), tostring(sem)) end
  table.sort(parts)
  L("blocked ending IDs: " .. table.concat(parts, ", "))
end
rebuildBlockedSet()

local function is99Mode()
  local prog = PF.Game.GetProgressSubsystem()
  if not PF.Conn.IsValid(prog) then return false end
  local ok, res = pcall(function() return prog:IsInChallengeMode() end)
  if ok and type(res) == "boolean" then return res end
  -- Fallback: active challenge save + challenge GameLevel marker (5)
  local cs = PF.Values.Get(prog, "ChallengeSaveData")
  if PF.Conn.IsValid(cs) and PF.Values.Get(prog, anchors.challenge.gameLevelProp) == anchors.challenge.gameLevelValue then
    return true
  end
  if not state.warnedMode then
    state.warnedMode = true
    W("is99Mode undetermined (IsInChallengeMode ok=" .. tostring(ok) .. " res=" .. tostring(res) .. ") -> fail-open")
  end
  return false
end

local function readCandles(prog)
  local name, val = PF.Values.FindFirstProp(prog, config.candlePropCandidates or {})
  if type(val) == "number" then return val, name end
  return nil, nil
end

local function refreshRound()
  local prog = PF.Game.GetProgressSubsystem()
  if PF.Conn.IsValid(prog) then
    local r = PF.Values.Get(prog, "CurrentRound")
    if type(r) == "number" then state.round = r end
  end
  return state.round
end

local function getRule()
  local sub = PF.Game.GetMainSubsystem()
  if PF.Conn.IsValid(sub) then
    local rule = PF.Values.Get(sub, "MainGameRule")
    if PF.Conn.IsValid(rule) then return rule end
  end
  return nil
end

-- Guard 5 (DARLING DIED): zero the TripDeath roll chances while in 99 mode.
local function suppressTripDeathIn99()
  if not config.enabled or config.dryRun then return end
  local rule = getRule()
  if not PF.Conn.IsValid(rule) then
    W("tripDeath guard: runtime MainGameRule not loaded yet; will retry at next loss")
    return
  end
  local okName, full = pcall(function() return rule:GetFullName() end)
  local fullStr = okName and tostring(full) or nil
  if state.appliedTripDeath and fullStr ~= state.ruleFullName then
    -- map reloaded / different runtime rule instance: re-read originals for this object
    state.appliedTripDeath = false
    state.ruleFullName = nil
    state.rulePath = nil
    state.origTripDeathChance = nil
    state.origTripDeathAfterAchieved = nil
  end
  if not state.appliedTripDeath then
    state.origTripDeathChance = PF.Values.Get(rule, anchors.tripDeath.chanceProp)
    state.origTripDeathAfterAchieved = PF.Values.Get(rule, anchors.tripDeath.afterAchievedProp)
    state.ruleFullName = fullStr
    -- GetFullName() is "<Class> <ObjectPath>"; StaticFindObject needs only the object path.
    if fullStr then
      local stripped = string.match(fullStr, "^%S+ (.+)$")
      state.rulePath = stripped or fullStr
    else
      state.rulePath = nil
    end
    state.appliedTripDeath = true
    L(string.format("tripDeath guard: saving originals Chance=%s AfterAchieved=%s (%s)",
      tostring(state.origTripDeathChance), tostring(state.origTripDeathAfterAchieved), tostring(state.rulePath)))
  end
  local ok1 = PF.Values.Set(rule, anchors.tripDeath.chanceProp, 0.0)
  local ok2 = PF.Values.Set(rule, anchors.tripDeath.afterAchievedProp, 0.0)
  D(string.format("tripDeath guard applied ok=%s/%s", tostring(ok1), tostring(ok2)))
end

local function restoreTripDeath()
  if not state.appliedTripDeath then return end
  local rule = nil
  if state.rulePath then
    local candidate = PF.Conn.StaticFind(state.rulePath)
    if PF.Conn.IsValid(candidate) then rule = candidate end
  end
  if not PF.Conn.IsValid(rule) then
    local current = getRule()
    if PF.Conn.IsValid(current) then
      local okN, nm = pcall(function() return current:GetFullName() end)
      local curFull = okN and tostring(nm) or ""
      if state.ruleFullName and curFull == state.ruleFullName then
        rule = current
      end
    end
  end
  if not PF.Conn.IsValid(rule) then
    W("tripDeath guard restore: rule object not loaded yet, will retry on next map")
    return
  end
  if state.origTripDeathChance ~= nil then PF.Values.Set(rule, anchors.tripDeath.chanceProp, state.origTripDeathChance) end
  if state.origTripDeathAfterAchieved ~= nil then PF.Values.Set(rule, anchors.tripDeath.afterAchievedProp, state.origTripDeathAfterAchieved) end
  L(string.format("tripDeath guard restored Chance=%s AfterAchieved=%s (%s)",
    tostring(state.origTripDeathChance), tostring(state.origTripDeathAfterAchieved), tostring(state.rulePath)))
  state.appliedTripDeath = false
  state.ruleFullName = nil
  state.rulePath = nil
  state.origTripDeathChance = nil
  state.origTripDeathAfterAchieved = nil
end

-- Guard 2 (PERDITION): if a 99-mode loss happens with 0 candles, grant a candle
-- before the vanilla resolve runs so it burns it and routes to the candle-loss retry.
local function enforceCandleGrant(source)
  if not config.enabled then return false end
  if config.suppressIn99Only and not is99Mode() then return false end
  local prog = PF.Game.GetProgressSubsystem()
  if not PF.Conn.IsValid(prog) then return false end
  local candles, propName = readCandles(prog)
  if type(candles) ~= "number" then
    W("candle property not found (candidates: " .. table.concat(config.candlePropCandidates or {}, ",") .. ")")
    return false
  end
  if candles > 0 then return false end
  local round = PF.Values.Get(prog, "CurrentRound") or state.round or 0
  local label = "PERDITION (candle-grant path)"
  if config.dryRun then
    L(string.format("would-block %s source=%s %s=%s round=%s", label, tostring(source), tostring(propName), tostring(candles), tostring(round)))
    return true
  end
  if not config.candleLossRetrySameRound then return false end
  suppressTripDeathIn99()
  local okCall, errCall = PF.Conn.Call(prog, "SetLP", 1)
  local after = PF.Values.Get(prog, "CurrentLP")
  if after ~= 1 then
    PF.Values.Set(prog, "CurrentLP", 1)
    after = PF.Values.Get(prog, "CurrentLP")
  end
  L(string.format("blocked %s source=%s round=%s %s %s->%s (SetLP ok=%s err=%s)",
    label, tostring(source), tostring(round), tostring(propName), tostring(candles), tostring(after),
    tostring(okCall), tostring(errCall)))
  return true
end

local function isPlayerStatusComponent(st)
  if not PF.Conn.IsValid(st) then return false end
  local pst = PF.Game.GetPlayerStatus()
  if not PF.Conn.IsValid(pst) then return false end
  local same = false
  pcall(function() same = st:GetFullName() == pst:GetFullName() end)
  return same
end

-- Guard 3 fallback: bump player AlcoholMax to selfPollutionMinMax whenever it is <= 0 in 99 mode.
local function bumpPlayerMax(source)
  if not config.enabled then return false end
  if config.suppressIn99Only and not is99Mode() then return false end
  local pst = PF.Game.GetPlayerStatus()
  local prog = PF.Game.GetProgressSubsystem()
  local compBefore = PF.Conn.IsValid(pst) and PF.Values.Get(pst, "AlcoholMax") or nil
  local progBefore = PF.Conn.IsValid(prog) and PF.Values.Get(prog, "CurrentAlcoholMax") or nil
  local needComp = type(compBefore) == "number" and compBefore <= 0
  local needProg = type(progBefore) == "number" and progBefore <= 0
  if not needComp and not needProg then return false end
  local target = config.selfPollutionMinMax or 1
  if config.dryRun then
    L(string.format("would-block SELF_POLLUTION (max-bump source=%s) AlcoholMax=%s progressMax=%s target=%s round=%s",
      tostring(source), tostring(compBefore), tostring(progBefore), tostring(target), tostring(state.round)))
    return true
  end
  local compAfter, progAfter, okSet, errSet, progOk = compBefore, progBefore, nil, nil, nil
  if needComp and PF.Conn.IsValid(pst) then
    okSet, errSet = PF.Game.SetPlayerAlcoholMax(target)
    compAfter = PF.Values.Get(pst, "AlcoholMax")
    if type(compAfter) ~= "number" or compAfter <= 0 then
      PF.Values.Set(pst, "AlcoholMax", target)
      compAfter = PF.Values.Get(pst, "AlcoholMax")
    end
  end
  if needProg and PF.Conn.IsValid(prog) then
    progOk = PF.Conn.Call(prog, "SetAlcoholMax", target)
    progAfter = PF.Values.Get(prog, "CurrentAlcoholMax")
    if type(progAfter) ~= "number" or progAfter <= 0 then
      PF.Values.Set(prog, "CurrentAlcoholMax", target)
      progAfter = PF.Values.Get(prog, "CurrentAlcoholMax")
    end
  end
  L(string.format("blocked SELF-POLLUTION (max-bump source=%s) AlcoholMax %s->%s progressMax %s->%s (SetPlayerAlcoholMax ok=%s err=%s progOk=%s) round=%s",
    tostring(source), tostring(compBefore), tostring(compAfter), tostring(progBefore), tostring(progAfter),
    tostring(okSet), tostring(errSet), tostring(progOk), tostring(state.round)))
  return true
end

-- Guard 2 (natural-loss catch): as soon as the player is at/over the alcohol limit
-- in 99 mode, grant the retry candle before the judge/lose flow resolves.
local function playerIsBustedNow()
  local pst = PF.Game.GetPlayerStatus()
  if not PF.Conn.IsValid(pst) then return false end
  local busted = PF.Values.Get(pst, "bBusted")
  if busted == true then return true end
  local cur = PF.Values.Get(pst, "AlcoholCurrent")
  local max = PF.Values.Get(pst, "AlcoholMax")
  return type(cur) == "number" and type(max) == "number" and max > 0 and cur >= max
end

local function guardBustCandle(source)
  if not config.enabled then return end
  if config.suppressIn99Only and not is99Mode() then return end
  state.in99 = true
  if not playerIsBustedNow() then return end
  local prog = PF.Game.GetProgressSubsystem()
  if not PF.Conn.IsValid(prog) then return end
  local lp = PF.Values.Get(prog, "CurrentLP")
  if type(lp) == "number" and lp > 0 then return end
  enforceCandleGrant(source)
end

-- Guard 3 primary: clamp SetAlcoholMax(<=0) to selfPollutionMinMax so AlcoholMax never reaches 0 in 99 mode.
PF.Hooks.Register("ChallengeBadEndBlocklist:PlayerSetAlcoholMax",
  "/Script/Bacchus.BCS_DrinkerStatusComponent:SetAlcoholMax",
  function(self, valueParam)
    local st = unwrap(self)
    if not isPlayerStatusComponent(st) then return end
    local val = unwrap(valueParam)
    if type(val) ~= "number" or val > 0 then return end
    if not config.enabled then return end
    if config.suppressIn99Only and not is99Mode() then return end
    state.in99 = true
    local target = config.selfPollutionMinMax or 1
    if config.dryRun then
      L(string.format("would-block SELF_POLLUTION (max-clamp component) SetAlcoholMax %s->%s round=%s",
        tostring(val), tostring(target), tostring(state.round)))
      return
    end
    local okSet, errSet = pcall(function() valueParam:set(target) end)
    L(string.format("blocked SELF_POLLUTION (max-clamp component) SetAlcoholMax %s->%s paramSet=%s round=%s (err=%s)",
      tostring(val), tostring(target), tostring(okSet), tostring(state.round), tostring(errSet)))
  end,
  function(self)
    local st = unwrap(self)
    if not isPlayerStatusComponent(st) then return end
    if not config.enabled then return end
    if config.suppressIn99Only and not is99Mode() then return end
    local after = PF.Values.Get(st, "AlcoholMax")
    if type(after) == "number" and after <= 0 then
      local target = config.selfPollutionMinMax or 1
      PF.Values.Set(st, "AlcoholMax", target)
      local after2 = PF.Values.Get(st, "AlcoholMax")
      L(string.format("blocked SELF_POLLUTION (max-clamp component post) AlcoholMax %s->%s round=%s",
        tostring(after), tostring(after2), tostring(state.round)))
    end
    guardBustCandle("max-below-current")
  end)

PF.Hooks.Register("ChallengeBadEndBlocklist:ProgressSetAlcoholMax",
  "/Script/Bacchus.BCS_PlayerProgressSubsystem:SetAlcoholMax",
  function(self, valueParam)
    local prog = unwrap(self)
    if not PF.Conn.IsValid(prog) then return end
    local val = unwrap(valueParam)
    if type(val) ~= "number" or val > 0 then return end
    if not config.enabled then return end
    if config.suppressIn99Only and not is99Mode() then return end
    state.in99 = true
    local target = config.selfPollutionMinMax or 1
    if config.dryRun then
      L(string.format("would-block SELF_POLLUTION (max-clamp progress) SetAlcoholMax %s->%s round=%s",
        tostring(val), tostring(target), tostring(state.round)))
      return
    end
    local okSet, errSet = pcall(function() valueParam:set(target) end)
    local after = PF.Values.Get(prog, "CurrentAlcoholMax")
    if type(after) ~= "number" or after <= 0 then
      PF.Values.Set(prog, "CurrentAlcoholMax", target)
      after = PF.Values.Get(prog, "CurrentAlcoholMax")
    end
    L(string.format("blocked SELF_POLLUTION (max-clamp progress) SetAlcoholMax %s->%s paramSet=%s err=%s now=%s round=%s",
      tostring(val), tostring(target), tostring(okSet), tostring(errSet), tostring(after), tostring(state.round)))
  end,
  function(self)
    local prog = unwrap(self)
    if not PF.Conn.IsValid(prog) then return end
    if not config.enabled then return end
    if config.suppressIn99Only and not is99Mode() then return end
    local after = PF.Values.Get(prog, "CurrentAlcoholMax")
    if type(after) == "number" and after <= 0 then
      local target = config.selfPollutionMinMax or 1
      PF.Values.Set(prog, "CurrentAlcoholMax", target)
      local after2 = PF.Values.Get(prog, "CurrentAlcoholMax")
      L(string.format("blocked SELF_POLLUTION (max-clamp progress post) CurrentAlcoholMax %s->%s round=%s",
        tostring(after), tostring(after2), tostring(state.round)))
    end
  end)

-- Natural loss path hooks: the vanilla judge does not call DrinkerStatusComponent:Bust(),
-- so catch the bust condition at alcohol writes and at LP decrement / gameover hooks.
PF.Hooks.Register("ChallengeBadEndBlocklist:SetCurrentAlcohol",
  "/Script/Bacchus.BCS_DrinkerStatusComponent:SetCurrentAlcohol",
  nil,
  function(self)
    local st = unwrap(self)
    if not isPlayerStatusComponent(st) then return end
    guardBustCandle("alcohol>=max")
  end)

PF.Hooks.Register("ChallengeBadEndBlocklist:AddCurrentAlcohol",
  "/Script/Bacchus.BCS_DrinkerStatusComponent:AddCurrentAlcohol",
  nil,
  function(self)
    local st = unwrap(self)
    if not isPlayerStatusComponent(st) then return end
    guardBustCandle("alcohol>=max")
  end)

PF.Hooks.Register("ChallengeBadEndBlocklist:Drink",
  "/Script/Bacchus.BCS_DrinkerStatusComponent:Drink",
  nil,
  function(self)
    local st = unwrap(self)
    if not isPlayerStatusComponent(st) then return end
    guardBustCandle("drink")
  end)

PF.Hooks.Register("ChallengeBadEndBlocklist:DecreaseLP",
  "/Script/Bacchus.BCS_PlayerProgressSubsystem:DecreaseLP",
  function(self)
    local prog = unwrap(self)
    if not PF.Conn.IsValid(prog) then return end
    local mode = is99Mode()
    if config.suppressIn99Only and not mode then return end
    local lpBefore = PF.Values.Get(prog, "CurrentLP")
    if config.enabled and not config.dryRun and type(lpBefore) == "number" and lpBefore <= 0 then
      -- set 2 so the vanilla decrement leaves >= 1 (a candle still in hand)
      local ok = PF.Conn.Call(prog, "SetLP", 2)
      local after = PF.Values.Get(prog, "CurrentLP")
      if type(after) ~= "number" or after <= 1 then
        PF.Values.Set(prog, "CurrentLP", 2)
        after = PF.Values.Get(prog, "CurrentLP")
      end
      L(string.format("blocked PERDITION (candle-grant path) source=decrease-lp CurrentLP %s->%s (pre-burn leaves >=1) SetLP ok=%s",
        tostring(lpBefore), tostring(after), tostring(ok)))
    end
  end, nil)

PF.Hooks.Register("ChallengeBadEndBlocklist:ApplyGameOverGrowth",
  "/Script/Bacchus.BCS_PlayerProgressSubsystem:ApplyGameOverGrowth",
  function(self)
    local prog = unwrap(self)
    if not PF.Conn.IsValid(prog) then return end
    local mode = is99Mode()
    if config.enabled and mode then
      guardBustCandle("apply-game-over-growth")
    end
  end, nil)

-- Periodic safety net: keeps player AlcoholMax >= 1 while inside 99 mode (catches direct property writes).
local nextMaxTick = 0
PF.Values.RegisterTick("ChallengeBadEndBlocklist:MaxGuard", function()
  if not config.enabled then return end
  if not is99Mode() then
    state.in99 = false
    return
  end
  state.in99 = true
  bumpPlayerMax("tick")
  guardBustCandle("tick")
end, function()
  if not config.enabled then return false end
  if not state.in99 then return false end
  local now = os.clock()
  if now >= nextMaxTick then
    nextMaxTick = now + 0.2
    return true
  end
  return false
end)

-- Guard 2 entry: player Bust pre-hook
PF.Hooks.Register("ChallengeBadEndBlocklist:PlayerBust", anchors.bust.fn, function(self)
  local st = unwrap(self)
  if not isPlayerStatusComponent(st) then return end
  if config.suppressIn99Only and not is99Mode() then return end
  state.in99 = true
  enforceCandleGrant("bust")
end, nil)

-- Guard 3 fallback at glass choice: bump max if it somehow became <=0.
local function onGlassPre(self, glass)
  if not config.enabled then return end
  if config.suppressIn99Only and not is99Mode() then return end
  state.in99 = true
  bumpPlayerMax("glass-select")
  guardBustCandle("glass-select")
end

PF.Game.OnGlassSelected("ChallengeBadEndBlocklist:GlassChoice", onGlassPre, nil)

-- Guard 4 (ending resolver): blocked EndingID in 99 mode.
local function onAchieveEndingPre(self, endingIdParam)
  local id = unwrap(endingIdParam)
  if type(id) ~= "number" then
    return
  end
  local sem = blockedSet[id]
  if not sem then return end
  if not config.enabled then return end
  if config.suppressIn99Only and not is99Mode() then return end
  local round = refreshRound()
  if config.dryRun then
    L(string.format("would-block %s (ending-guard) id=%s round=%s", sem, tostring(id), tostring(round)))
    return
  end
  L(string.format("blocked %s (ending-guard) id=%s round=%s", sem, tostring(id), tostring(round)))
  -- Best-effort neutralisation: no Lua hook can cancel the UFunction, so rewrite
  -- the EndingID argument to 0 (no ending definition) before the call body runs.
  local rewritten = false
  local okSet, setErr = pcall(function()
    if endingIdParam ~= nil and type(endingIdParam) == "userdata" then
      local okM, hasSet = pcall(function() return endingIdParam.set end)
      if okM and hasSet then
        endingIdParam:set(0)
        rewritten = true
      end
    end
  end)
  if not okSet or not rewritten then
    W("ending-guard could not rewrite EndingID param: " .. tostring(setErr))
  end
  -- Emergency: keep the retry candle available if the loss path already cleared it.
  local prog = unwrap(self)
  if PF.Conn.IsValid(prog) and config.candleLossRetrySameRound then
    local lp = PF.Values.Get(prog, "CurrentLP")
    if type(lp) == "number" and lp <= 0 then
      PF.Conn.Call(prog, "SetLP", 1)
    end
  end
end

PF.Hooks.Register("ChallengeBadEndBlocklist:EndingResolve", anchors.endings.resolveFn, onAchieveEndingPre, nil)

local function tryHook(name, path, pre, post)
  local list = PF.Hooks.List()
  if list[name] then return true end
  local ok, err = pcall(function() return PF.Hooks.Register(name, path, pre, post) end)
  if not ok then W("hook registration failed " .. name .. " -> " .. tostring(err)) end
  return ok
end

-- Extension (config.neutralFamOnLoss, default off): in 99 mode, drop Fam's reaction animations from
-- CS_Battle_Lose and play her normal idle instead. PlayFamAnim commands call native code, so the
-- script asset is patched in memory and put back once the retry scripts start.
local LOSE_SCRIPT = "CS_Battle_Lose.CS_Battle_Lose"
local patchedCommands = {} -- { owner = UObject, index = int, original = UObject }

local function className(obj)
  local ok, name = pcall(function() return obj:GetClass():GetFName():ToString() end)
  return ok and name or ""
end

local function restoreLoseScript()
  if #patchedCommands == 0 then return end
  for _, p in ipairs(patchedCommands) do
    if p.owner:IsValid() and p.original:IsValid() then
      p.owner.Commands[p.index] = p.original
    end
  end
  L("neutral-fam: restored " .. #patchedCommands .. " command(s) in CS_Battle_Lose")
  patchedCommands = {}
end

-- Visits the script and every Switch case: each owns a Commands array.
local function walkCommands(owner, visit, depth)
  if depth > 4 then return end
  local commands = owner.Commands
  for i = 1, commands:GetArrayNum() do
    local cmd = unwrap(commands[i])
    if cmd and cmd:IsValid() then
      local name = className(cmd)
      visit(owner, i, cmd, name)
      if name == "CBS_Command_Switch" then
        for c = 1, cmd.Cases:GetArrayNum() do
          local case = unwrap(cmd.Cases[c])
          if case and case:IsValid() then walkCommands(case, visit, depth + 1) end
        end
      end
    end
  end
end

local function playFamIdle()
  local world = PF.Conn.GetWorld()
  local class = PF.Conn.StaticFind("/Script/Bacchus.BCS_AsyncAction_PlayFamAnimation")
  if not PF.Conn.IsValid(world) or not PF.Conn.IsValid(class) then
    W("neutral-fam: world or PlayFamAnimation class unavailable")
    return
  end
  local action = StaticConstructObject(class, world)
  action:PlayFamAnimation(world, { TagName = FName(config.neutralFamAnimTag) }, 0)
  L("neutral-fam: played " .. config.neutralFamAnimTag)
end

local function neutralizeLoseScript(script)
  if #patchedCommands > 0 then return end -- several hooks report the same run
  local comment, targets = nil, {}
  walkCommands(script, function(owner, index, cmd, name)
    if name == "CBS_Command_Comment" then
      comment = comment or cmd
    elseif string.find(name, "PlayFam", 1, true) then
      targets[#targets + 1] = { owner = owner, index = index, original = cmd }
    end
  end, 0)
  if not comment or #targets == 0 then
    W("neutral-fam: nothing patched (comment=" .. tostring(comment ~= nil) .. " targets=" .. #targets .. ")")
    return
  end
  for _, t in ipairs(targets) do
    t.owner.Commands[t.index] = comment
    patchedCommands[#patchedCommands + 1] = t
  end
  L("neutral-fam: replaced " .. #targets .. " PlayFam command(s)")
  ExecuteWithDelay(200, function()
    ExecuteInGameThread(function()
      local ok, err = pcall(playFamIdle)
      if not ok then W("neutral-fam: idle playback failed: " .. tostring(err)) end
    end)
  end)
end

local function onScriptForNeutralFam(script, full)
  if string.find(full, LOSE_SCRIPT, 1, true) then
    if config.enabled and config.neutralFamOnLoss and not config.dryRun and is99Mode() then
      neutralizeLoseScript(script)
    else
      restoreLoseScript()
    end
  elseif string.find(full, "CS_Search_StartFromLose", 1, true) or string.find(full, "CS_Battle_Start", 1, true) then
    restoreLoseScript()
  end
end

local function onScriptRun(assetParam)
  local script = unwrap(assetParam)
  if not PF.Conn.IsValid(script) then return end
  local ok, err = pcall(function() onScriptForNeutralFam(script, script:GetFullName()) end)
  if not ok then W("neutral-fam failed: " .. tostring(err)) end
end

tryHook("ChallengeBadEndBlocklist:ScriptRun", "/Script/ChobiScript.CBS_ScriptSubsystem:RunScript",
  function(self, worldCtx, asset) onScriptRun(asset) end, nil)
tryHook("ChallengeBadEndBlocklist:ScriptLibRun", "/Script/ChobiScript.CBS_ScriptLibrary:RunScript",
  function(self, worldCtx, asset) onScriptRun(asset) end, nil)
tryHook("ChallengeBadEndBlocklist:ScriptAsyncRun", "/Script/ChobiScript.CBS_AsyncAction_RunScript:RunScriptAsync",
  function(self, worldCtx, asset) onScriptRun(asset) end, nil)
tryHook("ChallengeBadEndBlocklist:ScriptInstanceStart", "/Script/ChobiScript.CBS_ScriptInstance:Start",
  function(self, asset) onScriptRun(asset) end, nil)
tryHook("ChallengeBadEndBlocklist:ScriptCreateInstance", "/Script/ChobiScript.CBS_ScriptSubsystem:CreateInstance",
  function(self, worldCtx, asset) onScriptRun(asset) end, nil)

-- State transitions: keep the player max bumped before entering the next state.
tryHook("ChallengeBadEndBlocklist:Transition", anchors.stateAbilities.transitionsFn, function()
  if config.enabled and is99Mode() then
    state.in99 = true
    bumpPlayerMax("transition")
  end
end, nil)

-- Map lifecycle: clear/refresh state, apply tripDeath suppression only in 99 mode, restore otherwise.
PF.Hooks.OnMapLoaded(function(engine, worldName)
  local world = PF.Conn.GetWorld()
  local wName = PF.Conn.IsValid(world) and world:GetFullName() or tostring(unwrap(worldName))
  L("Map loaded: " .. wName)
  pcall(function()
    ExecuteWithDelay(2500, function()
      ExecuteInGameThread(function()
        local ok, err = pcall(function()
          refreshRound()
          restoreLoseScript()
          local mode = is99Mode()
          state.in99 = mode
          if mode then
            if config.enabled and not config.dryRun then suppressTripDeathIn99() end
            bumpPlayerMax("map-load")
            local prog = PF.Game.GetProgressSubsystem()
            local lp = PF.Conn.IsValid(prog) and PF.Values.Get(prog, "CurrentLP") or nil
            L(string.format("99 mode detected after map load: round=%s CurrentLP=%s dryRun=%s", tostring(state.round), tostring(lp), tostring(config.dryRun)))
          else
            restoreTripDeath()
          end
        end)
        if not ok then W("map-load handler failed: " .. tostring(err)) end
      end)
    end)
  end)
end)

-- Track round changes
tryHook("ChallengeBadEndBlocklist:SetRound", anchors.challenge.roundSetterFn, function(self, idx)
  local v = unwrap(idx)
  if type(v) == "number" then state.round = v end
  if config.enabled and is99Mode() then
    state.in99 = true
    bumpPlayerMax("set-round")
  end
end, nil)

-- F7 status / diagnostics hotkey (no UI)
local function statusLine()
  local prog = PF.Game.GetProgressSubsystem()
  local pst = PF.Game.GetPlayerStatus()
  local lp = PF.Conn.IsValid(prog) and PF.Values.Get(prog, "CurrentLP") or nil
  local maxlp = PF.Conn.IsValid(prog) and PF.Values.Get(prog, "CurrentMaxLP") or nil
  local pAlc = PF.Conn.IsValid(pst) and PF.Values.Get(pst, "AlcoholCurrent") or nil
  local pMax = PF.Conn.IsValid(pst) and PF.Values.Get(pst, "AlcoholMax") or nil
  local progMax = PF.Conn.IsValid(prog) and PF.Values.Get(prog, "CurrentAlcoholMax") or nil
  local rule = getRule()
  local tdc = PF.Conn.IsValid(rule) and PF.Values.Get(rule, anchors.tripDeath.chanceProp) or nil
  local tdca = PF.Conn.IsValid(rule) and PF.Values.Get(rule, anchors.tripDeath.afterAchievedProp) or nil
  return string.format("mode99=%s round=%s LP=%s/%s alc=%s/%s progMax=%s tripDeath=%s/%s dryRun=%s tripApplied=%s",
    tostring(is99Mode()), tostring(state.round), tostring(lp), tostring(maxlp),
    tostring(pAlc), tostring(pMax), tostring(progMax), tostring(tdc), tostring(tdca),
    tostring(config.dryRun), tostring(state.appliedTripDeath))
end

-- Debug hotkeys are only bound when config.debugHotkeys is on.
local function bindDebugKey(...)
  if config.debugHotkeys then PF.Gameplay.BindKey(...) end
end

bindDebugKey(Key.F7, {}, "ChallengeBadEndBlocklist_Status", function()
  local ok, err = pcall(function() L("STATUS " .. statusLine()) end)
  if not ok then W("F7 status failed: " .. tostring(err)) end
end)

-- Fast loss / flag setup for verification.
local function forcePlayerIntox(overkill)
  local pst = PF.Game.GetPlayerStatus()
  if not PF.Conn.IsValid(pst) then W("forceIntox: player status unavailable"); return end
  local mode = is99Mode()
  if config.suppressIn99Only and not mode then
    L("forceIntox ignored outside 99 mode (suppressIn99Only=true)")
    return
  end
  local maxAlc = PF.Values.Get(pst, "AlcoholMax")
  if type(maxAlc) ~= "number" then maxAlc = 0 end
  local margin = 10
  local rule = getRule()
  if PF.Conn.IsValid(rule) then
    local m = PF.Values.Get(rule, "OverkillAlcoholMargin")
    if type(m) == "number" and m > 0 then margin = m end
  end
  local target = maxAlc + (overkill and (margin + 5) or 1)
  local before = PF.Values.Get(pst, "AlcoholCurrent")
  local okSet, errSet = PF.Conn.Call(pst, "SetCurrentAlcohol", target, true)
  local after = PF.Values.Get(pst, "AlcoholCurrent")
  if type(after) ~= "number" or after < target then
    PF.Values.Set(pst, "AlcoholCurrent", target)
    after = PF.Values.Get(pst, "AlcoholCurrent")
  end
  L(string.format("FORCE INTOX(%s) mode99=%s round=%s max=%s margin=%s AlcoholCurrent %s->%s (SetCurrentAlcohol ok=%s err=%s)",
    overkill and "overkill" or "normal", tostring(mode), tostring(state.round), tostring(maxAlc), tostring(margin),
    tostring(before), tostring(after), tostring(okSet), tostring(errSet)))
  local okBust, errBust = PF.Conn.Call(pst, "Bust")
  L(string.format("FORCE INTOX Bust() call ok=%s err=%s", tostring(okBust), tostring(errBust)))
end

bindDebugKey(Key.F6, {}, "ChallengeBadEndBlocklist_ForceBust", function()
  local ok, err = pcall(function() forcePlayerIntox(false) end)
  if not ok then W("F6 forceBust failed: " .. tostring(err)) end
end)

bindDebugKey(Key.F9, {}, "ChallengeBadEndBlocklist_ForceOverkill", function()
  local ok, err = pcall(function() forcePlayerIntox(true) end)
  if not ok then W("F9 forceOverkill failed: " .. tostring(err)) end
end)

bindDebugKey(Key.F4, {}, "ChallengeBadEndBlocklist_RestoreMax", function()
  local ok, err = pcall(function()
    local pst = PF.Game.GetPlayerStatus()
    if not PF.Conn.IsValid(pst) then W("restoreMax: player status unavailable"); return end
    if config.suppressIn99Only and not is99Mode() then
      L("restoreMax ignored outside 99 mode")
      return
    end
    local prog = PF.Game.GetProgressSubsystem()
    local target = nil
    if PF.Conn.IsValid(prog) then
      local pm = PF.Values.Get(prog, "CurrentAlcoholMax")
      if type(pm) == "number" and pm > 0 then target = pm end
    end
    if not target then target = 15 end
    local beforeMax = PF.Values.Get(pst, "AlcoholMax")
    local beforeAlc = PF.Values.Get(pst, "AlcoholCurrent")
    local okSet, errSet = PF.Game.SetPlayerAlcoholMax(target)
    local okAlc, errAlc = PF.Conn.Call(pst, "SetCurrentAlcohol", 0, true)
    L(string.format("RESTORE MAX debug: AlcoholMax %s->%s AlcoholCurrent %s->%s target=%s (SetPlayerAlcoholMax ok=%s err=%s, SetCurrentAlcohol ok=%s err=%s) round=%s",
      tostring(beforeMax), tostring(PF.Values.Get(pst, "AlcoholMax")),
      tostring(beforeAlc), tostring(PF.Values.Get(pst, "AlcoholCurrent")),
      tostring(target), tostring(okSet), tostring(errSet), tostring(okAlc), tostring(errAlc), tostring(state.round)))
  end)
  if not ok then W("F4 restoreMax failed: " .. tostring(err)) end
end)

bindDebugKey(Key.F5, {}, "ChallengeBadEndBlocklist_ZeroMax", function()
  local ok, err = pcall(function()
    local pst = PF.Game.GetPlayerStatus()
    if not PF.Conn.IsValid(pst) then W("forceMaxZero: player status unavailable"); return end
    local okSet, errSet = PF.Game.SetPlayerAlcoholMax(0)
    local prog = PF.Game.GetProgressSubsystem()
    local progOk = nil
    if PF.Conn.IsValid(prog) then progOk = PF.Conn.Call(prog, "SetAlcoholMax", 0) end
    L(string.format("FORCE MAX 0 mode99=%s round=%s componentMax=%s progressMax=%s (SetPlayerAlcoholMax ok=%s err=%s progOk=%s) -> now pick a glass",
      tostring(is99Mode()), tostring(state.round),
      tostring(PF.Values.Get(pst, "AlcoholMax")),
      tostring(PF.Conn.IsValid(prog) and PF.Values.Get(prog, "CurrentAlcoholMax")),
      tostring(okSet), tostring(errSet), tostring(progOk)))
  end)
  if not ok then W("F5 forceMaxZero failed: " .. tostring(err)) end
end)

PF.Gameplay.RegisterCommand("cbeb_status", "ChallengeBadEndBlocklist status", function(params, fullCmd, out)
  local msg = statusLine()
  L("cmd:cbeb_status " .. msg)
  if out and out:IsValid() then out:Log(msg) end
end)

L("ready: dryRun=" .. tostring(config.dryRun) .. " neutralFamOnLoss=" .. tostring(config.neutralFamOnLoss) .. " debugHotkeys=" .. tostring(config.debugHotkeys))
