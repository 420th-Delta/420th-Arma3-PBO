# Defend rotation validation

Run `node tests/defend-rotation/validate_source.cjs` for source integration checks.
The engine harness compiles the marked production blocks from `fn_core.sqf`
and `fn_aoDefend.sqf`; it checks consumption, actual-admission arming, rotation
sequences and overrides without spawning combat units. Counter changes and
resets are also checked to ensure the counter is now only a statistic.
Run `validate_engine.sqf` server-locally in a standalone editor mission with
the repository's `Apex_framework.terrain` folder available. Expect
`[Defend rotation test] COMPLETE failures=0` and no script errors in the RPT.
The harness refuses an initialized framework and restores its namespace inputs.

On an Arma test server, verify:

- Complete an eligible AO and let Defend start. Finish or fail that Defend.
  Complete the next AO: no automatic Defend; HQ remnants clean up normally.
- Complete another AO: normal Defend entry checks apply again.
- During a blocked AO, separately test Queue Defend, Force Defend and Mega
  Defense. Each should start and block automatic Defend after the next AO.
- A rejected Defend attempt or cancelled Mega Defense request must not block
  the next AO. A cycled AO or AO with Defend disabled consumes the intervening AO.
- Waiting while paused must not consume the pending block. Staff Pause closes
  an active AO through the cycle path; that committed ending consumes it.
- Restart the mission: the first AO has no inherited restriction.

## Defend player count

- Start a Classic Defend with BLUFOR players inside and outside twice the AO
  radius. Use an AO where HQ is offset from the AO center. Check the server
  RPT for `[Defend] START`. Its `blufor` field should count only human WEST
  players inside that circle, and `radius` should equal twice `QS_aoSize`.
  The separate `nearbyUnits` field still reports the HQ admission check.
- Start with 20 qualifying players. Move another player inside the circle,
  disconnect players and extend to Mega Defense. The initial tier should stay
  at 35 regular infantry and zero regular armor. A fresh Defend with 21
  qualifying players should use 50 infantry and two armor slots.
- Force Defend with no qualifying players. Expect `blufor=0` and the lowest
  tier of 20 regular infantry, even when players arrive afterward.

## Main AO Management

Use two staff clients on a Classic server. Reopen the menu after each action.

- Pause Defend during a primary AO with a queued request. Confirm cancellation,
  Resume Defend on both clients (including a reconnect), and rejection of
  Force, Queue and Mega Defense. Complete multiple AOs without Defend.
- Pause during the handoff, then resume immediately. The cancelled request
  must stay cancelled. Verify a new request works on the next primary.
- Pause during a running Defend. It continues until finished or skipped.
  Pause AO and Resume AO must leave the Defend setting unchanged.
- Skip during setup and combat, including Mega Defense. Verify task cancellation,
  no win/loss or result history entry, assault shutdown, marker and entity
  cleanup, then one new AO. The next automatic Defend remains restricted.
- Try Skip with no active Defend and from a menu left open across two Defends.
  Neither may interrupt a different mission. Verify non-staff requests fail.
- Restart the mission and confirm Defend is enabled.

## Server RPT diagnostics

Filter the server RPT for `[Defend]`. These transition logs are always enabled:

| Event | Meaning |
| --- | --- |
| `INIT schema=2` | Confirms single-flag rotation is loaded; records initial counter, force and `blockPending=false`. |
| `AO_START` | Identifies the new and previous AO, epoch, current counter and pending block. Starting an AO does not consume the flag. |
| `DECISION` | Records the consumed restriction as `blockBefore`/`previousRestricted`, the cleared flag as `blockAfter`, counter, AO eligibility, force, staff/Mega requests and whether the core launches an attempt. `launch=true` does not yet mean Defend started. |
| `STAFF_REQUEST` | An authorized 420th Staff Menu queue/force request was accepted, with staff name/UID and target epoch. |
| `STAFF_HANDOFF` | The core consumed that request for the current AO. |
| `STAFF_CANCEL` | Cycle, Pause AO or Pause Defend cleared a pending request; includes original staff metadata and cancelling staff identity. |
| `STAFF_SKIP`, `STAFF_PAUSE`, `STAFF_RESUME` | Accepted Defend controls with staff identity and AO epoch. A suppressed launch logs `DEFEND_PAUSED`. |
| `FORCE_CHANGE` | Records observed force changes, AO pause, one-shot consumption or disable reset. Staff handoff now applies force locally at entry. |
| `SKIP` | Entry rejected the attempt; includes reason, relevant measurement, counter, pending block, consumed restriction and raw/effective force values. Does not arm a block. |
| `START` | Entry passed, incremented the counter and armed the next-AO block; includes before/after counts and block state, consumed restriction, raw/effective/remaining force values, FPS, nearby units, existing random roll and initiation source. |

`source` is `AUTOMATIC`, `FORCE_SETTING`, `STAFF_QUEUE`, `STAFF_FORCE`, or
`MEGA_DEFENSE`; `STAFF_REQUEST` is a fallback when a staff-start flag lacks menu
metadata. Staff metadata arrays contain `[action, name, UID, requestedEpoch]`
and are cleared on cancellation/consumption. `QS_defend_blockNext` is a
server-only Boolean: actual Defend admission sets it true; the next committed
Classic AO ending atomically captures and clears it before deciding whether to
launch. The captured restriction still blocks that AO after the stored flag is
cleared. A successful override admission sets it true again. Cycles and AOs
with Defend disabled consume the restriction as intervening AOs. The counter
increments only at actual admission, including for Defends that subsequently
fail, and no longer controls rotation. Mission initialization resets the flag.

External force changes are sampled by the existing three-second core loop;
changes that occur and revert between samples may not be observed. Known
force writes in the staff/core/Defend paths log their transitions immediately.
No unchanged-tick messages, additional random draws or extra unit censuses are
introduced. Persistent force `2` remains an override and appears in DECISION
and START even when unchanged.

Check these RPT sequences on an Arma test server:

- Normal start: DECISION `launch=true`, then START with count incremented by one
  and `blockAfter=true`.
- Restricted AO: AO_START `blockPending=true`, then DECISION
  `blockBefore=true blockAfter=false launch=false reason=PREVIOUS_AO_DEFEND`,
  no START. The following AO is eligible normally.
- Queue/force: STAFF_REQUEST, STAFF_HANDOFF, then START with the matching staff
  metadata, AO epoch and STAFF_QUEUE/STAFF_FORCE source. The ending clears the
  previous block before START sets `blockAfter=true` for the following AO.
- Queue then cycle/pause: STAFF_CANCEL, no stale identity on a later automatic
  START. A pause that sets force to -1 also records STAFF_PAUSE.
- Rejected entry: SKIP with the applicable reason and no counter increment.
- Force 1: ONE_SHOT_CONSUMED and START with `forceAfter=0`; force -1:
  DISABLE_RESET and SKIP; force -2: SKIP without resetting the setting.
- Force 2: repeated START events show `source=FORCE_SETTING`, `rawForce=2`
  and `forceAfter=2`. Unchanged ticks add no FORCE_CHANGE messages.
- Mega Defense: START identifies MEGA_DEFENSE and distinguishes the raw force
  setting from its effective force of 1.
