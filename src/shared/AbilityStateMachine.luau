--!strict

-- Pure, testable ability state machine: Ready / Active / Cooldown / Disabled.
-- Every exported function takes a state record and returns a new one; none
-- of them mutate their input or touch any Roblox services, so this module
-- can be unit tested without a running game.

local Types = require(script.Parent.Types)

local AbilityStateMachine = {}

-- Architecture safety net only. Used when an ability definition has not yet
-- been given a real cooldown (cooldownSeconds == nil). This is not a tuned
-- gameplay value and must never be treated as an approved number.
local FALLBACK_COOLDOWN_SECONDS = 1

function AbilityStateMachine.CreateInitialState(): Types.AbilityRuntimeState
	return {
		state = "Ready",
		activeEndTime = nil,
		cooldownEndTime = nil,
	}
end

-- Advances a state record to reflect elapsed time (Active -> Cooldown,
-- Cooldown -> Ready) without any side effects. Safe to call every frame or
-- lazily right before a decision is made.
function AbilityStateMachine.Tick(stateRecord: Types.AbilityRuntimeState, now: number): Types.AbilityRuntimeState
	if stateRecord.state == "Active" then
		if stateRecord.activeEndTime ~= nil and now >= stateRecord.activeEndTime then
			return {
				state = "Cooldown",
				activeEndTime = nil,
				cooldownEndTime = stateRecord.cooldownEndTime,
			}
		end
		return stateRecord
	end

	if stateRecord.state == "Cooldown" then
		if stateRecord.cooldownEndTime ~= nil and now >= stateRecord.cooldownEndTime then
			return {
				state = "Ready",
				activeEndTime = nil,
				cooldownEndTime = nil,
			}
		end
		return stateRecord
	end

	return stateRecord
end

function AbilityStateMachine.CanActivate(stateRecord: Types.AbilityRuntimeState): boolean
	return stateRecord.state == "Ready"
end

-- Returns the resulting state and whether activation succeeded. Durations of
-- nil fall back to conservative architecture defaults rather than any
-- approved gameplay tuning; callers should treat nil durations as "not yet
-- designed", not "instant with no cooldown".
function AbilityStateMachine.Activate(
	stateRecord: Types.AbilityRuntimeState,
	now: number,
	activeDurationSeconds: number?,
	cooldownSeconds: number?
): (Types.AbilityRuntimeState, boolean)
	if not AbilityStateMachine.CanActivate(stateRecord) then
		return stateRecord, false
	end

	local resolvedCooldown = cooldownSeconds or FALLBACK_COOLDOWN_SECONDS
	local resolvedActiveDuration = activeDurationSeconds or 0

	if resolvedActiveDuration > 0 then
		return {
			state = "Active",
			activeEndTime = now + resolvedActiveDuration,
			cooldownEndTime = now + resolvedActiveDuration + resolvedCooldown,
		}, true
	end

	return {
		state = "Cooldown",
		activeEndTime = nil,
		cooldownEndTime = now + resolvedCooldown,
	}, true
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
