class CfgFunctions
{
	class macp_core
	{
		class core
		{
			file = "macp_core\coreFunctions";
			class serverInit {};
			class clientInit {};
			class provideCurrentLoadout {};
			class applyLoadoutClient {};
			class setCurrentLoadout {};
			class provideDefaultLoadout {};
			class provideCurrentEngineerLevel {};
			class provideDefaultEngineerLevel {};
			class provideCurrentMedicalLevel {};
			class provideDefaultMedicalLevel {};
			class provideCurrentEODStatus {};
			class provideDefaultEODStatus {};
			class provideCurrentMedicalStatus {};
			class provideDefaultMedicalStatus {};
			class provideCurrentRationValues {};
			class provideDefaultRationValues {};
			class saveAllKits {};
			class saveToPreviousInventorys {};
			class saveToCurrentInventory {};
			class createPlayerProfile {};
			class sendUpdatedData {};
			class recieveUpdatedData {};
		};
		class codeHelpers
		{
			file = "macp_core\codeHelpers";
			class investigateHashmap {};
			class validateHashmap {};
			class validateStringInput {};
			class validUIDArray {};
			class canSaveCampaignData {};
			class recordDataChange {};
		};
		class personalVault
		{
			file = "macp_core\personalVaultFunctions";
			class initPersonalVault {};
			class savePersonalVault {};
			class closePersonalVault {};
			class clientToldToOpenPersonalVault {};
			class accessPersonalVault {};
		};
		class sharedVault
		{
			file = "macp_core\sharedVaultFunctions";
			class initSharedVault {};
			class saveSharedVault {};
			class clientWantsSharedVault {};
			class serverBeenAskedForSharedVault {};
		};
		class eden
		{
			file = "macp_core\edenFunctions";
			class openCampaignManager {};
			class createPreviewCam {};
			class destroyPreviewCam {};
			class updateFileBrowser {};
			class updateFilePath {};
			class buttonDeletePressed {};
			class buttonEditPressed {};
			class buttonNewPressed {};
			class buttonExportPressed {};
			class buttonImportPressed {};
			class buttonImportActualPressed {};
			class restrictPersonalVaultModule {};
			class restrictPersonalGarageModule {};
			class restrictSharedGarageModule {};
			class updateModuleAttributes {};
			class newCustomValue {};
			class propagateCustomValue {};
		};
		class adminMenu
		{
			file = "macp_core\adminMenu";
			class openAdminMenu {};
			class showAdminMenu {};
			class hideAdminMenu {};
			class buttonRestoreInvPressed {};
			class buttonOpenVaultPressed {};
			class buttonOpenGaragePressed {};
			class buttonOpenSharedGaragePressed {};
			class buttonEditCustomValuePressed {};
			class buttonSaveAndSyncPressed {};
			class updatePlayerList {};
			class updatePrevInvList {};
			class updateCustomValuesList {};
		};
		class versionUpgrading
		{
			file = "macp_core\versionUpgrading";
			class checkAndUpgradeSave {};
			class upgrade101To130 {};
			class upgrade130To140 {};
			class upgrade140To150 {};
		};
		class customValues
		{
			file = "macp_core\customValues";
			class initCustomValues {};
			class receiveCustomValues {};
			class modifyCustomValue {};
			class transferCustomValue {};
			class openCustomGivingMenu {};
		};
		class garage
		{
			file = "macp_core\garageFunctions";
			class isInGarageArea {};
			class serializeInventory {};
			class deserializeInventory {};
			class serializeVehicle {};
			class spawnVehicleFromData {};
			class canStoreVehicle {};
			class storeVehicleClient {};
			class storeVehicleServer {};
			class requestGarageData {};
			class receiveGarageData {};
			class notifyGarageViewers {};
			class unregisterGarageViewer {};
			class openGarageGUI {};
			class updateGarageList {};
			class updateGarageDetails {};
			class garagePreviewCreate {};
			class garagePreviewUpdate {};
			class garagePreviewDestroy {};
			class startGhostPlacement {};
			class updateGhostPlacement {};
			class endGhostPlacement {};
			class retrieveVehicleServer {};
			class deleteGarageVehicleServer {};
			class transferGarageVehicleServer {};
		};
	};
};
