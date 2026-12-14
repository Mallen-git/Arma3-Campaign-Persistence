/*
	Author: Mallen

	Description:
		creates actions from the list provided for custom values

	Parameter(s):
		0: ARRAY - a list of all actions to be created

	Returns:
		None

	Examples:
		[_actionsToCreate] call macp_core_fnc_receiveCustomValues;
*/
params [["_actionsToCreate", [], [[]]]];

//only on client
if (not hasInterface) exitWith {diag_log (text "MACP - ERROR: macp_core_fnc_receiveCustomValues ran on server, not client")};

//if no actions just leave
if (_actionsToCreate isEqualTo []) exitWith {};

//used to link folder hashmap names to their action names
private _folderLookup = createHashMap;

{
	_x params ["_displayName", "_actionType", "_params"];

	if (_actionType isEqualTo "FOLDER") then
	{
		//folder
		_params params ["_actionName", "_transferable"];
		//set folder lookup entry for any values
		_folderLookup set [_displayName, ["ACE_SelfActions", _actionName]];

		//create empty action to act as a fodler for further actions
		private _action = [_actionName, _displayName, "", {true;}, {true;}] call ace_interact_menu_fnc_createAction;
		[player, 1, ["ACE_SelfActions"], _action] call ace_interact_menu_fnc_addActionToObject;
	} else {
		_params params ["_actionName", "_visible", "_transferable", "_displayFormatChecker", "_parentFolder", "_value"];
		//get action parent, if none put it in root
		_parentFolder = _folderLookup getOrDefault [_parentFolder, ["ACE_SelfActions"]];

		//if not visible lets exit this action
		if (not _visible) then {continue;};

		private _action = [_actionName, "?", "", {true;}, {true;}, {}, [_displayName, _displayFormatChecker], [0,0,0], 2, [false,false,false,false,false],{
			params ["_target", "_player", "_params", "_actionData"];
			_params params ["_displayName", "_displayFormatChecker"];

			//get current value as of clients knowledge
			private _value = macp_currentCampaignDataClient get "players" get (getPlayerUID player) get "customValues" get _displayName get "value";
			//this should be updated in tandem to server knowledge from anyone modifying the data, recieveing the data in the function is simply too network intensive

			private _actualDisplayName = _displayName + ": " + (format [_displayFormatChecker, _value]);

			// Modify the action - index 1 is the display name, 2 is the icon...
			_actionData set [1, _actualDisplayName];
		}] call ace_interact_menu_fnc_createAction;
		[player, 1, _parentFolder, _action] call ace_interact_menu_fnc_addActionToObject;
	};
} forEach _actionsToCreate;

//start PFH to add transferring values to player bodies as they arrive
[{
	private _actionsToCreate = _this select 0;

	{
		private _externalPlayer = _x;

		if (_externalPlayer isEqualTo player) then {continue;};

		private _actionsCreated = _externalPlayer getVariable ["macp_customValueActionsCreated", false];
		if (_actionsCreated) then {continue;};

		private _folderLookup = createHashMap;

		{
			_x params ["_displayName", "_actionType", "_params"];

			if (_actionType isEqualTo "FOLDER") then
			{
				//folder
				_params params ["_actionName", "_transferable"];

				if (not _transferable) then {continue;};

				//set folder lookup entry for any values
				_folderLookup set [_displayName, ["ACE_MainActions", _actionName]];

				//create empty action to act as a fodler for further actions
				private _action = [_actionName, _displayName, "", {true;}, {alive _target;}] call ace_interact_menu_fnc_createAction;
				[_externalPlayer, 0, ["ACE_MainActions"], _action] call ace_interact_menu_fnc_addActionToObject;
			} else {
				_params params ["_actionName", "_visible", "_transferable", "_displayFormatChecker", "_parentFolder", "_value"];
				//get action parent, if none put it in root
				_parentFolder = _folderLookup getOrDefault [_parentFolder, ["ACE_MainActions"]];

				//if not visible lets exit this action
				if (not _visible) then {continue;};

				if (not _transferable) then {continue;};

				private _action = [_actionName, _displayName, "", {true;}, {alive _target;}] call ace_interact_menu_fnc_createAction;
				[_externalPlayer, 0, _parentFolder, _action] call ace_interact_menu_fnc_addActionToObject;

				_parentFolder = _parentFolder + [_actionName];

				_action = [("give_" + _actionName), "Give " + (name _externalPlayer) + " custom amount...", "",
					{
						params ["_target", "_player", "_params"];
						[_target, _params] call macp_core_fnc_openCustomGivingMenu;
					}, {
						params ["_target", "_player", "_params"];
						alive _target;
					}, {}, _displayName] call ace_interact_menu_fnc_createAction;
				[_externalPlayer, 0, _parentFolder, _action] call ace_interact_menu_fnc_addActionToObject;

			};
		} forEach _actionsToCreate;

		_externalPlayer setVariable ["macp_customValueActionsCreated", true];
	} forEach allPlayers;

}, 10, _actionsToCreate] call CBA_fnc_addPerFrameHandler;
