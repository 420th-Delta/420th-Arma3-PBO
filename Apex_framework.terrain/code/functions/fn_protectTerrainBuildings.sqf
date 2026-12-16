if (is3DEN || {getMissionConfigValue ['QS_protectTerrainBuildings',0] != 1}) exitWith {};
if (!isNil 'QS_terrainProtectionState') exitWith {};
missionNamespace setVariable ['QS_terrainProtectionState','running'];

private _types = ['HOUSE','BUILDING','CHURCH','CHAPEL','HOSPITAL','BUNKER','FORTRESS','LIGHTHOUSE'];
private _start = diag_tickTime;
private _sliceStart = _start;
private _frame = diag_frameNo;
private _slowest = 0;
private _changed = 0;
private _side = 2000;
for '_left' from 0 to (worldSize - 1) step _side do {
    for '_bottom' from 0 to (worldSize - 1) step _side do {
        private _halfWidth = (_side min (worldSize - _left)) / 2;
        private _halfHeight = (_side min (worldSize - _bottom)) / 2;
        private _center = [_left + _halfWidth,_bottom + _halfHeight];
        private _radius = sqrt (_halfWidth ^ 2 + _halfHeight ^ 2) + 1;
        private _before = diag_tickTime;
        private _objects = nearestTerrainObjects [_center,_types,_radius,false,true];
        _slowest = _slowest max (diag_tickTime - _before);
        {
            if (getObjectType _x == 1 && {_x isKindOf 'Building'}) then {
                // A late join may receive the active IDAP stage before its scan finishes.
                isNil {
                    if (isDamageAllowed _x) then {
                        _x allowDamage false;
                        _changed = _changed + 1;
                    };
                    if (_x isEqualTo (missionNamespace getVariable ['QS_idapProtectedHouse',objNull])) then {
                        missionNamespace setVariable ['QS_idapRestoreDamage',false];
                    };
                };
            };
        } forEach _objects;
        // The scheduler can already have yielded while processing a populated tile.
        if (diag_tickTime - _sliceStart >= 0.002) then {
            if (diag_frameNo == _frame) then {uiSleep 0.001;};
            _sliceStart = diag_tickTime;
            _frame = diag_frameNo;
        };
    };
};
missionNamespace setVariable ['QS_terrainProtectionState','complete'];
diag_log format ['[Terrain buildings] %1 protected %2 buildings in %3 ms. Longest tile lookup %4 ms.',worldName,_changed,round ((diag_tickTime - _start) * 1000),round (_slowest * 1000)];
