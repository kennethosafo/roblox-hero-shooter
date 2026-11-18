--!strict

-- Client-side input-to-request mapping only. There is no prediction here on
-- purpose: every result shown to the player comes back from the server over
-- the same RemoteEvent, so this module stays correct even before any real
-- UI/VFX/animation exists.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")

local Types = require(ReplicatedStorage.Shared.Types)

local abilityRemote = ReplicatedStorage:WaitForChild("AbilityActivationRemote") :: RemoteEvent

-- PROPOSAL: default key bindings exist only to exercise input -> request
-- plumbing. They are not an approved control scheme. Passive abilities are
-- intentionally not bound here since they are not expected to be manually
-- triggered.
local SLOT_ACTIONS: { [string]: Types.AbilitySlot } = {
	AbilityController_Tactical = "Tactical",
	AbilityController_Ultimate = "Ultimate",
}

local SLOT_DEFAULT_KEYS: { [string]: Enum.KeyCode } = {
	AbilityController_Tactical = Enum.KeyCode.Q,
	AbilityController_Ultimate = Enum.KeyCode.X,
}

local function requestActivation(slot: Types.AbilitySlot)
	abilityRemote:FireServer(slot)
end

local function onAction(actionName: string, inputState: Enum.UserInputState, _inputObject: InputObject)
	if inputState ~= Enum.UserInputState.Begin then
		return
	end

	local slot = SLOT_ACTIONS[actionName]
	if slot == nil then
		return
	end

	requestActivation(slot)
end

for actionName, key in SLOT_DEFAULT_KEYS do
	ContextActionService:BindAction(actionName, onAction, true, key)
end

-- Placeholder feedback only: surfaces the server-authoritative outcome for
-- architecture validation. Real UI, sound and VFX replace this later.
abilityRemote.OnClientEvent:Connect(function(result: Types.AbilityActivationResult)
	if result.success then
		print(string.format("[AbilityController] %s activated -> %s", result.slot, tostring(result.state)))
	else
		warn(string.format("[AbilityController] %s rejected: %s", result.slot, tostring(result.reason)))
	end
end)
