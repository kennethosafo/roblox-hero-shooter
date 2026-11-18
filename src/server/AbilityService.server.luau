--!strict

-- Server-authoritative ability activation. This is the only script allowed
-- to decide whether an ability activates: it owns per-player ability state,
-- re-derives that state from elapsed time before every decision, and never
-- trusts any state the client sends.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroRegistry = require(ReplicatedStorage.Shared.HeroRegistry)
local AbilityStateMachine = require(ReplicatedStorage.Shared.AbilityStateMachine)
local Types = require(ReplicatedStorage.Shared.Types)

-- PROPOSAL: anti-spam floor only, independent of any ability's real
-- cooldown. Not a gameplay tuning decision.
local MIN_SECONDS_BETWEEN_REQUESTS = 0.15

-- PROPOSAL: until a hero-selection system exists, every player is assigned
-- this hero so the activation pipeline can be exercised end to end.
local DEFAULT_HERO_ID = "Miasma"

local ALL_SLOTS: { Types.AbilitySlot } = { "Passive", "Tactical", "Ultimate" }

local function getOrCreateAbilityRemote(): RemoteEvent
	local existing = ReplicatedStorage:FindFirstChild("AbilityActivationRemote")
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end

	local created = Instance.new("RemoteEvent")
	created.Name = "AbilityActivationRemote"
	created.Parent = ReplicatedStorage
	return created
end

local abilityRemote = getOrCreateAbilityRemote()

type PlayerAbilityState = {
	heroId: string,
	slots: Types.AbilityStateMap,
	lastRequestTime: number,
}

local playerStates: { [Player]: PlayerAbilityState } = {}

local function createPlayerState(heroId: string): PlayerAbilityState
	local hero = HeroRegistry.GetHero(heroId)
	assert(hero ~= nil, "Unknown hero id: " .. heroId)

	local slots: Types.AbilityStateMap = {}
	for _, slot in ALL_SLOTS do
		slots[slot] = AbilityStateMachine.CreateInitialState()
	end

	return {
		heroId = heroId,
		slots = slots,
		lastRequestTime = 0,
	}
end

local function getPlayerState(player: Player): PlayerAbilityState
	local state = playerStates[player]
	if state == nil then
		state = createPlayerState(DEFAULT_HERO_ID)
		playerStates[player] = state
	end
	return state
end

local function isValidSlot(value: any): boolean
	return value == "Passive" or value == "Tactical" or value == "Ultimate"
end

local function sendResult(player: Player, slot: string, success: boolean, reason: string?, state: Types.AbilityStateName?)
	local result: Types.AbilityActivationResult = {
		slot = slot,
		success = success,
		reason = reason,
		state = state,
	}
	abilityRemote:FireClient(player, result)
end

-- Validates, rate-limits and resolves one activation request. All gameplay
-- decisions happen here against server-held state; the client only ever
-- supplies which slot it would like to activate.
--
-- The rate-limit floor is checked first, before the slot is even inspected,
-- so malformed and well-formed requests share the same throttle and neither
-- can flood past it by exploiting the other's code path. Requests that hit
-- the floor are dropped silently (no remote fire at all), so a request
-- flood cannot be used to generate unbounded remote traffic back to the
-- client either.
local function onActivationRequested(player: Player, rawSlot: any)
	local playerState = getPlayerState(player)

	local now = os.clock()
	if now - playerState.lastRequestTime < MIN_SECONDS_BETWEEN_REQUESTS then
		return
	end
	playerState.lastRequestTime = now

	-- "Unknown" is a fixed diagnostic value, not the client's raw input.
	-- Arbitrary client-supplied strings are never echoed back over the
	-- remote.
	if typeof(rawSlot) ~= "string" or not isValidSlot(rawSlot) then
		sendResult(player, "Unknown", false, "InvalidSlot", nil)
		return
	end
	local slot = rawSlot :: Types.AbilitySlot

	-- Passive abilities are server-owned (triggered by server-side
	-- lifecycle hooks, not player input) and must never be activatable by a
	-- forged client request, independent of whether a key is bound to it.
	if slot == "Passive" then
		sendResult(player, slot, false, "PassiveNotClientActivatable", nil)
		return
	end

	local hero = HeroRegistry.GetHero(playerState.heroId)
	if hero == nil then
		sendResult(player, slot, false, "UnknownHero", nil)
		return
	end

	local abilityDefinition = hero.abilities[slot]
	if abilityDefinition == nil then
		sendResult(player, slot, false, "AbilityNotDefined", nil)
		return
	end

	local runtimeState = playerState.slots[slot]
	if runtimeState == nil then
		runtimeState = AbilityStateMachine.CreateInitialState()
	end
	runtimeState = AbilityStateMachine.Tick(runtimeState, now)
	playerState.slots[slot] = runtimeState

	local nextState, outcome = AbilityStateMachine.Activate(
		runtimeState,
		now,
		abilityDefinition.activeDurationSeconds,
		abilityDefinition.cooldownSeconds
	)
	playerState.slots[slot] = nextState

	if outcome == "NotReady" then
		sendResult(player, slot, false, "NotReady", nextState.state)
		return
	end

	if outcome == "NotConfigured" then
		sendResult(player, slot, false, "NotConfigured", nextState.state)
		return
	end

	sendResult(player, slot, true, nil, nextState.state)
end

abilityRemote.OnServerEvent:Connect(function(player: Player, rawSlot: any)
	local ok, err = pcall(onActivationRequested, player, rawSlot)
	if not ok then
		warn(string.format("AbilityService: error handling activation request from %s: %s", player.Name, tostring(err)))
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	playerStates[player] = nil
end)
