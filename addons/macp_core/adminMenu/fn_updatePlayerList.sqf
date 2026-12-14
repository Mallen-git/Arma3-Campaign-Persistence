/*
	Author: Mallen

	Description:
		Updates the player list based on filter and search term

	Parameter(s):
		0: DISPLAY - The display used for the admin menu

	Returns:
		None

	Examples:
		[_display] call macp_core_fnc_updatePlayerList;
*/
params [["_display", displayNull, [displayNull]]];

//no display? how did we get here...
if (isNull _display) exitWith {};

private _filterCombo = _display displayCtrl 1021;
private _searchBar = _display displayCtrl 1020;
private _playerListBox = _display displayCtrl 1500;

//clear listbox and add default choice
lbClear _playerListBox;
private _lbAddFirst = _playerListBox lbAdd "No Selection";
_playerListBox lbSetData [_lbAddFirst, "NOSELECTION"];

//get search term, if not typed set to nothing for wildcard
private _searchTerm = toLower (ctrlText _searchBar);
if (_searchTerm isEqualTo "search...") then {_searchTerm = "";};

//for all player profiles
private _allPlayerProfiles = macp_currentCampaignDataClient get "players";
{
	private _uid = _x;
	private _name = _y get "lastUsedName";

	//check if name matches search term
	private _nameLower = toLower _name;
	if ((_nameLower find _searchTerm) isEqualTo -1) then {continue;};

	//add name to list box
	private _lbAdd = _playerListBox lbAdd (_name + " (" + _uid + ")");
	_playerListBox lbSetData [_lbAdd, _uid];
} forEach _allPlayerProfiles;

private _selectedFilter = lbCurSel _filterCombo;

//if filter is set to 0 we are looking at online players
if (_selectedFilter isEqualTo 0) then
{
	//get all online player UIDs
	private _validUIDs = [];
	{
		private _uid = getPlayerUID _x;
		_validUIDs pushBack _uid;
	} forEach allPlayers;

	//figure out what indexs to delete as those players are offline
	private _indToDelete = [];
	for [{ private _i = 1 }, { _i < (lbSize _playerListBox) }, { _i = _i + 1 }] do
	{
		private _data = _playerListBox lbData _i;
		if (not (_data in _validUIDs)) then
		{
			_indToDelete pushBack _i;
		};
	};

	//delete the not needed indexs
	{
		_playerListBox lbDelete _x;
	} forEachReversed _indToDelete
};

_playerListBox lbSetCurSel _lbAddFirst;
