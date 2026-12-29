/*
    Rotate through live UIDs once per five minutes. Keep the queue in join
    order even when allPlayers changes order or a unit is replaced on respawn.
*/
if (!isServer || {isRemoteExecuted} || {!canSuspend}) exitWith {};
private _interval = 300;
private _queue = [];
private _lastSlot = diag_tickTime;

while {QS_missionConfig_dbWhitelistEnabled} do {
    private _players = allPlayers select {
        isPlayer _x && {owner _x > 2} && {!(_x isKindOf "HeadlessClient_F")} && {getPlayerUID _x != ""}
    };
    private _uids = _players apply {getPlayerUID _x};
    _queue = _queue select {_x in _uids};
    _queue append (_uids - _queue);
    if (_queue isEqualTo [] || {!TGC_db_ready}) then {
        _lastSlot = diag_tickTime;
        uiSleep 5;
    } else {
        private _spacing = _interval / count _queue;
        private _due = _lastSlot + _spacing;
        if (diag_tickTime >= _due) then {
            // Never launch a burst of overdue queries after a scheduler stall.
            _lastSlot = _due max (diag_tickTime - 0.1 * _spacing);
            private _uid = _queue deleteAt 0;
            _queue pushBack _uid;
            private _unit = _players # (_uids find _uid);
            [owner _unit, _uid, name _unit, true] spawn TGC_fnc_dbWhitelistRefreshPlayer;
        };
        // Recalculate for new arrivals even on a nearly empty server.
        uiSleep (((_lastSlot + _spacing - diag_tickTime) max 0.05) min 5);
    };
};
