/*
	Count a Donator Skins application. The client supplies no UID or count.
*/
if (!isServer || {!isRemoteExecuted} || {canSuspend}) exitWith {};
if !(missionNamespace getVariable ['TGC_db_ready',FALSE]) exitWith {};
params [['_unit',objNull,[objNull]],['_listingId',0,[0]]];
if (
	(isNull _unit) ||
	{!isPlayer _unit} ||
	{(owner _unit) isNotEqualTo remoteExecutedOwner} ||
	{_listingId <= 0} ||
	{_listingId isNotEqualTo (floor _listingId)}
) exitWith {};

private _uid = getPlayerUID _unit;
if ((count _uid) isNotEqualTo 17) exitWith {};
if (
	((toLowerANSI (_unit getVariable ['QS_unit_role',''])) isNotEqualTo 'donator') &&
	{!(_uid in (['DONATOR'] call QS_fnc_whitelist))}
) exitWith {};

// Only accept IDs served to this player. A menu can outlive the cache TTL,
// so the write itself also checks that the player still owns the listing.
private _states = serverNamespace getVariable ['TGC_donatorSkinRequestStates',createHashMap];
private _skins = (_states getOrDefault [_uid,[]]) param [3,[]];
if ((_skins findIf {(_x # 4) isEqualTo _listingId}) isEqualTo -1) exitWith {};

// Reserve before spawning so simultaneous reports cannot both pass.
private _now = diag_tickTime;
private _cooldowns = serverNamespace getVariable ['TGC_cosmeticUsageCooldowns',createHashMap];
private _key = _uid + ':' + (_listingId toFixed 0);
if (_now < (_cooldowns getOrDefault [_key,0])) exitWith {};
if (_now >= (serverNamespace getVariable ['TGC_cosmeticUsageNextCleanup',0])) then {
	{
		if ((_cooldowns get _x) <= _now) then {_cooldowns deleteAt _x};
	} forEach (keys _cooldowns);
	serverNamespace setVariable ['TGC_cosmeticUsageNextCleanup',_now + 60];
};
_cooldowns set [_key,_now + 30];
serverNamespace setVariable ['TGC_cosmeticUsageCooldowns',_cooldowns];

[_listingId,_uid] spawn {
	params ['_listingId','_uid'];
	try {
		['recordCosmeticUsage',[_listingId toFixed 0,_uid]] call TGC_fnc_dbQuery;
	} catch {
		diag_log format ['fn_serverRecordCosmeticUsage.sqf: Failed to record listing %1: %2',_listingId,_exception];
	};
};
