--!strict
local check = require("../fakes/check")
local Vote = require("../../src/server/Round/Vote")

local OPTIONS = { "a", "b", "c" }

return {
	{
		name = "a changed vote counts once",
		run = function()
			local vote = Vote.new(OPTIONS, 1)
			vote:cast("p1", 1)
			vote:cast("p1", 3)
			local counts = vote:counts()
			check(counts[1] == 0 and counts[2] == 0 and counts[3] == 1, "only the latest vote counts")
		end,
	},
	{
		name = "a dropped voter is removed",
		run = function()
			local vote = Vote.new(OPTIONS, 1)
			vote:cast("p1", 2)
			vote:cast("p2", 2)
			check(vote:counts()[2] == 2, "two votes before the drop")
			vote:drop("p1")
			check(vote:counts()[2] == 1, "one vote after the drop")
		end,
	},
	{
		name = "a clear winner takes it whatever the seed",
		run = function()
			for seed = 1, 20 do
				local vote = Vote.new(OPTIONS, seed)
				vote:cast("p1", 2)
				vote:cast("p2", 2)
				vote:cast("p3", 1)
				check(vote:winner() == "b", "b leads 2 to 1")
			end
		end,
	},
	{
		name = "the tie-break is repeatable and only picks tied options",
		run = function()
			local function run(seed: number): string
				local vote = Vote.new(OPTIONS, seed)
				vote:cast("p1", 1)
				vote:cast("p2", 3)
				return vote:winner()
			end
			check(run(2) == "a", "seed 2 picks a")
			check(run(7) == "c", "seed 7 picks c")
			check(run(7) == "c", "the same seed repeats")
			for seed = 1, 50 do
				check(run(seed) ~= "b", "b has no votes so can never win a tie")
			end
		end,
	},
	{
		name = "no votes still picks one option, from the seed",
		run = function()
			check(Vote.new(OPTIONS, 1006):winner() == "c", "seed 1006 picks c")
			check(Vote.new(OPTIONS, 1000):winner() == "b", "seed 1000 picks b")
		end,
	},
	{
		name = "an out-of-range index is refused",
		run = function()
			local vote = Vote.new(OPTIONS, 1)
			check(vote:cast("p1", 4) == false, "4 is out of range")
			check(vote:cast("p1", 0) == false, "0 is out of range")
			check(vote:cast("p1", 1.5) == false, "a fraction is refused")
			local counts = vote:counts()
			check(counts[1] + counts[2] + counts[3] == 0, "refused votes leave no trace")
			check(vote:cast("p1", 1) == true, "index 1 is accepted")
			check(vote:counts()[1] == 1, "and it counts")
		end,
	},
}
