// The server sends one current stage to all peers under a single replaceable JIP key.
if (isMultiplayer && {(isRemoteExecuted || {isRemoteExecutedJIP}) && {remoteExecutedOwner != 2}}) exitWith {};
params [['_house',objNull],['_terrainPos',[]],['_class','']];
if (_terrainPos isNotEqualTo []) then {
    // Map buildings do not need a network object reference.
    private _near = nearestTerrainObjects [_terrainPos,[],30,false,true];
    private _index = _near findIf {typeOf _x == _class && {(getPosWorld _x) distance _terrainPos < 0.1}};
    if (_index >= 0) then {_house = _near # _index;};
};
private _previous = missionNamespace getVariable ['QS_idapProtectedHouse',objNull];
if (_house isEqualTo _previous) exitWith {};
private _handler = missionNamespace getVariable ['QS_idapHouseLocalHandler',-1];
if (!isNull _previous && {_handler >= 0}) then {
    _previous removeEventHandler ['Local',_handler];
};
if (!isNull _previous && {local _previous} && {missionNamespace getVariable ['QS_idapRestoreDamage',false]}) then {
    _previous allowDamage true;
};
missionNamespace setVariable ['QS_idapProtectedHouse',_house];
private _restore = !isNull _house && {local _house} && {isDamageAllowed _house};
missionNamespace setVariable ['QS_idapRestoreDamage',_restore];
if (_restore) then {_house allowDamage false;};
_handler = -1;
if (!isNull _house && {getObjectType _house == 8}) then {
    _handler = _house addEventHandler ['Local',{
        params ['_building','_becameLocal'];
        private _restore = _becameLocal && {isDamageAllowed _building};
        missionNamespace setVariable ['QS_idapRestoreDamage',_restore];
        if (_restore) then {_building allowDamage false;};
    }];
};
missionNamespace setVariable ['QS_idapHouseLocalHandler',_handler];
