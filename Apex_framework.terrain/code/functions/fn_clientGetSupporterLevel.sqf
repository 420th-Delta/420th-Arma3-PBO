/*
File: fn_clientGetSupporterLevel.sqf
Author:
	
	Quiksilver
	
Last Modified:

	8/01/2015 ArmA 3 1.54 by Quiksilver

Description:

	Get Supporter Level
__________________________________________________________*/

// A delayed login reply may contain an older level than the whitelist.
if (missionNamespace getVariable ['TGC_dbWhitelistReceived',FALSE]) exitWith {
	[0,2] select ((getPlayerUID player) in (['S3'] call QS_fnc_whitelist))
};
(player getVariable ['QS_ClientSupporterLevel',0])
