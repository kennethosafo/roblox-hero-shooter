--!strict

-- Data-driven catalog of heroes and their ability definitions. Adding a hero
-- should only ever require adding data here, not changing AbilityService,
-- AbilityStateMachine or AbilityController.

local Types = require(script.Parent.Types)

local HeroRegistry = {}

local heroes: { [string]: Types.HeroDefinition } = {}

-- PROPOSAL ONLY: every id, name, description and numeric field below is a
-- placeholder used to validate the data-driven hero/ability pipeline end to
-- end. None of this is approved gameplay design. Durations are left nil
-- (not zero) because no cooldown/duration values have been designed yet;
-- AbilityStateMachine rejects activation of a nil-duration ability with an
-- explicit "NotConfigured" result rather than running it on any fallback
-- timing.
local miasma: Types.HeroDefinition = {
	id = "Miasma",
	displayName = "Miasma",
	role = "Toxic Strategist",
	abilities = {
		Passive = {
			id = "Miasma_Passive_ProposalPlaceholder",
			slot = "Passive",
			displayName = "PROPOSAL: Respirator Resistance",
			description = "PROPOSAL placeholder only: some form of resistance tied to Miasma's "
				.. "respirator/suit kit. Not approved gameplay design.",
			tuningStatus = "Proposal",
			activeDurationSeconds = nil,
			cooldownSeconds = nil,
		},
		Tactical = {
			id = "Miasma_Tactical_ProposalPlaceholder",
			slot = "Tactical",
			displayName = "PROPOSAL: Canister Burst",
			description = "PROPOSAL placeholder only: an area-denial tactical using Miasma's "
				.. "chemical canisters. Not approved gameplay design.",
			tuningStatus = "Proposal",
			activeDurationSeconds = nil,
			cooldownSeconds = nil,
		},
		Ultimate = {
			id = "Miasma_Ultimate_ProposalPlaceholder",
			slot = "Ultimate",
			displayName = "PROPOSAL: Toxic Surge",
			description = "PROPOSAL placeholder only: a larger-scale area-denial ultimate. "
				.. "Not approved gameplay design.",
			tuningStatus = "Proposal",
			activeDurationSeconds = nil,
			cooldownSeconds = nil,
		},
	},
}

heroes[miasma.id] = miasma

function HeroRegistry.GetHero(heroId: string): Types.HeroDefinition?
	return heroes[heroId]
end

function HeroRegistry.GetAllHeroes(): { Types.HeroDefinition }
	local result: { Types.HeroDefinition } = {}
	for _, hero in heroes do
		table.insert(result, hero)
	end
	return result
end

function HeroRegistry.RegisterHero(hero: Types.HeroDefinition)
	assert(heroes[hero.id] == nil, "Hero already registered: " .. hero.id)
	heroes[hero.id] = hero
end

return HeroRegistry
