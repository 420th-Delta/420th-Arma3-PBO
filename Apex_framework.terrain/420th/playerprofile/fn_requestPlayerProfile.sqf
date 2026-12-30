/*
Function: TGC_fnc_requestPlayerProfile

Description:
    Validate a client profile request and enqueue it for the server database worker.

Author:
    420th
*/
if (!isServer) exitWith {};
params [
    ["_target", objNull, [objNull, ""]],
    ["_requestOwner", -1, [0]],
    ["_searchID", -1, [0]]
];

if (_requestOwner < 2) exitWith {};
// This function is normally called inside QS_fnc_remoteExec, so it retains
// RemoteExec context. Bind the claimed owner to the actual network sender.
if (isRemoteExecuted && {_requestOwner isNotEqualTo remoteExecutedOwner}) exitWith {};
private _requesterIndex = allPlayers findIf {owner _x isEqualTo _requestOwner && {!(_x isKindOf "HeadlessClient_F")}};
if (_requesterIndex < 0) exitWith {};

private _requester = allPlayers # _requesterIndex;
private _search = _target isEqualType "";
if (_search && {_searchID < 1 || {count _target > 64}}) exitWith {};
if (!_search && {isNull _target || {!isPlayer _target}}) exitWith {};
if (!_search && {_target isNotEqualTo _requester} && {_requester distance _target > 6}) exitWith {};

// Only an object request can supply a UID, resolved here on the server.
private _uid = if (_search) then {""} else {getPlayerUID _target};
if (!_search && {_uid isEqualTo ""}) exitWith {};
private _playerName = if (_search) then {
    // Remove extDB3's field separator and the stats protocol's stripped characters.
    trim ((_target splitString ":;[]") joinString "")
} else {
    name _target
};
private _searchError = {
    if (_search) then {
        [128, _searchID, [], _this] remoteExecCall ["QS_fnc_remoteExec", _requestOwner, false];
    };
};
if (_search && {_playerName isEqualTo ""}) exitWith {"Enter an in-game name." call _searchError};

// Keep repeated action-menu clicks from creating unnecessary database work.
private _requestTimes = localNamespace getVariable ["TGC_playerProfile_requestTimes", createHashMap];
localNamespace setVariable ["TGC_playerProfile_requestTimes", _requestTimes];
private _lastRequest = _requestTimes getOrDefault [_requestOwner, -10];
if (diag_tickTime - _lastRequest < 1.5) exitWith {"Please wait a moment before searching again." call _searchError};
_requestTimes set [_requestOwner, diag_tickTime];

// Database functions reject RemoteExec-derived calls. Hand the validated request
// to the server-owned worker created during postInit instead.
private _queue = missionNamespace getVariable ["TGC_playerProfile_queryQueue", []];
if ((count _queue) >= 64) exitWith {
    if (_search) then {
        "Profile search is busy. Please try again." call _searchError;
    } else {
        [124, [_playerName, _uid, [], false]] remoteExecCall ["QS_fnc_remoteExec", _requestOwner, false];
    };
};
if ((_queue findIf {(_x # 0 isEqualTo _requestOwner) && {(_x # 1) isEqualTo _uid}}) isNotEqualTo -1) exitWith {
    "A search is already queued. Please try again shortly." call _searchError;
};
_queue pushBack [_requestOwner, _uid, _playerName, diag_tickTime, [-1, _searchID] select _search];
missionNamespace setVariable ["TGC_playerProfile_queryQueue", _queue];
