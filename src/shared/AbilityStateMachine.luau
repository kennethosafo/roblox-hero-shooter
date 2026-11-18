--!strict

-- Pure, testable ability state machine: Ready / Active / Cooldown / Disabled.
-- Every exported function takes a state record and returns a new one; none
-- of them mutate their input or touch any Roblox services. See
-- docs/architecture/abilities.md for the current, honest state of how this
-- module has actually been verified.

local Types = require(script.Parent.Types)

local AbilityStateMachine = {}

export type ActivationOutcome = "Activated" | "NotReady" | "NotConfigured"

function AbilityStateMachine.CreateInitialState(): Types.AbilityRuntimeState
	return {
		state = "Ready",
		activeEndTime = nil,
		cooldownEndTime = nil,
	}
end

-- Advances a state record to reflect elapsed time (Active -> Cooldown,
-- Cooldown -> Ready) without any side effects. Applies every transition
-- that has already expired by `now` within a single call: an Active state
-- whose activeEndTime AND cooldownEndTime have both already passed by `now`
-- becomes Ready immediately, not Cooldown. See docs/architecture/abilities.md
-- for a worked example of this boundary.
function AbilityStateMachine.Tick(stateRecord: Types.AbilityRuntimeState, now: number): Types.AbilityRuntimeState
	local result = stateRecord

	if result.state == "Active" and result.activeEndTime ~= nil and now >= result.activeEndTime then
		result = {
			state = "Cooldown",
			activeEndTime = nil,
			cooldownEndTime = result.cooldownEndTime,
		}
	end

	if result.state == "Cooldown" and result.cooldownEndTime ~= nil and now >= result.cooldownEndTime then
		result = {
			state = "Ready",
			activeEndTime = nil,
			cooldownEndTime = nil,
		}
	end

	return result
end

function AbilityStateMachine.CanActivate(stateRecord: Types.AbilityRuntimeState): boolean
	return stateRecord.state == "Ready"
end

-- Attempts to activate a Ready ability. Both durations must already be
-- configured (non-nil): there is no fallback cooldown and no implicit
-- zero-duration default, since either would be an undocumented gameplay
-- number. An ability whose durations have not been designed yet rejects
-- activation with "NotConfigured", leaving the state record unchanged,
-- rather than silently running on a placeholder timing.
function AbilityStateMachine.Activate(
	stateRecord: Types.AbilityRuntimeState,
	now: number,
	activeDurationSeconds: number?,
	cooldownSeconds: number?
): (Types.AbilityRuntimeState, ActivationOutcome)
	if not AbilityStateMachine.CanActivate(stateRecord) then
		return stateRecord, "NotReady"
	end

	if activeDurationSeconds == nil or cooldownSeconds == nil then
		return stateRecord, "NotConfigured"
	end

	if activeDurationSeconds > 0 then
		return {
			state = "Active",
			activeEndTime = now + activeDurationSeconds,
			cooldownEndTime = now + activeDurationSeconds + cooldownSeconds,
		}, "Activated"
	end

	return {
		state = "Cooldown",
		activeEndTime = nil,
		cooldownEndTime = now + cooldownSeconds,
	}, "Activated"
end

function AbilityStateMachine.Disable(_stateRecord: Types.AbilityRuntimeState): Types.AbilityRuntimeState
	return {
		state = "Disabled",
		activeEndTime = nil,
		cooldownEndTime = nil,
	}
end

function AbilityStateMachine.Enable(stateRecord: Types.AbilityRuntimeState): Types.AbilityRuntimeState
	if stateRecord.state ~= "Disabled" then
		return stateRecord
	end
	return {
		state = "Ready",
		activeEndTime = nil,
		cooldownEndTime = nil,
	}
end

return AbilityStateMachine
