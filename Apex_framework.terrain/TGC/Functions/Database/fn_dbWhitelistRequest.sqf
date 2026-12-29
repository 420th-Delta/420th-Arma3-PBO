// The client supplies no identity or permissions. Resolve both the UID and
// return address from the connected unit belonging to the caller.
if (!isServer || {!isRemoteExecuted} || {isRemoteExecutedJIP} || {remoteExecutedOwner <= 2}) exitWith {};
if !(missionNamespace getVariable ["TGC_dbWhitelistServerInitialized", false]) exitWith {};
if !(missionNamespace getVariable ["QS_missionConfig_dbWhitelistEnabled", false]) exitWith {};
private _ownerId = remoteExecutedOwner;
private _now = diag_tickTime;
private _window = missionNamespace getVariable ["TGC_dbWhitelistRequestRateWindow", [_now, 0]];
_window params ["_started", "_count"];
if (_now - _started >= 1) then {_started = _now; _count = 0};
if (_count >= 20) exitWith {};
TGC_dbWhitelistRequestRateWindow = [_started, _count + 1];

private _unit = (allPlayers select {
    owner _x isEqualTo _ownerId && {isPlayer _x} && {!(_x isKindOf "HeadlessClient_F")}
}) param [0, objNull];
if (isNull _unit || {getPlayerUID _unit isEqualTo ""}) exitWith {};
private _uid = getPlayerUID _unit;
if ((TGC_dbWhitelistUidRateLimits getOrDefault [_uid, 0]) > _now) exitWith {};
TGC_dbWhitelistUidRateLimits set [_uid, _now + 1];
[_ownerId, _uid, name _unit] spawn TGC_fnc_dbWhitelistRefreshPlayer;
