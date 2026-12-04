-- Debug: /fspeed debug prints, once per second, where each speed comes from and
-- whether the game is hiding values, plus whether the Titan button is too narrow
-- for the text (Titan does not re-layout its bar during combat).

local _, ns = ...
local F = ns.Format

local enabled, acc = false, 0
local SECRET = "|cffff8000SECRET|r"

local function Secret(v) return issecretvalue and issecretvalue(v) end

local function Raw(v)
	if Secret(v) then return SECRET end -- before any comparison
	if v == nil then return "nil" end
	if type(v) == "number" then return ("%.2f"):format(v) end
	return tostring(v)
end

local function YesNo(v)
	if Secret(v) then return SECRET end
	return v and "yes" or "no"
end

local function StatsSecret()
	if not (C_Secrets and C_Secrets.ShouldUnitStatsBeSecret) then return "n/a" end
	local ok, v = pcall(C_Secrets.ShouldUnitStatsBeSecret)
	return ok and YesNo(v) or "error"
end

local function TitanFit()
	local button = _G.TitanPanelForeverSpeedButton
	if not button then return "not on a Titan bar" end
	local text = _G.TitanPanelForeverSpeedButtonText
	if not text then return "no text field" end
	local tw, bw = text:GetStringWidth() or 0, button:GetWidth() or 0
	local fit = (tw <= bw + 1) and "|cff20ff20fits|r" or "|cffff3030OVERFLOWS|r"
	return ("%s (text %d px, button %d px)"):format(fit, tw, bw)
end

local function Report()
	local s = ns.Speed.state
	local pc, pr = ns.RawUnitSpeed("player")
	local tc, tr = nil, nil
	if s.hasTarget then tc, tr = ns.RawUnitSpeed("target") end
	local px = ns.PlayerPosition()
	local units = ns.db.units
	local r = ns.Restrictions
	ns.Print(("debug  combat=%s  statsSecret=%s  mode=%s"):format(
		YesNo(InCombatLockdown and InCombatLockdown()), StatsSecret(), ns.db.mode))
	ns.Print(("  restrictions: pvp=%s map=%s stats=%s  reason=%s"):format(
		YesNo(r.pvp), YesNo(r.map), YesNo(r.stats), r:Reason() or "none"))
	-- shown values use F.Speed (readable only); hidden ones are reported as SECRET, never printed
	ns.Print(("  you: api cur=%s run=%s  position=%s  ->  %s [%s]"):format(
		Raw(pc), Raw(pr), px and "ok" or "unavailable", F.Speed(s.me, units),
		s.meSource or (type(s.meHidden) == "number" and "hidden" or "none")))
	if s.hasTarget then
		ns.Print(("  target: api cur=%s run=%s  ->  %s [%s]"):format(
			Raw(tc), Raw(tr), F.Speed(s.tg, units),
			s.tgSource or (type(s.tgHidden) == "number" and "hidden" or "none")))
	else
		ns.Print("  target: none")
	end
	ns.Print("  titan: " .. TitanFit())
end

local ticker = CreateFrame("Frame")
ticker:Hide()
ticker:SetScript("OnUpdate", function(_, elapsed)
	acc = acc + elapsed
	if acc < 1 then return end
	acc = 0
	local ok, err = pcall(Report)
	if not ok then ns.Print("debug error: " .. tostring(err)) end
end)

ns.On("TOGGLE_DEBUG", function()
	enabled = not enabled
	acc = 1 -- report right away
	ticker:SetShown(enabled)
	ns.Print(enabled and "debug on (once per second) - /fspeed debug again to stop" or "debug off")
end)
