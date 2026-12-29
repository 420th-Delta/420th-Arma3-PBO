/*
    Replace just this UID's memberships on the local machine. Return the
    symmetric difference so role order and duplicate snapshots are irrelevant.
*/
params ["_uid", "_roles"];
if (isNil "QS_whitelist_data") then {QS_whitelist_data = createHashMap};
private _previous = (keys QS_whitelist_data) select {_uid in (QS_whitelist_data get _x)};
private _removed = _previous - _roles;
private _added = _roles - _previous;
{
    (QS_whitelist_data get _x) deleteAt _uid;
} forEach _removed;
{
    (QS_whitelist_data getOrDefaultCall [_x, {createHashMap}, true]) set [_uid, 1];
} forEach _added;
_removed + _added
