class CfgFactionClasses
{
	class NO_CATEGORY;
	class macp_standardCategory: NO_CATEGORY
	{
		displayName = "MACP - Campaign Persistance";
	};
};

class CfgVehicles
{
	class Logic;
	class Module_F: Logic
	{
		class AttributesBase
		{
			class Default;
			class Edit;
			class EditCodeMulti5;
			class Combo;
			class Checkbox;
			class CheckboxNumber;
			class ModuleDescription;
			class Units;
		};

		class ModuleDescription
		{
			class AnyBrain;
		};
	};
	class macp_campaignManager : Module_F
	{
		author = "Mallen";
		category = "macp_standardCategory";
		displayName = "MACP - Campaign Manager";
		icon = "\A3\Ui_f\data\IGUI\Cfg\simpleTasks\types\box_ca.paa";
		scope = 2;
		scopeCurator = 1;

		function = "macp_core_fnc_serverInit";
		functionPriority = 1;
		isGlobal = 0;						// 0 for server only execution, 1 for global execution, 2 for persistent global execution
		isTriggerActivated = 0;				// 1 for module waiting until all synced triggers are activated
		isDisposable = 1;					// 1 if modules is to be disabled once it is activated (i.e. repeated trigger activation will not work)
		is3DEN = 0;							// 1 to run init function in Eden Editor as well

		class Attributes : AttributesBase
		{
			class ComboCampaignKey
			{
				control = "MACP_comboCampaignKey";
				property = "macp_campaignManager_campaignData";
				displayName = "Campaign Data";
				tooltip = "Key used tie campaign missions together";
				expression = "_this setVariable ['macp_campaignData',_value];";

			};
		};
	};
	class macp_restrictPersonalVault : Module_F
	{
		author = "Mallen";
		category = "macp_standardCategory";
		displayName = "MACP - Restrict Personal Vault";
		scope = 2;
		scopeCurator = 1;

		function = "macp_core_fnc_restrictPersonalVaultModule";
		functionPriority = 1;
		isGlobal = 2;						// 0 for server only execution, 1 for global execution, 2 for persistent global execution
		isTriggerActivated = 1;				// 1 for module waiting until all synced triggers are activated
		isDisposable = 1;					// 1 if modules is to be disabled once it is activated (i.e. repeated trigger activation will not work)
		is3DEN = 0;							// 1 to run init function in Eden Editor as well

		canSetArea = 1;						// Allows for setting the area values in the Attributes menu in 3DEN
		canSetAreaShape = 1;				// Allows for setting "Rectangle" or "Ellipse" in Attributes menu in 3DEN
		canSetAreaHeight = 1;				// Allows for setting height or Z value in Attributes menu in 3DEN
		class AttributeValues
		{
			// This section allows you to set the default values for the attributes menu in 3DEN
			size3[] = { 100, 100, 100 };		// 3D size (x-axis radius, y-axis radius, z-axis radius)
			isRectangle = 0;				// Sets if the default shape should be a rectangle or ellipse
		};
	};
	class macp_restrictPersonalGarage : Module_F
	{
		author = "Mallen";
		category = "macp_standardCategory";
		displayName = "MACP - Restrict Personal Garage";
		scope = 2;
		scopeCurator = 1;

		function = "macp_core_fnc_restrictPersonalGarageModule";
		functionPriority = 1;
		isGlobal = 2;						// 0 for server only execution, 1 for global execution, 2 for persistent global execution
		isTriggerActivated = 1;				// 1 for module waiting until all synced triggers are activated
		isDisposable = 1;					// 1 if modules is to be disabled once it is activated (i.e. repeated trigger activation will not work)
		is3DEN = 0;							// 1 to run init function in Eden Editor as well

		canSetArea = 1;						// Allows for setting the area values in the Attributes menu in 3DEN
		canSetAreaShape = 1;				// Allows for setting "Rectangle" or "Ellipse" in Attributes menu in 3DEN
		canSetAreaHeight = 1;				// Allows for setting height or Z value in Attributes menu in 3DEN
		class AttributeValues
		{
			// This section allows you to set the default values for the attributes menu in 3DEN
			size3[] = { 100, 100, 100 };		// 3D size (x-axis radius, y-axis radius, z-axis radius)
			isRectangle = 0;				// Sets if the default shape should be a rectangle or ellipse
		};
	};
	class macp_restrictSharedGarage : Module_F
	{
		author = "Mallen";
		category = "macp_standardCategory";
		displayName = "MACP - Restrict Shared Garage";
		scope = 2;
		scopeCurator = 1;

		function = "macp_core_fnc_restrictSharedGarageModule";
		functionPriority = 1;
		isGlobal = 2;						// 0 for server only execution, 1 for global execution, 2 for persistent global execution
		isTriggerActivated = 1;				// 1 for module waiting until all synced triggers are activated
		isDisposable = 1;					// 1 if modules is to be disabled once it is activated (i.e. repeated trigger activation will not work)
		is3DEN = 0;							// 1 to run init function in Eden Editor as well

		canSetArea = 1;						// Allows for setting the area values in the Attributes menu in 3DEN
		canSetAreaShape = 1;				// Allows for setting "Rectangle" or "Ellipse" in Attributes menu in 3DEN
		canSetAreaHeight = 1;				// Allows for setting height or Z value in Attributes menu in 3DEN
		class AttributeValues
		{
			// This section allows you to set the default values for the attributes menu in 3DEN
			size3[] = { 100, 100, 100 };		// 3D size (x-axis radius, y-axis radius, z-axis radius)
			isRectangle = 0;				// Sets if the default shape should be a rectangle or ellipse
		};
	};

	class B_Slingload_01_Cargo_F;
	class macp_sharedCampaignVault : B_Slingload_01_Cargo_F
	{
		displayName = "MACP - Shared Campaign Vault";
		author = "Mallen";
		ace_cargo_canLoad = 0;
		ace_cargo_hasCargo = 0;

		scope = 2;
		scopeCurator = 2;

		transportMaxBackpacks = 0;
		transportMaxMagazines = 1;
		transportMaxWeapons = 0;

		class EventHandlers { init = "params ['_entity'];_entity addEventHandler ['ContainerOpened', { params ['_container', '_unit']; if (_unit isNotEqualTo player) exitWith {}; [_container] call macp_core_fnc_clientWantsSharedVault;}];"; };

		class TransportBackpacks {};
		class TransportItems {};
		class TransportMagazines {};
		class TransportWeapons {};
	};

	class VirtualReammoBox_F;
	class macp_largeInventoryObject : VirtualReammoBox_F
	{
		displayName = "MACP - Large Inventory Object";
		author = "Mallen";
		model = "\A3\Supplies_F_Heli\Slingload\Slingload_01_Cargo_F.p3d";
		supplyRadius = 40;
		scope = 1;
	};
};
