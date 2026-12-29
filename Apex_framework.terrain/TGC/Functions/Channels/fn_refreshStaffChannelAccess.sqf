/*
Function: TGC_fnc_refreshStaffChannelAccess

Description:
    Reconcile whitelist-controlled channel access. This may be called after a
    late database whitelist response, a targeted refresh, respawn,
    or during normal player setup.

Author:
    420th

*/
if (!hasInterface) exitWith {};
if !(missionNamespace getVariable ["QS_client_channelAccessInitialized", false]) exitWith {};

// Join and respawn reconcile both. A periodic change touches only its channel.
params [["_changed", ["ALL", "DONATOR"]]];
if ("ALL" in _changed) then {
    private _isStaff = (getPlayerUID player) in (["ALL"] call QS_fnc_whitelist);
    [1, [true, _isStaff || {player getUnitTrait "QS_trait_HQ"}]] call TGC_fnc_enableChannel;
    [1] call TGC_fnc_refreshChannels;
    [[0, 1] select _isStaff, 1] call QS_fnc_clientRadio;
};
if ("DONATOR" in _changed) then {
    private _isDonator = (getPlayerUID player) in (["DONATOR"] call QS_fnc_whitelist);
    [[0, 1] select _isDonator, 9] call QS_fnc_clientRadio;
};
