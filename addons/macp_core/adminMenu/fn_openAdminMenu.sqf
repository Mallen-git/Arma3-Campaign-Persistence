/*
	Author: Mallen

	Description:
		opens the admin menu

	Parameter(s):
		None

	Returns:
		None

	Examples:
		call macp_core_fnc_openAdminMenu;
*/

//close map so were back on the main display
if (visibleMap) then {openMap false;};

//open menu as dialog to force controls on it
private _display = createDialog ["macp_adminMenu", true];

//refresh admin menu lists whenever updated campaign data arrives from server
private _ehID = ["macp_recievedUpdatedData", {
	_thisArgs params ["_display"];
	if (isNull _display) exitWith {};

	private _playerListBox = _display displayCtrl 1500;
	private _selectedUID = "";
	if ((lbCurSel _playerListBox) isNotEqualTo -1) then
	{
		_selectedUID = _playerListBox lbData (lbCurSel _playerListBox);
	};

	[_display] call macp_core_fnc_updatePlayerList;

	//restore previously selected player if still in data
	if ((_selectedUID isNotEqualTo "") and (_selectedUID isNotEqualTo "NOSELECTION")) then
	{
		for "_i" from 0 to ((lbSize _playerListBox) - 1) do
		{
			if ((_playerListBox lbData _i) isEqualTo _selectedUID) exitWith
			{
				_playerListBox lbSetCurSel _i;
			};
		};
	};

	[_display] call macp_core_fnc_updatePrevInvList;
	[_display] call macp_core_fnc_updateCustomValuesList;
}, [_display]] call CBA_fnc_addEventHandlerArgs;

//add EH to clean up after display is gone
_display setVariable ["macp_updatedDataEH", _ehID];
_display displayAddEventHandler ["Unload", {
	params ["_display"];
	private _ehID = _display getVariable ["macp_updatedDataEH", -1];
	if (_ehID isNotEqualTo -1) then
	{
		["macp_recievedUpdatedData", _ehID] call CBA_fnc_removeEventHandler;
	};
}];

//get updated campaign data from server
[getPlayerUID player, "SAVER", false] remoteExec ["macp_core_fnc_sendUpdatedData", 2];
