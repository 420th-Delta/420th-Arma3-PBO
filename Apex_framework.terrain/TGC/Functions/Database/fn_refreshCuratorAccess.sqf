// Run after client setup and on CURATOR changes. Keep one retry loop at most.
if (!hasInterface || {!(missionNamespace getVariable ["TGC_curatorAccessReady", false])}) exitWith {};
if !((getPlayerUID player) in (["CURATOR"] call QS_fnc_whitelist)) exitWith {
    calculatePlayerVisibilityByFriendly false;
    if !(player getUnitTrait "QS_trait_HQ") then {disableRemoteSensors true};
    {
        player enableAIFeature [_x, false];
    } forEach ["TEAMSWITCH","FSM","AIMINGERROR","COVER","AUTOCOMBAT"];
    private _laptop = missionNamespace getVariable ["QS_airdefense_laptop", objNull];
    if (!isNull _laptop) then {
        {_laptop removeAction _x} forEach (missionNamespace getVariable ["TGC_curatorLaptopActions", []]);
    };
    TGC_curatorLaptopActions = [];
};
if !(scriptDone (missionNamespace getVariable ["TGC_curatorConnect", scriptNull])) exitWith {};
TGC_curatorConnect = [] spawn {
    for "_attempt" from 0 to 3 do {
        if (!isNull (getAssignedCuratorLogic player)) exitWith {};
        if !((getPlayerUID player) in (["CURATOR"] call QS_fnc_whitelist)) exitWith {};
        [27, player, getPlayerUID player, clientOwner] remoteExec ["QS_fnc_remoteExec", 2, false];
        uiSleep ([5, 10] select (_attempt isEqualTo 0));
    };
    if (isNull (getAssignedCuratorLogic player) && {(getPlayerUID player) in (["CURATOR"] call QS_fnc_whitelist)}) then {
        systemChat (localize "STR_QS_Chat_087");
    };
};
