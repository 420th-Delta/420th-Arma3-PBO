Mission file for 420th Delta Invade & Annex.

Vehicle removals are recorded in the server RPT with `[VEHICLE DESPAWN]`.
Records include reason, source, owner distance, occupied seats and vehicle state;
unknown external deletions use `UNKNOWN`. See
`tests/vehicle-despawn/README.md` for the snapshot layout, coverage limits and
multiplayer acceptance checks. Removal rules remain unchanged.

## Friendly AI revival

Friendly military infantry become unconscious at the player vital-damage
threshold and can be revived through the existing medic interaction. Their
bleed-out deadline uses `ReviveBleedOutDelay` (300 seconds), with no transport
extensions. Casualties are protected from further combat damage. Successful
revival restores health and starts no lingering timer; another incapacitation
gets a fresh deadline. Existing player/friendly-AI damage immunity and recruited
AI damage reduction are retained. Virtual UAV crew and scripted mission
patients keep their existing behavior. Scripted deaths/deletion still bypass
combat damage interception. See `tests/friendly-ai-revive/README.md`.

## Defend rotation

In Main AO Management, **Skip Defend** cancels the current Classic Defend
(including Mega Defense) without a win or loss. The next AO follows cleanup.
**Pause Defend** blocks future starts, including overrides, and cancels pending
requests. An active Defend continues. Use **Resume Defend** to allow new starts.
This setting is independent of Pause AO and resets at mission restart.

After a Classic AO starts a Defend, the following AO cannot automatically end
in Defend. One AO without Defend restores normal eligibility. Queue Defend,
Force Defend, Mega Defense and existing positive force controls bypass this
restriction. Any Defend that actually starts counts, even if it fails; rejected
attempts do not. Cycled AOs and AOs with Defend disabled still consume the
intervening AO. A server-only `QS_defend_blockNext` flag is set when Defend
actually starts and captured/cleared once at the next Classic AO ending,
before checking overrides. An override that starts Defend sets the flag again.
The Defend counter is a statistic. The flag resets when the mission restarts.
See `tests/defend-rotation/README.md` for validation.

The server RPT includes `[Defend]` diagnostics for counter history, the
previous-AO restriction and flag transitions, force settings, launch decisions and actual starts or
rejections. Accepted 420th Staff Menu requests record the action, staff name/UID
and AO epoch, with follow-up handoff or cancellation events. Force changes log
only when observed or explicitly written; unchanged server ticks stay quiet.

## Defend infantry assault

During Defend and Mega Defend, assault infantry run toward HQ with targeting
and firing disabled until each soldier reaches within 150 m horizontally.
Combat then stays enabled for that soldier for the rest of the defense.
Paratroopers and transport passengers follow the same rule after landing or
dismounting. Pilots and vehicle crews retain their existing tasks.

Defense flanking and regroup diversions are disabled for these attackers.
Paced covering fire is allowed only while an unlocked soldier is currently
within the same 150 m radius. Leaving cancels the burst and resumes HQ movement. A shared one-second controller checks the boundary on
the current AI owner, with movement retries paced separately. The old
`QS_defend_propulsion` modes are superseded for defense infantry.
See `tests/defend-assault/README.md` for validation and performance checks.

## Pilot roles

`Attack Pilot (Whitelisted)` (`pilot_attack_WL`) and
`Logistics Pilot (Whitelisted)` (`pilot_logistics_WL`) currently share the
Transport Pilot's equipment, arsenal, traits, aircraft radio, helicopter spawn,
and aircraft/logistics/AI terminal access. All three require the existing S3
whitelist through the role menu. Each role has its own 5–15 slots, with the same
population scaling, and its own queue and saved loadouts.

Transport Pilot (`pilot_heli` and `pilot_heli_WL`) and Logistics Pilot
(`pilot_logistics_WL`) can carry compatible air-to-air missiles and the four
UH-80 external fuel tanks (default, Green, Tropic, and Sand) on pylons
while occupying the pilot seat. Other pylon weapons are removed on entry, seat
switches, service, and hangar changes, with a half-second crew-client check for
role/locality changes. Unsupported pylons stay empty; native guns and
countermeasures are retained. Attack Pilot and Fighter Pilot are unaffected.
Removed ordnance is not automatically restored when the pilot leaves or changes
role. See `tests/pilot-pylons/README.md` for validation.

When these roles use the Spawn Menu, aircraft start with their default pylon
weapons removed, including air-to-air missiles, before boarding. Compatible
external fuel tanks remain. The normal role restriction permits compatible AA
missiles to be fitted afterward.

Deploy the updated root `@Apex_cfg/roles.sqf` and `@Apex_cfg/arsenal.sqf` alongside
the updated mission. Terrain-specific role or arsenal overrides, if used on the
server, must include the same additions. See `tests/pilot-roles/README.md` for
multiplayer acceptance checks.

## Classic AO damage protection

Classic AO ground enemies are protected until a living player on foot and on
the ground reaches within 2,000 m horizontally of the AO center. This unlocks
damage permanently for that AO, including its later reinforcements. Each new
Classic AO starts protected again.

The commander and radio tower retain their existing damage conditions. Enemy
aircraft, aircraft operators, the two Tigris classes (`O_APC_Tracked_02_AA_F`,
`O_T_APC_Tracked_02_AA_ghex_F`), Nyx AA (`I_LT_01_AA_F`), and their operators
retain their existing behavior. Transported infantry remain subject to the AO
protection. Defend and unrelated missions are unaffected.

See `tests/ao-damage-protection/README.md` for offline and multiplayer validation.

## Main base safe zone

Place markers in the Arma 3 Editor named `QS_base_safe_1`, `QS_base_safe_2`,
`QS_base_safe_3`, and so on. Each marker's position defines one vertex of the
main base safe zone. Use unique positive integer suffixes; gaps are allowed.
Markers are sorted numerically (so 2 comes before 10), then connected in that
order, with the last point connected back to the first.

Number the markers clockwise or counterclockwise around the perimeter. Concave
boundaries are supported, but edges must not cross. Use at least three distinct
points enclosing a nonzero area. Marker shape, size, and direction do not affect
the boundary. There is no script-imposed limit on the number of vertices.

The polygon is built at mission initialization and has no altitude restriction.
Adding, removing, or moving these markers in the editor changes the boundary on
the next mission start. With missing markers, malformed or duplicate numeric
suffixes, repeated positions, or zero signed area, the mission logs a diagnostic
and falls back to the original circle (750 m on Altis; 500 m on other maps).
Crossing edges are not automatically validated; check the perimeter in the editor.

This changes only `BASE_HIGHSEC_0`. Its existing protection behavior is retained.
Polygon queries support both objects and coordinate positions so fire-support
target checks also respect the boundary.
The separate 1,000 m `QS_client_inBaseArea` check, vehicle-restricted infantry
spawn polygon, and speed-limit polygons keep their existing definitions.

## Firing inside base

Place an **area marker** in Eden named `QS_marker_base_firing_area` (the marker's
Name field, not its displayed text). Use a rectangle or ellipse and set its
position, size, and rotation to cover the desired area inside the main base.
No marker is placed automatically.

The base weapon-safety action allows shooting while the player is inside this
marker and `(getPosATL player) # 2` is **3 meters or less**. Height is measured
above terrain, including on slopes; standing on a roof does not reset it to zero.
The condition is checked each frame, so leaving the marker or rising above 3 m
restores the firing restriction. Exactly 3 m is allowed. Missing markers and
icon markers do not grant an exception.

Base damage protection, grenade/explosive restrictions, and vehicle manual-fire
restrictions retain their existing behavior. This does not change the main base
boundary or grant a firing exception at other protected locations. See
`tests/base-firing-area/README.md` for in-game acceptance checks.

## Halo Jump

Place a dedicated Halo Jump object (for example, a sign) in the Arma 3 Editor and
put this in its **Init** field, using the same object-variable approach as Spawn
Menu terminals:

```sqf
this setVariable ["QS_haloJump_terminal",true];
```

No variable name or arsenal setup is required. Marked objects offer a `Halo Jump`
action while the player is standing still, on foot, looking at the object within
20 m. The object must be inside `BASE_HIGHSEC_0`, including its circular fallback
when polygon markers are invalid. Ordinary arsenals no longer offer Halo Jump
unless explicitly marked with `QS_haloJump_terminal`.
The flag, object range, and base boundary are checked again before teleportation;
deleting the object or clearing its flag during the countdown prevents the jump.

Selecting the action starts a ten-second countdown in private chat: `Halo Jumping
in 10`, then `9` through `1` at one-second intervals. At ten seconds, `Good luck
soldier!` appears as the player teleports to the current AO center at 2,000 m
above terrain. Moving during the countdown cancels the jump and shows
`Halo Jump cancelled. Player moved.` using `QS_fnc_hint`. Repeated selections do
not start overlapping countdowns. Use the existing `Open Parachute` action during
freefall; the player's backpack and equipment are preserved.

Halo Jump requires both fewer than 30 connected human players on the server and
no Transport Pilot inside the main base boundary (`BASE_HIGHSEC_0`, including its
circular fallback). Both regular (`pilot_heli`) and whitelisted (`pilot_heli_WL`)
Transport Pilots are checked. Pilots outside base do not block jumping. Dead
players still count toward population and, if holding a Transport Pilot role
inside base, block jumping. AI and headless clients do not count; being queued
for Transport Pilot alone does not make a player a pilot.

The action remains visible when blocked. Selecting it leaves the player in place
and displays the reason as both a hint and a private system chat message:
`Halo Jump is unavailable when there is a Transport Pilot on base`, or
`Halo Jump is unavailable when there are 30 or more players on the server`.
The on-base pilot message takes precedence when both requirements fail. Both
requirements are checked when selected and again before teleportation. A missing
AO center also prevents teleportation.

The server checks the same two requirements approximately every five seconds.
CROSSROAD announces `Halo Jump is unavailable` or `Halo Jump is available` in
BLUFOR side chat once per availability change, including to a player hosting the
server. Unchanged availability does not repeat the message. If the first check
finds jumping unavailable, it announces unavailability once; starting available
is silent. These announcements are not replayed to joining players. Attempting
a blocked jump still shows the private explanatory chat message and hint above.

## Spawn Menu vehicle abandonment

Non-UAV Spawn Menu vehicles are checked approximately every five seconds. An
unattached vehicle that is neither deployed nor logistics-packed is deleted when
its owner is more than 25 m away inside the main base boundary, or more than
1,500 m away outside it. Owner distance is horizontal (`distance2D`), and exactly
25 m or 1,500 m does not trigger deletion. The main base query uses
`BASE_HIGHSEC_0`, including its existing circular fallback for invalid markers.

This check does not require an empty vehicle, movement from its spawn position,
or absence of other players or rally points. It also replaces submerged cleanup
for these vehicles. Attachment means an `attachedTo` parent; ropes and vehicle
cargo do not independently exempt a vehicle. Deletion retires the vehicle's
manager entry so it is not automatically replaced. Owner disconnect, destruction,
manual vehicle respawn, and UAV cleanup retain their separate behavior.

## Randomized aircraft pylons

Randomized loadouts (mode 2) use the 35-magazine allowlist named
`random_pylon_magazines_1` in
`Apex_framework.terrain/code/config/QS_data_listItems.sqf`. Each pylon selects
only an allowlisted magazine that the aircraft's config reports as compatible.
Matching is case-insensitive, and pylons without eligible magazines stay empty.

The allowlist replaces the old air-to-ground missile blacklist, allowing KH25,
Sharur, and Mk82 where compatible. The existing helicopter AA ammo filter still
applies, and normal AO/defend jets still have bombs removed after loading.
Preset loadouts and Skyfire-only mode keep their existing behavior.

The readable inventory and array are in `docs/reference/`. Keep those copies
synchronized when editing the runtime allowlist, and run
`python tests/randomized-pylons/validate_allowlist.py`. See
`tests/randomized-pylons/README.md` for the in-engine validation procedure.

## Task synchronization

Main AO selection now transfers to its Defend mission. Server-owned versioned
snapshots reject stale updates and restore missing client tasks after joining,
respawning, or on the 15-second task check. Deploy the updated mission and
`@apex/addons/apex_server.pbo` together. See `tests/task-sync/README.md` for
local build verification and multiplayer acceptance checks.
