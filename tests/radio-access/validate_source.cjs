const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const mission = path.resolve(__dirname, '../../Apex_framework.terrain');
const read = file => fs.readFileSync(path.join(mission, file), 'utf8')
  .replace(/\/\*[\s\S]*?\*\/|\/\/[^\r\n]*/g, '').replace(/\s+/g, ' ');
const core = read('code/functions/fn_clientCore.sqf');
const keys = read('code/functions/fn_clientEventKeyDown.sqf');
const staff = read('TGC/Functions/Staff/fn_isStaff.sqf');
const command = read('code/functions/fn_highCommand.sqf');

// Both a late grant and a mid-session revocation must reach the voice checks.
assert.match(staff, /getPlayerUID player in \(\['ALL'\] call QS_fnc_whitelist\)/);
const radio = core.slice(core.indexOf('if (_QS_module_radioChannelManager)'),
  core.indexOf("getVariable ['QS_client_radioDisabled'"));
assert.doesNotMatch(radio, /_QS_isAdmin/, 'Radio must not use the join-time staff snapshot');
assert.match(radio, /getPlayerChannel _QS_player\) in \[0,1\]\) && \{!call TGC_fnc_isStaff\} \) then \{ setCurrentChannel 5;/);
assert.match(radio, /getSlotItemName 611\) isEqualTo ''/, 'Keep the radio requirement');

const push = keys.slice(keys.indexOf("actionKeys 'PushToTalk'"), keys.indexOf("actionKeys 'PushToTalkSide'"));
assert.match(push, /_isAdmin = call TGC_fnc_isStaff;.*currentChannel in \[0,1\].*\{!_isAdmin\}/);
assert.match(keys, /actionKeys 'PushToTalkSide'[^;]*getSlotItemName 611[^;]*!call TGC_fnc_isStaff/);
assert.match(command, /\[1,\[TRUE,call TGC_fnc_isStaff\]\] call TGC_fnc_enableChannel/,
  'Leaving HQ must restore staff Side voice');
console.log('Radio access source checks passed.');
