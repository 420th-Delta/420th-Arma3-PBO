/*/
File: fn_remoteExec.sqf
Author:

	Quiksilver
	
Last modified:

	9/10/2023 A3 2.14 by Quiksilver
	
Description:

	Scripted Remote Executions
__________________________________________________/*/

if (!(_this isEqualType [])) exitWith {};
private _case = _this param [0,-999,[0]];
private _isRx = isRemoteExecuted;
private _isRxJ = isRemoteExecutedJIP;
private _rxID = remoteExecutedOwner;

/*
	Only police requests arriving from a client at the server. Server-originated
	broadcasts and the few intentional local calls to this dispatcher must retain
	their existing behaviour. The structural walk is deliberately bounded so the
	validator itself cannot become an unscheduled workload.
*/
private _clientToServer = isServer && {_isRx} && {!_isRxJ} && {_rxID > 2};
private _rejectRequest = FALSE;
private _rejectReason = '';
if (_clientToServer) then {
	private _pending = [[_this,0]];
	private _nodes = 0;
	private _stringCharacters = 0;
	private _hashMapType = createHashMap;
	private _codeType = {};
	while {(!_rejectRequest) && {_pending isNotEqualTo []}} do {
		private _entry = _pending deleteAt ((count _pending) - 1);
		private _value = _entry # 0;
		private _depth = _entry # 1;
		if (_value isEqualType []) then {
			if ((_depth > 8) || {(count _value) > 256}) then {
				_rejectRequest = TRUE;
				_rejectReason = 'payload shape';
			} else {
				_nodes = _nodes + (count _value);
				if (_nodes > 2048) then {
					_rejectRequest = TRUE;
					_rejectReason = 'payload nodes';
				} else {
					{
						if (_x isEqualType []) then {
							_pending pushBack [_x,_depth + 1];
						} else {
							if ((_x isEqualType _hashMapType) || {_x isEqualType _codeType}) exitWith {
								_rejectRequest = TRUE;
								_rejectReason = 'payload type';
							};
							if (_x isEqualType '') then {
								_stringCharacters = _stringCharacters + (count _x);
								if (((count _x) > 32768) || {_stringCharacters > 131072}) exitWith {
									_rejectRequest = TRUE;
									_rejectReason = 'string length';
								};
							};
						};
					} forEach _value;
				};
			};
		};
	};

	private _rateMap = missionNamespace getVariable ['QS_remoteExec_rateMap',createHashMap];
	if ((count _rateMap) > 128) then {
		_rateMap = createHashMap;
	};
	private _rateKey = str _rxID;
	private _now = diag_tickTime;
	private _rateState = _rateMap getOrDefault [_rateKey,[_now,0,-10,0]];
	if ((_now - (_rateState # 0)) >= 1) then {
		_rateState set [0,_now];
		_rateState set [1,0];
		_rateState set [3,0];
	};
	_rateState set [1,(_rateState # 1) + 1];
	private _isHeavyRequest = _case in [24,39,69,71,75,106,107,108,109,111,112,115,117,118,119,120,123];
	if (_isHeavyRequest) then {
		_rateState set [3,(_rateState param [3,0,[0]]) + 1];
	};
	if (((_rateState # 1) > 120) || {_isHeavyRequest && {(_rateState # 3) > 20}}) then {
		_rejectRequest = TRUE;
		_rejectReason = 'rate limit';
	};
	_rateMap set [_rateKey,_rateState];
	missionNamespace setVariable ['QS_remoteExec_rateMap',_rateMap,FALSE];

	/* Bind the most dangerous global object operations to the actual sender. */
	if ((!_rejectRequest) && {_case in [39,69,71]}) then {
		private _sender = (allPlayers select {((owner _x) isEqualTo _rxID) && {!(_x isKindOf 'HeadlessClient_F')}}) param [0,objNull];
		if (isNull _sender) then {
			_rejectRequest = TRUE;
			_rejectReason = 'sender';
		} else {
			if (_case isEqualTo 39) then {
				private _object = _this param [1,objNull,[objNull]];
				private _state = _this param [2,FALSE,[FALSE]];
				private _puid = _this param [4,'',['']];
				if (
					((count _this) < 5) ||
					{!((_this # 2) isEqualType FALSE)} ||
					{isNull _object} ||
					{(_puid isNotEqualTo (getPlayerUID _sender))} ||
					{((_sender distance2D _object) > 100)}
				) then {
					_rejectRequest = TRUE;
					_rejectReason = 'case 39 ownership';
				};
			};
			if (_case isEqualTo 69) then {
				private _vehicle = _this param [1,objNull,[objNull]];
				private _claimedOwner = _this param [2,-1,[0]];
				private _claimedPlayer = _this param [3,objNull,[objNull]];
				private _puid = _this param [4,'',['']];
				if (
					((count _this) < 6) ||
					{!((_this # 5) isEqualType FALSE)} ||
					{isNull _vehicle} ||
					{(_claimedOwner isNotEqualTo _rxID)} ||
					{(_claimedPlayer isNotEqualTo _sender)} ||
					{(_puid isNotEqualTo (getPlayerUID _sender))} ||
					{((_sender distance2D _vehicle) > 25)}
				) then {
					_rejectRequest = TRUE;
					_rejectReason = 'case 69 ownership';
				};
			};
			if (_case isEqualTo 71) then {
				private _object = _this param [1,objNull,[objNull]];
				if (((count _this) < 3) || {!((_this # 2) isEqualType FALSE)} || {isNull _object} || {((_sender distance2D _object) > 100)}) then {
					_rejectRequest = TRUE;
					_rejectReason = 'case 71 ownership';
				};
			};
		};
	};
	// Rappel collision synchronization is now emitted only by the server after
	// it accepts the matching case-75 helper session.
	if ((!_rejectRequest) && {_case isEqualTo 65}) then {
		_rejectRequest = TRUE;
		_rejectReason = 'case 65 server only';
	};
	/* Fast-rope requests need function-specific sender binding. The generic
	   payload/rate limits above do not authorize a client-supplied object. */
	if ((!_rejectRequest) && {_case isEqualTo 75}) then {
		private _sender = (allPlayers select {((owner _x) isEqualTo _rxID) && {!(_x isKindOf 'HeadlessClient_F')}}) param [0,objNull];
		private _params = _this param [1,[],[[]]];
		private _functionName = toLowerANSI (_this param [2,'',['']]);
		private _authorized = FALSE;
		if (!isNull _sender) then {
			if (_functionName isEqualTo 'ar_rappel_from_heli') then {
				private _unit = _params param [0,objNull,[objNull]];
				private _heli = _params param [1,objNull,[objNull]];
				private _selfRequest = _unit isEqualTo _sender;
				private _groupAIRequest = !isPlayer _unit && {(owner _unit) isEqualTo _rxID} &&
					{(group _unit) isEqualTo (group _sender)} && {(leader _sender) isEqualTo _sender} &&
					{isNull (remoteControlled _unit)} &&
					{isNull (_unit getVariable ['bis_fnc_moduleRemoteControl_owner',objNull])};
				_authorized = (count _params) isEqualTo 2 && {!isNull _unit} && {!isNull _heli} &&
					{alive _unit} && {alive _heli} && {_sender in _heli} && {_unit in _heli} &&
					{_selfRequest || {_groupAIRequest}} &&
					{[_unit,_heli] call (missionNamespace getVariable ['AR_Rappel_From_Heli_Action_Check',{FALSE}])};
				// Preserve authenticated provenance for the scheduled server recheck.
				if (_authorized) then {_this set [1,_params + [_rxID]];};
			};
			if (_functionName isEqualTo 'ar_hide_object_global') then {
				isNil {
				private _object = _params param [0,objNull,[objNull]];
				private _unit = _params param [1,objNull,[objNull]];
				private _serial = _params param [2,-1,[0]];
				private _sessions = serverNamespace getVariable ['QS_AR_clientSessions',createHashMap];
				private _sessionKey = netId _unit;
				private _session = _sessions getOrDefault [_sessionKey,[]];
				private _slot = [5,6] select ((typeOf _object) isEqualTo 'B_UAV_01_F');
				private _knownHelper = _session param [_slot,objNull,[objNull]];
				_authorized = (count _params) isEqualTo 4 && {!isNull _object} && {!isNull _unit} &&
					{(owner _object) isEqualTo _rxID} && {(owner _unit) isEqualTo _rxID} &&
					{(count _session) >= 8} && {(_session # 0) isEqualTo _unit} &&
					{(_session # 1) isEqualTo _serial} && {(_session # 2) isEqualTo _rxID} &&
					{diag_tickTime < (_session # 4)} && {alive _unit} && {alive (_session # 3)} &&
					{_unit getVariable ['AR_Is_Rappelling',FALSE]} &&
					{(_unit getVariable ['QS_AR_serial',-1]) isEqualTo _serial} &&
					{(_unit getVariable ['AR_Rappelling_Vehicle',objNull]) isEqualTo (_session # 3)} &&
					{typeOf _object in ['Land_Can_V2_F','B_UAV_01_F']} &&
					{isNull _knownHelper || {_knownHelper isEqualTo _object}};
				if (_authorized && {isNull _knownHelper}) then {
					_session set [_slot,_object];
					_sessions set [_sessionKey,_session];
				};
				if (_authorized) then {_this set [1,[_object,_unit,_serial,_session # 3]];};
				};
			};
			if (_functionName isEqualTo 'ar_enable_rappelling_animation') then {
				isNil {
				private _unit = _params param [0,objNull,[objNull]];
				private _sessions = serverNamespace getVariable ['QS_AR_clientSessions',createHashMap];
				private _session = _sessions getOrDefault [netId _unit,[]];
				_authorized = (count _params) isEqualTo 1 && {!isNull _unit} && {alive _unit} &&
					{(owner _unit) isEqualTo _rxID} && {(count _session) >= 8} &&
					{(_session # 0) isEqualTo _unit} && {(_session # 2) isEqualTo _rxID} &&
					{diag_tickTime < (_session # 4)} && {_unit getVariable ['AR_Is_Rappelling',FALSE]} &&
					{(_unit getVariable ['QS_AR_serial',-1]) isEqualTo (_session # 1)} && {!(_session # 7)};
				if (_authorized) then {
					_session set [7,TRUE];
					_sessions set [netId _unit,_session];
				};
				};
			};
		};
		if (!_authorized) then {
			_rejectRequest = TRUE;
			_rejectReason = 'case 75 ownership';
		};
	};

	if (_rejectRequest) then {
		private _rateMap = missionNamespace getVariable ['QS_remoteExec_rateMap',createHashMap];
		private _rateKey = str _rxID;
		private _rateState = _rateMap getOrDefault [_rateKey,[diag_tickTime,0,-10]];
		if ((diag_tickTime - (_rateState # 2)) >= 10) then {
			_rateState set [2,diag_tickTime];
			_rateMap set [_rateKey,_rateState];
			missionNamespace setVariable ['QS_remoteExec_rateMap',_rateMap,FALSE];
			diag_log format ['***** REMOTE EXECUTION REJECTED ***** owner %1 case %2 (%3)',_rxID,_case,_rejectReason];
		};
	};
};
if (_rejectRequest) exitWith {};
if (_case in [16,121] && {hasInterface} && {(!_isRx) || {_isRxJ} || {_rxID isNotEqualTo 2}}) exitWith {
 if (diag_tickTime > (localNamespace getVariable ['QS_roleRejectLogAt',-1])) then {
  localNamespace setVariable ['QS_roleRejectLogAt',diag_tickTime + 10];
  diag_log format ['ROLE REJECT case=%1 sender=%2 reason=origin',_case,_rxID];
 };
};
if (_case < 10) exitWith {
	if (_case isEqualTo -2) then {
		_build = getMissionConfigValue ['missionProductStatus','Stable'];
		if (_build isEqualTo 'Dev') then {
			params ['','_args','_code'];
			_args call _code;
		};
	};
	if (_case isEqualTo -1) then {
		if (isDedicated) then {
			params ['','_args'];
			_args call QS_fnc_deployment;
		};
	};
	/*/ init player server/*/
	if (_case isEqualTo 0) then {
		if (isDedicated) then {
			_this params [
				'',
				'_client',
				'_didJIP',
				'_clientOwner',
				'_puid'
			];
			if (
				(_client isEqualType objNull) &&
				{(isPlayer _client)} &&
				{(_didJIP isEqualType TRUE)} && {_isRx} && {!_isRxJ} && {_rxID > 2} && {_clientOwner isEqualTo _rxID} && {owner _client isEqualTo _rxID} && {getPlayerUID _client isEqualTo _puid}
			) then {
				[_client,_didJIP,_clientOwner,_puid,_this param [5,'']] spawn (missionNamespace getVariable 'QS_fnc_initPlayerServer');
			};
		};
	};
	/*/pow/*/
	if (_case isEqualTo 1) then {
		private _POW = _this # 1;
		if (!(_POW isEqualType objNull)) exitWith {};
		_POW setCaptive FALSE;
		if (local _POW) then {
			{
				if (isServer) then {
					missionNamespace setVariable ['QS_analytics_entities_deleted',((missionNamespace getVariable 'QS_analytics_entities_deleted') + 1),FALSE];
				};
				deleteVehicle (['CONTEXT',_x,'MANUAL','fn_remoteExec.sqf:287',[]] call QS_fnc_vehicleDespawnLog);
			} count (attachedObjects _POW);
			_POW playAction 'Default';
			['switchMove',_POW,''] remoteExec ['QS_fnc_remoteExecCmd',0,FALSE];
		};
		{
			_POW enableAIFeature [_x,FALSE];
		} forEach ['MOVE','FSM','TEAMSWITCH','PATH'];
		_POW setVariable ['QS_RD_escortable',TRUE,TRUE];
		_POW setVariable ['QS_RD_loadable',TRUE,TRUE];
	};
	/*/pow/*/
	if (_case isEqualTo 2) then {
		params ['','_unit'];
		if (local _unit) then {
			unassignVehicle _unit;
			{
				_unit enableAIFeature [_x,FALSE];
			} forEach [
				'PATH','MOVE','FSM','TEAMSWITCH'
			];
		};
	};
	/*/Load unit into vehicle/*/
	if (_case isEqualTo 3) then {
		private ['_obj','_v'];
		_obj = _this # 1;
		_v = _this # 2;
		[_obj,_v] call (missionNamespace getVariable 'QS_fnc_moveInCargoMedical');
		if (!isPlayer _obj) then {
			if ((lifeState _obj) in ['HEALTHY','INJURED']) then {
				_obj allowFleeing 0;
				{
					_obj enableAIFeature [_x,FALSE];
				} forEach [
					'PATH','MOVE','FSM','TEAMSWITCH'
				];
			};
		};
	};
	/*/turret safety system/*/
	if (_case isEqualTo 4) then {
		private ['_v','_arr','_validVTypes_1','_validTurretTypes','_turretType'];
		_v = _this # 1;
		if (local _v) then {
			_arr = _this # 2;
			_validVTypes_1 = ['B_Heli_Transport_01_camo_F','B_Heli_Transport_01_F','B_Heli_Transport_03_F'];
			_turretType = _arr # 0;
			if ((typeOf _v) in _validVTypes_1) then {
				_validTurretTypes = ['LMG_Minigun_Transport','LMG_Minigun_Transport2'];
				if (_turretType in _validTurretTypes) then {
					_v addWeaponTurret _arr;
				};
			};
		};
	};
	/*/ turret safety system/*/
	if (_case isEqualTo 5) then {
		private ['_v','_arr','_validVTypes_1','_validTurretTypes','_turretType'];
		_v = _this # 1;
		if (local _v) then {
			_arr = _this # 2;
			_validVTypes_1 = ['B_Heli_Transport_01_camo_F','B_Heli_Transport_01_F','B_Heli_Transport_03_F'];
			_turretType = _arr # 0;
			if ((typeOf _v) in _validVTypes_1) then {
				_validTurretTypes = ['LMG_Minigun_Transport','LMG_Minigun_Transport2'];
				if (_turretType in _validTurretTypes) then {
					_v removeWeaponTurret _arr;
				};
			};
		};
	};
	/*/drag/*/
	if (_case isEqualTo 6) then {
		private ['_t'];
		_t = _this # 1;
		_dir = _this # 2;
		_anim = _this # 3;
		if (local _t) then {
			_t setDir _dir;
			['switchMove',_t,_anim] remoteExec ['QS_fnc_remoteExecCmd',0,FALSE];
		};
	};
	/*/ carry/*/
	if (_case isEqualTo 7) then {
		private _t = _this # 1;
		_dir = _this # 2;
		_anim = _this # 3;
		if (local _t) then {
			if (isPlayer _t) then {
				0 spawn {
					player setVariable ['QS_animDone',FALSE,FALSE];
					player setVariable ['QS_RD_interacting',TRUE,TRUE];
					uiSleep 7;
					player setVariable ['QS_animDone',FALSE,FALSE];
					uiSleep 7;
					player setVariable ['QS_animDone',TRUE,FALSE];
					player setVariable ['QS_RD_interacting',FALSE,TRUE];
				};
			};
			_t setDir _dir;
			['switchMove',_t,_anim] remoteExec ['QS_fnc_remoteExecCmd',0,FALSE];
		};
	};
	/*/carry 2/*/
	if (_case isEqualTo 7.1) then {
		private ['_t'];
		_t = _this # 1;
		_dir = _this # 2;
		if (local _t) then {
			_t setDir _dir;
		};
	};
	/*/carry 3/*/
	if (_case isEqualTo 7.2) then {
		_t = _this # 1;
		_anim = _this # 2;
		_t2 = _this # 3;
		_anim2 = _this # 4;
		if ((currentWeapon _t2) isEqualTo '') then {
			_t2 switchMove 'amovpercmstpsraswrfldnon';
			uiSleep 0.1;
			_t2 switchMove _anim2;
			_t switchMove _anim;
		} else {
			_t2 switchMove _anim2;
			_t switchMove _anim;
		};
		if (local _t) then {
			[_t,_anim] call (missionNamespace getVariable 'QS_fnc_clientEventAnimChanged');
		};
		if (local _t2) then {
			[_t2,_anim2] call (missionNamespace getVariable 'QS_fnc_clientEventAnimChanged');
		};
	};
	/*/release carry/*/
	if (_case isEqualTo 8) then {
		params ['','_entity1','_dir1','_anim1',['_entity2',objNull],['_anim2',''],['_setPos',[0,0,0]]];
		_entity1 switchMove _anim1;
		if (local _entity1) then {
			_entity1 setVariable ['QS_RD_interacting',FALSE,TRUE];
			_entity1 setDir _dir1;
			if (_setPos isNotEqualTo [0,0,0]) then {
				_entity1 setPosWorld _setPos;
			};
		};
		if (!isNull _entity2) then {
			if (!local _entity2) then {
				_entity2 switchMove _anim2;
			};
		};
	};
	/*/ release drag/*/
	if (_case isEqualTo 9) then {
		private ['_t'];
		_t = _this # 1;
		_anim1 = _this # 2;
		_anim2 = _this # 3;
		if (local _t) then {
			0 = [] spawn {
				player setVariable ['QS_RD_interacting',TRUE,TRUE];
				uiSleep 8;
				player setVariable ['QS_RD_interacting',FALSE,TRUE];
			};
			_t playMoveNow _anim1;
			uiSleep 1;
			if (isPlayer _t) then {
				['switchMove',_t,'acts_injuredlyingrifle02'] remoteExec ['QS_fnc_remoteExecCmd',0,FALSE];
				_t setDir ((getDir player) + 180);
			} else {
				_t playMoveNow _anim2;
			};
		};
	};
};
if (_case < 20) exitWith {
	if (_case isEqualTo 10) then {
		private ['_t'];
		_t = _this # 1;
		_dir = _this # 2;
		if (local _t) then {
			_t setDir _dir;
		};
	};
	/*/ Add remote units to curator (used for UAV operator currently)/*/
	if (_case isEqualTo 11) exitWith {
		if (isServer) then {
			private ['_crew'];
			_crew = _this # 1;
		};
	};
	/*/ Unload incapacitated from vehicle/*/
	if (_case isEqualTo 12) exitWith {
		private ['_unit','_anim'];
		_unit = _this # 1;
		/*/_anim = _this # 2;/*/
		if (isMultiplayer) then {
			['switchMove',_unit,'AinjPpneMstpSnonWnonDnon'] remoteExec ['QS_fnc_remoteExecCmd',0,FALSE];
		} else {
			if (isServer) then {
				_unit switchMove 'AinjPpneMstpSnonWnonDnon';
			};
		};
	};
	/*/ Add score/*/
	if (_case isEqualTo 13) exitWith {
		private ['_healer'];
		_healer = _this # 1;
		_side = _this # 2;
		_scoreToAdd = _this # 3;
		_healer addScore _scoreToAdd;
		_side addScoreSide -(_scoreToAdd);
	};
	/*/ Distribute tunes/*/
	if (_case isEqualTo 14) exitWith {
	
		if (
			isDedicated ||
			!hasInterface ||
			(isNull (objectParent player))
		) exitWith {};
		if (isEngineOn (vehicle player)) then {
			params ['','_QS_track','_QS_volume','_QS_pause','_QS_duration'];
			_QS_musicVolume = musicVolume;
			3 fadeMusic 0;
			uiSleep 2;
			playMusic [_QS_track,_QS_pause];
			2 fadeMusic (_QS_musicVolume + ((random 0.2) - (random 0.4)));
		};
	};
	/*/ Role Request/*/
	if (_case isEqualTo 15) exitWith {
		params ['','_uid','_side','_role','_unit','_clientOwner'];
		// To Do: Sanity checks
		if ((_clientOwner isEqualTo _rxID) && {(owner _unit) isEqualTo _rxID}) then {
			['HANDLE',['HANDLE_REQUEST_ROLE','',_side,_role,_unit]] call (missionNamespace getVariable 'QS_fnc_roles');
		};
	};
	/*/ Role Set/*/
	if (_case isEqualTo 16) exitWith {
		if (!hasInterface || {!_isRx} || {_isRxJ} || {_rxID isNotEqualTo 2}) exitWith {};
		['CLIENT_SYNC',_this param [1,[]],_this param [2,'selection']] call QS_fnc_roles;
	};
	/*/ Remote Delete/*/
	if (_case isEqualTo 17) exitWith {
		params ['','_object',['_respawningVehicle',FALSE]];
		if (isDedicated) then {
			if (
				(alive _object) && 
				_respawningVehicle &&
				(!(_object getVariable ['QS_logistics_wreck',FALSE]))
			) then {
				_vIndex = (serverNamespace getVariable 'QS_v_Monitor') findIf {
					(_x isEqualType []) &&
					{(_x # 0) isEqualTo _object}
				};
				if (_vIndex isNotEqualTo -1) then {
					if ((_object getVariable ['QS_spawnMenu_spawnedBy','']) isNotEqualTo '') then {
						// Spawn Menu respawn retires the player's managed vehicle and frees its slot.
						(serverNamespace getVariable 'QS_v_Monitor') set [_vIndex,FALSE];
					} else {
						_element = (serverNamespace getVariable 'QS_v_Monitor') # _vIndex;
						_element set [7,TRUE];		// Bypass respawn delay to respawn vehicle immediately
						(serverNamespace getVariable 'QS_v_Monitor') set [_vIndex,_element];
					};
				};
			};
			if (_object isEqualType objNull) then {
				private _spawnMenuUavGroup = grpNull;
				if (
					(unitIsUAV _object) &&
					{(_object getVariable ['QS_spawnMenu_spawnedBy','']) isNotEqualTo ''}
				) then {
					_spawnMenuUavGroup = group (effectiveCommander _object);
					deleteVehicleCrew _object;
				};
				if ((attachedObjects _object) isNotEqualTo []) then {
					{
						missionNamespace setVariable ['QS_analytics_entities_deleted',((missionNamespace getVariable 'QS_analytics_entities_deleted') + 1),FALSE];
						[0,_x] call QS_fnc_eventAttach;
						deleteVehicle (['CONTEXT',_x,'MANUAL','fn_remoteExec.sqf:567',[]] call QS_fnc_vehicleDespawnLog);
					} count (attachedObjects _object);
				};
				missionNamespace setVariable ['QS_analytics_entities_deleted',((missionNamespace getVariable 'QS_analytics_entities_deleted') + 1),FALSE];
				deleteVehicle (['CONTEXT',_object,'MANUAL','fn_remoteExec.sqf:571',[]] call QS_fnc_vehicleDespawnLog);
				if (
					!isNull _spawnMenuUavGroup &&
					{(units _spawnMenuUavGroup) isEqualTo []}
				) then {
					deleteGroup _spawnMenuUavGroup;
				};
			} else {
				if (_object isEqualType []) then {
					private _obj = objNull;
					private _attachedObj = objNull;
					{
						_obj = _x;
						if ((attachedObjects _obj) isNotEqualTo []) then {
							{
								missionNamespace setVariable [
									'QS_analytics_entities_deleted',
									((missionNamespace getVariable 'QS_analytics_entities_deleted') + 1),
									FALSE
								];
								if (!isNull (attachedTo _x)) then {
									[0,_x] call QS_fnc_eventAttach;
								};
								deleteVehicle (['CONTEXT',_x,'MANUAL','fn_remoteExec.sqf:594',[]] call QS_fnc_vehicleDespawnLog);
							} count (attachedObjects _obj);
						};
						missionNamespace setVariable [
							'QS_analytics_entities_deleted',
							((missionNamespace getVariable 'QS_analytics_entities_deleted') + 1),
							FALSE
						];
						if (!isNull (attachedTo _obj)) then {
							[0,_obj] call QS_fnc_eventAttach;
						};
						deleteVehicle (['CONTEXT',_obj,'MANUAL','fn_remoteExec.sqf:605',[]] call QS_fnc_vehicleDespawnLog);
					} forEach _object;
				};
			};
		};
	};
	/*/ Zeus AI offload /*/
	if (_case isEqualTo 18) exitWith {
		params ['',['_groups',[]],'_zeus','_offload',['_clientOwner',0]];
		if (_offload) then {
			// Offloading Group from Zeus to Server
			diag_log format ['***** DEBUG ***** Zeus ( %1 ) attempting offload of %2 groups',_zeus,(count _groups)];	// TO DO: Localization
			if (_groups isNotEqualTo []) then {
				_groupEventLocalServer = {
					params ['_grp','_isLocal'];
					_grp removeEventHandler [_thisEvent,_thisEventHandler];
					if (_isLocal) then {
						_grp setVariable ['QS_AI_GRP_SETUP',FALSE,FALSE];
						_grp setVariable ['QS_AI_GRP_HC',[0,-1],QS_system_AI_owners];
						private _data = [];
						private _unit = objNull;
						private _unitData = [];
						private _unitSkills = [];
						private _unitAI = [];
						{
							_data = _x;
							if (_forEachIndex isEqualTo 0) then {
								_grp setBehaviour (['CARELESS','SAFE','AWARE','COMBAT','STEALTH','AWARE'] # _data);
							};
							if (_forEachIndex isEqualTo 1) then {
								_grp setCombatMode (['BLUE','GREEN','WHITE','YELLOW','RED'] # _data);
							};
							if (_forEachIndex isEqualTo 2) then {
								_grp enableAttack (_data isEqualTo 1);
							};
							if (_forEachIndex isEqualTo 3) then {
								{
									_unitData = _x;
									_unitData params ['_unit','_unitSkill','_unitSkills','_unitAI','_unitPos','_unitAnimCoef','_unitStamina'];
									if (alive _unit) then {
										if ((side _grp) in [EAST,RESISTANCE]) then {
											_unit setVariable ['QS_AI_UNIT_enabled',TRUE,QS_system_AI_owners];
										};
										_unit setSkill _unitSkill;
										{
											_unit setSkill [QS_data_AISkills # _forEachIndex,_x];
										} forEach _unitSkills;
										{
											_unit enableAIFeature [QS_data_AIFeatures # _forEachIndex,_x isEqualTo 1];
										} forEach _unitAI;
										if (_unitPos isNotEqualTo -1) then {
											_unit setUnitPos (['Down','Up','Middle','Auto'] # _unitPos);
										};
										_unit setAnimSpeedCoef _unitAnimCoef;
										_unit enableStamina (_unitStamina isEqualTo 1);
										_unit enableFatigue (_unitStamina isEqualTo 1);
									};
								} forEach _data;
							};
						} forEach (_grp getVariable ['QS_AI_GRP_ZEUS_data',[]]);
						_grp allowFleeing 0;
						_grp spawn {
							sleep 3;
							{
								if (alive _x) then {
									_x setUnitLoadout (getUnitLoadout _x);
								};
							} forEach (units _this);
						};
					};
				};
				{
					_x addEventHandler ['Local',_groupEventLocalServer];
				} forEach _groups;
				{
					sleep 1;
					diag_log format ['***** DEBUG ***** OFFLOAD of Zeus group %1 attempted. Result: %2',(groupId _x),_x setGroupOwner 2];			// TO DO: Localization
				} forEach _groups;
			};
		} else {
			// Offloading group from Server/HC to Zeus
			{
				sleep 1;
				diag_log format ['***** DEBUG ***** ONLOAD of Zeus group %1 attempted. Result: %2',(groupId _x),_x setGroupOwner _clientOwner];		// TO DO: Localization
			} forEach _groups;
		};
	};
	/*/Command Recruit/*/
	if (_case isEqualTo 19) exitWith {
		private _unit = _this # 1;
		if (local _unit) then {
			private _unit = _this # 1;
			_recruiter = _this # 2;
			{
				_unit enableAIFeature [_x,TRUE];
			} count [
				'FSM',
				'TEAMSWITCH',
				'AIMINGERROR',
				'SUPPRESSION',
				'TARGET',
				'AUTOTARGET',
				'MOVE'
			];
			_unit enableAIFeature ['COVER',FALSE];
			_unit enableAIFeature ['AUTOCOMBAT',FALSE];
			[(units (group _unit)),4] call (missionNamespace getVariable 'QS_fnc_serverSetAISkill');
			_unit enableStamina TRUE;
			_unit setAnimSpeedCoef 1.1;
			_unit allowDamage TRUE;
			_unit playActionNow 'gestureHi';
			if (isDedicated) then {
				(group _unit) setGroupOwner (owner _recruiter);
				_unit setOwner (owner _recruiter);
			};
		};
	};
};
if (_case < 30) exitWith {
	if (_case isEqualTo 20) then {
		params ['','_group','_type','_wPos','_radius','_wpIndex'];
		for "_i" from ((count (waypoints _group)) - 1) to 0 step -1 do {
			deleteWaypoint [_group,_i];
		};
		_wp = _group addWaypoint [_wPos,_radius,0];
		_wp setWaypointType _type;
	};
	/*/Surrender/*/
	if (_case isEqualTo 21) then {
		params ['','_unit','_puid','_pname',['_isCmdr',FALSE]];
		if (local _unit) then {
			_unit setCaptive TRUE;
			if (isPlayer _unit) then {
				/*/ WIP >:o)/*/
			} else {
				_unit enableAIFeature ['PATH',FALSE];
				_unitDir = getDir _unit;
				_unitPos = getPosWorld _unit;
				/*/_unitType = typeOf _unit;/*/					/*/cant load side enemy agents into vehicle and then get in yourself, and cant switch their side. so we use unarmed friendly-side agent/*/
				_unitType = 'b_soldier_unarmed_f';
				_unitDamage = damage _unit;
				_unitUniform = uniform _unit;
				_unitVest = vest _unit;
				_unitHeadgear = headgear _unit;
				_unitFace = face _unit;
				_name = name _unit;
				private _isPrisoner = _unit getVariable ['QS_unit_isPrisoner',FALSE];
				_agent = createAgent [_unitType,[0,0,0],[],0,'NONE'];
				_agent enableAIFeature ['ALL',FALSE];
				_agent enableAIFeature ['ANIM',TRUE];
				removeAllWeapons _agent;
				removeGoggles _agent;
				removeHeadgear _agent;
				removeBackpack _agent;
				removeVest _agent;
				_agent setCaptive TRUE;
				removeAllAssignedItems _agent;
				_agent switchMove 'amovpercmstpssurwnondnon';
				[_agent,'amovpercmstpssurwnondnon'] remoteExecCall ['switchMove',0,FALSE];
				_agent setUnitPos 'Up';
				_agent setDir _unitDir;
				[_agent,_unitFace] remoteExec ['setFace',-2,FALSE];
				[_agent,_name] remoteExec ['setName',-2,FALSE];
				_agent forceAddUniform _unitUniform;
				_agent addHeadgear _unitHeadgear;
				if (_isCmdr) then {
					_agent setUnitTrait ['QS_trait_commander',TRUE,TRUE];
				};
				if (_unitDamage < 0.89) then {
					_agent setDamage _unitDamage;
				};
				if (_isPrisoner) then {
					0 = [_agent] spawn {
						uiSleep 1; 
						(_this # 0) setObjectTextureGlobal [0,'#(rgb,8,8,3)color(1,0.1,0,1)'];
					};
				};
				{
					_agent setVariable _x;
				} forEach [
					['QS_surrenderable',FALSE,TRUE],
					['QS_isSurrendered',TRUE,TRUE],
					['QS_RD_escortable',TRUE,TRUE],
					['QS_RD_loadable',TRUE,TRUE],
					['QS_captor',[_puid,_pname],TRUE],
					['QS_ST_customDN','Prisoner',TRUE],
					['QS_unit_role_displayName','Prisoner',TRUE]
				];
				_agent addEventHandler ['Killed',(missionNamespace getVariable 'QS_fnc_eventAgentKilled')];
				[77,'PRISONER',[_agent],TRUE] remoteExec ['QS_fnc_remoteExec',2];
				if (isServer) then {
					missionNamespace setVariable [
						'QS_enemyCaptives',
						((missionNamespace getVariable 'QS_enemyCaptives') + [_agent]),
						FALSE
					];
				} else {
					[55,[_agent]] remoteExec ['QS_fnc_remoteExec',2,FALSE];
				};
				missionNamespace setVariable [
					'QS_analytics_entities_deleted',
					((missionNamespace getVariable 'QS_analytics_entities_deleted') + 1),
					FALSE
				];
				deleteVehicle (['CONTEXT',_unit,'MANUAL','fn_remoteExec.sqf:809',[]] call QS_fnc_vehicleDespawnLog);
				_agent setPosWorld _unitPos;
				if (isDedicated) then {
					[141,_agent] remoteExec ['QS_fnc_remoteExec',(allPlayers inAreaArray [_agent,30,30,0,FALSE]),FALSE];
				};
			};
		};
	};
	if (_case isEqualTo 22) then {
		if (isDedicated) then {
			private _this2 = _this;
			_this2 params [
				'',
				'_args',
				'_string',
				'_type',
				'_executor',
				'_executorUID',
				'_executorProfileName',
				'_executorProfileNameSteam',
				'_executorOwner',
				'_targetLocality'
			];
			_this2 set [2,(str (count _string))];
			diag_log format ['***** DEV CONSOLE ***** %1 *****',_this2];
			if (
				(_isRx) &&
				{(!isNil '_executor')} &&
				{(!isNull _executor)} &&
				{(isPlayer _executor)} &&
				{(_executor isEqualTo ((allPlayers select {((owner _x) isEqualTo _rxID)}) # 0))} &&
				{(!isNil '_executorUID')} &&
				{(_executorUID isEqualType '')} &&
				{((count _executorUID) isEqualTo 17)} &&
				{(_executorUID in (['DEVELOPER'] call (missionNamespace getVariable 'QS_fnc_whitelist')))} &&
				{(_executorUID isEqualTo (getPlayerUID _executor))} &&
				{(_executorOwner isEqualTo _rxID)} &&
				{(_targetLocality isEqualType 0)}
			) then {
				diag_log format ['***** DEV CONSOLE ***** Compiling String ***** %1',_string];
				_code = compile _string;
				if (_code isEqualType {}) then {
					diag_log format ['***** DEV CONSOLE ***** Code %1 executed by %2 ( %3 * %4)',_targetLocality,_executorProfileName,_executorUID,_executorProfileNameSteam];
					if (_targetLocality isEqualTo 2) then {
						_args call _code;
					} else {
						// The server is the trusted broker for developer console code. Compile
						// the string on each destination instead of trying to remoteExec a
						// non-serializable code value.
						if ((_targetLocality isEqualTo 0) || {_targetLocality > 2}) then {
							private _remoteTarget = [-2,_targetLocality] select (_targetLocality > 2);
							[22,_args,_string,_type,_executor,_executorUID,_executorProfileName,_executorProfileNameSteam,_executorOwner,_targetLocality] remoteExec ['QS_fnc_remoteExec',_remoteTarget,FALSE];
						} else {
							diag_log format ['***** DEV CONSOLE ***** Remote arbitrary-code target %1 rejected *****',_targetLocality];
						};
					};
				};
			};
		};
		if (!isDedicated && {_isRx} && {_rxID isEqualTo 2}) then {
			private _args = _this param [1,[],[[]]];
			private _string = _this param [2,'',['']];
			private _code = compile _string;
			if (_code isEqualType {}) then {
				_args call _code;
			};
		};
	};
	/*/ Utility offroad beacons/*/
	if (_case isEqualTo 23) then {
		if (!isDedicated) then {
			_vehicle = _this # 1;
			if (_vehicle isEqualType objNull) then {
				if (!isNull _vehicle) then {
					[_vehicle] spawn (missionNamespace getVariable 'QS_fnc_utilityLights');
				};
			};
		};
	};
	/*/Virtual Vehicle Cargo/*/
	if (_case isEqualTo 24) then {
		params ['','_args'];
		_args call QS_fnc_virtualVehicleCargo;
	};
	/*/ Heli turrets/*/
	if (_case isEqualTo 25) then {
		_array = _this # 1;
		_array call (missionNamespace getVariable 'QS_fnc_turret');
	};
	/*/Collision/*/
	if (_case isEqualTo 26) then {
		private ['_towedVehicle','_state'];
		_towedVehicle = _this # 1;
		_state = _this # 2;
		if (_state) then {
			if (isDedicated) then {
				private _towLocalEH = _towedVehicle getVariable ['QS_tow_localEH',-1];
				if (_towLocalEH isNotEqualTo -1) then {
					_towedVehicle removeEventHandler ['Local',_towLocalEH];
					_towedVehicle setVariable ['QS_tow_localEH',-1,FALSE];
				};
			} else {
				player enableCollisionWith _towedVehicle;
			};
		} else {
			if (isDedicated) then {
				private _towLocalEH = _towedVehicle getVariable ['QS_tow_localEH',-1];
				if (_towLocalEH isNotEqualTo -1) then {
					_towedVehicle removeEventHandler ['Local',_towLocalEH];
				};
				_towLocalEH = _towedVehicle addEventHandler [
					'Local',
					{
						params ['_towedVehicle','_isLocal'];
						if (!_isLocal) exitWith {};
						private ['_center','_vehicle','_position','_posToSet'];
						[26,_towedVehicle,TRUE] remoteExec ['QS_fnc_remoteExec',-2,FALSE];
						_towedVehicle removeEventHandler [_thisEvent,_thisEventHandler];
						_towedVehicle setVariable ['QS_tow_localEH',-1,FALSE];
						if (!isNull (attachedTo _towedVehicle)) then {
							_vehicle = attachedTo _towedVehicle;
							_center = getPosWorld _towedVehicle;
							private _centerAGL = ASLToAGL _center;
							_position = [];
							private _searchDeadline = diag_tickTime + 0.025;
							for '_attempt' from 0 to 11 do {
								if (diag_tickTime > _searchDeadline) exitWith {};
								private _radius = 8 + (8 * floor (_attempt / 3));
								private _candidate = _centerAGL getPos [_radius,((getDir _vehicle) + 135 + (_attempt * 120)) mod 360];
								if ((lineIntersectsSurfaces [(AGLToASL (_vehicle modelToWorld [0,0,0])),(AGLToASL _candidate),_vehicle,_towedVehicle,TRUE,1,'GEOM']) isEqualTo []) exitWith {
									_position = _candidate;
								};
							};
							if (_position isEqualTo []) then {
								/* Staying put and detaching is safer than an unbounded search or a distant teleport. */
								_position = _centerAGL;
								diag_log format ['***** TOW DETACH ***** No clear bounded position for %1; detached in place',_towedVehicle];
							};
							_position set [2,(_center # 2)];
							_posToSet = [(_position # 0),(_position # 1),((_position # 2)+0.35)];
							_towedVehicle allowDamage FALSE;
							[_towedVehicle,_posToSet] spawn {sleep 2;(_this # 0) allowDamage TRUE;(_this # 0) setVectorUp (surfaceNormal (_this # 1));};
							_towedVehicle setPosWorld _posToSet;
							if (!isNull (attachedTo _towedVehicle)) then {
								[0,_towedVehicle] call QS_fnc_eventAttach;
							};
							_towedVehicle setVectorUp (surfaceNormal (getPosWorld _towedVehicle));
						};
						['lock',_towedVehicle,0] remoteExec ['QS_fnc_remoteExecCmd',0,FALSE];
						_towedVehicle enableRopeAttach TRUE;
						_towedVehicle enableVehicleCargo TRUE;
					}
				];
				_towedVehicle setVariable ['QS_tow_localEH',_towLocalEH,FALSE];
			};
		};
	};
	/*/===== Curator/*/
	if (_case isEqualTo 27) then {
		if (!isServer) exitWith {};
		_client = _this # 1;
		_puid = _this # 2;
		_cid = _this # 3;
		if (_puid in (['CURATOR'] call (missionNamespace getVariable 'QS_fnc_whitelist'))) then {
			[0,_client,_puid,_cid] call (missionNamespace getVariable 'QS_fnc_initCurator');
		};
	};
	/*/===== Curator Points/*/
	if (_case isEqualTo 28) then {
		if (!isServer) exitWith {};
		_module = _this # 1;
		_points = _this # 2;
		_module addCuratorPoints _points;
	};
	/*/===== Radar/*/
	if (_case isEqualTo 29) then {
		if (isServer) exitWith {};
		_side = _this # 1;
		if ((player getVariable ['QS_unit_side',WEST]) isEqualTo _side) then {
			//comment 'Enable';
			player enableAIFeature ['TARGET',TRUE];
			player enableAIFeature ['AUTOTARGET',TRUE];
			disableRemoteSensors FALSE;
		} else {
			//comment 'Disable';
			player enableAIFeature ['TARGET',FALSE];
			player enableAIFeature ['AUTOTARGET',FALSE];
			disableRemoteSensors TRUE;
		};
	};
};
if (_case < 40) exitWith {
	/*/===== Suppressive Fire/*/
	if (_case isEqualTo 30) then {
		params ['','_units'];
		private _unit = objNull;
		private _target = objNull;
		private _inHouse = [FALSE,objNull];
		if (_units isNotEqualTo []) then {
			private _result = FALSE;
			{
				_unit = _x;
				_target = [_unit,1000,TRUE] call (missionNamespace getVariable 'QS_fnc_AIGetAttackTarget');
				if (alive _target) then {
					_inHouse = [_target,getPosWorld _target] call (missionNamespace getVariable 'QS_fnc_inHouse');
					if (_inHouse # 0) then {
						_target = _inHouse # 1;
					};
					_result = [_unit,_target,selectRandomWeighted [1,0.5,2,0.5],TRUE,FALSE,FALSE,-1] call (missionNamespace getVariable 'QS_fnc_AIDoSuppressiveFire');
					if (!(_result)) then {
						if (
							(!isNull (objectParent _unit)) ||
							(!weaponLowered _unit)
						) then {
							[_unit,_target,0] call (missionNamespace getVariable 'QS_fnc_AIDoSuppressiveFire');
						};
					};
				} else {
					if (
						(!isNull (objectParent _unit)) ||
						(!weaponLowered _unit)
					) then {
						[_unit,_target,0] call (missionNamespace getVariable 'QS_fnc_AIDoSuppressiveFire');
					};
				};
			} forEach _units;
		};
	};
	/*/===== Incoming Missile/*/
	if (_case isEqualTo 31) then {
		if (isDedicated) exitWith {};
		if (!hasInterface) exitWith {};
		(_this # 1) call (missionNamespace getVariable 'QS_fnc_clientVehicleEventIncomingMissile');
	};
	/*/===== Reset vehicle/*/
	if (_case isEqualTo 32) then {
		_v = _this # 1;
		_dir = _this # 2;
		if (!isNull _v) then {
			if (local _v) then {
				_v setVehicleAmmo 1;
				_v setDir _dir;
				if ((fuel _v) < 0.25) then {_v setFuel 1;};
				if (isEngineOn _v) then {_v engineOn FALSE;};
				if (isCollisionLightOn _v) then {_v setCollisionLight FALSE;};
				if (isLightOn _v) then {_v setPilotLight FALSE;};
			};
		};
	};
	/*/===== AFK timeout/*/
	if (_case isEqualTo 33) exitWith {
		params ['','_cid','_profileName'];
		if (!isDedicated || {!_clientToServer} || {_rxID isNotEqualTo _cid}) exitWith {};
		// A stale or rejected pilot request must never fall through to the kick.
		if ((count _this) > 3) exitWith {
			private _expected = _this param [3,[],[[]]];
			private _unit = _expected param [0,objNull,[objNull]];
			if (isNull _unit || {!isPlayer _unit} || {owner _unit isNotEqualTo _rxID}) exitWith {};
			private _state = _unit getVariable ['QS_roleState',[]];
			if ((count _state) isNotEqualTo 6 || {_state isNotEqualTo _expected}) exitWith {};
			if ((_state # 2) isNotEqualTo (_unit getVariable ['QS_roleSession',-1])) exitWith {};
			if ((['PILOT_AFK_TIMEOUT',_state # 5] call QS_fnc_roles) <= 0) exitWith {};
			if ((_state # 1) in (['ALL'] call QS_fnc_whitelist)) exitWith {};
			['HANDLE',['HANDLE_REQUEST_ROLE',_state # 1,WEST,'rifleman',_unit,FALSE,TRUE,'pilot_afk',_state]] call QS_fnc_roles;
		};
		diag_log format ['***** ADMIN ***** %1 ***** %2 kicked for AFK timeout *****',time,_profileName];
		['systemChat',(format ['%2 %1 %3',_profileName,localize 'STR_QS_Chat_144',localize 'STR_QS_Chat_145'])] remoteExec ['QS_fnc_remoteExecCmd',-2,FALSE];
		([] call (uiNamespace getVariable 'QS_fnc_serverCommandPassword')) serverCommand (format ['#kick %1 AFK timeout',_cid]);
	};
	/*/===== Notification/*/
	if (_case isEqualTo 34) then {
		if (isDedicated) exitWith {};
		if (!hasInterface) exitWith {};
		_args = _this # 1;
		_args call (missionNamespace getVariable 'QS_fnc_showNotification');
	};
	/*/===== Set Velocity/*/
	if (_case isEqualTo 35) then {
		_t = _this # 1;
		if (local _t) then {
			_pushVector = _this # 2;
			_t setVelocity _pushVector;
		};
	};
	/*/===== Set Vector Normal/*/
	if (_case isEqualTo 36) then {
		_t = _this # 1;
		if (local _t) then {
			_t setVectorUp (surfaceNormal (getPosWorld _t));
		};
	};
	/*/===== Set Vector Up/*/
	if (_case isEqualTo 36.5) then {
		_t = _this # 1;
		if (local _t) then {
			if (simulationEnabled _t) then {
				_t setVectorUp [0,0,1];
			};
		};
	};
	/*/===== Create vehicle/*/
	if (_case isEqualTo 37) then {
		if (isDedicated) then {
			_this spawn {
				scriptName 'QS Script Create Vehicle';
				params ['','_clientPN','_array','_direction','_position','_owner','_unit'];
				diag_log format ['***** CREATE VEHICLE ***** Server created vehicle for %1 at %2 *****',_clientPN,_position];
				_vehicle = createVehicle _array;
				_vehicle setDir _direction;
				_vehicle setPos _position;
				_displayName = QS_hashmap_configfile getOrDefaultCall [
					format ['cfgvehicles_%1_displayname',toLowerANSI (_array # 0)],
					{getText (configFile >> 'CfgVehicles' >> (_array # 0) >> 'displayName')},
					TRUE
				];
				_text = format ['%1 %4 %2 %5 %3',_clientPN,_displayName,(mapGridPosition _unit),localize 'STR_QS_Chat_146',localize 'STR_QS_Hints_060'];
				['systemChat',_text] remoteExec ['QS_fnc_remoteExecCmd',-2,FALSE];
				if (surfaceIsWater _position) then {
					_vehicle setPosASL _position;
				} else {
					_vehicle setPosATL _position;
				};
				[_vehicle,0] remoteExec ['lock',0];
				_vehicle lock 0;
				_vehicle enableSimulationGlobal TRUE;
				if (_vehicle isKindOf 'Ship') then {
					(missionNamespace getVariable 'QS_garbageCollector') pushBack [_vehicle,'DELAYED_DISCREET',(time + 180)];
					[143,_vehicle] remoteExec ['QS_fnc_remoteExec',_owner,FALSE];
				};
			};
		};
	};

	/*/===== Weather Sync/*/
	if (_case isEqualTo 38) then {
		if (!isDedicated) then {
			params ['','_array','','_weatherForced'];
			if (_weatherForced isNotEqualTo -1) then {
				[_weatherForced] call QS_fnc_weatherPreset;
			} else {
				[TRUE,_array] call (missionNamespace getVariable 'QS_fnc_clientWeatherSync');
			};
		};
	};
	/*/===== Disable Simulation/*/
	if (_case isEqualTo 39) then {
		if (isDedicated) then {
			params ['','_object','_state','_profileName','_puid'];
			_displayName = QS_hashmap_configfile getOrDefaultCall [
				format ['cfgvehicles_%1_displayname',toLowerANSI (typeOf _object)],
				{getText ((configOf _object) >> 'displayName')},
				TRUE
			];
			diag_log format ['***** REMOTE EXECUTION ***** %1 ( %2 ) set simulation of %3 ( %4 ) to %5 *****',_profileName,_puid,_object,_displayName,_state];
			_object enableSimulationGlobal _state;
		};
	};
};
if (_case < 50) exitWith {
	/*/===== Log Event/*/
	if (_case isEqualTo 40) then {
		if (isDedicated) then {
			[nil,(_this # 1)] call (missionNamespace getVariable 'QS_fnc_logEvent');
		};
	};
	/*/===== Session UID Blacklist/*/
	if (_case isEqualTo 41) then {
		if (isDedicated) then {
			_array = _this # 1;
			[nil,_array] call (missionNamespace getVariable 'QS_fnc_atServer');
		};
	};
	/*/===== Session UID Blacklist Adjust/*/
	if (_case isEqualTo 42) then {
		if (isDedicated) then {
			_array = _this # 1;
			[nil,_array] call (missionNamespace getVariable 'QS_fnc_atAdjust');
		};
	};
	/*/===== Zeus mission exec QS_fnc_zeusMission /*/
	if (_case isEqualTo 43) then {
		if (isDedicated) then {
			params ['','_missionType','_unit','_isMission'];
			if (_missionType isEqualTo 'CAPTURE_MAN') then {
				if (alive _unit) then {
					if (_isMission) then {
						missionNamespace setVariable ['QS_zeus_captureMan',_unit,TRUE];
						[_missionType,_unit,_isMission] spawn (missionNamespace getVariable 'QS_fnc_zeusMission');
					};
					(group _unit) addEventHandler [
						'Local',
						{
							params ['_group','_isLocal'];
							if (_isLocal) then {
								{
									_x setDamage [1,FALSE];
								} forEach (units _group);
							};
						}
					];
					_unit addEventHandler [
						'Local',
						{
							params ['_unit','_isLocal'];
							if (_isLocal) then {
								_unit setDamage [1,FALSE];
							};
						}
					];
				};
			};
		};
	};
	if (_case isEqualTo 44) then {
		params ['','_parent','_child'];
		if (!isNull (isVehicleCargo _child)) then {
			objNull setVehicleCargo _child;
		};
	};
	/*/===== Unload Cargo Global/*/
	if (_case isEqualTo 45) then {
		params ['','_vehicle','_requestedObject','_azi','_position','_clientOwner',['_positionOnly',FALSE],['_attempt',0]];
		if (!(_requestedObject isKindOf 'CAManBase') && {!isSimpleObject _requestedObject}) exitWith {
			private _actor = (allPlayers select {owner _x isEqualTo _clientOwner && {!(_x isKindOf 'HeadlessClient_F')}}) param [0,objNull];
			['PLACE',_requestedObject,_position,_azi,[],_actor] call QS_fnc_cargoMove;
		};
		if (!local _requestedObject) exitWith {
			if (_attempt < 2) then {
				[45,_vehicle,_requestedObject,_azi,_position,_clientOwner,_positionOnly,(_attempt + 1)] remoteExec ['QS_fnc_remoteExec',_requestedObject,FALSE];
			};
		};
		if (!_positionOnly) then {
			if (!isNull (isVehicleCargo _requestedObject)) then {
				objNull setVehicleCargo _requestedObject;
			} else {
				[0,_requestedObject] call QS_fnc_eventAttach;
				if (isObjectHidden _requestedObject) then {
					if (isDedicated) then {
						_requestedObject hideObjectGlobal FALSE;
					} else {
						[71,_requestedObject,FALSE] remoteExec ['QS_fnc_remoteExec',2,FALSE];
					};
				};
			};
			uiSleep 0.05;
		};
		if (!local _requestedObject) exitWith {
			[45,_vehicle,_requestedObject,_azi,_position,_clientOwner,TRUE,0] remoteExec ['QS_fnc_remoteExec',_requestedObject,FALSE];
		};
		_requestedObject setVectorDirAndUp _azi;
		_requestedObject setPosASL _position;
	};
	/*/===== Add Player Score/*/
	if (_case isEqualTo 46) then {
		if (isDedicated) then {
			_array = _this # 1;
			_unit = _array # 0;
			_value = _array # 1;
			_unit addScore _value;
		};
	};
	/*/===== Configure Vehicle Server/*/
	if (_case isEqualTo 47) then {
		if (isDedicated) then {
			_vehicle = _this # 1;
			[_vehicle,TRUE] call (missionNamespace getVariable 'QS_fnc_vSetup');
		};
	};
	/*/===== Sector Scan/*/
	if (_case isEqualTo 48) then {
		if (isDedicated) then {
			_array = _this # 1;
			_array call (missionNamespace getVariable 'QS_fnc_sectorScan');
		};
	};
	/*/===== Curator Sync/*/
	if (_case isEqualTo 49) then {
		if (isDedicated) then {
			_logic = _this # 1;
			[_logic] spawn (missionNamespace getVariable 'QS_fnc_curatorSync');
		};
	};
};
if (_case < 60) exitWith {
	/*/===== Enable FOB/*/
	if (_case isEqualTo 50) then {
		if (isDedicated) then {
			_array = _this # 1;
			_array call (missionNamespace getVariable 'QS_fnc_fobEnable');
		};
	};
	/*/===== Add Revive/*/
	if (_case isEqualTo 51) then {
		if (isDedicated) then {
			_array = _this # 1;
			_puid = _array # 1;
			_pname = _array # 2;
			_val = _array # 3;
			(missionNamespace getVariable 'QS_leaderboards_session_queue') pushBack ['REVIVE',_puid,_pname,_val];
		};
	};
	/*/===== Register player-deployables/*/
	if (_case isEqualTo 52) then {
		if (isDedicated) then {
			QS_list_playerBuildables = QS_list_playerBuildables select {!isNull _x};
			if ((count QS_list_playerBuildables) >= QS_missionConfig_maxPlayerBuildables) exitWith {};
			params ['','_object','_clientOwner','_unit','_buildBudget'];
			_uid = getPlayerUID _unit;
			private _list = QS_hashmap_playerBuildables getOrDefault [_uid,[]];
			_list = _list select {!isNull _x};
			_object allowDamage FALSE;
			_object enableSimulationGlobal FALSE;
			_object setVariable ['QS_builtTime',serverTime,FALSE];
			_object setVariable ['QS_logistics',TRUE,TRUE];
			_object addEventHandler [
				'Local',
				{
					params ['_object','_isLocal'];
					if (_isLocal) then {
						_this allowDamage FALSE;
						if ((allPlayers inAreaArray [_object,50,50,0,FALSE]) isEqualTo []) then {
							deleteVehicle (['CONTEXT',_object,'MANUAL','fn_remoteExec.sqf:1317',[]] call QS_fnc_vehicleDespawnLog);
						};
					} else {
						[144,_object] remoteExec ['QS_fnc_remoteExec',_object,FALSE];
					};
				}
			];
			_object addEventHandler [
				'Deleted',
				{
					params ['_object'];
					missionNamespace setVariable ['QS_list_playerBuildables',(QS_list_playerBuildables select {!isNull _x}),TRUE];
				}
			];
			_object addEventHandler [
				'Killed',
				{
					params ['_object'];
					deleteVehicle (['CONTEXT',_object,'MANUAL','fn_remoteExec.sqf:1335',[]] call QS_fnc_vehicleDespawnLog);
				}
			];
			// To Do: Optimise this section
			_list pushBackUnique _object;
			_allObjects = (missionNamespace getVariable ['QS_list_playerBuildables',[]]) select {!isNull _x};
			_allObjects pushBack _object;
			missionNamespace setVariable ['QS_list_playerBuildables',_allObjects,TRUE];		// This is not a good method but it works for now
			QS_hashmap_playerBuildables set [_uid,_list];
		};
	};
	/*/===== Request Base Cleanup/*/
	if (_case isEqualTo 53) then {
		if (isDedicated) then {
			if (!isNil {missionNamespace getVariable 'QS_staff_requestBaseCleanup_time'}) then {
				if (time > (missionNamespace getVariable 'QS_staff_requestBaseCleanup_time')) then {
					missionNamespace setVariable ['QS_staff_requestBaseCleanup_time',(time + 300),FALSE];
					diag_log format ['%1 (%2) (staff) has initiated base cleanup',((_this # 1) # 0),((_this # 1) # 1)];
					0 = 0 spawn {
						_baseMarker = markerPos 'QS_marker_base_marker';
						{
							if ((_x distance _baseMarker) < 1000) then {
								if (!(_x getVariable ['QS_dead_prop',FALSE])) then {
									missionNamespace setVariable [
										'QS_analytics_entities_deleted',
										((missionNamespace getVariable 'QS_analytics_entities_deleted') + 1),
										FALSE
									];
									deleteVehicle (['CONTEXT',_x,'MANUAL','fn_remoteExec.sqf:1363',[]] call QS_fnc_vehicleDespawnLog);
									uiSleep 0.01;
								};
							};
						} count (allDead + (allMissionObjects 'CraterLong') + (allMissionObjects 'WeaponHolder') + (allMissionObjects 'StaticWeapon') + (allMissionObjects '#destructioneffects'));
						{
							_x setDamage 0;
						} count (_baseMarker nearObjects ['All',1000]);
						{
							_x setDamage 0;
						} count (_baseMarker nearObjects ['House',1000]);
						{
							_x setDamage 0;
						} count (_baseMarker nearObjects ['Building',1000]);
						{
							if ((crew _x) isEqualTo []) then {
								_x setDamage 0;
							};
						} count (_baseMarker nearEntities [['LandVehicle','Air','Ship'],1000]);
						{
							if ((damage _x) > 0) then {
								_x setDamage 0;
							};
						} forEach (nearestObjects [_baseMarker,[],300,TRUE]);
					};
				};
			};
		};
	};
	/*/===== Remote Delete Request/*/
	if (_case isEqualTo 54) then {
		if (isDedicated) then {
			0 spawn {
				scriptName 'Remote Delete';
				private _toDelete = [];
				private _obj = objnull;
				{
					if (!(_x getVariable ['QS_dead_prop',FALSE])) then {
						0 = _toDelete pushBack _x;
					};
				} count allDead;
				{
					_obj = _x;
					if (
						((['LandVehicle','Air','Ship','StaticWeapon','WeaponHolder','WeaponHolderSimulated','GroundWeaponHolder','CraterLong'] findIf { _obj isKindOf _x }) isNotEqualTo -1) &&
						{((crew _x) isEqualTo [])} &&
						{(!(_obj getVariable ['QS_cleanup_protected',FALSE]))}
					) then {
						_toDelete pushBack _x;
					};
				} forEach (8 allObjects 1);
				{
					if (!isNull _x) then {
						missionNamespace setVariable ['QS_analytics_entities_deleted',((missionNamespace getVariable 'QS_analytics_entities_deleted') + 1),FALSE];
						deleteVehicle (['CONTEXT',_x,'MANUAL','fn_remoteExec.sqf:1417',[]] call QS_fnc_vehicleDespawnLog);
					};
					uiSleep 0.025;
				} count _toDelete;
			};
		};
	};
	/*/===== Add Enemy Captive/*/
	if (_case isEqualTo 55) then {
		if (isDedicated) then {
			_array = _this # 1;
			_agent = _array # 0;
			missionNamespace setVariable [
				'QS_enemyCaptives',
				((missionNamespace getVariable 'QS_enemyCaptives') + [_agent]),
				FALSE
			];
		};
	};
	/*/===== Night Vote/*/
	if (_case isEqualTo 56) then {
		if (isDedicated) then {
			_value = _this # 1;
			if (_value isEqualTo 1) then {
				missionNamespace setVariable [
					'QS_voteFor',
					((missionNamespace getVariable 'QS_voteFor') + 1),
					FALSE
				];
			};
			if (_value isEqualTo 2) then {
				missionNamespace setVariable [
					'QS_voteAgainst',
					((missionNamespace getVariable 'QS_voteAgainst') + 1),
					FALSE
				];
			};
		};
	};
	/*/===== UAV spawned/*/
	if (_case isEqualTo 57) then {
		if (isDedicated) then {
			missionNamespace setVariable ['QS_uavCanSpawn',FALSE,FALSE];
			_vehicle = _this # 1;
			if (!isNull _vehicle) then {
				missionNamespace setVariable ['QS_cas_uav',_vehicle,FALSE];
				_vehicle addMPEventHandler [
					'MPKilled',
					{
						if (isDedicated) then {
							(_this # 0) removeAllEventHandlers 'Deleted';
							missionNamespace setVariable ['QS_uavRespawnTimeout',(time + 300),FALSE];
						};
					}
				];
				_vehicle addEventHandler [
					'Deleted',
					{
						if (alive (_this # 0)) then {
							missionNamespace setVariable ['QS_uavRespawnTimeout',(time + 300),FALSE];
						};
					}
				];
			};
		};
	};
	/*/===== Commander Captured/*/
	if (_case isEqualTo 58) then {
		if (isDedicated) then {
			_array = _this # 1;
			_name = _array # 0;
			{
				_x setMarkerColorLocal 'ColorWEST'; 
				_x setMarkerPos (missionNamespace getVariable 'QS_HQpos');
			} forEach [
				'QS_marker_hqMarker',
				'QS_marker_hqCircle'
			];
			[(missionNamespace getVariable 'QS_AO_HQ_flag'),WEST,'',FALSE,objNull,1] call (missionNamespace getVariable 'QS_fnc_setFlag');
			['QS_IA_TASK_AO_2'] call (missionNamespace getVariable 'BIS_fnc_deleteTask');
			['sideChat',[WEST,'HQ'],(format ['%2 %1!',_name,localize 'STR_QS_Chat_055'])] remoteExec ['QS_fnc_remoteExecCmd',-2,FALSE];
		};
	};
	/*/===== Remote Add To Remains Collector/*/
	if (_case isEqualTo 59) then {
		if (isDedicated) then {
			_array = _this # 1;
			{
				if (_x isEqualType objNull) then {
					QS_garbageCollector pushBack [_x,'NOW_DISCREET',0];
				};
			} forEach _array;
		};
	};
};
if (_case < 70) exitWith {
	/*/===== Register Prisoner/*/
	if (_case isEqualTo 60) then {
		if (isDedicated) then {
			_array = _this # 1;
			_puid = (_array # 1) # 1;
			_name = (_array # 1) # 2;
			QS_leaderboards_session_queue pushBack (_array # 0);
			QS_leaderboards_session_queue pushBack (_array # 1);
			missionNamespace setVariable [
				'QS_enemiesCaptured_AO',
				((missionNamespace getVariable 'QS_enemiesCaptured_AO') + 1),
				FALSE
			];
			((_array # 2) # 0) addScore ((_array # 2) # 1);
			diag_log format ['***** LEADERBOARD ***** %1 (%2) incarcerated a prisoner *****',_name,_puid];	
		};
	};

	/*/===== Add Beret/*/
	if (_case isEqualTo 61) then {
		if (isDedicated) then {
			params ['_var','_array'];
			_array params ['_object','_puid','_pname','_target'];
			_headgear = headgear _target;
			if (_headgear isNotEqualTo '') then {
				_score = [1,3] select ((toLowerANSI _headgear) isEqualTo 'h_beret_csat_01_f');
				_object addItem _headgear;
				removeHeadgear _target;
				(missionNamespace getVariable 'QS_leaderboards_session_queue') pushBack ['BERET',_puid,_pname,_score];
				_object addScore _score;
			};
		};
	};
	/*/===== Add Gold Tooth/*/
	if (_case isEqualTo 62) then {
		if (isDedicated) then {
			params ['_var','_array'];
			_array params ['_object','_puid','_pname'];
			(missionNamespace getVariable 'QS_leaderboards_session_queue') pushBack ['TOOTH',_puid,_pname,1];
			_object addScore 10;
		};
	};
	/*/===== P2P Message/*/
	if (_case isEqualTo 63) then {
		if (!isDedicated) then {
			_array = _this # 1;
			_array call (missionNamespace getVariable 'QS_fnc_p2pMessage');
		};
	};
	/*/===== HC Waypoint Add/Remove/*/
	if (_case isEqualTo 64) then {

	};
	/*/===== Toggle Collisions/*/
	if (_case isEqualTo 65) then {
		if (_isRx && {!isServer} && {_rxID isNotEqualTo 2}) exitWith {};
		params ['','_rappelDevice','_heli','_toggle',['_randVar',0]];
		if (_toggle) then {
			comment 'ENABLE collisions';
			_rappelDevice enableCollisionWith _heli;
			_heli enableCollisionWith _rappelDevice;
		} else {
			comment 'DISABLE collisions';
			if (_randVar isEqualTo 101) then {
				if (isDedicated) then {
					_rappelDevice hideObjectGlobal TRUE;		// Will this cause issues with the fast-rope simulation?
				};
			};
			_rappelDevice disableCollisionWith _heli;
			_heli disableCollisionWith _rappelDevice;
		};
	};
	/*/===== Set Ownership/*/
	if (_case isEqualTo 66) then {
		if (isDedicated) then {
			params ['','_objOrGroup','_entity','_newOwner'];
			if (_newOwner isEqualType objNull) then {
				_newOwner = owner _newOwner;
			};
			if (_objOrGroup) then {
				if (!isNull _entity) then {
					for '_x' from 0 to 2 step 1 do {
						if ((owner _entity) isEqualTo _newOwner) exitWith {};
						_entity setOwner _newOwner;
						if (canSuspend) then {
							uiSleep 0.1;
						};
					};
				};
			} else {
				if (!isNull _entity) then {
					for '_x' from 0 to 2 step 1 do {
						if ((groupOwner _entity) isEqualTo _newOwner) exitWith {};
						_entity setGroupOwner _newOwner;
						if (canSuspend) then {
							uiSleep 0.1;
						};
					};
				};
			};
		};
	};
	/*/===== Register Marker/*/
	if (_case isEqualTo 67) then {
		if (isDedicated) then {
			_marker = _this # 1;
			_module = _this # 2;
			diag_log format ['***** REPORT ***** Marker added * %1 * %2 * %3 *****',_marker,_module,(name (getAssignedCuratorUnit _module))];
			if (_module in allCurators) then {
				if (!isNull (getAssignedCuratorUnit _module)) then {
					missionNamespace setVariable [
						'QS_markers_whitelistedDynamic',
						((missionNamespace getVariable 'QS_markers_whitelistedDynamic') + [_marker]),
						FALSE
					];
				};
			};
		};
	};
	/*/===== Set Unconscious State/*/
	if (_case isEqualTo 68) then {
		params [
			'',
			['_unit',objNull],
			['_state',FALSE],
			['_captiveState',FALSE]
		];
		if (
			(local _unit) &&
			{(_unit isEqualType objNull)} &&
			{(_state isEqualType FALSE)} &&
			{(_unit isKindOf 'CAManBase')}
		) then {
			if (!_state && {(_unit getVariable ['TGC_aiCasualty',[]]) isNotEqualTo []}) then {
				['REVIVE',_unit] call TGC_fnc_friendlyAICasualty;
			} else {
				_unit setUnconscious _state;
				_unit setCaptive _captiveState;
			};
			if (!isPlayer _unit) then {
				['switchMove',_unit,'AmovPpneMstpSnonWnonDnon'] remoteExec ['QS_fnc_remoteExecCmd',0,FALSE];
			};
		};
	};
	/*/===== Replace Simple Object with Vehicle/*/
	
	if (_case isEqualTo 69) then {
		params ['','_vehicle','','','','_isSimpleObject'];
		if (_isSimpleObject) then {
			if (_clientToServer && {!canSuspend}) then {
				_this spawn (missionNamespace getVariable 'QS_fnc_replaceWithVehicle');
			} else {
				_this call (missionNamespace getVariable 'QS_fnc_replaceWithVehicle');
			};
		} else {
			_vehicle lock 0;
			_vehicle lockInventory FALSE;
			_vehicle enableSimulationGlobal TRUE;
			_vehicle allowDamage TRUE;
		};
	};
};
if (_case < 80) exitWith {
	/*/===== Move Incapacitated Unit From Vehicle/*/
	if (_case isEqualTo 70) then {
		_unit = _this # 1;
		if (local _unit) then {
			_unit spawn {
				_this setVariable ['QS_incapacitated_processMoveOutRequest',TRUE,FALSE];
				_this setUnconscious FALSE;
				uiSleep 0.1;
				moveOut _this;
				unassignVehicle _this;
				uiSleep 0.1;
				_this setUnconscious TRUE;
			};
		};
	};
	/*/===== Toggle Hide Object/*/
	if (_case isEqualTo 71) then {
		if (isDedicated) then {
			_object = _this # 1;
			_toggle = _this # 2;
			_object hideObjectGlobal _toggle;
		};
	};
	/*/===== Add To Analytics (from Client)/*/
	if (_case isEqualTo 72) then {
		_type = _this # 1;
		_valueToAdd = _this # 2;
		if (_type isEqualTo 0) then {
			missionNamespace setVariable [
				'QS_analytics_entities_deleted',
				((missionNamespace getVariable 'QS_analytics_entities_deleted') + _valueToAdd),
				FALSE
			];
		};
		if (_type isEqualTo 1) then {

		};
	};
	/*/===== Sub Objective SC/*/
	if (_case isEqualTo 73) then {
		_type = _this # 1;
		if (_type isEqualTo 1) then {
			comment 'Datalink';
			if (!(missionNamespace getVariable ['QS_virtualSectors_sub_1_active',FALSE])) exitWith {};
			missionNamespace setVariable ['QS_virtualSectors_sub_1_active',FALSE,FALSE];
			(missionNamespace getVariable 'QS_virtualSectors_sub_1_obj') hideObjectGlobal TRUE;
			{
				if (_x in allMapMarkers) then {
					deleteMarker _x;
				};
			} forEach (missionNamespace getVariable ['QS_virtualSectors_sub_1_markers',[]]);
			missionNamespace setVariable ['QS_virtualSectors_sub_1_markers',[],FALSE];
			comment 'Communicate here';
			['QS_virtualSectors_sub_1_task'] call (missionNamespace getVariable 'BIS_fnc_deleteTask');
			['SC_SUB_COMPLETED',['',localize 'STR_QS_Notif_069']] remoteExec ['QS_fnc_showNotification',-2,FALSE];
			if (missionNamespace getVariable ['QS_virtualSectors_active',FALSE]) then {
				private ['_QS_virtualSectors_scoreSides','_scoreEast','_scoreToRemove'];
				_QS_virtualSectors_scoreSides = missionNamespace getVariable ['QS_virtualSectors_scoreSides',[0,0,0,0,0]];
				_scoreEast = _QS_virtualSectors_scoreSides # 0;
				if (_scoreEast > ((missionNamespace getVariable ['QS_virtualSectors_scoreWin',300]) * 0.1)) then {
					_scoreToRemove = (missionNamespace getVariable ['QS_virtualSectors_scoreWin',300]) * (missionNamespace getVariable ['QS_virtualSectors_bonusCoef_subTask',0.05]);
					_QS_virtualSectors_scoreSides set [0,((_QS_virtualSectors_scoreSides # 0) - _scoreToRemove)];
					missionNamespace setVariable ['QS_virtualSectors_scoreSides',_QS_virtualSectors_scoreSides,FALSE];
				};
				
				comment 'disrupt active datalink';
				{
					if ((side _x) in [EAST,RESISTANCE]) then {
						_x setDamage [1,TRUE];
					};
				} count allUnitsUav;
				{
					if (alive _x) then {
						if ((side _x) in [EAST,RESISTANCE]) then {
							if ((crew _x) isNotEqualTo []) then {
								_x setVehicleReceiveRemoteTargets (missionNamespace getVariable ['QS_virtualSectors_sub_1_active',FALSE]);
								_x setVehicleReportRemoteTargets (missionNamespace getVariable ['QS_virtualSectors_sub_1_active',FALSE]);
								_x setVehicleReportOwnPosition (missionNamespace getVariable ['QS_virtualSectors_sub_1_active',FALSE]);
								if (_x isKindOf 'Plane') then {
									_x setVehicleRadar ([2,0] select (missionNamespace getVariable ['QS_virtualSectors_sub_1_active',FALSE]));
								};
							};
						};
					};
				} forEach vehicles;
			};
		};
		if (_type isEqualTo 2) then {
			comment 'Radio tower NA, done in event handlers from composition file';
		};
		if (_type isEqualTo 3) then {
			comment 'Supply depot';
			if (!(missionNamespace getVariable ['QS_virtualSectors_sub_3_active',FALSE])) exitWith {};
			missionNamespace setVariable ['QS_virtualSectors_sub_3_active',FALSE,FALSE];
			if (missionNamespace getVariable ['QS_virtualSectors_active',FALSE]) then {
				private ['_QS_virtualSectors_scoreSides','_scoreEast','_scoreToRemove'];
				_QS_virtualSectors_scoreSides = missionNamespace getVariable ['QS_virtualSectors_scoreSides',[0,0,0,0,0]];
				_scoreEast = _QS_virtualSectors_scoreSides # 0;
				if (_scoreEast > ((missionNamespace getVariable ['QS_virtualSectors_scoreWin',300]) * 0.1)) then {
					_scoreToRemove = (missionNamespace getVariable ['QS_virtualSectors_scoreWin',300]) * (missionNamespace getVariable ['QS_virtualSectors_bonusCoef_subTask',0.05]);
					_QS_virtualSectors_scoreSides set [0,((_QS_virtualSectors_scoreSides # 0) - _scoreToRemove)];
					missionNamespace setVariable ['QS_virtualSectors_scoreSides',_QS_virtualSectors_scoreSides,FALSE];
				};
			};
			comment 'remove launchers from units in AO';
			private _centroid = missionNamespace getVariable ['QS_aoPos',[0,0,0]];
			if ((missionNamespace getVariable ['QS_mission_aoType','CLASSIC']) isEqualTo 'SC') then {
				_centroid = missionNamespace getVariable ['QS_virtualSectors_centroid',[0,0,0]];
			};
			private _unit = objNull;
			{
				_unit = _x;
				if ((_unit distance2D _centroid) < 1500) then {
					if ((secondaryWeapon _unit) isNotEqualTo '') then {
						if ((random 1) > 0.75) then {
							_unit removeWeapon (secondaryWeapon _unit);
						};
					};
				};
			} forEach ((units EAST) + (units RESISTANCE));
			(missionNamespace getVariable 'QS_virtualSectors_sub_3_obj') hideObjectGlobal TRUE;
			{
				if (_x in allMapMarkers) then {
					deleteMarker _x;
				};
			} forEach (missionNamespace getVariable ['QS_virtualSectors_sub_3_markers',[]]);
			missionNamespace setVariable ['QS_virtualSectors_sub_3_markers',[],FALSE];
			{
				if (_x in allMapMarkers) then {
					deleteMarker _x;
				};
			} forEach (missionNamespace getVariable ['QS_virtualSectors_sd_marker',[]]);
			missionNamespace setVariable ['QS_virtualSectors_sd_marker',[],FALSE];
			private _marker1 = createMarker ['QS_marker_virtualSectors_sd',[-1000,-1000,0]];
			if (_marker1 isNotEqualTo '') then {
				_marker1 setMarkerAlphaLocal 0;
				_marker1 setMarkerShapeLocal 'ICON';
				_marker1 setMarkerTypeLocal 'mil_dot';
				_marker1 setMarkerColorLocal 'ColorWEST';
				_marker1 setMarkerTextLocal (format ['%1 %2',(toString [32,32,32]),localize 'STR_QS_Marker_023']);
				_marker1 setMarkerSizeLocal [0.5,0.5];
				_marker1 setMarkerPosLocal (missionNamespace getVariable ['QS_virtualSectors_sd_position',[-1000,-1000,0]]);
				_marker1 setMarkerAlpha 1;
				missionNamespace setVariable ['QS_virtualSectors_sd_marker',[_marker1],FALSE];
			};		
			comment 'Communicate here';
			['QS_virtualSectors_sub_3_task'] call (missionNamespace getVariable 'BIS_fnc_deleteTask');
			['SC_SUB_COMPLETED',['',localize 'STR_QS_Notif_070']] remoteExec ['QS_fnc_showNotification',-2,FALSE];
		};
	};
	/*/===== CAS spawner/*/
	if (_case isEqualTo 74) then {
		if (isDedicated) then {
			if (!isNull (missionNamespace getVariable ['QS_fighterPilot',objNull])) then {
				[allPlayers] call (missionNamespace getVariable 'QS_fnc_casRespawn');
			};
		};
	};
	/*/===== Fast Rope/*/
	if (_case isEqualTo 75) then {
		// Only the server may deliver a fast-rope endpoint to another client.
		if (_isRx && {!isServer} && {_rxID isNotEqualTo 2}) exitWith {};
		params ['','_params','_functionName','_isCall'];
		if ((toLowerANSI _functionName) in [
			'ar_rappel_all_cargo','ar_hint','ar_rappel_from_heli','ar_hide_object_global','ar_client_rappel_from_heli','ar_enable_rappelling_animation','ar_enable_rappelling_animation_client'
		]) then {
			if (_clientToServer) then {
				_params spawn (missionNamespace getVariable [_functionName,{}]);
			} else {
				if (_isCall) then {
					_params call (missionNamespace getVariable [_functionName,{}]);
				} else {
					_params spawn (missionNamespace getVariable [_functionName,{}]);
				};
			};
		};
	};
	/*/===== Medical Litter/*/
	if (_case isEqualTo 76) then {
		params ['','_position','_vectorNormal'];
		if (missionNamespace getVariable 'QS_medical_garbage_enabled') then {
			if ((missionNamespace getVariable 'QS_medical_garbage') isEqualTo []) then {
				missionNamespace setVariable ['QS_medical_garbage',(missionNamespace getVariable 'QS_medical_garbage_backup'),TRUE];
			};
			uiSleep 0.01;
			if (!(scriptDone (missionNamespace getVariable 'QS_medical_garbage_script'))) then {
				_time = time + 3;
				waitUntil {
					uiSleep 0.01;
					((scriptDone (missionNamespace getVariable 'QS_medical_garbage_script')) || (time > _time))
				};
			};
			_position = _position vectorAdd [0,0,(random [0.02,0.0225,0.025])];
			missionNamespace setVariable [
				'QS_medical_garbage_script',
				([_position,_vectorNormal] spawn {
					params ['_position','_vectorNormal'];
					_garbage = (missionNamespace getVariable 'QS_medical_garbage') deleteAt 0;
					(missionNamespace getVariable 'QS_medical_garbage') pushBack _garbage;
					_garbage setDir (random 360);
					_garbage setVectorUp _vectorNormal;
					_garbage setPosASL _position;
					_garbage enableSimulationGlobal TRUE;
					uiSleep 0.2;
					_garbage enableSimulationGlobal FALSE;
				}),
				FALSE
			];
		};
	};
	/*/===== Player-Created Dynamic Task/*/
	if (_case isEqualTo 77) then {
		if (isDedicated) then {
			_type = _this # 1;
			_params = _this # 2;
			[1,_type,_params,_isRx] call (missionNamespace getVariable 'QS_fnc_dynamicTasks');
		};
	};
	/*/===== Update Custom draw/*/

	if (_case isEqualTo 78) then {
		params ['','_addRemoveSet','_var','_iconID','_iconData'];
		if (_addRemoveSet isEqualTo 0) then {
			//comment 'Remove';
			_iconIndex = (missionNamespace getVariable _var) findIf {((_x # 0) isEqualTo _iconID)};
			if (_iconIndex isNotEqualTo -1) then {
				(missionNamespace getVariable _var) set [_iconIndex,FALSE];
				(missionNamespace getVariable _var) deleteAt _iconIndex;
			};
		};
		if (_addRemoveSet isEqualTo 1) then {
			//comment 'Add';
			(missionNamespace getVariable _var) pushBack _iconData;
		};
		if (_addRemoveSet isEqualTo 2) then {
			//comment 'Update';
			_iconIndex = (missionNamespace getVariable _var) findIf {((_x # 0) isEqualTo _iconID)};
			if (_iconIndex isNotEqualTo -1) then {
				(missionNamespace getVariable _var) set [_iconIndex,_iconData];
			} else {
				(missionNamespace getVariable _var) pushBack _iconData;
			};		
		};
	};

	/*/===== Replace Unit with Agent/*/

	if (_case isEqualTo 79) then {
		params ['','_unit','_side','_isPrisoner'];
		_unitDir = getDir _unit;
		_unitPos = getPosWorld _unit;
		_unitType = typeOf _unit;
		_unitDamage = damage _unit;
		_unitUniform = uniform _unit;
		_unitVest = vest _unit;
		_unitHeadgear = headgear _unit;
		_unitFace = face _unit;
		_agent = createAgent [_unitType,[0,0,0],[],0,'NONE'];
		_agent enableAIFeature ['ALL',FALSE];
		removeAllWeapons _agent;
		removeGoggles _agent;
		removeHeadgear _agent;
		removeBackpack _agent;
		removeVest _agent;
		_agent setCaptive TRUE;
		removeAllAssignedItems _agent;
		{
			_agent removeItem _x;
		} forEach (items _agent);
		['switchMove',_agent,''] remoteExec ['QS_fnc_remoteExecCmd',0,FALSE];
		_agent setUnitPos 'Up';
		_agent setDir _unitDir;
		_agent setFace _unitFace;
		_agent forceAddUniform _unitUniform;
		_agent addHeadgear _unitHeadgear;
		if (_unitDamage < 0.89) then {
			_agent setDamage [_unitDamage,FALSE];
		};
		if (_isPrisoner) then {
			0 = [_agent] spawn {
				uiSleep 1; 
				(_this # 0) setObjectTextureGlobal [0,'#(rgb,8,8,3)color(1,0.1,0,1)'];
				(_this # 0) enableSimulationGlobal FALSE;
			};
		};
	};
};
if (_case < 90) exitWith {
	if (_case isEqualTo 80) then {
		params ['','_entity','_player','_groupID','_profileName','_clientOwner'];		
		if (!(isObjectHidden _entity)) then {
			if ((_entity getVariable ['QS_entity_intel_copy',[]]) isNotEqualTo []) then {
				{
					if (!(isObjectHidden _x)) then {
						_x hideObjectGlobal TRUE;
					};
				} forEach (_entity getVariable ['QS_entity_intel_copy',[]]);
			};
			if (!(isObjectHidden _entity)) then {
				_entity hideObjectGlobal TRUE;
			};
			_text = format ['%1 (%2) %3',_profileName,_groupID,localize 'STR_QS_Chat_147'];
			_text remoteExec ['systemChat',-2];
			if ((_entity getVariable ['QS_intel_marker',-1]) isNotEqualTo -1) then {
				for '_x' from 0 to 1 step 1 do {
					(_entity getVariable 'QS_intel_marker') setMarkerAlpha 1;
				};
			};
		};
	};
	if (_case isEqualTo 81) then {
		params ['','_entity','_player','_groupID','_profileName','_clientOwner'];
		if (!(isObjectHidden _entity)) then {
			_entity hideObjectGlobal TRUE;
			_entity enableSimulationGlobal FALSE;
			_text = format ['%1 (%2) %3',_profileName,_groupID,localize 'STR_QS_Chat_147'];
			_text remoteExec ['systemChat',-2];
			[(_entity getVariable ['QS_entity_assocPos',(position _entity)]),_clientOwner] spawn (missionNamespace getVariable 'QS_fnc_aoTaskIDAP');
		};
	};
	if (_case isEqualTo 82) then {
		params ['','_entity','_player','_groupID','_profileName','_clientOwner'];
		if (!(isObjectHidden _entity)) then {
			_entity hideObjectGlobal TRUE;
			_entity enableSimulationGlobal FALSE;
			_text = format ['%1 (%2) %3',_profileName,_groupID,localize 'STR_QS_Chat_147'];
			_text remoteExec ['systemChat',-2];
			[(_entity getVariable ['QS_entity_assocPos',(getPosATL _entity)]),_clientOwner] spawn (missionNamespace getVariable 'QS_fnc_aoTaskIG');
		};
	};
	if (_case isEqualTo 83) then {
		params ['','_subType','_entity'];
		if (_subType isEqualTo 0) then {
			{
				_entity removeEventHandler _x;
			} forEach (_entity getVariable ['QS_vehicle_tempEvents',[]]);
			_entity setVariable ['QS_vehicle_tempEvents',nil,FALSE];
		};
		if (_subType isEqualTo 1) then {
			private _tempEvents = [];
			{
				_tempEvents pushBack [(_x # 0),(_entity addEventHandler _x)];
			} forEach [
				[
					'Local',
					{
						params ['_entity'];
						{
							_entity removeEventHandler _x;
						} forEach (_entity getVariable ['QS_vehicle_tempEvents',[]]);
						_carrierAnimData = _entity getVariable ['QS_vehicle_carrierAnimData',[]];
						if (_carrierAnimData isNotEqualTo []) then {
							(_carrierAnimData # 0) animateSource (_carrierAnimData # 1);
							playSound3D ['A3\Sounds_F_Jets\vehicles\air\Shared\FX_Plane_Jet_Flaps_Down.wss',objNull,FALSE,((_carrierAnimData # 0) modelToWorldWorld ((_carrierAnimData # 0) selectionPosition ((_carrierAnimData # 1) # 0))),25,1,75];
						};
					}
				],
				[
					'Gear',
					{
						params ['_entity'];
						{
							_entity removeEventHandler _x;
						} forEach (_entity getVariable ['QS_vehicle_tempEvents',[]]);
						_carrierAnimData = _entity getVariable ['QS_vehicle_carrierAnimData',[]];
						if (_carrierAnimData isNotEqualTo []) then {
							(_carrierAnimData # 0) animateSource (_carrierAnimData # 1);
							playSound3D ['A3\Sounds_F_Jets\vehicles\air\Shared\FX_Plane_Jet_Flaps_Down.wss',objNull,FALSE,((_carrierAnimData # 0) modelToWorldWorld ((_carrierAnimData # 0) selectionPosition ((_carrierAnimData # 1) # 0))),25,1,75];
						};						
					}
				],
				[
					'GetOut',
					{
						params ['_entity'];
						{
							_entity removeEventHandler _x;
						} forEach (_entity getVariable ['QS_vehicle_tempEvents',[]]);	
						_carrierAnimData = _entity getVariable ['QS_vehicle_carrierAnimData',[]];
						if (_carrierAnimData isNotEqualTo []) then {
							(_carrierAnimData # 0) animateSource (_carrierAnimData # 1);
							playSound3D ['A3\Sounds_F_Jets\vehicles\air\Shared\FX_Plane_Jet_Flaps_Down.wss',objNull,FALSE,((_carrierAnimData # 0) modelToWorldWorld ((_carrierAnimData # 0) selectionPosition ((_carrierAnimData # 1) # 0))),25,1,75];
						};						
					}
				],
				[
					'Killed',
					{
						params ['_entity'];
						{
							_entity removeEventHandler _x;
						} forEach (_entity getVariable ['QS_vehicle_tempEvents',[]]);
						_carrierAnimData = _entity getVariable ['QS_vehicle_carrierAnimData',[]];
						if (_carrierAnimData isNotEqualTo []) then {
							(_carrierAnimData # 0) animateSource (_carrierAnimData # 1);
							playSound3D ['A3\Sounds_F_Jets\vehicles\air\Shared\FX_Plane_Jet_Flaps_Down.wss',objNull,FALSE,((_carrierAnimData # 0) modelToWorldWorld ((_carrierAnimData # 0) selectionPosition ((_carrierAnimData # 1) # 0))),25,1,75];
						};						
					}
				],
				[
					'Deleted',
					{
						params ['_entity'];
						{
							_entity removeEventHandler _x;
						} forEach (_entity getVariable ['QS_vehicle_tempEvents',[]]);
						_carrierAnimData = _entity getVariable ['QS_vehicle_carrierAnimData',[]];
						if (_carrierAnimData isNotEqualTo []) then {
							(_carrierAnimData # 0) animateSource (_carrierAnimData # 1);
							playSound3D ['A3\Sounds_F_Jets\vehicles\air\Shared\FX_Plane_Jet_Flaps_Down.wss',objNull,FALSE,((_carrierAnimData # 0) modelToWorldWorld ((_carrierAnimData # 0) selectionPosition ((_carrierAnimData # 1) # 0))),25,1,75];
						};						
					}
				]
			];
			_entity setVariable ['QS_vehicle_tempEvents',_tempEvents,FALSE];
		};
	};
	if (_case isEqualTo 84) then {
		params ['','_entity','_player','_groupID','_profileName','_clientOwner'];	
		if (!(isObjectHidden _entity)) then {
			_entity hideObjectGlobal TRUE;
			_entity enableSimulationGlobal FALSE;
			_text = format ['%1 (%2) %3',_profileName,_groupID,localize 'STR_QS_Chat_147'];
			_text remoteExec ['systemChat',-2];
			[(getPosATL _entity)] spawn (missionNamespace getVariable 'QS_fnc_aoTaskKill');
		};
	};
	if (_case isEqualTo 85) then {
		['GRID_IDAP_UPDATE',[localize 'STR_QS_Notif_008',format ['%1<br/>%2',localize 'STR_QS_Notif_071',localize 'STR_QS_Notif_072']]] remoteExec ['QS_fnc_showNotification',-2,FALSE];
		'QS_marker_grid_civState' setMarkerTextLocal (format ['%1 %2 (%3)',(toString [32,32,32]),localize 'STR_QS_Marker_011',localize 'STR_QS_Marker_024']);
		'QS_marker_grid_civState' setMarkerColor 'ColorRED';
	};
	if (_case isEqualTo 86) then {
		_vehicle = _this # 1;
		_vehicle setVariable ['QS_ST_customDN','',TRUE];
		_vehicle addEventHandler [
			'GetOut',
			{
				params ['_vehicle','','_unit',''];
				if (!isNull (attachedTo _vehicle)) then {
					if (alive (attachedTo _vehicle)) then {
						if (((attachedTo _vehicle) emptyPositions 'cargo') > 0) then {
							if (local _unit) then {
								_unit moveInCargo (attachedTo _vehicle);
							} else {
								[145,_unit,(attachedTo _vehicle)] remoteExec ['QS_fnc_remoteExec',_unit,FALSE];
							};
						} else {
							_unit setPosASL ((attachedTo _vehicle) modelToWorldWorld ((attachedTo _vehicle) selectionPosition 'pos cargo'));
						};
					};
				};
			}
		];
	};
	if (_case isEqualTo 87) then {
		_vehicle = _this # 1;
		if (local _vehicle) then {
			_vPosition = getPosWorld _vehicle;
			if (
				(_vehicle isKindOf 'Ship') &&
				(surfaceIsWater _vPosition)
			) exitWith {
				_vehicle setPosASL [_vPosition # 0,_vPosition # 1,2];
				_vehicle setVectorUp [0,0,1];
			};
			_direction = getDir _vehicle;
			private _safePosition = _vPosition findEmptyPosition [0,20,(typeOf _vehicle)];
			if (_safePosition isNotEqualTo []) then {
				_vehicle setPos [(random -1000),(random -1000),(10 + (random -1000))];
				_vehicle setDir _direction;
				_vehicle setVectorUp (surfaceNormal _safePosition);
				_vehicle setVehiclePosition [_safePosition,[],0,'NONE'];
			} else {
				_safePosition = [_vPosition,0,34,(sizeOf (typeOf _vehicle)),0,0.5,0] call (missionNamespace getVariable 'QS_fnc_findSafePos');
				if ((_safePosition distance2D _vPosition) < 35) then {
					_vehicle setPos [(random -1000),(random -1000),(10 + (random -1000))];
					_vehicle setDir _direction;
					_vehicle setVectorUp (surfaceNormal _safePosition);
					_vehicle setVehiclePosition [_safePosition,[],0,'NONE'];
				};
			};
		};
	};
	if (_case isEqualTo 88) then {
		params ['',['_vehicle',objNull]];
		if (!isNull _vehicle) then {
			if (local _vehicle) then {
				_vehicle setRepairCargo 0;
				_vehicle setAmmoCargo 0;
				_vehicle setFuelCargo 0;
			};
		};
	};
	if (_case isEqualTo 88.1) then {
		params ['',['_vehicle',objNull]];
		if (!isNull _vehicle) then {
			if (local _vehicle) then {
				if ((getAmmoCargo _vehicle) > 0) then {
					_vehicle setAmmoCargo 0;
				};
			};
		};
	};
	if (_case isEqualTo 89) then {
		params ['','_command','_profileName','_hcSelected'];
		[0,_command,_profileName,_hcSelected] call (missionNamespace getVariable 'QS_fnc_hCommMenu');
	};
};
if (_case < 100) exitWith {
	if (_case isEqualTo 90) then {
		// https://feedback.bistudio.com/T128186
		params ['',['_unit',objNull],['_case',0]];
		if (alive _unit) then {
			_objectParent = objectParent _unit;
			if (alive _objectParent) then {
				if (_case isEqualTo 1) then {
					if (local _unit) then {
						unassignVehicle _unit;
						{
							_unit enableAIFeature [_x,FALSE];
						} forEach ['MOVE','FSM','PATH'];
					};
				};
				if (local _objectParent) then {
					moveOut _unit;
				};
			};
		};
	};
	if (_case isEqualTo 91) then {
		0 spawn {
			sleep 3;
			{
				if (local _x) then {
					if (!(_x getVariable ['QS_missionObject_protected',FALSE])) then {
						deleteVehicle (['CONTEXT',_x,'MANUAL','fn_remoteExec.sqf:2212',[]] call QS_fnc_vehicleDespawnLog);
					};
				};
			} forEach (allMissionObjects 'EmptyDetector');
		};
	};
	// Replace agent with vehicle
	if (_case isEqualTo 92) then {
		params ['','_unit','_side','_isPrisoner'];
		_unitDir = getDir _unit;
		_unitPos = getPosWorld _unit;
		_unitType = typeOf _unit;
		_unitDamage = damage _unit;
		_unitUniform = uniform _unit;
		_unitVest = vest _unit;
		_unitHeadgear = headgear _unit;
		_unitFace = face _unit;
		_agent = createVehicle [_unitType,[0,0,0],[],0,'NONE'];
		_agent enableAIFeature ['ALL',FALSE];
		deleteVehicle (['CONTEXT',_unit,'MANUAL','fn_remoteExec.sqf:2231',[]] call QS_fnc_vehicleDespawnLog);
		_agent setPosWorld _unitPos;
		removeAllWeapons _agent;
		removeGoggles _agent;
		removeHeadgear _agent;
		removeBackpack _agent;
		removeVest _agent;
		_agent setCaptive TRUE;
		removeAllAssignedItems _agent;
		{
			_agent removeItem _x;
		} forEach (items _agent);
		_agent switchMove 'amovpercmstpsnonwnondnon';
		[_agent,'amovpercmstpsnonwnondnon'] remoteExec ['switchMove',0,FALSE];
		_agent setUnitPos 'Up';
		_agent setDir _unitDir;
		_agent setFace _unitFace;
		_agent forceAddUniform _unitUniform;
		_agent addHeadgear _unitHeadgear;
		if (_unitDamage < 0.89) then {
			_agent setDamage [_unitDamage,FALSE];
		};
		if (_isPrisoner) then {
			0 = [_agent] spawn {
				uiSleep 1; 
				(_this # 0) setObjectTextureGlobal [0,'#(rgb,8,8,3)color(1,0.1,0,1)'];
				(_this # 0) enableSimulationGlobal FALSE;
				(_this # 0) enableDynamicSimulation FALSE;
			};
		};
	};
	if (_case isEqualTo 93) then {
		params ['','_type','_vehicle','_unit','_firedPosition'];
		if ((behaviour (effectiveCommander _vehicle)) isNotEqualTo 'COMBAT') then {
			(group (effectiveCommander _vehicle)) setBehaviour 'COMBAT';
			(crew _vehicle) doWatch _firedPosition;
		};
		if (_type isEqualTo 1) then {
			_grp = group (effectiveCommander _vehicle);
			if (!isNull _grp) then {
				{
					_grp reveal _x;
				} forEach [
					[_unit,4],
					[vehicle _unit,4]
				];
			};
		};
	};
	if (_case isEqualTo 94) then {
		params ['','_rxAPSParams'];
		//if (isDedicated) then {
			_rxAPSParams call (missionNamespace getVariable 'QS_fnc_clientProjectileManager');
		//};
	};
	// Uniform MP fix
	if (_case isEqualTo 95) then {
		if (!isDedicated) then {
			if ((uniform player) isNotEqualTo '') then {
				player forceAddUniform (uniform player);
			};
		};
	};
	// Heli takeover
	if (_case isEqualTo 96) then {
		if (isDedicated) then {
			// SERVER
			params ['','_stage'];
			if (_stage isEqualTo 1) then {
				params ['','','_unit','_vehicle'];
				if (alive _vehicle) then {
					_currentPilot = currentPilot _vehicle;
					if ((local _currentPilot) && {(isNull (_currentPilot getVariable ['BIS_fnc_moduleRemoteControl_owner',objNull]))}) then {
						_currentPilot setVariable ['BIS_fnc_moduleRemoteControl_owner',_unit,TRUE];
						(group _currentPilot) setGroupOwner (owner _unit);
						[96,2,_unit,_vehicle] remoteExec ['QS_fnc_remoteExec',_unit,FALSE];
					};
				};
			};
		} else {
			// CLIENT
			params ['','_stage'];
			if (_stage isEqualTo 0) then {
				params ['','','_isPassenger','_data'];
				_data params ['_vehicle','_name'];
				if (_isPassenger) then {
					// is passenger
					50 cutText [(format ['%2 ( %1 ) %3',_name,localize 'STR_QS_Text_232',localize 'STR_QS_Text_233']),'PLAIN DOWN',2];
					uiSleep 0.5 + (random 1.5);
					if (!(QS_heli_takeover_action in (actionIDs player))) then {
						QS_heli_takeover_action = player addAction [
							localize 'STR_QS_Interact_094',
							{
								params ['','','_actionID','_args'];
								_args params ['_vehicle'];
								player removeAction _actionID;
								50 cutText ['Requesting helicopter controls','PLAIN DOWN',0.5];
								if (alive _vehicle) then {
									if (isNull ((currentPilot _vehicle) getVariable ['BIS_fnc_moduleRemoteControl_owner',objNull])) then {
										[96,1,player,_vehicle] remoteExec ['QS_fnc_remoteExec',2,FALSE];
									};
								};
							},
							[_vehicle],
							90,
							TRUE,
							FALSE,
							'',
							'(isNull ((currentPilot (vehicle player)) getVariable ["BIS_fnc_moduleRemoteControl_owner",objNull]))'
						];
						player setUserActionText [QS_heli_takeover_action,((player actionParams QS_heli_takeover_action) # 0),(format ["<t size='3'>%1</t>",((player actionParams QS_heli_takeover_action) # 0)])];
						private _timeout = diag_tickTime + 15;
						waitUntil {
							((diag_tickTime > _timeout) || (!alive _vehicle) || (!isNull ((currentPilot _vehicle) getVariable ['BIS_fnc_moduleRemoteControl_owner',objNull])))
						};
						if (QS_heli_takeover_action in (actionIDs player)) then {
							player removeAction QS_heli_takeover_action;
						};
					};
				} else {
					// is pilot
					_data params ['_vehicle','_name','_crewCount','_mapGridPosition'];
					50 cutText [(format ['%4 ( %1 ) %5 %2 %6 %3. %7',_name,_crewCount,_mapGridPosition,localize 'STR_QS_Text_234',localize 'STR_QS_Text_235',localize 'STR_QS_Text_236',localize 'STR_QS_Text_237']),'PLAIN DOWN',2];
					uiSleep 0.5 + (random 1.5);
					if (!(QS_heli_takeover_action in (actionIDs player))) then {
						QS_heli_takeover_action = player addAction [
							localize 'STR_QS_Interact_094',
							{
								params ['','','_actionID','_args'];
								_args params ['_vehicle'];
								player removeAction _actionID;
								50 cutText [localize 'STR_QS_Text_238','PLAIN DOWN',0.5];
								if (alive _vehicle) then {
									if (isNull ((currentPilot _vehicle) getVariable ['BIS_fnc_moduleRemoteControl_owner',objNull])) then {
										[96,1,player,_vehicle] remoteExec ['QS_fnc_remoteExec',2,FALSE];
									};
								};
							},
							[_vehicle],
							90,
							TRUE,
							FALSE,
							'',
							'(isNull (objectParent player))'
						];
						player setUserActionText [QS_heli_takeover_action,((player actionParams QS_heli_takeover_action) # 0),(format ["<t size='3'>%1</t>",((player actionParams QS_heli_takeover_action) # 0)])];
						private _timeout = diag_tickTime + 30;
						waitUntil {
							((diag_tickTime > _timeout) || (!alive _vehicle) || (!isNull ((currentPilot _vehicle) getVariable ['BIS_fnc_moduleRemoteControl_owner',objNull])))
						};
						if (QS_heli_takeover_action in (actionIDs player)) then {
							player removeAction QS_heli_takeover_action;
						};
					};
				};
			};
			if (_stage isEqualTo 2) then {
				params ['','','_unit','_vehicle'];
				uiSleep 0.5;
				_pilot = currentPilot _vehicle;
				50 cutText [localize 'STR_QS_Text_239','PLAIN DOWN',0.5];
				_displayName = QS_hashmap_configfile getOrDefaultCall [
					format ['cfgvehicles_%1_displayname',toLowerANSI (typeOf _vehicle)],
					{getText ((configOf _vehicle) >> 'displayName')},
					TRUE
				];
				['systemChat',format ['%1 %3 %2 ( %4 )',profileName,_displayName,localize 'STR_QS_Chat_148',localize 'STR_QS_Chat_149']] remoteExec ['QS_fnc_remoteExecCmd',-2,FALSE];
				_pilot addEventHandler [
					'Killed',
					{
						objNull remoteControl (_this # 0);
						player switchCamera 'INTERNAL';
					}
				];
				_pilot addEventHandler [
					'Deleted',
					{
						objNull remoteControl (_this # 0);
						player switchCamera 'INTERNAL';
					}
				];
				_pilot addEventHandler [
					'GetOutMan',
					{
						objNull remoteControl (_this # 0);
						player switchCamera 'INTERNAL';							
						(_this # 0) setDamage 1;
					}
				];
				player remoteControl _pilot;
				_pilot switchCamera 'INTERNAL';
				_pilot setVariable ['BIS_fnc_moduleRemoteControl_owner',player,TRUE];
				private _timeout = diag_tickTime + 600;
				waitUntil {
					(
						(!alive player) || 
						{(!alive _pilot)} || 
						{(!alive _vehicle)} || 
						{(diag_tickTime > _timeout)}
					)
				};
				objNull remoteControl _pilot;
				player switchCamera 'INTERNAL';
				{
					if (local _x) then {
						objNull remoteControl _x;
					};
				} forEach allUnits;
			};
		};
	};
	if (_case isEqualTo 97) then {
		params ['','_clientOwner'];
		if (
			(isDedicated) &&
			{(!(missionNamespace getVariable ['QS_destroyer_heliLaunch',FALSE]))}
		) then {
			[_clientOwner] spawn (missionNamespace getVariable 'QS_fnc_clientInteractDestroyerHeliLaunch');
		};
	};
	if (_case isEqualTo 98) then {
		private _claimedOwner = _this param [1,-1,[0]];
		private _headlessOwners = (entities 'HeadlessClient_F') apply {owner _x};
		_headlessOwners = _headlessOwners arrayIntersect _headlessOwners;
		if !(_claimedOwner in _headlessOwners) exitWith {};
		if (_clientToServer && {_rxID isNotEqualTo _claimedOwner}) exitWith {};
		private _grp = grpNull;
		private _var = '';
		private _syncedGroups = 0;
		private _variableWhitelist = missionNamespace getVariable ['QS_AI_HC_groupVariableWhitelist',[]];
		{
			if (
				(local _x) &&
				(!isNil {_x getVariable 'QS_AI_GRP_HC'})
			) then {
				_grp = _x;
				{
					_var = _x;
					if (!isNil {_grp getVariable _var}) then {
						_grp setVariable [_var,_grp getVariable _var,_claimedOwner];
					};
				} forEach _variableWhitelist;
				_syncedGroups = _syncedGroups + 1;
			};
			if (_syncedGroups >= 256) exitWith {};
		} forEach allGroups;
	};
	if (_case isEqualTo 99) then {
		params ['','_args','_duration'];
		_args spawn (missionNamespace getVariable 'QS_fnc_AIFireMission');
		missionNamespace setVariable ['QS_AI_scripts_fireMissions',((missionNamespace getVariable 'QS_AI_scripts_fireMissions') + [_duration]),QS_system_AI_owners];
	};
};
if (_case < 110) exitWith {
	if (_case isEqualTo 100) then {
		params ['','_args'];
		if (isDedicated) then {
			_args spawn (missionNamespace getVariable 'QS_fnc_craterEffect');
		};
	};
	if (_case isEqualTo 101) then {
		params ['','_uid'];
		if (!(_uid in (missionNamespace getVariable ['QS_system_leaderboardUsers',['']]))) then {
			(missionNamespace getVariable ['QS_system_leaderboardUsers',['']]) pushBack _uid;
			missionNamespace setVariable ['QS_leaderboards4',(missionNamespace getVariable 'QS_leaderboards4'),_rxID];		// Send initial LB state if client not received it yet
		};
		missionNamespace setVariable ['QS_leaderboards3',missionNamespace getVariable 'QS_leaderboards3',_rxID];
		missionNamespace setVariable ['QS_LB_netSync',TRUE,_rxID];
	};
	if (_case isEqualTo 102) then {
		params ['','_type','_client','_data'];
		(missionNamespace getVariable 'QS_leaderboards_session_queue') pushBack [
			(['ACCURACY','ACCURACY_SNIPER'] select (_type isEqualTo 1)),
			getPlayerUID _client,
			name _client,
			[
				_data # 0,
				_data # 1 
			]
		];
	};
	if (_case isEqualTo 103) then {
		if (hasInterface) then {
			params ['','_target','_ammo','_vehicle','_projectile',['_detectionRange',5000],['_warningRange',100]];
			private _trackProjectile = {
				params ['_variableName','_projectile'];
				private _projectiles = (missionNamespace getVariable [_variableName,[]]) select {!isNull _x};
				if (!isNull _projectile) then {
					_projectiles pushBackUnique _projectile;
				};
				if ((count _projectiles) > 128) then {
					_projectiles deleteRange [0,(count _projectiles) - 128];
				};
				missionNamespace setVariable [_variableName,_projectiles,FALSE];
			};
			['QS_draw2D_projectiles',_projectile] call _trackProjectile;
			['QS_draw3D_projectiles',_projectile] call _trackProjectile;
			private _nearestSensorAsset = objNull;
			private _shipExists = (!isNull (missionNamespace getVariable ['QS_destroyerObject',objNull])) || (!isNull (missionNamespace getVariable ['QS_carrierObject',objNull]));
			private _v = objNull;
			private _sensorAssetClasses = ['air_bombsensors_1'] call QS_data_listVehicles;
			private _nearestSensorAssets = ((units (QS_player getVariable ['QS_unit_side',WEST])) apply {(vehicle _x)}) select {
				_v = _x;
				(
					(
						(_v isKindOf 'Air') && 
						{(!(_v isKindOf 'Helicopter'))} &&
						{(((getPos _v) # 2) > 50)} &&
						{
							_reportRemoteTargets = QS_hashmap_configfile getOrDefaultCall [
								format ['cfgvehicles_%1_reportremotetargets',toLowerANSI (typeOf _v)],
								{getNumber ((configOf _v) >> 'reportRemoteTargets')},
								TRUE
							];
							(_reportRemoteTargets isNotEqualTo 0)
						}			// Change to any vehicle with an active radar?
					) || 
					{((_sensorAssetClasses findIf { _v isKindOf _x }) isNotEqualTo -1)}
				)
			};
			if (_nearestSensorAssets isNotEqualTo []) then {
				_nearestSensorAssets = _nearestSensorAssets arrayIntersect _nearestSensorAssets;
				if ((_nearestSensorAssets inAreaArray [_target,_detectionRange,_detectionRange,0,FALSE]) isNotEqualTo []) then {
					_nearestSensorAssets = _nearestSensorAssets apply { [_x distance2D _target,_x] };
					_nearestSensorAssets sort TRUE;
					_nearestSensorAsset = (_nearestSensorAssets # 0) # 1;
				};
			};
			if (_shipExists || (!isNull _nearestSensorAsset)) then {
				private _vt = localize 'STR_QS_Text_426';
				if (!isNull (missionNamespace getVariable ['QS_carrierObject',objNull])) then {
					_vt = localize 'STR_QS_Text_427';
				};
				if (!isNull (missionNamespace getVariable ['QS_destroyerObject',objNull])) then {
					_vt = localize 'STR_QS_Text_426';
				};
				if (!isNull _nearestSensorAsset) then {
					_vt = QS_hashmap_configfile getOrDefaultCall [
						format ['cfgvehicles_%1_displayname',toLowerANSI (typeOf _nearestSensorAsset)],
						{getText ((configOf _nearestSensorAsset) >> 'displayName')},
						TRUE
					];
				};
				if (serverTime > (_target getVariable ['QS_target_cooldown',-1])) then {
					_target setVariable ['QS_target_cooldown',serverTime + 10,FALSE];
					systemChat (format ['%1 %3 %2',_vt,mapGridPosition _target,localize 'STR_QS_Chat_150']);
				};
				if ((QS_player distance _target) <= _warningRange) then {
					if (isNull (objectParent QS_player)) then {
						if (QS_player getUnitTrait 'QS_trait_leader') then {
							50 cutText [localize 'STR_QS_Text_240','PLAIN',0.5];
						};
					} else {
						50 cutText [localize 'STR_QS_Text_240','PLAIN',0.5];
					};
				};
				if (_target in (attachedObjects (vehicle QS_player))) then {
					playSoundUI ['missile_warning_1',0.5,0.75,FALSE];
					if (((missionNamespace getVariable 'QS_vehicle_incomingMissiles') findIf {(_projectile isEqualTo (_x # 0))}) isEqualTo -1) then {
						missionNamespace setVariable ['QS_vehicle_incomingMissiles',((missionNamespace getVariable 'QS_vehicle_incomingMissiles') select {(!isNull (_x # 0))}),FALSE];
						missionNamespace setVariable ['QS_vehicle_incomingMissiles',((missionNamespace getVariable 'QS_vehicle_incomingMissiles') + [[_projectile,_vehicle]]),FALSE];
					};
				};
			};
		};
	};
	if (_case isEqualTo 104) then {
		params ['','_args'];
		_args call (missionNamespace getVariable 'QS_fnc_fire');
	};
	if (_case isEqualTo 105) then {
		// Executed globally on all machines. The mission config guard also blocks
		// direct case 105 requests that bypass the client action and dialog.
		if ((getMissionConfigValue ['disableHangarLoadouts',0]) isEqualTo 0) then {
			params ['','_vehicle','_loadoutData'];
			_pylonData = _loadoutData # 2;	
			// Pylons
			{
				_vehicle setPylonLoadout [_foreachIndex + 1,'',TRUE];
				_vehicle setAmmoOnPylon [_foreachIndex + 1,0];
			} forEach (getPylonMagazines _vehicle);
			_pylonWeapons = [];
			{ _pylonWeapons append (getArray (_x >> 'weapons')) } forEach ([_vehicle, configNull] call BIS_fnc_getTurrets);
			{ _vehicle removeWeapon _x; } forEach ((weapons _vehicle) - _pylonWeapons);
			{
				if (_vehicle turretLocal (_x # 2)) then {
					_vehicle setPylonLoadout [_x # 0,_x # 3,TRUE,_x # 2];
				};
			} forEach _pylonData;
			[_vehicle] call QS_fnc_restrictPilotPylons;
			
			// Laser
			if (local _vehicle) then {
				if (
					((_loadoutData # 4) isEqualTo 0) ||
					{(!(missionNamespace getVariable ['QS_missionConfig_jetLaser',FALSE]))}
				) then {
					_vehicle removeWeaponGlobal 'Laserdesignator_pilotCamera';
				};
			};
			// Stealth
			_vehicle setVariable ['QS_vehicle_passiveStealth',_loadoutData # 5,FALSE];
		};
	};
	if (_case isEqualTo 106) then {
		params ['','_parent','_child','_return1'];
		['MODE23',_parent,_child,_return1] call QS_fnc_simplePull;
	};
	if (_case isEqualTo 107) then {
		params ['','_args'];
		_args call QS_fnc_simplePull;
	};
	if (_case isEqualTo 108) then {
		params ['','_vehicle','_nudgeVector'];
		if (!isNull (ropeAttachedTo _vehicle)) then {
			_vehicle disableBrakes TRUE;
			_vehicle setVelocityModelSpace _nudgeVector;
		};
	};
	if (_case isEqualTo 109) then {
		params ['','_args'];
		if (_clientToServer) then {
			// Preserve the authenticated network owner when moving this work out of
			// the unscheduled remoteExecCall context.  The callee only accepts this
			// wrapper from local server execution, so a client cannot forge it.
			[_args,_rxID] spawn QS_fnc_simpleWinch;
		} else {
			_args call QS_fnc_simpleWinch;
		};
	};
};
if (_case < 120) exitWith {
	// Toggle logistics lock
	if (_case isEqualTo 110) then {
		params ['','_vehicle','_onOff'];
		if (_onOff) then {
			_vehicle lockInventory FALSE;
			_vehicle enableRopeAttach TRUE;
			_vehicle enableVehicleCargo TRUE;
		} else {
			_vehicle lockInventory TRUE;
			_vehicle enableRopeAttach FALSE;
			_vehicle enableVehicleCargo FALSE;
		};
	};
	// Deploy/Retract asset
	if (_case isEqualTo 111) then {
		params ['','_entity','_state','_profileName','_clientOwner',['_faction',sideUnknown]];
		[_entity,_state,_profileName,_clientOwner,_faction] spawn QS_fnc_deployAsset;
	};
	// Wreck Recovery
	if (_case isEqualTo 112) then {
		params ['','_args'];
		_args call QS_fnc_recoverWreckServer;
	};
	if (_case isEqualTo 113) then {
		params ['','_args'];
		_args call QS_fnc_recoverWreckClient;
	};
	if (_case isEqualTo 114) then {
		params ['','_args'];
		if (isDedicated) then {
			_args call QS_fnc_setWrecked;
		};
	};
	if (_case isEqualTo 115) then {
		params ['','_args'];
		if (isDedicated) then {
			diag_log format ['Flatten terrain - %1 - %2',_rxID,_args];
			_args call QS_fnc_terrainFlatten;
		};
	};
	if (_case isEqualTo 116) then {
		params ['','_entity'];
		_marker = _entity getVariable ['QS_deploy_marker',''];
		_text = _entity getVariable ['QS_deploy_markerText',''];
		_marker setMarkerText (format ['%1 [%2]',_text,_entity getVariable ['QS_deploy_tickets',0]]);
	};
	if (_case isEqualTo 117) then {
		params ['','_receiver','_dealer','_profileName'];
		if (diag_tickTime > (_receiver getVariable ['QS_ui_ticketResupply',-1])) then {
			_receiver setVariable ['QS_ui_ticketResupply',diag_tickTime + 1,FALSE];
			_tickets = _dealer getVariable ['QS_medicalVehicle_reviveTickets',0];
			_receiverTickets = _receiver getVariable ['QS_deploy_tickets',0];
			_dealer setVariable ['QS_vehicle_isSuppliedFOB',TRUE,TRUE];
			_receiver setVariable ['QS_deploy_tickets',_receiverTickets + _tickets,TRUE];
			[
				'systemChat',
				(format [
					localize 'STR_QS_Chat_166',
					_profileName,
					_receiver getVariable ['QS_ST_customDN',(getText ((configOf _receiver) >> 'displayName'))],
					_dealer getVariable ['QS_ST_customDN',(getText ((configOf _dealer) >> 'displayName'))],
					mapGridPosition _receiver
				])
			] remoteExec ['QS_fnc_remoteExecCmd',-2,FALSE];
			_marker = _receiver getVariable ['QS_deploy_marker',''];
			_text = _receiver getVariable ['QS_deploy_markerText',''];
			_marker setMarkerText (format ['%1 [%2]',_text,_receiver getVariable ['QS_deploy_tickets',0]]);
		};
	};
	if (_case isEqualTo 118) then {
		params ['','_vehicle'];
		if (isDedicated) then {
			[_vehicle] call QS_fnc_createUGVTrailer;
		};
	};
	if (_case isEqualTo 119) then {
		params ['','_args'];
		_args spawn QS_fnc_supportRequestServer;
	};
};
if (_case < 130) exitWith {
// Recovery never assigns a role or resets equipment. Return only the current snapshot.
if (_case isEqualTo 127 && {isServer} && {_isRx} && {!_isRxJ}) then {
 private _unit = _this param [1,objNull,[objNull]];
 if (!isNull _unit && {isPlayer _unit} && {owner _unit isEqualTo _rxID}) then {
  if (diag_tickTime > (_unit getVariable ['QS_roleSyncAt',-1])) then {
   _unit setVariable ['QS_roleSyncAt',diag_tickTime + 5];
   private _state = _unit getVariable ['QS_roleState',[]];
   private _reason = ['sync','pilot_afk'] select ((_state param [3,-1]) isEqualTo (_unit getVariable ['QS_pilotAfkRevision',-2]));
   [16,_state,_reason] remoteExec ['QS_fnc_remoteExec',_unit,FALSE];
  };
 };
};

	if (_case isEqualTo 120) then {
		if (isDedicated) then {
			params ['','_mode','_args'];
			[_mode,_args] call QS_fnc_logisticsPackVehicle;
		};
	};
	/*/ Role queue client event /*/
	if (_case isEqualTo 121) then {
		if (hasInterface && {_isRx} && {!_isRxJ} && {_rxID isEqualTo 2}) then {
            if (count _this != 5) exitWith {};
            _this params ['','_payload','_target','_uid','_session'];
            if (!(_payload isEqualType []) || {count _payload < 2} || {_target isNotEqualTo player} || {_uid isNotEqualTo getPlayerUID player} || {_session isNotEqualTo (localNamespace getVariable ['QS_loginSession',-1])}) exitWith {};
            _this = _payload;
			if ((_this # 1) isEqualTo 'ASSIGNED') then {['CLIENT_SYNC',_this param [5,[]],'queue'] call QS_fnc_roles;};
			private _event = _this # 1;
			if (_event isEqualTo 'HINT') then {
				['CLIENT_QUEUE_EVENT','HINT','',WEST,(_this # 2)] call (missionNamespace getVariable 'QS_fnc_roles');
			} else {
				['CLIENT_QUEUE_EVENT',_event,(_this param [2,'']),(_this param [3,WEST]),'',(_this param [4,90]),(_this param [5,[]])] call (missionNamespace getVariable 'QS_fnc_roles');
			};
		};
	};
	/*/ Role queue response /*/
	if (_case isEqualTo 122) then {
		params ['','_response','_uid','_side','_role','_unit','_clientOwner'];
		if (isServer && {(_clientOwner isEqualTo _rxID)} && {(owner _unit) isEqualTo _rxID}) then {
			['QUEUE_RESPONSE',_response,_uid,_side,_role,_unit] call (missionNamespace getVariable 'QS_fnc_roles');
		};
	};
	/*/ Player Profile request /*/
	if (_case isEqualTo 123) then {
		if (isServer && {_isRx} && {!_isRxJ}) then {
			params ['',['_target',objNull,[objNull,'']],['_searchID',-1,[0]]];
			[_target,_rxID,_searchID] call TGC_fnc_requestPlayerProfile;
		};
	};
	/*/ Player Profile search results /*/
	if (_case isEqualTo 128 && {hasInterface} && {_isRx} && {!_isRxJ} && {_rxID isEqualTo 2}) then {
		params ['','_searchID','_profiles','_message'];
		['results',_searchID,_profiles,_message] call TGC_fnc_playerProfileSearch;
	};
	/*/ Player Profile response /*/
	if (_case isEqualTo 124) then {
		if (hasInterface && {_isRx} && {_rxID isEqualTo 2}) then {
			params ['','_args'];
			_args call TGC_fnc_receivePlayerProfile;
		};
	};
	/*/ Init player client response /*/
	if (_case isEqualTo 125) then {
		if (hasInterface && {_isRx} && {_rxID isEqualTo 2}) then {
			params ['','_args'];
			_args params ['_atClientMisc','_supporterLevel','_loginVal','_notifyWhitelist','_unit','_session'];
			if (_unit isNotEqualTo player || {(localNamespace getVariable ['QS_loginSession',-1]) isEqualTo _session}) exitWith {};
			localNamespace setVariable ['QS_loginSession',_session];
			missionNamespace setVariable ['QS_atClientMisc',_atClientMisc,FALSE];
			player setVariable ['QS_ClientSupporterLevel',_supporterLevel,FALSE];
			player setVariable ['QS_5551212',_loginVal,FALSE];
			0 spawn (missionNamespace getVariable 'QS_fnc_initPlayerLocal');
			if (_notifyWhitelist) then {
				0 spawn (missionNamespace getVariable 'QS_fnc_leaderboardNotifyWhitelist');
			};
		};
	};
	/*/ Restart a pending role offer after death/respawn /*/
	if (_case isEqualTo 126) then {
		params ['','_event','_uid','_unit','_clientOwner'];
		if (
			isServer &&
			{(_clientOwner isEqualTo _rxID)} &&
			{((getPlayerUID _unit) isEqualTo _uid)} &&
			{((owner _unit) isEqualTo _rxID)}
		) then {
			['QUEUE_REISSUE',_event,_uid] call (missionNamespace getVariable 'QS_fnc_roles');
		};
	};
};
