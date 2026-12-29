// Restore saved S3 selections without reopening the arsenal or replacing
// equipment. On revocation keep the profile for a future grant.
private _insignia = missionProfileNamespace getVariable ["QS_ClientUnitInsignia2", ""];
private _texture = missionProfileNamespace getVariable ["QS_ClientUTexture2", ""];
private _uniforms = missionProfileNamespace getVariable ["QS_ClientUTexture2_Uniforms2", []];
if !((getPlayerUID player) in (["S3"] call QS_fnc_whitelist)) exitWith {
    if (_insignia != "" && {player getVariable ["QS_ClientUnitInsignia2", ""] isEqualTo _insignia}) then {
        [""] call QS_fnc_clientSetUnitInsignia;
    };
    if (_texture != "" && {((getObjectTextures player) param [0, ""]) isEqualTo _texture}) then {
        private _defaults = getArray (configFile >> "CfgVehicles" >> getText (configFile >> "CfgWeapons" >> uniform player >> "ItemInfo" >> "uniformClass") >> "hiddenSelectionsTextures");
        if (_defaults isNotEqualTo []) then {player setObjectTextureGlobal [0, _defaults # 0]};
    };
    player setVariable ["QS_ClientUTexture2", ""];
    player setVariable ["QS_ClientUTexture2_Uniforms2", []];
};
if (_insignia isEqualType "" && {_insignia != ""}) then {
    [_insignia] call QS_fnc_clientSetUnitInsignia;
};
if (_texture isEqualType "" && {_texture != ""} && {_uniforms isEqualType []} && {uniform player in _uniforms}) then {
    player setObjectTextureGlobal [0, _texture];
    player setVariable ["QS_ClientUTexture2", _texture];
    player setVariable ["QS_ClientUTexture2_Uniforms2", _uniforms];
};
