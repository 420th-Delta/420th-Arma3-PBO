// Only update the affected hotkey entries in the existing diary subject.
params [["_changed", ["ALL","CURATOR"]]];
if ("ALL" in _changed) then {
    private _key = "TGC_diary_ALL";
    if (!isNil {localNamespace getVariable _key}) then {
        player removeDiaryRecord ["QS_diary_hotkeys", localNamespace getVariable _key];
        localNamespace setVariable [_key, nil];
    };
    if ((getPlayerUID player) in (["ALL"] call QS_fnc_whitelist)) then {
        private _record = player createDiaryRecord [
            'QS_diary_hotkeys',
            [
                localize 'STR_QS_Diary_116',
                format ['
                <br/>%1 - [Shift]+[F2]
                <br/>%2 - [Shift]+[F2]
                ',localize 'STR_QS_Diary_117',localize 'STR_QS_Diary_118']
            ]
        ];
        localNamespace setVariable [_key, _record];
    };
};
if ("CURATOR" in _changed) then {
    private _key = "TGC_diary_CURATOR";
    if (!isNil {localNamespace getVariable _key}) then {
        player removeDiaryRecord ["QS_diary_hotkeys", localNamespace getVariable _key];
        localNamespace setVariable [_key, nil];
    };
    if ((getPlayerUID player) in (["CURATOR"] call QS_fnc_whitelist)) then {
        private _record = player createDiaryRecord [
            'QS_diary_hotkeys',
            [
                localize 'STR_QS_Diary_119',
                format ['
                <br/>%1 - [Shift]+[F3]
                <br/>%2 - [Numpad 1]
                <br/>%3 - [Numpad 2]
                <br/>%4 - [Numpad 3]
                <br/>%5 - [Numpad 4]
                <br/>%6 - [Numpad 6]
                <br/>%7 - [Numpad 7]
                <br/>%8 - [Numpad 8]
                <br/>%9 - [Numpad 9]
                ',
                localize 'STR_QS_Diary_120',
                localize 'STR_QS_Diary_121',
                localize 'STR_QS_Diary_122',
                localize 'STR_QS_Diary_123',
                localize 'STR_QS_Diary_124',
                localize 'STR_QS_Diary_125',
                localize 'STR_QS_Diary_126',
                localize 'STR_QS_Diary_127',
                localize 'STR_QS_Diary_128'
                ]
            ]
        ];
        localNamespace setVariable [_key, _record];
    };
};
