# Ability Architecture (Phase 1 Foundation)

This document describes the Rojo-friendly Luau foundation for hero abilities.
It covers structure and extension points only. No gameplay numbers, VFX, or
final hero kits are approved or implied anywhere in this architecture; see
`MASTER_PLAN.md` and `DECISIONS.md` for what is actually approved.

## Project layout

`default.project.json` maps:

- `src/shared` -> `ReplicatedStorage.Shared`
- `src/server` -> `ServerScriptService.Server`
- `src/client` -> `StarterPlayer.StarterPlayerScripts.Client`

## Modules

- **`src/shared/Types.luau`** — Shared type contracts only (no runtime
  logic): `AbilitySlot`, `HeroDefinition`, `AbilityDefinition`,
  `AbilityRuntimeState`, `AbilityActivationResult`, etc. This is the single
  source of truth for shapes used across shared/server/client code.
- **`src/shared/HeroRegistry.luau`** — Data-driven hero/ability catalog.
  Currently contains one entry, `Miasma`, with every id/name/description
  explicitly labeled `PROPOSAL` and every numeric duration left `nil`
  because no cooldown/duration values have been designed yet. New heroes or
  abilities should be addable here without touching any other module.
- **`src/shared/AbilityStateMachine.luau`** — Pure functions implementing
  `Ready` / `Active` / `Cooldown` / `Disabled` transitions. No Roblox
  services are touched, no global state is held, and no input is mutated —
  every function takes a state record and time and returns a new state
  record — so it is directly unit-testable.
- **`src/server/AbilityService.server.luau`** — The sole authority on
  ability state. It owns one `RemoteEvent` (`AbilityActivationRemote`,
  created on `ReplicatedStorage` at server start if missing), validates the
  requested slot, enforces a request-rate floor, re-derives each player's
  ability state via `AbilityStateMachine.Tick` before deciding, and only
  then calls `AbilityStateMachine.Activate`. It never accepts or trusts any
  ability state supplied by the client.
- **`src/client/AbilityController.client.luau`** — Maps input (placeholder
  key bindings for Tactical/Ultimate) to `FireServer(slot)` calls, and
  prints/warns the server's authoritative response. No prediction, UI,
  animation, or VFX yet — the result the player sees always comes from the
  server round trip.

## Data flow

1. Player presses a bound key -> `AbilityController` calls
   `abilityRemote:FireServer(slot)`.
2. `AbilityService.OnServerEvent` validates the slot is a known
   `AbilitySlot`, enforces `MIN_SECONDS_BETWEEN_REQUESTS`, looks up the
   player's hero in `HeroRegistry`, and ticks the player's stored
   `AbilityRuntimeState` for that slot.
3. If `AbilityStateMachine.CanActivate` is true, `AbilityStateMachine.Activate`
   resolves the new state using the ability's configured (or fallback)
   durations.
4. `AbilityService` calls `abilityRemote:FireClient(player, result)` on the
   same `RemoteEvent` with a `success`/`reason`/`state` payload.
5. `AbilityController.OnClientEvent` prints/warns the outcome.

## Extension points

- **New heroes/abilities**: add `HeroDefinition` entries to `HeroRegistry`.
  No other module needs to change as long as slots stay
  `Passive`/`Tactical`/`Ultimate`.
- **Hero selection**: `AbilityService` currently assigns every player
  `DEFAULT_HERO_ID = "Miasma"` as a placeholder. A future hero-selection
  system only needs to change `getPlayerState`/`createPlayerState` to read a
  real per-player hero id.
- **Tuning approval tracking**: `AbilityDefinition.tuningStatus` is
  `"Proposal"` or `"Approved"`, so tooling or tests can assert nothing
  `"Proposal"`-tagged ships without review.
- **Anti-exploit hardening**: `MIN_SECONDS_BETWEEN_REQUESTS` is a
  conservative, ability-agnostic floor. Per-slot or per-player request
  budgets can be layered on top of it in `AbilityService` without touching
  `AbilityStateMachine`.
- **Feedback/UI/VFX/prediction**: `AbilityController`'s
  `abilityRemote.OnClientEvent` handler is the one place to replace
  `print`/`warn` with real UI, sound, and effects once approved.
- **Testing**: Because `AbilityStateMachine` is pure (state + time in, state
  + success out), it can be exercised by a standalone Luau test runner
  without any Roblox services running, once a testing milestone is
  authorized.

## Current, intentional limitations (Phase 1 scope)

- No real cooldown/duration numbers, VFX, animations, or hero selection —
  every numeric field in `HeroRegistry` is `nil` or clearly a `PROPOSAL`
  placeholder.
- Exactly one hardcoded default hero (`Miasma`) per player, for pipeline
  validation only.
- No client-side prediction; all feedback is authoritative-only and will
  feel latent until a prediction/VFX pass is explicitly authorized.
