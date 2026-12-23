class CfgPatches
{
	class macp_core
	{
		units[] = {"macp_campaignManager", "macp_restrictPersonalVault", "macp_restrictPersonalGarage", "macp_restrictSharedGarage", "macp_sharedCampaignVault"};
		weapons[] = {};
		requiredVersion = 0.1;
		requiredAddons[] = {"A3_3DEN", "3DEN", "A3_Data_F_Decade_Loadorder", "cba_main", "cba_settings", "cba_xeh", "ace_common", "ace_interact_menu", "ace_arsenal", "ace_medical"};
	};
};

#include "\a3\3DEN\UI\macros.inc"
#include "\a3\ui_f\hpp\definecommongrids.inc"
#include "customDefines.hpp"

#include "vehicles.hpp"
#include "functions.hpp"
#include "GUI.hpp"
#include "tools.hpp"
#include "attributes.hpp"


class Extended_PreInit_EventHandlers {
  class macp_settings_pre_init_event {
    init = "call compile preprocessFileLineNumbers 'macp_core\XEH_preInit.sqf'";
  };
};
