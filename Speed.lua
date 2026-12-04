-- Speed: reads speeds from an ordered list of sources.
-- A source is { Read = function(self, unit, mode) -> yd/s or nil, Sample = optional per-tick hook }.
-- The first source that returns a number wins, so a new fallback is one AddSource call.

local _, ns = ...
local Speed = { sources = {} }
ns.Speed = Speed

-- Forever runs the modern client: values can be "secret" (unreadable by addons)
local function Usable(v)
	return type(v) == "number" and not (issecretvalue and issecretvalue(v))
end
ns.Usable = Usable

-- UnitExists can itself be secret under restrictions; treat that as "no target"
function ns.HasTarget()
	local e = UnitExists("target")
	if issecretvalue and issecretvalue(e) then return false end
	return e and true or false
end

-- the game's raw speed for a unit: current, run (each may be secret), or nil
function ns.RawUnitSpeed(unit)
	if not GetUnitSpeed then return nil end
	local ok, cur, run = pcall(GetUnitSpeed, unit)
	if not ok then return nil end
	return cur, run
end

-- player world position: x, y, instance; nil when missing, secret or erroring
function ns.PlayerPosition()
	if not UnitPosition then return nil end
	local ok, y, x, _, inst = pcall(UnitPosition, "player")
	if not ok or not (Usable(x) and Usable(y)) then return nil end
	if issecretvalue and issecretvalue(inst) then inst = nil end
	return x, y, inst
end

-- shared, reused every tick (no per-tick allocation)
-- meSource / tgSource: name of the source that answered (for /fspeed debug)
-- meHidden / tgHidden: the game's speed when it is secret. DISPLAY ONLY: never compare,
-- do arithmetic on, or concatenate these outside Format.Hidden (they error in addon code).
Speed.state = { me = nil, tg = nil, hasTarget = false, meSource = nil, tgSource = nil,
	meHidden = nil, tgHidden = nil }

-- the secret speed for unit/mode, or nil when it isn't secret (or unavailable)
-- current or run speed for the mode; plain ifs, so a secret is never truth-tested
local function Pick(mode, cur, run)
	if mode == "max" then return run end
	return cur
end
ns.PickSpeed = Pick

local function HiddenSpeed(unit, mode)
	local v = Pick(mode, ns.RawUnitSpeed(unit))
	if issecretvalue and issecretvalue(v) then return v end
	return nil
end

function Speed:AddSource(source)
	self.sources[#self.sources + 1] = source
end

-- returns speed (yd/s) and the name of the source that gave it, or nil
function Speed:Read(unit, mode)
	for i = 1, #self.sources do
		local src = self.sources[i]
		local v = src:Read(unit, mode)
		if v ~= nil then return v, src.name end
	end
	return nil, nil
end

function Speed:Sample()
	local sources = self.sources
	for i = 1, #sources do
		if sources[i].Sample then sources[i]:Sample() end
	end
	local mode = ns.db.mode
	local s = self.state
	s.hasTarget = ns.HasTarget()
	s.me, s.meSource = self:Read("player", mode)
	if s.hasTarget then
		s.tg, s.tgSource = self:Read("target", mode)
	else
		s.tg, s.tgSource = nil, nil
	end
	-- only look for a hidden value when no readable one came back
	s.meHidden, s.tgHidden = nil, nil
	if s.me == nil then s.meHidden = HiddenSpeed("player", mode) end
	if s.hasTarget and s.tg == nil then s.tgHidden = HiddenSpeed("target", mode) end
	return s
end

---------------------------------------------------------------------------
-- Source 1: the game's own speed API
---------------------------------------------------------------------------
Speed:AddSource({
	name = "api",
	Read = function(_, unit, mode)
		if unit == "target" and not ns.HasTarget() then return nil end
		local v = Pick(mode, ns.RawUnitSpeed(unit))
		if Usable(v) then return v end
		return nil
	end,
})

---------------------------------------------------------------------------
-- Source 2 (fallback): player speed measured from world position.
-- Only for the player in "current" mode; UnitPosition is nil inside instances.
---------------------------------------------------------------------------
local Position = { name = "position" }

function Position:Sample()
	-- the Map restriction (dungeons, battlegrounds) blocks positions: don't poll for nothing
	if ns.Restrictions and ns.Restrictions.map then self.lastX = nil; self.speed = nil; return end
	local x, y, inst = ns.PlayerPosition()
	if not x then self.lastX = nil; self.speed = nil; return end
	local now = GetTime()
	if self.lastX and self.lastInst == inst then
		local dt = now - self.lastT
		if dt > 0 then
			local s = math.sqrt((x - self.lastX) ^ 2 + (y - self.lastY) ^ 2) / dt
			if s > 100 then s = self.speed or 0 end   -- teleport / zoning spike
			self.speed = self.speed and (self.speed * 0.6 + s * 0.4) or s
		end
	end
	self.lastX, self.lastY, self.lastT, self.lastInst = x, y, now, inst
end

function Position:Read(unit, mode)
	if unit == "player" and mode == "current" then return self.speed end
	return nil
end

Speed:AddSource(Position)
