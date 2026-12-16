const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '../../Apex_framework.terrain');
const read = file => fs.readFileSync(path.join(root, file), 'utf8');
const config = read('description.ext');
const scan = read('code/functions/fn_protectTerrainBuildings.sqf');
const stage = read('code/functions/fn_idapHouseProtection.sqf');
const mission = read('code/functions/fn_SMidapRecover.sqf');

assert.match(config, /QS_protectTerrainBuildings = 1;/);
assert.match(config, /class protectTerrainBuildings[^}]+postInit = 1;/);
assert.match(scan, /nearestTerrainObjects \[_center,_types,_radius,false,true\]/);
assert.match(scan, /getObjectType _x == 1 && \{_x isKindOf 'Building'\}/);
assert.doesNotMatch(scan.replace(/\/\/[^\n]*/g,''), /\b(while|remoteExec|addMissionEventHandler|createVehicle|setDamage)\b/i);
assert.match(stage, /remoteExecutedOwner != 2/);
assert.match(stage, /isDamageAllowed _house/);
assert.match(stage, /QS_idapRestoreDamage/);
assert.doesNotMatch(mission, /_house allowDamage/i);
assert.match(mission, /'QS_sidemission_building',_house,FALSE\];\s*\[_house\] call _publishHouse/);
const compact = mission.replaceAll(/\s+/g,' ');
for (const end of ['_findNewLocation = TRUE;', '_sceneType = 1;', 'sleep 3; };']) {
    assert.ok(compact.includes(end + ' [] call _publishHouse;'));
}
console.log('PASS: terrain scan registration, object scope, IDAP acquisition and three release paths');
