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
  services are touched, no global state is held, and no input argument is
  ever mutated — every function takes a state record (and, where relevant,
  a time and durations) and returns a new state record.
- **`src/server/AbilityService.server.luau`** — The sole authority on
  ability state. It owns one `RemoteEvent` (`AbilityActivationRemote`,
  created on `ReplicatedStorage` at server start if missing), rate-limits,
  validates and resolves each activation request against server-held
  state, and never accepts or trusts any ability state supplied by the
  client.
- **`src/client/AbilityController.client.luau`** — Maps input (placeholder
  key bindings for Tactical/Ultimate only) to `FireServer(slot)` calls, and
  prints/warns the server's authoritative response. No prediction, UI,
  animation, or VFX yet — the result the player sees always comes from the
  server round trip.

## Data flow

1. Player presses a bound key -> `AbilityController` calls
   `abilityRemote:FireServer(slot)`.
2. `AbilityService.OnServerEvent` checks `MIN_SECONDS_BETWEEN_REQUESTS`
   **before** inspecting `rawSlot` at all. If the request is within the
   floor of the player's previous request, it is dropped with no remote
   response of any kind — malformed and well-formed requests share this
   same throttle, and neither can be used to generate unbounded remote
   traffic back to the client.
3. The slot is validated. An invalid/malformed slot gets a fixed
   diagnostic `slot = "Unknown"` response — the client's raw input is never
   echoed back over the remote.
4. A request for `Passive` is rejected with `"PassiveNotClientActivatable"`.
   Passive abilities are intended to be server-owned (driven by lifecycle
   hooks), and this check ensures a forged client request for `Passive`
   can never reach `AbilityStateMachine.Activate`, regardless of whether a
   key is bound to it on the client.
5. `AbilityService` looks up the player's hero in `HeroRegistry`, ticks the
   player's stored `AbilityRuntimeState` for that slot via
   `AbilityStateMachine.Tick`, then calls `AbilityStateMachine.Activate`
   with the ability's configured durations.
6. `AbilityService` calls `abilityRemote:FireClient(player, result)` on the
   same `RemoteEvent` with a `success`/`reason`/`state` payload. `reason`
   is always one of a small fixed set of diagnostic strings (e.g.
   `"NotReady"`, `"NotConfigured"`, `"RateLimited"` is not sent at all since
   that case is a silent drop) — never attacker-controlled text.
7. `AbilityController.OnClientEvent` prints/warns the outcome.

## `AbilityStateMachine.Tick` boundary behavior

`Tick` applies every transition that has already expired by `now` in a
single call, not just the next one. Worked example:

- State: `Active`, `activeEndTime = 10`, `cooldownEndTime = 20`.
- `Tick(state, 30)`:
  1. `state == "Active"` and `30 >= 10`, so it becomes `Cooldown` with
     `cooldownEndTime = 20` (carried over).
  2. The same call then checks `state == "Cooldown"` and `30 >= 20`, so it
     becomes `Ready` in that same `Tick` call.
- Result: `Tick(state, 30)` returns `Ready` directly. It never stops at an
  intermediate `Cooldown` result when both deadlines have already passed.

Checked separately:
- `Tick(state, 10)` -> `Cooldown` (`cooldownEndTime = 20`, and `10 < 20`, so
  it does not also advance to `Ready`).
- `Tick(state, 20)` from the original `Active` record (skipping the earlier
  tick entirely) -> still reaches `Ready` in one call, by the same chained
  check above, confirming the chain is based on expiry, not on how many
  times `Tick` has previously been called.

## `AbilityStateMachine.Activate` configuration gating

`Activate` requires both `activeDurationSeconds` and `cooldownSeconds` to be
non-nil. There is no fallback cooldown and no implicit zero-duration
default:

- If the state is not `Ready`, `Activate` returns the **unchanged** input
  record and `"NotReady"` — a `Disabled` ability cannot be activated this
  way; it can only leave `Disabled` via an explicit `Enable` call.
- If either duration is `nil` (as every ability in `HeroRegistry` currently
  is), `Activate` returns the **unchanged** input record and
  `"NotConfigured"` — the ability stays `Ready` and cannot be driven into
  `Active`/`Cooldown` on any placeholder timing.
- Only when the state is `Ready` and both durations are configured does
  `Activate` transition the record and return `"Activated"`.

## Input immutability

No function in `AbilityStateMachine` mutates the table passed in as
`stateRecord`. Every branch either returns the same reference unchanged
(e.g. `Tick` when nothing has expired, or `Activate` on `NotReady` /
`NotConfigured`) or constructs and returns a brand-new table. A caller that
keeps its own reference to the original record before calling `Tick` or
`Activate` will see that reference's fields unchanged afterward — the
caller must use the *returned* value to observe any transition.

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
  `"Proposal"`-tagged ships without review. Durations staying `nil` means an
  ability simply cannot activate (`"NotConfigured"`) until real numbers are
  designed and approved.
- **Server-owned Passive lifecycle**: once a passive needs to actually turn
  on/off, drive it through `AbilityStateMachine.Activate`/`Disable`/`Enable`
  from server-side hooks (e.g. spawn, damage events) directly — never by
  accepting a client-fired `Passive` request, which `AbilityService`
  rejects unconditionally.
- **Anti-exploit hardening**: `MIN_SECONDS_BETWEEN_REQUESTS` is a
  conservative, ability-agnostic floor checked before any other validation,
  and rate-limited requests are dropped with no remote response. Per-slot or
  per-player request budgets can be layered on top of it in
  `AbilityService` without touching `AbilityStateMachine`.
- **Feedback/UI/VFX/prediction**: `AbilityController`'s
  `abilityRemote.OnClientEvent` handler is the one place to replace
  `print`/`warn` with real UI, sound, and effects once approved.

## Testing status (honest, as of this revision)

`AbilityStateMachine` is written to be pure and unit-testable (state + time
in, state + outcome out, no services touched), but **no standalone test
harness, test runner, or CI check has been added to this repository yet**,
and none of the module files in this task's allowlist include one. The
module's own `require(script.Parent.Types)` call also means it cannot be
`require`d outside a Rojo-synced Roblox/Studio environment (or an external
Luau runtime that provides an equivalent module resolution shim) without
additional loader code that does not currently exist here. Any future claim
of "this is unit-tested" should point at an actual runnable test file, not
just at this module's purity.

For this revision specifically, the following behaviors were verified by
manual trace/worked example only (documented above and reproduced by the
reviewer or implementer by hand, not by an automated run):
elapsed/chained `Tick` transitions, `Disabled`/`NotReady` rejection via
`Activate`, input immutability across `Tick`/`Activate`, and the
`NotConfigured` rejection path for nil-duration abilities. **No `luau-analyze`/
strict-mode static check and no Roblox Studio run were performed as part of
this change** — those should be run and their actual results recorded
before this is treated as validated, rather than inferring a pass from the
simulation label alone.

## Current, intentional limitations (Phase 1 scope)

- No real cooldown/duration numbers, VFX, animations, or hero selection —
  every numeric field in `HeroRegistry` is `nil` and clearly a `PROPOSAL`
  placeholder, and activation of any such ability is rejected with
  `"NotConfigured"` rather than running on any fallback timing.
- Exactly one hardcoded default hero (`Miasma`) per player, for pipeline
  validation only.
- No client-side prediction; all feedback is authoritative-only and will
  feel latent until a prediction/VFX pass is explicitly authorized.
- No standalone/headless test harness exists yet for `AbilityStateMachine`;
  see "Testing status" above.
