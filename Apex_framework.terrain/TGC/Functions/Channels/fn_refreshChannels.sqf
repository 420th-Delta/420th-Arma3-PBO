/*
Function: TGC_fnc_refreshChannels

Description:
    Update all enabled channels with respect to channel masks.

Author:
    thegamecracks

*/
params [["_only", -1]];
if (isNil "TGC_channels_masks") then {TGC_channels_masks = []};
if (isNil "TGC_channels_enabled") then {isNil {
    private _channelEnabled = {channelEnabled _this select [0, 2]};
    TGC_channels_enabled = [];
    for "_i" from 0 to 15 do {
        TGC_channels_enabled pushBack [_i, _i call _channelEnabled];
    };
}};

{
    _x params ["_channel", "_enabled"];
    if (_only < 0 || {_channel isEqualTo _only}) then {
        private _mask = [_channel] call TGC_fnc_getChannelMask;
        _enabled = [0, 1] apply {_enabled # _x && {_mask # _x}};
        _channel enableChannel _enabled;
    };
} forEach TGC_channels_enabled;
