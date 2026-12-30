// Run with Node 22.13+ using an in-memory fixture, without a live stats server.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');
const read = file => fs.readFileSync(path.join(__dirname, '../..', file), 'utf8');
const config = read('Apex_framework.terrain/description.ext');
const menu = config.split('class QS_RD_client_dialog_menu_main {')[1].split('class QS_RD_client_dialog_menu_privateChannels')[0];
const buttons = [...menu.matchAll(/class QS_RD_client_dialog_menu_main_button_(\d+): [^{]+\{([^}]+)\};/g)]
  .map(([, id, body]) => ({
    id, y: Number(body.match(/y = ([\d.]+) \*/)[1]),
    height: Number(body.match(/h = ([\d.]+) \*/)?.[1] ?? 0.0340016),
    body,
  })).sort((a, b) => a.y - b.y);
assert.equal(buttons.length, 12);
for (let i = 1; i < buttons.length; i++) {
  assert.ok(buttons[i - 1].y + buttons[i - 1].height <= buttons[i].y, 'Overlapping buttons');
}
const search = buttons[buttons.findIndex(button => button.body.includes('"My Profile"')) + 1];
assert.match(search.body, /text = "Search Profiles";/);
assert.match(search.body, /'B12'/);
assert.match(config, /class playerProfileSearch \{\};/);

const ini = read('@extDB3/sql_custom/fdelta_stats.ini');
const query = section => ini.split('[' + section + ']')[1].match(/SQL1_1 = (.+)/)[1];
const db = new DatabaseSync(':memory:');
db.exec('CREATE TABLE stat_player (steam_id TEXT PRIMARY KEY, name TEXT);' +
  'CREATE TABLE stat_player_alltime (steam_id TEXT, server_id TEXT, deaths, incaps, kills, kills_air,' +
  ' kills_cars, kills_ships, kills_tanks, playtime, revives, transports, score);');
const insertPlayer = db.prepare('INSERT INTO stat_player VALUES (?, ?)');
const insertStats = db.prepare('INSERT INTO stat_player_alltime VALUES (?, ?, 1,2,3,4,5,6,7,8,9,10,?)');
const add = (name, n, server = 'main') => {
  const uid = String(76561198012345678n + BigInt(n));
  insertPlayer.run(uid, name);
  insertStats.run(uid, server, n);
  return uid;
};
const first = add('Hawk', 1);
const second = add('Hawk', 2);
const third = add("O'Neil_Hawk%", 3);
add('Hawk', 4, 'other');
const statement = db.prepare(query('searchPlayerProfiles'));
statement.setReturnArrays(true);
const find = term => statement.all('main', term);
const rows = find('hAWk');
assert.deepEqual(rows.map(row => row.slice(11)), [[first, 'Hawk'], [second, 'Hawk'], [third, "O'Neil_Hawk%"]]);
const direct = db.prepare(query('getPlayerProfile'));
direct.setReturnArrays(true);
for (const row of rows) assert.deepEqual(row.slice(0, 11), direct.get(row[11], 'main'));
for (const literal of ["O'Ne", '_', '%']) assert.deepEqual(find(literal), [rows[2]]);
assert.deepEqual(find('missing'), []);
for (let n = 5; n < 35; n++) add('Hawk' + n, n);
assert.equal(find('hawk').length, 21, '20 results plus one overflow indicator');
assert.deepEqual(find('hawk').slice(0, 2), rows.slice(0, 2));
db.close();
console.log('Player Menu placement and profile search SQL passed.');
