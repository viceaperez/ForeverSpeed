-- Headless test: stubs the WoW API, loads the addon in toc order, checks behaviour.
-- Run from tests/: npm install && npm test
-- headless WoW API stubs
math.atan2 = math.atan2 or math.atan
unpack = table.unpack
_G.tinsert = table.insert
function strsplit(sep, s) local t = {} for p in (s..sep):gmatch("(.-)%"..sep) do t[#t+1]=p end return table.unpack(t) end
local frames = {}
local Obj = {}
Obj.__index = function(t, k)
  local v = rawget(Obj, k); if v then return v end
  if k == "TitleText" or k == "Low" or k == "High" or k == "SetBackdrop" then return nil end
  return function() end -- any unknown method: no-op
end
function Obj:SetScript(n, f) self.scripts[n] = f end
function Obj:GetScript(n) return self.scripts[n] end
function Obj:RegisterEvent(e) self.events[e] = true end
function Obj:Show() self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
function Obj:Hide() self.shown = false end
function Obj:SetShown(v) if v then self:Show() else self:Hide() end end
function Obj:IsShown() return self.shown end
function Obj:SetText(t) self.text = t end
function Obj:GetText() return self.text end
function Obj:GetStringWidth() return 50 end
function Obj:SetChecked(v) self.checked = v end
function Obj:GetChecked() return self.checked end
function Obj:SetValue(v) self.value = v; if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end end
function Obj:GetPoint() return "CENTER", nil, "CENTER", 10, 20 end
function Obj:GetWidth() return 140 end
function Obj:GetCenter() return 100, 100 end
function Obj:GetEffectiveScale() return 1 end
function Obj:SetScale(s) self.scale = s end
function Obj:SetPoint(...) self.point = {...} end
function Obj:CreateFontString() return New() end
function Obj:CreateTexture() return New() end
function Obj:StartMoving() end
function Obj:StopMovingOrSizing() end
function New(name) local o = setmetatable({scripts={}, events={}, shown=true, name=name}, Obj); o.Text = setmetatable({scripts={},events={}}, Obj); frames[#frames+1]=o; if name then _G[name]=o end return o end
function CreateFrame(_, name) return New(name) end
UIParent = New("UIParent"); Minimap = New("Minimap"); GameTooltip = New("GameTooltip")
UISpecialFrames = {}
SlashCmdList = {}
Settings = { RegisterCanvasLayoutCategory = function() return {} end, RegisterAddOnCategory = function() end }
local now = 0; function GetTime() return now end
function GetCursorPosition() return 0, 0 end
SPEED = { player = {7, 7}, target = {9.8, 9.8} }
TARGET = true
function UnitExists(u) return u == "player" or (u == "target" and TARGET) end
function UnitName() return "Rogue" end
function GetUnitSpeed(u) local s = SPEED[u]; return s[1], s[2] end
function UnitPosition() return nil end
function IsAltKeyDown() return false end IsShiftKeyDown = IsAltKeyDown; IsControlKeyDown = IsAltKeyDown
-- fake LDB
local ldbObj
LibStub = function(name) return { NewDataObject = function(_, n, o) ldbObj = o; return o end } end

-- load addon
local root = arg_root
local ns = {}
for _, f in ipairs(FILES) do
  assert(load(f.src, f.name))("ForeverSpeed", ns)
end
local function fire(ev, ...) for _, fr in ipairs(frames) do if fr.events[ev] then fr.scripts.OnEvent(fr, ev, ...) end end end
local function tick() now = now + 0.2; for _, fr in ipairs(frames) do if fr.scripts.OnUpdate and fr.shown ~= false then fr.scripts.OnUpdate(fr, 0.2) end end end
local function check(name, got, want) print((got == want and "PASS " or "FAIL ") .. name .. "  got=" .. tostring(got) .. (got == want and "" or ("  want=" .. tostring(want)))) end

ForeverSpeedDB = { units = "pct", point = { "TOP", "UIParent", "TOP", 5, 5 } } -- old 1.1 saved vars
fire("ADDON_LOADED", "ForeverSpeed"); fire("PLAYER_LOGIN"); tick()
check("db point kept", ForeverSpeedDB.point[1], "TOP")
check("titan defaults merged", ForeverSpeedDB.titan.showDiff, true)
check("broker text", ldbObj.text, "100% | 140% | |cffff3030-40%|r")
check("display shown", ForeverSpeedFrame:IsShown(), true)
check("minimap shown", ForeverSpeedMinimapButton:IsShown(), true)

SlashCmdList.FOREVERSPEED("units"); tick()
check("/fspeed units", ForeverSpeedDB.units, "yds")
SlashCmdList.FOREVERSPEED("mode"); check("/fspeed mode", ForeverSpeedDB.mode, "max")
SlashCmdList.FOREVERSPEED("mode")
SlashCmdList.FOREVERSPEED("minimap"); check("/fspeed minimap hides", ForeverSpeedMinimapButton:IsShown(), false)
SlashCmdList.FOREVERSPEED("hide"); check("/fspeed hide", ForeverSpeedFrame:IsShown(), false)
SlashCmdList.FOREVERSPEED("scale 9"); check("scale clamped", ForeverSpeedFrame.scale, 3)
SlashCmdList.FOREVERSPEED("reset"); check("reset scale", ForeverSpeedFrame.scale, 1)
check("reset point", ForeverSpeedFrame.point[1], "CENTER")

-- settings window
ForeverSpeedSettings:Hide()
SlashCmdList.FOREVERSPEED(""); check("/fspeed opens settings", ForeverSpeedSettings:IsShown(), true)
check("slider shows scale", ForeverSpeedSlider1.value, 1)
ForeverSpeedSlider1:SetValue(1.53); check("slider sets scale (stepped)", ForeverSpeedDB.scale, 1.55)
check("slider rescales display", ForeverSpeedFrame.scale, 1.55)

ns.Set("titan.labels", true); ns.Set("titan.showMe", false); tick()
check("titan filter+labels", ldbObj.text, "Tgt 140%  Diff |cffff3030-40%|r")
ns.Set("titan.color", false); ns.Set("titan.units", "both"); tick()
check("titan both/no color", ldbObj.text, "Tgt 140% (9.8)  Diff -40% (-2.8)")
TARGET = false; tick(); check("no target text", ldbObj.text, "|cff808080no target|r")

-- secret target speed
TARGET = true; issecretvalue = function(v) return v == 9.8 end; tick()
check("secret target -> dash", ldbObj.text, "Tgt |cff808080--|r  Diff |cff808080--|r")
SlashCmdList.FOREVERSPEED("bogus")

---------------------------------------------------------------------------
-- Combat: values hidden by the game ("secret")
---------------------------------------------------------------------------
local SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
issecretvalue = function(v) return v == SECRET end
ns.Set("titan.showMe", true); ns.Set("titan.units", "pct"); ns.Set("titan.labels", false)

-- your speed hidden, position readable: falls back to measured speed (7 yd/s run)
SPEED.player = { SECRET, SECRET }
local px = 0
UnitPosition = function() px = px + 1.4; return 0, px, 0, 1 end -- 1.4 yd per 0.2 s tick
for _ = 1, 15 do tick() end
check("secret player -> position fallback", ns.Speed.state.meSource, "position")
check("fallback speed ~100%", (ldbObj.text:match("^(%d+)%%")), "100")

-- position hidden too: dash, no error
UnitPosition = function() return SECRET, SECRET, 0, 1 end; tick()
check("secret position -> dash", ns.Speed.state.me, nil)

-- position read throws: no error
UnitPosition = function() error("restricted") end; tick()
check("erroring UnitPosition -> dash", ns.Speed.state.me, nil)

-- instance id secret but coordinates readable: still measures
local px2 = 0
UnitPosition = function() px2 = px2 + 1.4; return 0, px2, 0, SECRET end
for _ = 1, 15 do tick() end
check("secret instance id -> still measures", ns.Speed.state.meSource, "position")

-- target existence hidden: treated as no target, no error
SPEED.player = { 7, 7 }
UnitExists = function(u) if u == "target" then return SECRET end return true end; tick()
check("secret UnitExists -> no target", ns.Speed.state.hasTarget, false)

-- target speed hidden while target exists
UnitExists = function() return true end
SPEED.target = { SECRET, SECRET }; tick()
check("secret target speed -> dash source none", ns.Speed.state.tgSource, nil)

---------------------------------------------------------------------------
-- /fspeed debug
---------------------------------------------------------------------------
local out = {}
local realPrint = print
print = function(s) out[#out + 1] = s end
InCombatLockdown = function() return true end
C_Secrets = { ShouldUnitStatsBeSecret = function() return true end }
TitanPanelForeverSpeedButton = New(); TitanPanelForeverSpeedButton.GetWidth = function() return 80 end
TitanPanelForeverSpeedButtonText = New(); TitanPanelForeverSpeedButtonText.GetStringWidth = function() return 140 end
SlashCmdList.FOREVERSPEED("debug"); tick()
SlashCmdList.FOREVERSPEED("debug")
print = realPrint
local all = table.concat(out, "\n")
check("debug prints combat state", all:find("combat=yes", 1, true) ~= nil, true)
check("debug shows source", all:find("[api]", 1, true) ~= nil, true)
check("debug flags hidden target speed", all:find("SECRET", 1, true) ~= nil, true)
check("debug detects Titan overflow", all:find("OVERFLOWS", 1, true) ~= nil, true)
check("debug has no errors", all:find("debug error", 1, true) == nil, true)
check("debug turns off", all:find("debug off", 1, true) ~= nil, true)

---------------------------------------------------------------------------
-- Battleground: PvPMatch + Map restrictions, stats secret (knowledge/14 probe, 14c §6.6)
---------------------------------------------------------------------------
local SECRET_STR = setmetatable({}, { __tostring = function() return "<secret string>" end })
issecretvalue = function(v) return v == SECRET or v == SECRET_STR end
-- real secrets keep their type: make the stand-ins report number / string like the game does
local realType = type
type = function(v) if v == SECRET then return "number" elseif v == SECRET_STR then return "string" end return realType(v) end
Enum = { AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4, Chat = 5 } }
local ACTIVE = {}
C_RestrictedActions = { IsAddOnRestrictionActive = function(t) return ACTIVE[t] == true end }
local statsSecret = false
C_Secrets = { ShouldUnitStatsBeSecret = function() return statsSecret end }
C_StringUtil = { RoundToNearestString = function(v) if v == SECRET then return SECRET_STR end return tostring(v) end }
C_Timer = { After = function(_, fn) fn() end }
InCombatLockdown = function() return false end
UnitExists = function() return true end
UnitName = function() return SECRET end
local posCalls = 0
UnitPosition = function() posCalls = posCalls + 1; return 0, 0, 0, 1 end
ns.Set("titan.labels", false); ns.Set("titan.showMe", true); ns.Set("titan.showTarget", true); ns.Set("titan.showDiff", true)
ns.Set("showFrame", true)

ACTIVE[3], ACTIVE[4], statsSecret = true, true, true
SPEED.player, SPEED.target = { SECRET, SECRET }, { SECRET, SECRET }
fire("ADDON_RESTRICTION_STATE_CHANGED", 3, 2)
posCalls = 0
for _ = 1, 5 do tick() end
check("bg: pvp restriction tracked", ns.Restrictions.pvp, true)
check("bg: reason", ns.Restrictions:Reason(), "PvP")
check("bg: no position polling under Map", posCalls, 0)
check("bg: titan says why", ldbObj.text, "|cff808080hidden (PvP)|r")
check("bg: titan text is a plain string", type(ldbObj.text), "string")
local function shown(v) for _, fr in ipairs(frames) do if fr.text == v then return true end end return false end
check("bg: box shows hidden speed", shown(SECRET_STR), true)
check("bg: box diff explains", shown("|cff808080hidden (PvP)|r"), true)

local lines = {}
local tt = { AddLine = function(_, l) lines[#lines + 1] = { l } end,
	AddDoubleLine = function(_, l, r) lines[#lines + 1] = { l, r } end }
ns.ShowTooltip(tt, {})
local gotYou, gotTarget, gotReason = false, false, false
for _, l in ipairs(lines) do
	if l[1] == "You" and l[2] == SECRET_STR then gotYou = true end
	if l[1] == "Target" and l[2] == SECRET_STR then gotTarget = true end
	if type(l[1]) == "string" and l[1]:find("PvP matches", 1, true) then gotReason = true end
end
check("bg: tooltip shows your hidden speed", gotYou, true)
check("bg: tooltip hides secret target name", gotTarget, true)
check("bg: tooltip explains", gotReason, true)

-- friendly target readable while you are hidden: Titan shows its number, not "hidden"
SPEED.target = { 9.8, 9.8 }; tick()
check("bg: readable target still shown", ldbObj.text, "|cff808080--|r | 140% | |cff808080--|r")

-- leaving the battleground
ACTIVE[3], ACTIVE[4], statsSecret = false, false, false
SPEED.player = { 7, 7 }
fire("PLAYER_ENTERING_WORLD"); tick()
check("left bg: reason cleared", ns.Restrictions:Reason(), nil)
check("left bg: numbers back (colors off earlier)", ldbObj.text, "100% | 140% | -40%")
check("left bg: position polled again", posCalls > 0, true)

-- combat-only stats restriction (open world): reason "combat"
statsSecret = true; fire("PLAYER_REGEN_DISABLED")
check("combat: reason", ns.Restrictions:Reason(), "combat")
statsSecret = false; fire("PLAYER_REGEN_ENABLED")

-- minimap tooltip uses its own frame, not GameTooltip
check("minimap uses own tooltip", ForeverSpeedTooltip ~= nil, true)

-- a restriction check that errors must not block anything
C_RestrictedActions = { IsAddOnRestrictionActive = function() error("boom") end }
C_Secrets = { ShouldUnitStatsBeSecret = function() error("boom") end }
fire("PLAYER_ENTERING_WORLD")
check("erroring restriction APIs -> not restricted", ns.Restrictions.map or ns.Restrictions.pvp or ns.Restrictions.stats, false)
