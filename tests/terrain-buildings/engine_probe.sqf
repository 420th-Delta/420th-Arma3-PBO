// Run on an isolated dedicated Altis server after mission postInit.
private _enabled = getMissionConfigValue ['QS_protectTerrainBuildings',0] == 1;
private _timeout = diag_tickTime + 60;
if (_enabled) then {
    waitUntil {uiSleep 0.1; (missionNamespace getVariable ['QS_terrainProtectionState','']) == 'complete' || {diag_tickTime > _timeout}};
};
diag_log format ['Terrain probe scan state=%1, setting=%2',missionNamespace getVariable ['QS_terrainProtectionState','absent'],getMissionConfigValue ['QS_protectTerrainBuildings',0]];
private _near = nearestTerrainObjects [[14500,16700],['HOUSE'],2000,false,true];
private _index = _near findIf {getObjectType _x == 1 && {typeOf _x == 'Land_i_House_Small_01_V1_F'}};
if (_index < 0) exitWith {diag_log 'TERRAIN_PROBE ERROR missing fixture';};
private _house = _near # _index;
private _copy = createVehicle [typeOf _house,[14500,16700,0],[],0,'NONE'];
_copy allowDamage true;
[_copy] call QS_fnc_idapHouseProtection;
private _stage = !isDamageAllowed _copy;
private _blast = createVehicle ['Bo_Mk82',(getPosATL _copy) vectorAdd [0,0,1],[],0,'CAN_COLLIDE'];
triggerAmmo _blast;
sleep 2;
private _survived = damage _copy == 0;
[] call QS_fnc_idapHouseProtection;
private _restored = isDamageAllowed _copy;
_copy allowDamage false;
[_copy] call QS_fnc_idapHouseProtection;
[] call QS_fnc_idapHouseProtection;
private _preprotected = !isDamageAllowed _copy;
[objNull,getPosWorld _house,typeOf _house] call QS_fnc_idapHouseProtection;
private _resolved = _house isEqualTo (missionNamespace getVariable ['QS_idapProtectedHouse',objNull]);
private _activeProtected = !isDamageAllowed _house;
[] call QS_fnc_idapHouseProtection;
_copy allowDamage true;
private _originalDamage = damage _house;
{
    private _blast = createVehicle ['Bo_Mk82',(getPosATL _x) vectorAdd [0,0,1],[],0,'CAN_COLLIDE'];
    triggerAmmo _blast;
} forEach [_copy,_house];
sleep 2;
diag_log format ['TERRAIN_PROBE result=%1',[(isDamageAllowed _house) != _enabled,_stage,_survived,_restored,_preprotected,_resolved,_activeProtected,damage _copy > 0,((damage _house) == _originalDamage) == _enabled]];
deleteVehicle _copy;
