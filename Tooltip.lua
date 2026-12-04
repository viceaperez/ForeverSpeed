-- Tooltip: the speed breakdown shared by the minimap button and the Titan/LDB plugin.
-- Each caller passes its own click hints. Hidden (secret) speeds are shown as text:
-- AddDoubleLine accepts secret strings from addon code (knowledge/14 probe Q6).

local _, ns = ...
local F = ns.Format

local REASONS = {
	PvP = "The game hides speeds from addons in PvP matches.",
	instance = "The game hides speeds from addons here.",
	combat = "The game hides speeds from addons in this fight.",
}

-- the target's name, or nil when the game keeps it secret
local function TargetName()
	local name = UnitName("target")
	if type(name) ~= "string" or (issecretvalue and issecretvalue(name)) then return nil end
	return name
end

function ns.ShowTooltip(tt, hints)
	local s, units = ns.Speed.state, ns.db.units
	local reason = ns.Restrictions:Reason()
	tt:AddLine("ForeverSpeed")
	tt:AddDoubleLine("You", F.Display(s.me, s.meHidden, units, reason), 1, 1, 1)
	if s.hasTarget then
		local name = TargetName()
		tt:AddDoubleLine(name and ("Target (" .. name .. ")") or "Target",
			F.Display(s.tg, s.tgHidden, units, reason), 1, 1, 1)
		if s.me ~= nil and s.tg ~= nil then
			local d, word = F.Delta(s.me, s.tg, units, true)
			tt:AddDoubleLine("Diff (you - target)", d .. (word ~= "" and (" " .. word) or ""), 1, 1, 1)
		else
			tt:AddDoubleLine("Diff (you - target)", F.Missing(reason), 1, 1, 1)
		end
	else
		tt:AddLine("No target", 0.6, 0.6, 0.6)
	end
	if reason then
		tt:AddLine(REASONS[reason], 1, 0.5, 0, true)
		if type(s.meHidden) == "number" or type(s.tgHidden) == "number" then -- type() is safe on secrets
			tt:AddLine("Hidden values are shown in yd/s; % and Diff need math the game blocks.", 0.6, 0.6, 0.6, true)
		end
	end
	tt:AddLine(" ")
	tt:AddDoubleLine("Mode", F.modes[ns.db.mode], 0.7, 0.7, 0.7, 1, 1, 1)
	for _, hint in ipairs(hints) do
		tt:AddLine(hint, 0.8, 0.8, 0.8)
	end
end
