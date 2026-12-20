// Client-local spruce trees and snow drifts. Both features use the same sites.
if (!hasInterface || {worldName != "Altis"}) exitWith {};
params ["_enableTrees", "_enableGroundSnow"];

// [east, north, allow drift]. Five sites deliberately have no ground snow.
private _sites = [
    [14692.140, 16833.957, true],
    [14754.065, 16867.598, true],
    [14602.976, 16703.928, true],
    [14520.101, 16670.270, true],
    [14460.283, 16764.205, true],
    [14408.263, 16762.445, true],
    [14472.933, 16710.668, true],
    [14532.023, 16894.430, true],
    [14508.137, 16869.980, true],
    [14486.259, 16849.143, true],
    [14607.136, 16959.855, false],
    [14663.622, 16926.615, true],
    [14672.916, 17028.529, true],
    [14741.958, 16962.777, true],
    [14784.366, 16905.654, true],
    [14832.749, 16732.078, false],
    [14691.739, 16651.600, false],
    [14711.114, 16582.750, false],
    [14816.619, 16605.984, false],
    [14621.667, 16561.334, true]
];

if (_enableGroundSnow && {isNil "F420_christmasDrifts"}) then {
    F420_christmasDrifts = [];
    {
        _x params ["_east", "_north", "_allowDrift"];
        private _pos = [_east, _north, 0];
        _pos set [2, getTerrainHeightASL _pos];
        if (_allowDrift && {!isOnRoad _pos}) then {
            for "_angle" from 0 to 345 step 15 do {
                private _edge = _pos vectorAdd [5.25 * sin _angle, 5.25 * cos _angle, 0];
                if (isOnRoad _edge) exitWith {_allowDrift = false};
            };
            if (_allowDrift) then {F420_christmasDrifts pushBack [_pos, 10.5, 18]};
        };
    } forEach _sites;
    // The range wall has a smaller drift and is exempt from the road check.
    F420_christmasDrifts pushBack [[14673.69, 16915.53, 0], 2.6, 135];

    // [false] call F420_christmasSetGroundSnow removes drifts. Pass [true] to rebuild.
    F420_christmasGroundSnow = [];
    F420_christmasSetGroundSnow = {
        params ["_show"];
        {deleteVehicle _x} forEach F420_christmasGroundSnow;
        F420_christmasGroundSnow = [];
        if (!_show) exitWith {};
        {
            _x params ["_pos", "_size", "_yaw"];
            _pos set [2, getTerrainHeightASL _pos];
            private _normal = surfaceNormal _pos;
            private _center = _pos vectorAdd (_normal vectorMultiply 0.035);
            private _up = [sin _yaw, cos _yaw, 0];
            _up = vectorNormalized (_up vectorDiff (_normal vectorMultiply (_up vectorDotProduct _normal)));
            private _sheet = createSimpleObject ["UserTexture1m_F", _center, true];
            if (!isNull _sheet) then {
                _sheet setVectorDirAndUp [_normal vectorMultiply -1, _up];
                _sheet setObjectScale _size;
                _sheet setPosWorld _center;
                _sheet setObjectTexture [0, "media\christmas\drift_ca.paa"];
                F420_christmasGroundSnow pushBack _sheet;
            };
        } forEach F420_christmasDrifts;
    };
    [] spawn {
        uiSleep 3;
        [true] call F420_christmasSetGroundSnow;
    };
};

if (!_enableTrees || {!isNil "F420_christmasTreesStarted"}) exitWith {};
F420_christmasTreesStarted = true;

// All 20 trees face north. Calculate their common frost offsets and axes once.
// Each row contains position (cm), normal XY (hundredths), angle, size (cm),
// material rank and a flag for a second face on the reverse side.
private _foliage = [
    [70,-217,315,15,-89,337,612,0,0],
    [-214,82,409,-92,19,131,645,61,1],
    [199,-133,296,81,-38,220,541,23,0],
    [-121,215,360,-46,87,87,625,85,0],
    [-103,-118,912,-34,-84,235,424,47,0],
    [-114,141,707,-24,90,252,458,9,0],
    [-185,-181,425,-81,-50,343,648,70,1],
    [236,59,309,97,18,235,545,32,0],
    [-53,-258,347,-14,-92,28,551,94,0],
    [145,-40,819,87,-25,351,440,56,0],
    [-69,230,272,-49,86,193,612,18,1],
    [250,51,402,81,-15,64,615,79,1],
    [-61,-58,1313,-92,-32,11,351,41,1],
    [-183,35,815,-77,49,231,528,3,1],
    [-229,-49,303,-96,-15,134,642,65,1],
    [168,-77,680,77,-50,16,670,27,1],
    [61,-51,1321,63,-72,200,244,88,0],
    [-11,83,1301,-36,84,129,264,50,0],
    [-144,-53,898,-93,-21,70,444,12,1],
    [-5,227,273,13,92,326,465,74,0],
    [106,-254,152,57,-79,319,463,36,0],
    [68,222,508,48,74,136,594,97,1],
    [-253,123,320,-88,30,207,613,59,1],
    [-76,60,1203,-86,48,37,363,21,1],
    [171,54,745,91,-17,48,501,83,1],
    [48,-193,535,37,-63,109,569,45,1],
    [117,50,1100,98,8,152,340,6,0],
    [-224,-136,261,-64,-75,138,618,68,1],
    [-60,180,783,5,83,214,437,30,0],
    [289,-18,118,81,-41,51,502,92,1]
];
private _faces = [];
{
    _x params ["_px", "_py", "_pz", "_nx", "_ny", "_angle", "_size", "_rank", "_double"];
    _nx = _nx / 100;
    _ny = _ny / 100;
    private _normal = vectorNormalized [_nx, _ny, sqrt (1 - _nx * _nx - _ny * _ny)];
    private _up = [cos _angle, sin _angle, 0];
    _up = vectorNormalized (_up vectorDiff (_normal vectorMultiply (_up vectorDotProduct _normal)));
    private _offset = [_px / 100, _py / 100, _pz / 100];
    private _material = [
        "a3\structures_f_bootcamp\vr\helpers\data\vr_billboard_01.rvmat",
        "a3\data_f_mark\particleeffects\universal\data\waterdrops.rvmat"
    ] select (_rank < 20);
    private _normals = [_normal];
    if (_double == 1) then {_normals pushBack (_normal vectorMultiply -1)};
    {
        _faces pushBack [_offset, _x, _up, _size / 100, _material];
    } forEach _normals;
} forEach _foliage;

private _scale = 0.62;
private _treeOffset = [-0.124 * _scale, -0.148 * _scale, 10.771 * _scale - 0.15];
{
    _x params ["_east", "_north"];
    private _ground = [_east, _north, getTerrainHeightASL [_east, _north]];
    private _position = _ground vectorAdd _treeOffset;
    private _tree = createSimpleObject ["a3\vegetation_f_enoch\tree\t_piceaabies_3s.p3d", _position, true];
    if (!isNull _tree) then {
        _tree setDir 0;
        _tree setPosWorld _position;
        _tree setObjectScale _scale;
        _tree setPhysicsCollisionFlag false;

        private _sheets = [];
        {
            _x params ["_offset", "_normal", "_up", "_size", "_material"];
            private _place = (_ground vectorAdd _offset) vectorAdd (_normal vectorMultiply 0.01);
            private _sheet = createSimpleObject ["UserTexture1m_F", _place, true];
            if (!isNull _sheet) then {
                _sheet setPosWorld _place;
                _sheet setVectorDirAndUp [_normal vectorMultiply -1, _up];
                _sheet setObjectTexture [0, "a3\vegetation_f_enoch\tree\data\t_piceaabies_leaves_ca.paa"];
                _sheet setObjectMaterial [0, _material];
                _sheet setObjectScale _size;
                _sheets pushBack _sheet;
            };
        } forEach _faces;

        // Discard incomplete trees instead of leaving floating frost.
        if (count _sheets != count _faces) then {
            {deleteVehicle _x} forEach _sheets;
            deleteVehicle _tree;
        };
    };
    uiSleep 0.08;
} forEach _sites;
