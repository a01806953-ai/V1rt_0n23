--!strict
local check = require("../fakes/check")
local FakeClock = require("../fakes/FakeClock")
local Machine = require("../../src/server/Round/Machine")
local Vote = require("../../src/server/Round/Vote")
local Teams = require("../../src/server/Round/Teams")
local Win = require("../../src/server/Round/WinConditions")

-- Durations are written out here rather than read from Config, so a drifting default fails the tests.
local function makeConfig(): any
	return {
		MinPlayers = 2,
		Durations = { Intermission = 15, Voting = 12, Loading = 3, Playing = 180, Results = 8 },
		MapChoices = 3,
		Teams = { { name = "Red" }, { name = "Blue" } },
		LateJoin = "smallerTeam",
	}
end

type Rig = {
	machine: any,
	clock: any,
	roster: { string },
	changes: { string },
	infos: { [string]: any },
	loaded: { string },
	unloads: number,
	returns: number,
	spawns: { { { any } } },
}

local function rig(overrides: { [string]: any }?): Rig
	local opts = overrides or {}
	local clock = FakeClock.new(1000)
	local r: any = {
		clock = clock,
		roster = opts.roster or { "p1", "p2", "p3", "p4" },
		changes = {},
		infos = {},
		loaded = {},
		unloads = 0,
		returns = 0,
		spawns = {},
	}
	local maps = opts.maps
		or {
			{ name = "Dock", winCondition = opts.winCondition or "ScoreTarget", target = 3 },
			{ name = "Yard", winCondition = opts.winCondition or "ScoreTarget", target = 3 },
			{ name = "Roof", winCondition = opts.winCondition or "ScoreTarget", target = 3 },
			{ name = "Cave", winCondition = opts.winCondition or "ScoreTarget", target = 3 },
		}
	r.machine = Machine.new({
		clock = function()
			return clock:now()
		end,
		config = opts.config or makeConfig(),
		vote = Vote,
		teams = Teams,
		wins = Win,
		roster = function()
			return r.roster
		end,
		maps = function()
			return maps
		end,
		loadMap = function(name: string)
			table.insert(r.loaded, name)
			return opts.loadOk ~= false
		end,
		unloadMap = function()
			r.unloads += 1
		end,
		spawnTeams = function(teams: { { any } })
			table.insert(r.spawns, teams)
		end,
		returnToLobby = function()
			r.returns += 1
		end,
		onChange = function(state: string, info: { [string]: any })
			table.insert(r.changes, state)
			r.infos[state] = info
		end,
		seed = opts.seed or 5,
	})
	return r :: Rig
end

-- Advance one second at a time so nothing is skipped over.
local function run(r: Rig, seconds: number)
	for _ = 1, seconds do
		r.clock:advance(1)
		r.machine:step()
	end
end

-- Walk a rig from Lobby to the start of Playing, casting every vote for option 2.
local function toPlaying(r: Rig)
	r.machine:step() -- Lobby -> Intermission
	run(r, 15) -- -> Voting
	for _, p in r.roster do
		r.machine:castVote(p, 2)
	end
	run(r, 12) -- -> Loading
	run(r, 3) -- -> Playing
end

local function teamOf(teams: { { any } }, player: string): number
	for i, team in teams do
		if table.find(team, player) ~= nil then
			return i
		end
	end
	return 0
end

return {
	{
		name = "one player stays in Lobby, a second starts the intermission",
		run = function()
			local r = rig({ roster = { "p1" } })
			r.machine:step()
			r.clock:advance(1000)
			r.machine:step()
			check(r.machine.state == "Lobby", "still in Lobby after 1000 s")
			check(#r.changes == 0, "no transition happened")
			table.insert(r.roster, "p2")
			r.machine:step()
			check(r.machine.state == "Intermission", "two players start the intermission")
		end,
	},
	{
		name = "a full cycle runs the exact state sequence with the right timings",
		run = function()
			local r = rig({ winCondition = "ScoreTarget" })
			r.machine:step()
			run(r, 14)
			check(r.machine.state == "Intermission", "14 s in, still Intermission")
			run(r, 1)
			check(r.machine.state == "Voting", "15 s in, Voting")
			run(r, 11)
			check(r.machine.state == "Voting", "11 s into the vote, still Voting")
			run(r, 1)
			check(r.machine.state == "Loading", "12 s of voting, Loading")
			run(r, 3)
			check(r.machine.state == "Playing", "3 s of loading, Playing")
			local team = teamOf(r.spawns[1], "p1")
			r.machine:addScore("p1", 1)
			r.machine:addScore("p1", 1)
			r.machine:step()
			check(r.machine.state == "Playing", "two of three points is not enough")
			r.machine:addScore("p1", 1)
			r.machine:step()
			check(r.machine.state == "Results", "three points ends the round")
			check(r.infos.Results.winner == team, "the scoring team wins")
			check(r.infos.Results.reason == "score_target", "reason is score_target")
			run(r, 7)
			check(r.machine.state == "Results", "7 s into results, still Results")
			run(r, 1)
			check(r.machine.state == "Lobby", "8 s of results, back to Lobby")
			check(
				table.concat(r.changes, ",") == "Intermission,Voting,Loading,Playing,Results,Lobby",
				"sequence was " .. table.concat(r.changes, ",")
			)
		end,
	},
	{
		name = "the vote winner is the map that gets loaded",
		run = function()
			local r = rig()
			r.machine:step()
			run(r, 15)
			local options = r.infos.Voting.options
			check(#options == 3, "three maps offered out of four")
			for _, p in r.roster do
				check(r.machine:castVote(p, 3) == true, "vote accepted")
			end
			run(r, 12)
			check(#r.loaded == 1, "one map loaded")
			check(r.loaded[1] == options[3], "the voted option was loaded, not the first")
			check(r.infos.Loading.map == options[3], "and announced")
		end,
	},
	{
		name = "the map offer is fair: with 2 of 4 maps offered every map shows up often",
		run = function()
			local seen: { [string]: number } = {}
			local offerCount = 0
			for seed = 1, 2000 do
				local config = makeConfig()
				config.MapChoices = 2
				local r = rig({ config = config, seed = seed })
				r.machine:step()
				run(r, 15)
				local options = r.infos.Voting.options
				check(#options == 2, "two maps offered")
				offerCount += 1
				for _, name in options do
					seen[name] = (seen[name] or 0) + 1
				end
			end
			for _, name in { "Cave", "Dock", "Roof", "Yard" } do
				local share = (seen[name] or 0) / offerCount
				check(share >= 0.3, `{name} offered only {share} of the time`)
			end
		end,
	},
	{
		name = "the same seed gives the same offer, a different seed can differ",
		run = function()
			local function offer(seed: number): string
				local r = rig({ seed = seed })
				r.machine:step()
				run(r, 15)
				return table.concat(r.infos.Voting.options, ",")
			end
			check(offer(42) == offer(42), "same seed, same offer")
			local distinct: { [string]: boolean } = {}
			for seed = 1, 50 do
				distinct[offer(seed)] = true
			end
			check(next(distinct, next(distinct)) ~= nil, "different seeds give different offers")
		end,
	},
	{
		name = "dropping below the minimum in Intermission returns to Lobby",
		run = function()
			local r = rig({ roster = { "p1", "p2", "p3" } })
			r.machine:step()
			run(r, 5)
			table.remove(r.roster, 3)
			r.machine:playerLeft("p3")
			r.machine:step()
			check(r.machine.state == "Intermission", "two players left, still Intermission")
			table.remove(r.roster, 2)
			r.machine:playerLeft("p2")
			r.machine:step()
			check(r.machine.state == "Lobby", "one player left, back to Lobby")
		end,
	},
	{
		name = "time up with MostKills gives the higher-scoring team",
		run = function()
			local r = rig({ winCondition = "MostKills" })
			toPlaying(r)
			check(r.machine.state == "Playing", "reached Playing")
			local team = teamOf(r.spawns[1], "p3")
			r.machine:addScore("p3", 1)
			r.machine:addScore("p3", 1)
			r.machine:addScore("p3", 1)
			r.machine:step()
			check(r.machine.state == "Playing", "MostKills ignores the score until time is up")
			run(r, 179)
			check(r.machine.state == "Playing", "179 s in, still Playing")
			run(r, 1)
			check(r.machine.state == "Results", "180 s in, Results")
			check(r.infos.Results.winner == team, "team of p3 leads on 3 kills to 0")
			check(r.infos.Results.reason == "time_up", "reason is time_up")
		end,
	},
	{
		name = "a map that fails to load goes to Results as map_failed, then Lobby",
		run = function()
			local r = rig({ loadOk = false })
			r.machine:step()
			run(r, 15)
			run(r, 12)
			check(r.machine.state == "Results", "straight to Results")
			check(r.infos.Results.reason == "map_failed", "reason is map_failed")
			check(#r.spawns == 0, "nobody was spawned")
			run(r, 8)
			check(r.machine.state == "Lobby", "and then Lobby")
			check(table.concat(r.changes, ",") == "Intermission,Voting,Loading,Results,Lobby", "sequence")
		end,
	},
	{
		name = "Playing ends as not_enough_players when the roster drops below the minimum",
		run = function()
			local r = rig({ roster = { "p1", "p2" }, winCondition = "ScoreTarget" })
			toPlaying(r)
			run(r, 10)
			check(r.machine.state == "Playing", "two players, still Playing")
			table.remove(r.roster, 2)
			r.machine:playerLeft("p2")
			r.machine:step()
			check(r.machine.state == "Results", "one player, Results")
			check(r.infos.Results.reason == "not_enough_players", "reason is not_enough_players")
		end,
	},
	{
		name = "a late joiner goes to the smaller team without respawning everyone",
		run = function()
			local r = rig({ roster = { "p1", "p2", "p3" } })
			toPlaying(r)
			check(#r.spawns == 1, "one spawn call at the start")
			local sizes = { #r.spawns[1][1], #r.spawns[1][2] }
			check(sizes[1] + sizes[2] == 3, "three players placed")
			local smaller = if sizes[1] < sizes[2] then 1 else 2
			table.insert(r.roster, "p4")
			r.machine:playerJoined("p4")
			check(#r.spawns == 2, "one more spawn call")
			local late = r.spawns[2]
			check(
				#late[smaller] == 1 and late[smaller][1] == "p4",
				"only the newcomer is spawned, on the small team"
			)
			check(#late[3 - smaller] == 0, "nobody else is spawned again")
			local snap = r.machine:snapshot()
			check(#snap.teams[1] == 2 and #snap.teams[2] == 2, "teams are now 2 and 2")
			-- With spectate, the same join changes nothing.
			local config = makeConfig()
			config.LateJoin = "spectate"
			local s = rig({ roster = { "p1", "p2", "p3" }, config = config })
			toPlaying(s)
			table.insert(s.roster, "p4")
			s.machine:playerJoined("p4")
			check(#s.spawns == 1, "spectating spawns nobody")
			local after = s.machine:snapshot()
			check(#after.teams[1] + #after.teams[2] == 3, "and joins no team")
		end,
	},
	{
		name = "castVote is refused outside Voting and accepted inside it",
		run = function()
			local r = rig()
			r.machine:step()
			check(r.machine:castVote("p1", 1) == false, "refused in Intermission")
			run(r, 15)
			check(r.machine.state == "Voting", "now Voting")
			check(r.machine:castVote("p1", 1) == true, "accepted in Voting")
			local counts = r.machine:snapshot().counts
			check(counts[1] + counts[2] + counts[3] == 1, "exactly one vote counted")
			check(r.machine:castVote("p2", 9) == false, "an out-of-range index is refused in Voting")
			run(r, 12)
			check(r.machine:castVote("p1", 1) == false, "refused again once Loading starts")
		end,
	},
	{
		name = "unloadMap and returnToLobby each run exactly once per cycle",
		run = function()
			local r = rig({ winCondition = "MostKills" })
			toPlaying(r)
			run(r, 180)
			check(r.machine.state == "Results", "in Results")
			check(r.unloads == 0 and r.returns == 0, "nothing is torn down before Results ends")
			run(r, 8)
			check(r.machine.state == "Lobby", "back in Lobby")
			check(r.unloads == 1, "unloadMap called once")
			check(r.returns == 1, "returnToLobby called once")
			run(r, 3)
			check(r.unloads == 1 and r.returns == 1, "and not again while idle in the next intermission")
		end,
	},
}
