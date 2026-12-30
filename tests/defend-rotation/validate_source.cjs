const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '../..');
const core = fs.readFileSync(path.join(root, 'Apex_framework.terrain/code/functions/fn_core.sqf'), 'utf8');
const defend = fs.readFileSync(path.join(root, 'Apex_framework.terrain/code/functions/fn_aoDefend.sqf'), 'utf8');
function block(name, source = core) {
  const start = `// DEFEND_ROTATION_${name}_BEGIN`;
  const end = `// DEFEND_ROTATION_${name}_END`;
  assert.equal(source.split(start).length, 2);
  assert.equal(source.split(end).length, 2);
  return source.split(start)[1].split(end)[0];
}
for (const name of ['INIT', 'CONSUME', 'DECISION']) assert(block(name).trim());
assert(block('ARM', defend).trim());
const consume = core.indexOf('// DEFEND_ROTATION_CONSUME_BEGIN');
assert(consume > core.indexOf("diag_log 'Main AO deactivating'"), 'Consume only at a committed AO ending');
assert(consume < core.indexOf('// DEFEND_ROTATION_DECISION_BEGIN'), 'Capture and clear before deciding to launch');
assert(consume < core.indexOf('_defendAOScript = _defendGeneration spawn _fn_aoDefend;'), 'Clear before a new Defend can arm again');
assert(!/classicDefendCountAtAOStart|classicPreviousAOHadDefend|DEFEND_ROTATION_ADVANCE/.test(core), 'Remove old counter comparison');
assert(!block('CONSUME').includes('QS_defendCount'), 'Counter must be a statistic only');
assert(block('CONSUME').includes('isNil {'), 'Read/clear must be atomic');
assert.equal((core.match(/setVariable \['QS_defend_blockNext',FALSE,FALSE\]/g) || []).length, 2, 'Only initialization and committed ending may clear the flag');
assert.equal((core.match(/if \(_normalAO_shouldDefend\) then/g) || []).length, 1);
assert(core.includes('_QS_AOpos,\n') || core.includes('_QS_AOpos,\r\n'));
assert(/_QS_AOpos,[\s\S]*?_normalAO_shouldDefend,[\s\S]*?_normalAO_defendScript\s*\] spawn/.test(core));
// Arm only at actual admission, not at the core's optimistic script launch.
assert(defend.indexOf('// DEFEND_ROTATION_ARM_BEGIN') > defend.indexOf("['QS_defendActive',TRUE,TRUE]"));
assert.equal((defend.match(/setVariable \['QS_defend_blockNext',TRUE,FALSE\]/g) || []).length, 1);
assert(!core.includes("setVariable ['QS_defend_blockNext',TRUE"));
const admission = defend.indexOf("['QS_defendCount',((missionNamespace getVariable 'QS_defendCount') + 1)");
assert(admission > defend.indexOf('if (_defendForce isEqualTo -2) exitWith'));
const randomGate = defend.indexOf('if ((_defendLogRoll > 0.666)');
assert(randomGate >= 0 && admission > randomGate);

const staff = fs.readFileSync(path.join(root, 'Apex_framework.terrain/TGC/Functions/Staff/fn_manageMainAO.sqf'), 'utf8');
const executable = source => source.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/[^\r\n]*/g, '');
const entry = executable(defend).split('_defendMessages = [')[0];
// Defend counts the current AO once, after admission and before any HQ marker moves.
const classic = fs.readFileSync(path.join(root, 'Apex_framework.terrain/code/functions/fn_aoPrepare.sqf'), 'utf8');
const classicFilter = classic.match(/private _players = allPlayers select \{([\s\S]*?)\n\};/)[1].trim();
const snapshot = entry.match(/private _defendPlayerCount = \{([\s\S]*?)\n\} count \(_allPlayers inAreaArray _countArea\);/);
assert(snapshot && snapshot.index > entry.indexOf('if (!_admitted) exitWith'));
assert.equal(snapshot[1].trim(), classicFilter);
assert(entry.includes("private _countRadius = 2 * (missionNamespace getVariable 'QS_aoSize');"));
assert(entry.includes("private _countArea = [missionNamespace getVariable 'QS_AOpos',_countRadius,_countRadius,0,FALSE];"));
const active = executable(defend);
assert.equal((active.match(/_defendPlayerCount\s*=/g) || []).length, 1);
assert(!active.includes('_allPlayersCount'));
const loop = active.slice(active.indexOf("for '_x' from 0 to 1 step 0 do"));
assert(loop.includes('_allPlayers = allPlayers;'), 'Keep live positions for safe spawns');
assert(loop.includes("['TARU_POLICY',_defendPlayerCount,"));
assert(!/count\s+_?allPlayers\b/.test(loop.split("_currentStats set [2")[0]), 'No live population scaling during Defend');
const tiers = active.match(/_defendTier = \{_defendPlayerCount > _x\} count (\[[\d, ]+\]);/);
assert.deepEqual(JSON.parse(tiers[1]), [5,10,15,20,30,40,50,60]);
const settings = [...active.matchAll(/(_\w+)\s*=\s*(\[[\d, ]+\]) select _defendTier;/g)];
assert.equal(settings.length, 9);
for (const [, name, values] of settings) assert.equal(JSON.parse(values).length, 9, name);
assert(!loop.includes('_defendTier'), 'Select all spawn tiers before the main loop');
console.log('PASS: Fixed Defend BLUFOR snapshot, Classic filter, spawn tiers and live safety checks.');

assert.equal((entry.match(/\brandom\s+1\b/g) || []).length, 1, 'Entry logging must reuse the single admission roll');
assert.equal((entry.match(/count \(\(units WEST\)/g) || []).length, 1, 'Entry logging must reuse the nearby-unit census');
assert(entry.indexOf('[Defend] START') > entry.indexOf("['QS_defendActive',TRUE,TRUE]"), 'START must confirm admission, not merely an attempt');
assert.equal((entry.match(/\['QS_defendCount',/g) || []).length, 2, 'Only counter read for SKIP and original admission increment');
for (const reason of ['MISSION_TIME', 'FPS', 'NEARBY_UNITS', 'RANDOM_ROLL', 'DISABLED_ONCE', 'DISABLED_PERSISTENT']) {
  assert(entry.includes(`['${reason}',`), `Missing entry rejection reason ${reason}`);
}
assert(core.indexOf('[Defend] AO_START') < core.indexOf('_aoArray = [_ao] call _fn_aoPrepare;'));
assert(core.indexOf('[Defend] DECISION') < core.indexOf('if (_normalAO_shouldDefend) then'));
assert(core.includes('if (_defendLogForceNow isNotEqualTo _defendLogForceLast) then'), 'Force observer must be change-only');
assert(core.includes('[Defend] INIT schema=2'), 'Deployment must identify new flag semantics');
assert(!/baseline=|baselineBefore=/.test(core + defend), 'Remove obsolete diagnostic baseline fields');
assert(staff.indexOf('[Defend] STAFF_REQUEST') > staff.indexOf('A Defend is already queued'), 'Audit only accepted, validated menu requests');
assert.equal((staff.match(/call _logCancelledDefend;/g) || []).length, 3, 'Cycle, Pause AO and Pause Defend must audit cancellation');
assert(core.includes("setVariable ['QS_staffDefendLogRequest',[]]"), 'Consumed request metadata must be cleared');
assert(entry.includes("setVariable ['QS_staffDefendLogStarting',[]]"), 'Entry must consume starting metadata even if rejected');

const menu = fs.readFileSync(path.join(root, 'Apex_framework.terrain/TGC/Functions/Staff/fn_staffMainAOGUI.sqf'), 'utf8');
const mega = fs.readFileSync(path.join(root, 'Apex_framework.terrain/code/scripts/IA_MegaDefense.sqf'), 'utf8');
for (const action of ['SKIP_DEFEND', 'PAUSE_DEFEND', 'RESUME_DEFEND']) {
  assert(menu.includes(action) && staff.includes('case "' + action + '"'));
}
const skip = staff.split('case "SKIP_DEFEND":')[1].split('case "PAUSE_DEFEND"')[0];
assert(skip.includes('QS_defendRunningEpoch') && skip.includes('["QS_defend_terminate", true]'));
assert(!skip.includes('QS_aoCycleVar'));
assert(mega.split("case 'START':")[1].includes('QS_defendSuspended'));
assert(block('DECISION').includes('!_defendPaused &&'));
assert(entry.includes('QS_defendPauseGeneration') && entry.indexOf('QS_defendSuspended') < admission);
assert(defend.indexOf('if (_cancelled) exitWith') < defend.indexOf('if (_exitSuccess) exitWith'));
assert(defend.includes("[_taskID,'CANCELED',FALSE]"));
assert(/if \(!_cancelled\) then \{\s*_currentStats set/.test(defend));
assert(core.includes('if (scriptDone _defendAOScript) then'));
console.log('PASS: Staff Defend controls, admission guards and cancellation paths.');

// Check every diagnostic format against its arguments, including %10 and above.
// Missing arguments here would hide precisely the state these logs must expose.
function checkLogFormats(source) {
  const pattern = /diag_log format \[(['"])(\[Defend\][^\r\n]*?)\1,/g;
  let match;
  let checked = 0;
  while ((match = pattern.exec(source))) {
    const stack = [];
    let args = 1;
    let i = pattern.lastIndex;
    for (; i < source.length; i++) {
      const char = source[i];
      if (char === '"' || char === "'") {
        const quote = char;
        let closed = false;
        while (++i < source.length) {
          if (source[i] === quote) {
            if (source[i + 1] === quote) i++;
            else { closed = true; break; }
          }
        }
        assert(closed, 'Unclosed diagnostic argument string');
      } else if (char === ']' && stack.length === 0) break;
      else if ('([{'.includes(char)) stack.push(char);
      else if (')]}'.includes(char)) assert.equal(stack.pop(), '([{'[')]}'.indexOf(char)]);
      else if (char === ',' && stack.length === 0) args++;
    }
    assert(i < source.length, 'Unclosed diagnostic format array');
    const fields = [...match[2].matchAll(/%(\d+)/g)].map(field => Number(field[1]));
    assert.equal(Math.max(...fields), args, `Argument count: ${match[2]}`);
    for (let field = 1; field <= args; field++) assert(fields.includes(field), `Unused argument ${field}`);
    checked++;
  }
  return checked;
}
assert(checkLogFormats(core) >= 5);
assert(checkLogFormats(defend) >= 4);
assert(checkLogFormats(staff) >= 3);
console.log('PASS: Single-flag consumption, admission-only arming, launch and cleanup integration.');
console.log('PASS: Diagnostic format arguments, single-roll admission, accepted staff auditing and metadata consumption.');
