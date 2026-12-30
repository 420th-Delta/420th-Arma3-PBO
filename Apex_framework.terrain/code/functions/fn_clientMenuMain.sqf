/*
File: fn_clientMenuMain.sqf
Author:
	
	Quiksilver
	
Last Modified:

	22/05/2018 A3 1.82 by Quiksilver

Description:

	Client Menu Main
__________________________________________________________*/

params ['_type'];
if (_type isEqualTo 'onLoad') exitWith {
	disableSerialization;
	params ['','_display'];
	setMousePosition (uiNamespace getVariable ['QS_ui_mousePosition',getMousePosition]);
	(_display displayCtrl 1600) ctrlEnable TRUE;
	(_display displayCtrl 1600) ctrlSetText (localize 'STR_QS_Menu_027');
	(_display displayCtrl 1600) ctrlSetToolTip (localize 'STR_QS_Menu_044');
	(_display displayCtrl 1601) ctrlSetText (localize 'STR_QS_Menu_043');
	(_display displayCtrl 1601) ctrlSetToolTip '';
	(_display displayCtrl 1601) ctrlEnable FALSE;
	if ((call (missionNamespace getVariable 'QS_missionConfig_cosmetics')) > 0) then {
		if ((call (missionNamespace getVariable 'QS_missionConfig_cosmetics')) isEqualTo 1) then {
			if ((getPlayerUID player) in (['S3'] call (missionNamespace getVariable 'QS_fnc_whitelist'))) then {
				(_display displayCtrl 1601) ctrlEnable TRUE;
			};
		} else {
			(_display displayCtrl 1601) ctrlEnable TRUE;
		};
	};
	(_display displayCtrl 1602) ctrlSetText (localize 'STR_QS_Menu_030');
	(_display displayCtrl 1602) ctrlEnable TRUE;
	(_display displayCtrl 1603) ctrlSetText (localize 'STR_QS_Menu_045');
	(_display displayCtrl 1603) ctrlSetToolTip (localize 'STR_QS_Menu_046');
	(_display displayCtrl 1604) ctrlSetText (localize 'STR_QS_Menu_047');
	(_display displayCtrl 1604) ctrlSetToolTip '';
	(_display displayCtrl 1605) ctrlSetText (localize 'STR_QS_Menu_048');
	(_display displayCtrl 1605) ctrlSetToolTip '';
	(_display displayCtrl 1606) ctrlSetText 'Donators';
	(_display displayCtrl 1606) ctrlSetToolTip 'Donator options';
	(_display displayCtrl 1606) ctrlEnable (((toLowerANSI (player getVariable ['QS_unit_role',''])) isEqualTo 'donator') || {((getPlayerUID player) in (['DONATOR'] call (missionNamespace getVariable 'QS_fnc_whitelist')))});
	(_display displayCtrl 1607) ctrlSetText 'Private Channels';
	(_display displayCtrl 1607) ctrlSetToolTip 'Private Channels require Arma 3 version 2.22';
	(_display displayCtrl 1607) ctrlEnable (missionNamespace getVariable ['QS_privateChannels_enabled',FALSE]);
	(_display displayCtrl 1608) ctrlSetText 'My Profile';
	(_display displayCtrl 1608) ctrlSetToolTip 'View your all-time player statistics';
	(_display displayCtrl 1608) ctrlEnable TRUE;
	(_display displayCtrl 1609) ctrlSetText 'PMC';
	(_display displayCtrl 1609) ctrlSetToolTip 'Private Military Company';
	(_display displayCtrl 1609) ctrlEnable TRUE;
	(_display displayCtrl 1610) ctrlSetText 'PMC Skins';
	(_display displayCtrl 1610) ctrlSetToolTip 'Skins shared by your Private Military Company';
	(_display displayCtrl 1610) ctrlEnable TRUE;
};
if (_type isEqualTo 'onUnload') exitWith {
	closeDialog 2;
	uiNamespace setVariable ['QS_ui_mousePosition',getMousePosition];
};
if (_type isEqualTo 'B1') exitWith {
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {
			closeDialog 2;
			(!dialog)
		};
		createDialog 'QS_RD_client_dialog_menu_hub';
	};
};
if (_type isEqualTo 'B2') exitWith {
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {
			closeDialog 2;
			(!dialog)
		};
		createDialog 'QS_RD_client_dialog_menu_supporters';
	};
};
if (_type isEqualTo 'B3') exitWith {
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {
			closeDialog 2;
			(!dialog)
		};
		createDialog 'QS_RD_client_dialog_menu_leaderboard';
	};
};
if (_type isEqualTo 'B4') exitWith {
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {
			closeDialog 2;
			(!dialog)
		};
		createDialog 'QS_RD_client_dialog_menu_viewSettings';
	};
};
if (_type isEqualTo 'B5') exitWith {
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {
			closeDialog 2;
			(!dialog)
		};
		createDialog 'QS_RD_client_dialog_menu_options';
	};
};
if (_type isEqualTo 'B6') exitWith {
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
};
if (_type isEqualTo 'B7') exitWith {
	if (!(((toLowerANSI (player getVariable ['QS_unit_role',''])) isEqualTo 'donator') || {((getPlayerUID player) in (['DONATOR'] call (missionNamespace getVariable 'QS_fnc_whitelist')))})) exitWith {};
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {
			closeDialog 2;
			(!dialog)
		};
		createDialog 'QS_RD_client_dialog_menu_donators';
	};
};
if (_type isEqualTo 'B8') exitWith {
	if !(missionNamespace getVariable ['QS_privateChannels_enabled',FALSE]) exitWith {};
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {
			closeDialog 2;
			(!dialog)
		};
		createDialog 'QS_RD_client_dialog_menu_privateChannels';
	};
};
if (_type isEqualTo 'B9') exitWith {
	closeDialog 2;
	systemChat 'Loading Player Profile...';
	[123,player] remoteExecCall ['QS_fnc_remoteExec',2,FALSE];
};
if (_type isEqualTo 'B12') exitWith {
	closeDialog 2;
	0 spawn {
		uiSleep 0.1;
		if (!dialog) then {['open'] call TGC_fnc_playerProfileSearch};
	};
};
if (_type isEqualTo 'B10') exitWith {
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {!dialog};
		createDialog 'QS_RD_client_dialog_pmc';
	};
};
if (_type isEqualTo 'B11') exitWith {
	closeDialog 2;
	['onUnload'] call (missionNamespace getVariable 'QS_fnc_clientMenuMain');
	0 spawn {
		uiSleep 0.1;
		waitUntil {!dialog};
		createDialog 'QS_RD_client_dialog_pmc_useSkins';
	};
};
