-- Restrictions: tracks when the game hides values from addons, event-driven (no per-tick polling).
--   pvp    PvP match restriction active (battlegrounds; speeds hidden)
--   map    Map restriction active (dungeons, battlegrounds; position unavailable)
--   stats  unit stats are secret right now (GetUnitSpeed is "SecretWhenUnitStatsRestricted")
-- Fires RESTRICTIONS_CHANGED (r) when any of them changes.

local _, ns = ...
local R = { pvp = false, map = false, stats = false }
ns.Restrictions = R

local function Secret(v) return issecretvalue and issecretvalue(v) end

-- A secret answer counts as "restricted". A missing API or an error counts as "not restricted",
-- so a broken check can never switch the position fallback off for good.
local function Active(kind)
	local api = C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
	local types = Enum and Enum.AddOnRestrictionType
	if not (api and types and types[kind] ~= nil) then return false end
	local ok, v = pcall(api, types[kind])
	if not ok then return false end
	if Secret(v) then return true end
	return v and true or false
end

local function StatsSecret()
	local fn = C_Secrets and C_Secrets.ShouldUnitStatsBeSecret
	if not fn then return false end
	local ok, v = pcall(fn)
	if not ok then return false end
	if Secret(v) then return true end
	return v and true or false
end

function R:Refresh()
	local pvp, map, stats = Active("PvPMatch"), Active("Map"), StatsSecret()
	if pvp == self.pvp and map == self.map and stats == self.stats then return end
	self.pvp, self.map, self.stats = pvp, map, stats
	ns.Fire("RESTRICTIONS_CHANGED", self)
end

-- short reason a value is missing, or nil when nothing is restricted
function R:Reason()
	if self.pvp then return "PvP" end
	if self.stats then return self.map and "instance" or "combat" end
	return nil
end

local frame = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_DISABLED",
	"PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED" }) do
	pcall(frame.RegisterEvent, frame, event) -- an event this client lacks is skipped
end
frame:SetScript("OnEvent", function()
	R:Refresh()
	-- "Activating" settles a frame later; check once more then
	if C_Timer and C_Timer.After then C_Timer.After(0, function() R:Refresh() end) end
end)

ns.On("INIT", function() R:Refresh() end)
