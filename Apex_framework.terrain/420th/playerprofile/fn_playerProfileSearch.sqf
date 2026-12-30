/*
    Search saved player profiles by in-game name. Each result includes its stats
    so viewing a match needs no second request or client-supplied Steam ID.
*/
if (!hasInterface) exitWith {};
disableSerialization;
params ["_mode"];

if (_mode isEqualTo "open") exitWith {
    private _display = createDialog ["RscDisplayEmpty", false];
    if (isNull _display) exitWith {};
    uiNamespace setVariable ["TGC_profileSearchDisplay", _display];

    // Match the profile viewer's footprint so it can sit over the results.
    private _makeControl = {
        params ["_class", "_id", "_xPos", "_yPos", "_w", "_h", ["_text", ""]];
        private _ctrl = _display ctrlCreate [_class, _id];
        _ctrl ctrlSetPosition [
            safeZoneX + (0.30 + _xPos) * safeZoneW, safeZoneY + (0.22 + _yPos) * safeZoneH,
            _w * safeZoneW, _h * safeZoneH
        ];
        if (_text isNotEqualTo "") then {_ctrl ctrlSetText _text};
        _ctrl ctrlSetFontHeight (0.019 * safeZoneH);
        _ctrl ctrlCommit 0;
        _ctrl
    };
    private _background = ["RscText", -1, 0, 0, 0.40, 0.56] call _makeControl;
    _background ctrlSetBackgroundColor [0.015, 0.02, 0.025, 0.97];
    _background ctrlEnable false;
    private _title = ["RscText", -1, 0, 0, 0.40, 0.056, "SEARCH PROFILES"] call _makeControl;
    _title ctrlSetBackgroundColor (["GUI", "BCG_RGB"] call BIS_fnc_displayColorGet);
    _title ctrlSetFont "RobotoCondensedBold";
    _title ctrlSetFontHeight (0.030 * safeZoneH);

    private _input = ["RscEdit", 101, 0.01, 0.075, 0.27, 0.04] call _makeControl;
    _input ctrlSetBackgroundColor [0.08, 0.10, 0.12, 1];
    _input ctrlAddEventHandler ["KeyDown", {
        if !((_this # 1) in [28, 156]) exitWith {false};
        ["search"] call TGC_fnc_playerProfileSearch;
        true
    }];
    private _search = ["RscButtonMenu", 102, 0.29, 0.075, 0.10, 0.04, "SEARCH"] call _makeControl;
    _search ctrlAddEventHandler ["ButtonClick", {["search"] call TGC_fnc_playerProfileSearch}];
    private _status = ["RscText", 103, 0.01, 0.12, 0.38, 0.035, "Enter all or part of an in-game name."] call _makeControl;
    _status ctrlSetTextColor [0.76, 0.80, 0.84, 1];
    _status ctrlSetFontHeight (0.017 * safeZoneH);
    private _list = ["RscListBox", 104, 0.01, 0.16, 0.38, 0.315] call _makeControl;
    _list ctrlSetBackgroundColor [0.055, 0.065, 0.075, 0.96];
    _list ctrlAddEventHandler ["LBDblClick", {["view"] call TGC_fnc_playerProfileSearch}];
    private _view = ["RscButtonMenu", 105, 0.01, 0.49, 0.15, 0.042, "VIEW PROFILE"] call _makeControl;
    _view ctrlEnable false;
    _view ctrlAddEventHandler ["ButtonClick", {["view"] call TGC_fnc_playerProfileSearch}];
    private _close = ["RscButtonMenu", -1, 0.29, 0.49, 0.10, 0.042, "CLOSE"] call _makeControl;
    _close ctrlAddEventHandler ["ButtonClick", {(ctrlParent (_this # 0)) closeDisplay 2}];
    ctrlSetFocus _input;
};

private _display = uiNamespace getVariable ["TGC_profileSearchDisplay", displayNull];
if (isNull _display) exitWith {};
private _input = _display displayCtrl 101;
private _search = _display displayCtrl 102;
private _status = _display displayCtrl 103;
private _list = _display displayCtrl 104;
private _view = _display displayCtrl 105;

if (_mode isEqualTo "search") exitWith {
    if !(ctrlEnabled _search) exitWith {};
    private _term = trim (ctrlText _input);
    lbClear _list;
    _view ctrlEnable false;
    if (_term isEqualTo "" || {count _term > 64}) exitWith {
        _status ctrlSetText "Enter an in-game name of 1 to 64 characters.";
        ctrlSetFocus _input;
    };

    // A new dialog or a retry must never accept an older search's reply.
    private _id = (uiNamespace getVariable ["TGC_profileSearchID", 0]) + 1;
    uiNamespace setVariable ["TGC_profileSearchID", _id];
    _display setVariable ["pending", _id];
    _search ctrlEnable false;
    _input ctrlEnable false;
    _status ctrlSetText "Searching...";
    [123, _term, _id] remoteExecCall ["QS_fnc_remoteExec", 2, false];
    [_id] spawn {
        uiSleep 20;
        ["results", _this # 0, [], "Search timed out. Please try again."] call TGC_fnc_playerProfileSearch;
    };
};

if (_mode isEqualTo "results") exitWith {
    params ["", "_id", "_profiles", "_message"];
    if (_id isNotEqualTo (_display getVariable ["pending", -1])) exitWith {};
    _display setVariable ["pending", nil];
    _input ctrlEnable true;
    _search ctrlEnable true;
    _display setVariable ["profiles", _profiles];
    {
        _x params ["_name", "_uid"];
        private _index = _list lbAdd _name;
        _list lbSetTextRight [_index, _uid];
        _list lbSetTooltip [_index, format ["%1  |  Steam ID: %2", _name, _uid]];
    } forEach _profiles;
    if (_profiles isEqualTo []) then {
        if (_message isEqualTo "") then {_message = "No matching profiles. Try a different name."};
        ctrlSetFocus _input;
    } else {
        if (_message isEqualTo "") then {_message = "Select a player or double-click a name to view their profile."};
        _list lbSetCurSel 0;
        _view ctrlEnable true;
        ctrlSetFocus _list;
    };
    _status ctrlSetText _message;
};

if (_mode isEqualTo "view") exitWith {
    private _index = lbCurSel _list;
    if (_index < 0) exitWith {};
    private _profile = (_display getVariable ["profiles", []]) # _index;
    (_profile + [true]) call TGC_fnc_playerProfileGUI;
};
