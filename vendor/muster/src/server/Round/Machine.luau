--!strict
-- Round state machine. A factory: every dependency comes in through Machine.new, so the whole cycle can be
-- driven by a fake clock and stub adapters. Call step() every heartbeat.
local Machine = {}
Machine.__index = Machine

export type MapInfo = { name: string, winCondition: string, target: number }

export type Deps = {
	clock: () -> number,
	config: any,
	vote: any, -- the Vote module
	teams: any, -- the Teams module
	wins: any, -- table of win checkers
	roster: () -> { any },
	maps: () -> { MapInfo },
	loadMap: (name: string) -> boolean,
	unloadMap: () -> (),
	spawnTeams: (teams: { { any } }) -> (),
	returnToLobby: (players: { any }) -> (),
	onChange: (state: string, info: { [string]: any }) -> (),
	seed: number,
}

type Fields = {
	deps: Deps,
	state: string,
	endsAt: number,
	seed: number,
	vote: any,
	offered: { MapInfo },
	map: MapInfo?,
	teamList: { { any } },
	spectators: { any },
	alive: { [any]: boolean },
	scores: { number },
}

export type Machine = typeof(setmetatable({} :: Fields, Machine))

function Machine.new(deps: Deps): Machine
	return setmetatable({
		deps = deps,
		state = "Lobby",
		endsAt = 0,
		seed = deps.seed,
		vote = nil,
		offered = {},
		map = nil,
		teamList = {},
		spectators = {},
		alive = {},
		scores = {},
	}, Machine)
end

-- Each use of the seed advances it and mixes it, so consecutive small seeds do not give similar draws.
local function nextSeed(self: Machine): number
	self.seed += 1
	return (self.seed * 2654435761) % 4294967296
end

local function go(self: Machine, state: string, info: { [string]: any }?)
	local details = info or {}
	self.state = state
	local duration = self.deps.config.Durations[state]
	if duration ~= nil then
		self.endsAt = self.deps.clock() + duration
		details.duration = duration
	end
	details.endsAt = self.endsAt
	self.deps.onChange(state, details)
end

local function teamIndexOf(self: Machine, player: any): number?
	for index, team in self.teamList do
		if table.find(team, player) ~= nil then
			return index
		end
	end
	return nil
end

local function timeLeft(self: Machine): number
	return math.max(0, self.endsAt - self.deps.clock())
end

local function finish(self: Machine, winner: number?, reason: string)
	local map = self.map
	go(self, "Results", {
		winner = winner,
		reason = reason,
		map = if map then map.name else nil,
		scores = table.clone(self.scores),
	})
end

local function startVoting(self: Machine)
	local maps = self.deps.maps()
	if #maps == 0 then
		self.map = nil
		finish(self, nil, "map_failed")
		return
	end
	-- Seeded shuffle, then take the first MapChoices.
	local pool = table.clone(maps)
	-- xorshift32 on bit32 values, so every step is exact (a float LCG overflows 2^53 and loses its low bits).
	local state = bit32.band(nextSeed(self), 0xFFFFFFFF)
	if state == 0 then
		state = 0x9E3779B9
	end
	for i = #pool, 2, -1 do
		state = bit32.bxor(state, bit32.lshift(state, 13))
		state = bit32.bxor(state, bit32.rshift(state, 17))
		state = bit32.bxor(state, bit32.lshift(state, 5))
		local j = state % i + 1
		pool[i], pool[j] = pool[j], pool[i]
	end
	local offered = {}
	local names = {}
	for i = 1, math.min(self.deps.config.MapChoices, #pool) do
		offered[i] = pool[i]
		names[i] = pool[i].name
	end
	self.offered = offered
	self.vote = self.deps.vote.new(names, nextSeed(self))
	go(self, "Voting", { options = names })
end

local function startLoading(self: Machine)
	local chosen = self.vote:winner()
	local picked: MapInfo? = nil
	for _, info in self.offered do
		if info.name == chosen then
			picked = info
		end
	end
	self.map = picked
	self.vote = nil
	go(self, "Loading", { map = chosen })
	if not self.deps.loadMap(chosen) then
		finish(self, nil, "map_failed")
	end
end

local function startPlaying(self: Machine)
	local players = self.deps.roster()
	self.teamList = self.deps.teams.balance(players, #self.deps.config.Teams, nextSeed(self))
	self.spectators = {}
	self.alive = {}
	self.scores = {}
	for index, team in self.teamList do
		self.scores[index] = 0
		for _, player in team do
			self.alive[player] = true
		end
	end
	local map = self.map
	go(self, "Playing", { map = if map then map.name else nil, teams = self.teamList })
	self.deps.spawnTeams(self.teamList)
end

local function stepPlaying(self: Machine)
	if #self.deps.roster() < self.deps.config.MinPlayers then
		finish(self, nil, "not_enough_players")
		return
	end
	local map = self.map
	local checker = if map then self.deps.wins[map.winCondition] else nil
	if checker == nil then
		checker = self.deps.wins.MostKills
	end
	local left = timeLeft(self)
	local winner, reason = checker({
		teams = self.teamList,
		alive = self.alive,
		scores = self.scores,
		timeLeft = left,
		target = if map then map.target else 0,
	})
	if winner == nil and left <= 0 then
		-- A condition with no clock of its own (last team standing) still ends when time runs out.
		winner, reason = 0, "draw"
	end
	if winner ~= nil then
		finish(self, winner, reason or "draw")
	end
end

local function endResults(self: Machine)
	self.deps.unloadMap()
	self.deps.returnToLobby(self.deps.roster())
	self.map = nil
	self.teamList = {}
	self.spectators = {}
	self.alive = {}
	self.scores = {}
	go(self, "Lobby")
end

function Machine.step(self: Machine)
	local state = self.state
	local now = self.deps.clock()
	local enough = #self.deps.roster() >= self.deps.config.MinPlayers
	if state == "Lobby" then
		if enough then
			go(self, "Intermission")
		end
	elseif state == "Intermission" then
		if not enough then
			go(self, "Lobby")
		elseif now >= self.endsAt then
			startVoting(self)
		end
	elseif state == "Voting" then
		if now >= self.endsAt then
			startLoading(self)
		end
	elseif state == "Loading" then
		if now >= self.endsAt then
			startPlaying(self)
		end
	elseif state == "Playing" then
		stepPlaying(self)
	elseif state == "Results" then
		if now >= self.endsAt then
			endResults(self)
		end
	end
end

function Machine.castVote(self: Machine, player: any, index: number): boolean
	if self.state ~= "Voting" or self.vote == nil then
		return false
	end
	return self.vote:cast(player, index)
end

function Machine.addScore(self: Machine, player: any, amount: number)
	if self.state ~= "Playing" then
		return
	end
	local index = teamIndexOf(self, player)
	if index ~= nil then
		self.scores[index] += amount
	end
end

function Machine.setAlive(self: Machine, player: any, alive: boolean)
	if self.state ~= "Playing" then
		return
	end
	if teamIndexOf(self, player) ~= nil then
		self.alive[player] = alive
	end
end

function Machine.isAlive(self: Machine, player: any): boolean
	return self.alive[player] == true
end

function Machine.playerJoined(self: Machine, player: any)
	if self.state ~= "Playing" or teamIndexOf(self, player) ~= nil then
		return
	end
	if self.deps.config.LateJoin == "smallerTeam" then
		local index = self.deps.teams.smallest(self.teamList)
		table.insert(self.teamList[index], player)
		self.alive[player] = true
		-- Spawn only the newcomer, not the whole roster again.
		local partial = {}
		for i = 1, #self.teamList do
			partial[i] = if i == index then { player } else {}
		end
		self.deps.spawnTeams(partial)
	else
		table.insert(self.spectators, player)
	end
end

function Machine.playerLeft(self: Machine, player: any)
	if self.vote ~= nil then
		self.vote:drop(player)
	end
	for _, team in self.teamList do
		local at = table.find(team, player)
		if at ~= nil then
			table.remove(team, at)
		end
	end
	local spectating = table.find(self.spectators, player)
	if spectating ~= nil then
		table.remove(self.spectators, spectating)
	end
	self.alive[player] = nil
end

-- Read-only view for replication to clients.
function Machine.snapshot(self: Machine): { [string]: any }
	local options, counts = nil, nil
	if self.vote ~= nil then
		options = {}
		for i, info in self.offered do
			options[i] = info.name
		end
		counts = self.vote:counts()
	end
	local map = self.map
	return {
		state = self.state,
		timeLeft = timeLeft(self),
		options = options,
		counts = counts,
		scores = table.clone(self.scores),
		teams = self.teamList,
		map = if map then map.name else nil,
		target = if map then map.target else nil,
	}
end

return Machine
