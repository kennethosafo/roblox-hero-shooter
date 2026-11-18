--!strict

-- Shared type contracts for the hero/ability architecture. This module has no
-- runtime behavior; it exists so shared, server and client code agree on the
-- same shapes. No gameplay numbers are implied by these types.

export type AbilitySlot = "Passive" | "Tactical" | "Ultimate"

-- Distinguishes architecture placeholders from reviewed, approved gameplay
-- values. Nothing in this codebase should be "Approved" until the user signs
-- off on specific numbers/effects.
export type TuningStatus = "Proposal" | "Approved"

export type AbilityDefinition = {
	id: string,
	slot: AbilitySlot,
	displayName: string,
	description: string,
	tuningStatus: TuningStatus,
	-- Both durations are optional on purpose: leaving them nil means "not yet
	-- designed" rather than implying a default of zero seconds.
	activeDurationSeconds: number?,
	cooldownSeconds: number?,
}

export type HeroAbilities = {
	Passive: AbilityDefinition,
	Tactical: AbilityDefinition,
	Ultimate: AbilityDefinition,
}

export type HeroDefinition = {
	id: string,
	displayName: string,
	role: string,
	abilities: HeroAbilities,
}

export type AbilityStateName = "Ready" | "Active" | "Cooldown" | "Disabled"

export type AbilityRuntimeState = {
	state: AbilityStateName,
	activeEndTime: number?,
	cooldownEndTime: number?,
}

export type AbilityStateMap = { [AbilitySlot]: AbilityRuntimeState }

-- Payload sent server -> client on the single ability RemoteEvent. "slot" is
-- a plain string (not AbilitySlot) so invalid client input can still be
-- echoed back for diagnostics without a type error.
export type AbilityActivationResult = {
	slot: string,
	success: boolean,
	reason: string?,
	state: AbilityStateName?,
}

return {}
