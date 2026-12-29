// Targeted snapshots serve both login and periodic changes. Compare locally
// too: a joining client may have missed the server's earlier snapshot.
if (!hasInterface || {!isRemoteExecuted} || {remoteExecutedOwner != 2} || {isRemoteExecutedJIP}) exitWith {};
params [["_uid", "", [""]], ["_roles", [], [[]]]];
if (_uid isEqualTo "" || {_uid isNotEqualTo getPlayerUID player}) exitWith {};

private _changed = [_uid, _roles] call TGC_fnc_dbWhitelistSetRoles;
TGC_dbWhitelistReceived = true;
if (_changed isEqualTo []) exitWith {};

if ((_changed arrayIntersect ["ALL","S3","OPFOR","CAS","S1"]) isNotEqualTo []) then {
    QS_RSS_refreshUI = true;
};
if ((_changed arrayIntersect ["ALL","DONATOR"]) isNotEqualTo []) then {
    [_changed] call TGC_fnc_refreshStaffChannelAccess;
};
if ("ALL" in _changed) then {
    private _staff = "ALL" in _roles;
    {
        _x setMarkerAlphaLocal ([0, 0.5] select _staff);
    } forEach ["QS_marker_fpsMarker","QS_marker_curators"];
    if (!_staff) then {
        {player removeAction _x} forEach (missionNamespace getVariable ["QS_kiddieActions", []]);
        QS_kiddieActions = [];
    };
};
if ((_changed arrayIntersect ["MEDIA","ADMIN","MODERATOR","DEVELOPER"]) isNotEqualTo []) then {
    // Drop obsolete scroll actions. Opening the menu builds the new set.
    {player removeAction _x} forEach (missionNamespace getVariable ["QS_staff_currentActions", []]);
    QS_staff_currentActions = [];
};
if ("S3" in _changed) then {
    player setVariable ["QS_ClientSupporterLevel", [0, 2] select ("S3" in _roles)];
    if (missionNamespace getVariable ["TGC_supporterCosmeticsReady", false]) then {
        [] call TGC_fnc_refreshSupporterCosmetics;
    };
};
if ("CURATOR" in _changed) then {[] call TGC_fnc_refreshCuratorAccess};
if (missionNamespace getVariable ["TGC_whitelistDiaryReady", false] && {(_changed arrayIntersect ["ALL","CURATOR"]) isNotEqualTo []}) then {
    [_changed] call TGC_fnc_refreshWhitelistDiary;
};
