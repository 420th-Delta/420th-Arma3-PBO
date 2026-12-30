// Called on the pilot's client at seat activation or a native Eject exit.
params ['_pilot','_plane'];
if (
	(_pilot isNotEqualTo player) ||
	{!local _pilot} ||
	{!alive _pilot} ||
	{!(_plane isKindOf 'Plane')} ||
	{(_pilot getVariable ['QS_unit_role','']) isNotEqualTo 'pilot_plane'}
) exitWith {};

// The seat action and GetOutMan can report the same ejection.
if (diag_tickTime < (_pilot getVariable ['QS_ejectProtectedUntil',-1])) exitWith {};
private _until = diag_tickTime + 5;
_pilot setVariable ['QS_ejectProtectedUntil',_until,FALSE];
if (isDamageAllowed _pilot) then {
	_pilot allowDamage FALSE;
	_pilot setVariable ['QS_ejectRestoreDamage',TRUE,FALSE];
};

// BIS can temporarily own damage protection during a scripted seat transfer.
// Only restore damage if we disabled it ourselves.
addMissionEventHandler ['EachFrame',{
	_thisArgs params ['_pilot','_until'];
	if (!alive _pilot || {!local _pilot} || {(_pilot getVariable ['QS_ejectProtectedUntil',-1]) isNotEqualTo _until}) exitWith {
		removeMissionEventHandler [_thisEvent,_thisEventHandler];
	};
	if (diag_tickTime >= _until) exitWith {
		removeMissionEventHandler [_thisEvent,_thisEventHandler];
		_pilot setVariable ['QS_ejectProtectedUntil',nil,FALSE];
		if ((_pilot getVariable ['QS_ejectRestoreDamage',FALSE]) && {lifeState _pilot in ['HEALTHY','INJURED']}) then {
			_pilot allowDamage TRUE;
		};
		_pilot setVariable ['QS_ejectRestoreDamage',nil,FALSE];
	};
	if (isDamageAllowed _pilot) then {
		_pilot allowDamage FALSE;
		_pilot setVariable ['QS_ejectRestoreDamage',TRUE,FALSE];
	};
},[_pilot,_until]];
