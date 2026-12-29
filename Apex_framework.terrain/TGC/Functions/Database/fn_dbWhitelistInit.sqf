/*
Function: TGC_fnc_dbWhitelistInit

Description:
    Initialize database whitelist mission event handlers.

Author:
    thegamecracks

*/
if (isRemoteExecuted) exitWith {};

// PlayerConnected may run before the client has a player object. Request
// the same snapshot again once the client can accept it.
if (!isServer) exitWith {
    if (missionNamespace getVariable ["TGC_dbWhitelistClientInitialized", false]) exitWith {};
    missionNamespace setVariable ["TGC_dbWhitelistClientInitialized", true, false];

    if (!hasInterface) exitWith {};
    0 spawn {
        waitUntil {
            uiSleep 0.1;
            !isNull player && {(getPlayerUID player) isNotEqualTo ""}
        };
        if !(missionNamespace getVariable ["QS_missionConfig_dbWhitelistEnabled", true]) exitWith {};
        for "_attempt" from 1 to 5 do {
            if (missionNamespace getVariable ["TGC_dbWhitelistReceived", false]) exitWith {};
            [] remoteExecCall ["TGC_fnc_dbWhitelistRequest", 2];
            uiSleep 3;
        };
    };
};

if (missionNamespace getVariable ["TGC_dbWhitelistServerInitialized", false]) exitWith {};
missionNamespace setVariable ["TGC_dbWhitelistServerInitialized", true, false];
diag_log "TGC_fnc_dbWhitelistInit: server connect handlers initialized";

TGC_dbWhitelistQueryStates = createHashMap;
TGC_dbWhitelistUidRateLimits = createHashMap;
QS_whitelist_data = createHashMap;

// Early server-side refresh for systems initialized before the client is ready.
addMissionEventHandler ["PlayerConnected", {
    params ["", "_uid", "_name", "", "_ownerId"];
    [_ownerId, _uid, _name] spawn TGC_fnc_dbWhitelistRefreshPlayer;
}];

addMissionEventHandler ["PlayerDisconnected", {
    params ["", "_uid"];
    TGC_dbWhitelistUidRateLimits deleteAt _uid;
    // Keep last-known roles across reconnects unless cleanup is enabled.
    if !(missionNamespace getVariable ["TGC_fnc_dbWhitelistInit_cleanOnDisconnect", false]) exitWith {};
    [_uid, []] call TGC_fnc_dbWhitelistSetRoles;
    TGC_dbWhitelistQueryStates deleteAt _uid;
}];
