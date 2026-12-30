/*
Function: TGC_fnc_processPlayerProfileQueue

Description:
    Process validated Player Profile database requests outside RemoteExec context.

Author:
    420th
*/
params [["_init", ""]];

if (!isServer) exitWith {};
if (isRemoteExecuted) exitWith {};
if (_init in ["preInit", "postInit"]) exitWith {
    [""] spawn TGC_fnc_processPlayerProfileQueue;
};

if (missionNamespace getVariable ["TGC_playerProfile_queueWorkerRunning", false]) exitWith {};
missionNamespace setVariable ["TGC_playerProfile_queueWorkerRunning", true, false];
diag_log "TGC_fnc_processPlayerProfileQueue: database worker started";

if (isNil {missionNamespace getVariable "TGC_playerProfile_queryQueue"}) then {
    missionNamespace setVariable ["TGC_playerProfile_queryQueue", []];
};

// Both queries return the same 11 statistics before any identity fields.
private _readStats = {
    params ["_row"];
    private _stats = [];
    for "_i" from 0 to 10 do {
        private _value = _row param [_i, 0, [0, ""]];
        _stats pushBack (if (_value isEqualType "") then {parseNumber _value} else {_value});
    };
    _stats
};

while {true} do {
    private _queue = missionNamespace getVariable ["TGC_playerProfile_queryQueue", []];
    if (_queue isEqualTo []) then {
        uiSleep 0.1;
        continue;
    };

    (_queue deleteAt 0) params ["_requestOwner", "_uid", "_playerName", ["_queuedAt", diag_tickTime], ["_searchID", -1]];
    private _search = _searchID >= 0;
    if ((diag_tickTime - _queuedAt) > ([60, 20] select _search)) then {continue};
    private _requesterStillConnected = allPlayers findIf {
        (owner _x isEqualTo _requestOwner) && {(getPlayerUID _x) isNotEqualTo ""}
    };
    if (_requesterStillConnected isEqualTo -1) then {continue};

    try {
        if (isNil "fdelta_stats_fnc_dbQuery") then {
            throw "420th Stats Tracker is unavailable";
        };
        if !(localNamespace getVariable ["fdelta_stats_db_ready", false]) then {
            throw "420th Stats Tracker database is unavailable";
        };

        private _query = if (_search) then {
            ["searchPlayerProfiles", ["main", _playerName]]
        } else {
            ["getPlayerProfile", [_uid, "main"]]
        };
        private _rows = _query call fdelta_stats_fnc_dbQuery;
        if (isNil "_rows" || {!(_rows isEqualType [])}) then {throw "Invalid player profile response"};

        if (_search) then {
            private _profiles = [];
            {
                private _id = _x param [11, "", [""]];
                private _name = _x param [12, "", [""]];
                if (_id isNotEqualTo "" && {_name isNotEqualTo ""}) then {
                    _profiles pushBack [_name, _id, [_x] call _readStats];
                };
            } forEach (_rows select [0, 20]);
            private _message = ["", "Showing the first 20 matches. Refine your search to see others."] select (count _rows > 20);
            [128, _searchID, _profiles, _message] remoteExecCall ["QS_fnc_remoteExec", _requestOwner, false];
        } else {
            private _stats = [_rows param [0, [], [[]]]] call _readStats;
            [124, [_playerName, _uid, _stats, true]] remoteExecCall ["QS_fnc_remoteExec", _requestOwner, false];
        };
    } catch {
        diag_log format ["TGC_fnc_processPlayerProfileQueue: request failed for owner %1: %2", _requestOwner, _exception];
        if (_search) then {
            [128, _searchID, [], "Profile search is unavailable. Please try again later."] remoteExecCall ["QS_fnc_remoteExec", _requestOwner, false];
        } else {
            [124, [_playerName, _uid, [], false]] remoteExecCall ["QS_fnc_remoteExec", _requestOwner, false];
        };
    };
};
