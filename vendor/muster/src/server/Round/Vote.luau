--!strict
-- Map vote. One vote per voter, replaceable. Ties are broken by a seeded xorshift so a seed is repeatable.
local Vote = {}
Vote.__index = Vote

type Fields = { options: { string }, votes: { [any]: number }, rng: number }

export type Vote = typeof(setmetatable({} :: Fields, Vote))

local function nextRandom(state: number): number
	local x = state
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	return x
end

function Vote.new(options: { string }, seed: number): Vote
	assert(#options >= 1, "a vote needs at least one option")
	local state = bit32.band(math.floor(seed), 0xFFFFFFFF)
	if state == 0 then
		state = 0x9E3779B9
	end
	return setmetatable({ options = table.clone(options), votes = {}, rng = state }, Vote)
end

function Vote.cast(self: Vote, voter: any, index: number): boolean
	if type(index) ~= "number" or index ~= math.floor(index) or index < 1 or index > #self.options then
		return false
	end
	self.votes[voter] = index
	return true
end

function Vote.drop(self: Vote, voter: any)
	self.votes[voter] = nil
end

function Vote.counts(self: Vote): { number }
	local counts = table.create(#self.options, 0)
	for _, index in self.votes do
		counts[index] += 1
	end
	return counts
end

function Vote.winner(self: Vote): string
	local counts = Vote.counts(self)
	local best = 0
	for _, count in counts do
		best = math.max(best, count)
	end
	-- With no votes every option is tied at zero, so the pick is from all of them.
	local tied = {}
	for index, count in counts do
		if count == best then
			table.insert(tied, index)
		end
	end
	self.rng = nextRandom(self.rng)
	return self.options[tied[self.rng % #tied + 1]]
end

return Vote
