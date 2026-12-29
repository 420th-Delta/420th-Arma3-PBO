/*
    One query per Steam UID, shared by PlayerConnected, client retries and
    scheduled refreshes. Only login requests require an unconditional reply.
*/
// Called only from server code, including the validated client-ready handler.
if (!isServer || {!canSuspend}) exitWith {};
params ["_ownerId", "_uid", "_name", ["_periodic", false]];
if (_uid isEqualTo "" || {!(missionNamespace getVariable ["QS_missionConfig_dbWhitelistEnabled", false])}) exitWith {};

if (!_periodic && {!(missionNamespace getVariable ["TGC_db_ready", false])}) then {
    private _deadline = diag_tickTime + 60;
    waitUntil {uiSleep 0.25; (missionNamespace getVariable ["TGC_db_ready", false]) || {diag_tickTime >= _deadline}};
};
if (!(missionNamespace getVariable ["TGC_db_ready", false]) || {!QS_missionConfig_dbWhitelistEnabled}) exitWith {};
private _connected = {
    params ["_owner"];
    (allPlayers select {
        owner _x isEqualTo _owner && {isPlayer _x} && {getPlayerUID _x isEqualTo _uid}
        && {!(_x isKindOf "HeadlessClient_F")}
    }) param [0, objNull]
};
// Unlike PlayerConnected, the timer must see a live player before submitting.
if (_periodic && {isNull ([_ownerId] call _connected)}) exitWith {};

private _currentRoles = {(keys QS_whitelist_data) select {_uid in (QS_whitelist_data get _x)}};
private _send = {
    params ["_target", "_roles"];
    [_uid, _roles] remoteExecCall ["TGC_fnc_dbWhitelistClientUpdate", _target];
};

// Claim the UID without yielding. A retry can join an in-flight refresh.
private _ticket = diag_tickTime;
private _query = false;
isNil {
    private _state = TGC_dbWhitelistQueryStates getOrDefault [_uid, [false, 0, []]];
    _state params ["_busy", "_expiry", "_waiting"];
    if (_busy) exitWith {
        if (!_periodic && {_ownerId > 2}) then {_waiting pushBackUnique _ownerId};
    };
    if (!_periodic && {_expiry > diag_tickTime}) exitWith {
        if (_ownerId > 2 && {!isNull ([_ownerId] call _connected)}) then {
            [_ownerId, call _currentRoles] call _send;
        };
    };
    if (!_periodic && {_ownerId > 2}) then {_waiting pushBackUnique _ownerId};
    TGC_dbWhitelistQueryStates set [_uid, [true, 0, _waiting, _ticket]];
    _query = true;
};
if (!_query) exitWith {};

private _roles = [];
private _success = false;
try {
    private _rows = ["getPlayerWhitelist", [_uid]] call TGC_fnc_dbQuery;
    // A successful SELECT with no matching user means no grants. Never
    // interpret a malformed or partial result as a list of revocations.
    if (isNil "_rows" || {!(_rows isEqualType [])} || {count _rows > 1}) then {
        throw "Invalid getPlayerWhitelist result";
    };
    if (_rows isNotEqualTo []) then {
        private _row = _rows # 0;
        // Column order in @extDB3/sql_custom/ina.ini [getPlayerWhitelist].
        private _columns = ["S3","CAS","S1","OPFOR","ALL","ADMIN","MODERATOR","TRUSTED","MEDIA","CURATOR","DEVELOPER","DONATOR"];
        if (!(_row isEqualType []) || {count _row != 1 + count _columns} || {(_row # 0) isNotEqualTo _uid}) then {
            throw "Invalid getPlayerWhitelist row";
        };
        {
            private _flag = _row # (_forEachIndex + 1);
            if (isNil "_flag" || {!(_flag isEqualType true)}) then {throw "Invalid whitelist flag"};
            if (_flag) then {_roles pushBack _x};
        } forEach _columns;
    };
    _success = true;
} catch {
    diag_log format ["Whitelist query failed for %1 (%2), keeping previous permissions: %3", _name, _uid, _exception];
};

private _changed = [];
private _unit = objNull;
isNil {
    // Optional disconnect cleanup can invalidate a query during the wait.
    private _state = TGC_dbWhitelistQueryStates getOrDefault [_uid, []];
    if ((_state param [3, -1]) != _ticket) exitWith {};
    private _waiting = _state # 2;
    _unit = [_ownerId] call _connected;
    if (_periodic && {isNull _unit} && {_waiting isEqualTo []}) exitWith {
        TGC_dbWhitelistQueryStates deleteAt _uid;
    };
    if (_success) then {
        _changed = [_uid, _roles] call TGC_fnc_dbWhitelistSetRoles;
    } else {
        _roles = call _currentRoles;
    };
    TGC_dbWhitelistQueryStates set [_uid, [false, diag_tickTime + ([15, 60] select _success), []]];
    if (_changed isNotEqualTo [] && {!isNull _unit}) then {_waiting pushBackUnique _ownerId};
    // An owner ID may have disconnected or been reused while extDB3 was busy.
    {
        private _target = [_x] call _connected;
        if (!isNull _target) then {
            _unit = _target;
            [_x, _roles] call _send;
        };
    } forEach _waiting;
};

if (isNull _unit || {_changed isEqualTo []}) exitWith {};
if ("DONATOR" in _changed) then {
    _unit setVariable ["QS_isDonator", "DONATOR" in _roles, true];
};
if ("S3" in _changed) then {
    _unit setVariable ["QS_ClientSupporterLevel", [0, 2] select ("S3" in _roles), false];
};
if ("CURATOR" in _changed && {!("CURATOR" in _roles)}) then {
    private _module = getAssignedCuratorLogic _unit;
    if (!isNull _module) then {unassignCurator _module};
};
if ("CAS" in _changed && {"CAS" in _roles} && {QS_missionConfig_CAS isEqualTo 3} && {!isNil "QS_CAS_jetAllowance"}) then {
    private _index = QS_CAS_jetAllowance findIf {(_x # 0) isEqualTo _uid};
    if (_index < 0) then {_index = QS_CAS_jetAllowance pushBack [_uid, 0]};
    _unit setVariable ["QS_client_casAllowance", QS_CAS_jetAllowance # _index # 1, [2, owner _unit]];
};
