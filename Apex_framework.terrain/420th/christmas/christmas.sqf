// 420th Christmas decorations. Start once from the Eden object's Init field.
if (!hasInterface || {worldName != "Altis"}) exitWith {};

private _enableTrees       = false;
private _enableGroundSnow  = true;
private _enableRoofSnow    = true;
private _enableIcicles     = true;
private _enableLights      = true;
private _enablePadLights   = true;
private _enableTwinkle     = true;
private _enableBrightGlow  = false;

// Claim startup before yielding, even if two objects launch this script together.
private _start = false;
isNil {
    if (isNil "F420_christmasStarted") then {
        F420_christmasStarted = true;
        _start = true;
    };
};
if (!_start) exitWith {};

// Object initialization can run before the local player exists, especially on JIP.
waitUntil {uiSleep 0.1; !isNull player};

// The lighting loop also reads these settings during play.
F420_hqTwinkle = _enableTwinkle;
F420_hqLightsBright = _enableBrightGlow;

if (_enableTrees || _enableGroundSnow) then {
    [_enableTrees, _enableGroundSnow] execVM "420th\christmas\snow.sqf";
};

private _parts = [];
if (_enableRoofSnow) then {_parts pushBack "roof"};
if (_enableIcicles) then {_parts pushBack "icicles"};
if (_enableLights) then {_parts pushBack "lights"};
if (_parts isNotEqualTo []) then {
    [_parts] execVM "420th\christmas\hq.sqf";
};

if (!_enablePadLights) exitWith {};

// Unique helipad fixtures [east, north, red]. All lights sit 3 m above ground.
private _pads = [
    [14784.7,16826.9,true],
    [14758.3,16799.8,false],
    [14701.6,16733.3,false],
    [14672.4,16702.8,true],
    [14731.3,16772.9,true],
    [14596.8,16651.5,true],
    [14627.8,16683,false],
    [14687.8,16805.7,false],
    [14680.9,16812.1,true],
    [14560.5,16712.8,true],
    [14566.3,16707.9,false],
    [14525.5,16757.6,false],
    [14509.8,16771.6,true],
    [14840.6,16853.4,true],
    [14905.2,16791.1,true],
    [14875.4,16820.7,false],
    [14812.7,16880.5,false]
];
{
    _x params ["_east", "_north", "_red"];
    private _pos = [_east, _north, 3];
    private _light = "#lightpoint" createVehicleLocal _pos;
    if (!isNull _light) then {
        _light setPosATL _pos;
        _light setLightColor ([[0.015,1,0.015], [1,0.015,0.015]] select _red);
        _light setLightAmbient ([[0,0.15,0], [0.15,0,0]] select _red);
        _light setLightIntensity 3500;
        _light setLightAttenuation [0,0,0,1,8,16];
        _light setLightDayLight false;
        _light setLightUseFlare false;
    };
} forEach _pads;
