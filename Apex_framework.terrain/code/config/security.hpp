/*/
File: security.hpp
Author:

	Quiksilver

Last Modified:

	25/10/2022 A3 2.10 by Quiksilver

Description:

	CfgDisabledCommands
	CfgRemoteExec
_____________________________________________________________/*/

class CfgDisabledCommands {
    class CREATEUNIT
    {
        class SYNTAX1
        {
            targets[] = {0,0,0};
            args[] = {{"STRING"},{"ARRAY"}};
        };

        class SYNTAX2
        {
            targets[] = {1,1,1};
            args[] = {{"GROUP"},{"ARRAY"}};
        };
    };


	/*/ Required for Zeus map markers.    RE-ENABLE THIS SECTION TO STRENGTHEN ANTICHEAT SECURITY. DISABLED FOR ZEUS MARKER FUNCTIONALITY.
    class SETMARKERTEXT
    {
        class SYNTAX1
        {
            targets[] = {1,0,0};
            args[] = {{"STRING"},{"STRING"}};
        };
    };
	/*/


    class ADDMPEVENTHANDLER
    {
        class SYNTAX1
        {
            targets[] = {1,0,0};
            args[] = {{"OBJECT"},{"ARRAY"}};
        };
    };


	/*/ Enabling this will cause some issues with vanilla UAV logic
    class SETWAYPOINTSTATEMENTS
    {
        class SYNTAX1
        {
            targets[] = {1,0,1};
            args[] = {{"ARRAY"},{"ARRAY"}};
        };
    };
	/*/


    class PUBLICVARIABLE
    {
        class SYNTAX1
        {
            targets[] = {1,1,1}; // will break mods, don't restrict this
            args[] = {{},{"STRING"}};
        };
    };
    class ONMAPSINGLECLICK
    {
        class SYNTAX1
        {
            targets[] = {0,0,0};
            args[] = {{"ANY"},{"STRING","CODE"}};
        };

        class SYNTAX2
        {
            targets[] = {0,0,0};
            args[] = {{},{"STRING","CODE"}};
        };
    };
    class ALLVARIABLES
    {
        class SYNTAX1
        {
            targets[] = {1,1,1};
            args[] = {{},{"CONTROL"}};
        };

        class SYNTAX2
        {
            targets[] = {1,1,1};
            args[] = {{},{"TEAM_MEMBER"}};
        };

        class SYNTAX3
        {
            targets[] = {0,0,0};
            args[] = {{},{"NAMESPACE"}};
        };

        class SYNTAX4
        {
            targets[] = {1,1,1};
            args[] = {{},{"OBJECT"}};
        };

        class SYNTAX5
        {
            targets[] = {1,1,1};
            args[] = {{},{"GROUP"}};
        };

        class SYNTAX6
        {
            targets[] = {1,1,1};
            args[] = {{},{"TASK"}};
        };

        class SYNTAX7
        {
            targets[] = {1,1,1};
            args[] = {{},{"LOCATION"}};
        };
    };
    class HINT
    {
        class SYNTAX1
        {
            targets[] = {0,0,0};
            args[] = {{},{"STRING","TEXT"}};
        };
    };
    class HINTSILENT
    {
        class SYNTAX1
        {
            targets[] = {0,0,0};
            args[] = {{},{"STRING","TEXT"}};
        };
    };
    class ONEACHFRAME
    {
        class SYNTAX1
        {
            targets[] = {0,0,0};
            args[] = {{},{"STRING","CODE"}};
        };
    };

};
class CfgRemoteExec {
	class Commands {
		mode = 1;
		class lock {};          // required for zeus
		class playActionNow {}; // mod compatibility
		class reveal {};        // mod compatibility
		class say3D {};         // mod compatibility
		class setFuel {};       // required for zeus
		class setRandomLip {};  // mod compatibility
        class disablecollisionwith {allowedTargets = 0;};
        class enablecollisionwith {allowedTargets = 0;};
        class switchmove {};
	};
	class Functions {
		mode = 1;
		jip = 0;
		allowedTargets = 0;
		class AUR_Enable_Rappelling_Animation_Global {allowedTargets = 2;};
		class AUR_Hide_Object_Global {allowedTargets = 2;};
		class AUR_Hint {allowedTargets = 1;};
		class AUR_Play_Rappelling_Sounds_Global {allowedTargets = 2;};
		class ASL_Hide_Object_Global {allowedTargets = 2;};
		class ASL_Pickup_Ropes {};
		class ASL_Deploy_Ropes_Index {};
		class ASL_Rope_Set_Mass {};
		class ASL_Extend_Ropes {};
		class ASL_Shorten_Ropes {};
		class ASL_Release_Cargo {};
		class ASL_Retract_Ropes {};
		class ASL_Deploy_Ropes {};
		class ASL_Hint {allowedTargets = 1;};
		class ASL_Attach_Ropes {};
		class ASL_Drop_Ropes {};
		class BIS_fnc_callScriptedEventHandler {};
		class BIS_fnc_curatorRespawn {};
		class QS_fnc_taskSyncRequest {allowedTargets = 2;};
        class QS_fnc_taskSyncClient {allowedTargets = 1; jip = 1;};
        class BIS_fnc_deleteTask {jip = 1;};
		class BIS_fnc_dynamicGroups {};
		class BIS_fnc_effectKilled {};
		class BIS_fnc_effectKilledSecondaries {};
		class BIS_fnc_effectKilledAirDestruction {};
		class BIS_fnc_effectKilledAirDestructionStage2 {};
		class BIS_fnc_error {};
        class BIS_fnc_fire {};      // Required for T100X Futura tank
		class BIS_fnc_initIntelObject {jip = 1;};
		class BIS_fnc_objectVar {};
		class BIS_fnc_playSound {allowedTargets = 1;};
		class BIS_fnc_sayMessage {allowedTargets = 1;};
		class BIS_fnc_setCustomSoundController {jip = 1;}; // Vanilla siren actions use a per-vehicle JIP ID.
		class BIS_fnc_setDate {};	// zeus (risky)
		class BIS_fnc_setIdentity {};
		class BIS_fnc_setTask {jip = 1;};
		class BIS_fnc_setTaskLocal {jip = 1;};
		class BIS_fnc_sharedObjectives {};
		class BIS_fnc_showNotification {allowedTargets = 1;};
		class QS_fnc_vehicleDespawnReport {allowedTargets = 2; jip = 0;};
		class QS_fnc_remoteExec {allowedTargets = 0;};
		class QS_fnc_defendAssault {allowedTargets = 0; jip = 0;};
		class QS_fnc_aoDamageProtection {allowedTargets = 0; jip = 1;};
		class QS_fnc_idapHouseProtection {allowedTargets = 0; jip = 1;};
		class QS_fnc_aoDamageArrival {allowedTargets = 2; jip = 0;};
		class QS_fnc_aoDamageReleaseAck {allowedTargets = 2; jip = 0;};
		class QS_fnc_engineerServiceOwner {allowedTargets = 0; jip = 0;};
		class QS_fnc_engineerServiceServer {allowedTargets = 2; jip = 0;};
		class QS_fnc_engineerServiceResponse {allowedTargets = 1; jip = 0;};
		class QS_fnc_remoteExecCmd {allowedTargets = 0;};
        class QS_fnc_vehicleAccessServer {allowedTargets = 2;};
        class QS_fnc_vehicleAccessApply {allowedTargets = 0; jip = 1;};
        class QS_fnc_vehicleAccessBoard {allowedTargets = 1;};
		class QS_fnc_finishCargoChildUnload {allowedTargets = 0;};
		class QS_fnc_finishCargoParentUnload {allowedTargets = 0;};
		class QS_fnc_cargoMove {allowedTargets = 0; jip = 0;};
		class QS_fnc_clientApplyEntityState {allowedTargets = 1; jip = 0;};
		class QS_fnc_clientMenuDonatorSkins {allowedTargets = 1;};
		class QS_fnc_clientMenuPrivateChannels {allowedTargets = 1;};
		class QS_fnc_clientMenuPMC {allowedTargets = 1;};
		class QS_fnc_clientModKickWarning {allowedTargets = 1; jip = 0;};
		class QS_fnc_clientSetTeamFeature {allowedTargets = 1; jip = 1;};
		class QS_fnc_clientTrackProjectile {allowedTargets = 1;};
		class QS_fnc_clientReceiveAircraftProjectile {allowedTargets = 1; jip = 0;};
		class QS_fnc_serverAIIntelDelta {allowedTargets = 2;};
		class QS_fnc_serverGetDonatorSkins {allowedTargets = 2;};
		class QS_fnc_serverRecordCosmeticUsage {allowedTargets = 2; jip = 0;};
		class QS_fnc_serverPrivateChannels {allowedTargets = 2;};
		class QS_fnc_serverPMC {allowedTargets = 2;};
		class QS_fnc_serverSetEntityFeatureType {allowedTargets = 2; jip = 0;};
		class QS_fnc_serverTrackAircraftProjectile {allowedTargets = 2; jip = 0;};
		class QS_fnc_serverSetPlayerFace {allowedTargets = 2; jip = 0;};
		class QS_fnc_serverSetTeamFeature {allowedTargets = 2;};
		class QS_fnc_serverValidateClientMods {allowedTargets = 2; jip = 0;};
		class QS_fnc_simpleFloataryAddActions {allowedTargets = 1;};
		class QS_fnc_spawnMenuJoinAI {allowedTargets = 0;};
		class QS_fnc_updateVehicleUnloadPolicy {allowedTargets = 0;};
		class TGC_fnc_addCuratorAddons {allowedTargets = 2;};
		class TGC_fnc_dbWhitelistRequest {allowedTargets = 2; jip = 0;};
		class TGC_fnc_dbWhitelistClientUpdate {allowedTargets = 1; jip = 0;};
        class TGC_fnc_damageMissileSync {allowedTargets = 0; jip = 0;};
		class TGC_fnc_forceRiflemanRole {allowedTargets = 2; jip = 0;};
		class TGC_fnc_forceSideMission {allowedTargets = 2;};
		class TGC_fnc_manageMainAO {allowedTargets = 2;};
		class TGC_fnc_manageSideMissions {allowedTargets = 2;};
		class TGC_fnc_lockDroneByUID {};
		class TGC_fnc_setChannelMasks {};
		class TGC_fnc_setFriendlyName {};
		class genix_fnc_menuloadoutreceive {};
        class hatg_fnc_cooldown {allowedTargets = 0;};
        class qs_fnc_spawnmenuserverspawn {allowedTargets = 0;jip = 1;};
        class BIS_fnc_debugConsoleExec { allowedTargets = 0; };
	};
};
