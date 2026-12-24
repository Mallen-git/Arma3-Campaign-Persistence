class RscEdit;
class RscText;
class RscTree;

// Eden base controls
class ctrlActivePictureKeepAspect;
class ctrlButton;
class ctrlButtonCancel;
class ctrlButtonClose;
class ctrlButtonCollapseAll;
class ctrlButtonExpandAll;
class ctrlButtonOK;
class ctrlButtonPictureKeepAspect;
class ctrlButtonSearch;
class ctrlButtonToolbar;
class ctrlCheckbox;
class ctrlCheckboxToolbar;
class ctrlCombo;
class ctrlControlsGroup;
class ctrlControlsGroupNoScrollbars;
class ctrlEdit;
class ctrlEditMulti;
class ctrlListbox;
class ctrlListNBox;
class ctrlMap;
class ctrlMenu;
class ctrlMenuStrip;
class ctrlProgress;
class ctrlShortcutButtonSteam;
class ctrlStatic;
class ctrlStaticBackground;
class ctrlStaticBackgroundDisable;
class ctrlStaticBackgroundDisableTiles;
class ctrlStaticFooter;
class ctrlStaticFrame;
class ctrlStaticMulti;
class ctrlStaticOverlay;
class ctrlStaticPicture;
class ctrlStaticPictureKeepAspect;
class ctrlStaticTitle;
class ctrlStructuredText;
class ctrlToolbox;
class ctrlToolboxPictureKeepAspect;
class ctrlTree;
class ctrlXSliderH;
class scrollbar;

class macp_campaignManagerToolDialog
{
	idd = -1;
	onUnload = "[] call macp_core_fnc_updateModuleAttributes;";
	class ControlsBackground
	{
		//Background controls

		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Header: ctrlStaticTitle
		{
			text = "MACP Campaign Editor";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs;
			w = WINDOW_W_WIDE * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + 2 * CTRL_DEFAULT_H;
			w = WINDOW_W_WIDE * GRID_W;
			h = WINDOW_HAbs - 4 * CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - 2 * GRID_H;
			w = WINDOW_W_WIDE * GRID_W;
			h = 7 * GRID_H;
		};
	};
	class Controls
	{
		//Controls

		class RscPicture_1200: ctrlStaticPicture
		{
			idc = 1200;
			//text = "#(argb,512,512,1)r2t(macprttforunit,1.0)";
			text = "#(rgb,8,8,3)color(1,0,0,0)";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 0.3 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + 2 * CTRL_DEFAULT_H;
			w = 0.7 * WINDOW_W_WIDE * GRID_W;
			h = WINDOW_HAbs - 7 * CTRL_DEFAULT_H;
			onLoad = "[] call macp_core_fnc_createPreviewCam;";
			onDestroy  = "[] call macp_core_fnc_destroyPreviewCam;";
		};
		class DataViewer: ctrlStaticMulti
		{
			idc = 1003;
			text = "";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 0.3 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + 2 * CTRL_DEFAULT_H;
			w = 0.7 * WINDOW_W_WIDE * GRID_W;
			h = WINDOW_HAbs - 7 * CTRL_DEFAULT_H;
			colorBackground[] = {0,0,0,1};
		};
		class FolderPath: ctrlStatic
		{
			idc = 1002;
			text = "    Home >> ";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 5 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = WINDOW_W_WIDE * GRID_W - 5 * GRID_W;
			h = CTRL_DEFAULT_H;
			colorBackground[] = {0,0,0,1};
		};
		class BackButton: ctrlButton
		{
			idc = 2400;
			text = "<<"; //--- ToDo: Localize;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 5 * GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; private _filePath = _display getVariable ['macp_filePath', []]; if (_filePath isEqualTo []) exitWith {}; _filePath deleteAt [-1]; _display setVariable ['macp_filePath', _filePath]; [_display] call macp_core_fnc_updateFileBrowser;";
		};
		class FolderList: ctrlListbox
		{
			idc = 1500;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + 2 * CTRL_DEFAULT_H;
			w = 0.3 * WINDOW_W_WIDE * GRID_W;
			h = WINDOW_HAbs - 7 * CTRL_DEFAULT_H;
			onLBSelChanged = "params ['_control', '_lbCurSel']; private _data = ''; if (_lbCurSel isNotEqualTo -1) then {_data = _control lbText _lbCurSel;}; private _display = ctrlParent _control; [_display, _data] call macp_core_fnc_updateFilePath;";
			onLBDblClick = "params ['_control', '_selectedIndex']; private _data = ''; if (_selectedIndex isNotEqualTo -1) then {_data = _control lbData _selectedIndex;}; private _display = ctrlParent _control; private _filePath = _display getVariable ['macp_filePath', []]; _filePath pushBack _data; _display setVariable ['macp_filePath', _filePath]; [_display] call macp_core_fnc_updateFileBrowser;";
		};
		class Close: ctrlButtonClose
		{
			x = CENTER_X + 0.5 * WINDOW_W_WIDE * GRID_W - 26 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Delete: ctrlButton
		{
			idc = 2402;
			text = "Delete"; //--- ToDo: Localize;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 27 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonDeletePressed;";
		};
		class NewItem: ctrlButton
		{
			idc = 2403;
			text = "New"; //--- ToDo: Localize;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonNewPressed;";
		};
		class EditValue: ctrlButton
		{
			idc = 2404;
			text = "Edit"; //--- ToDo: Localize;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 53 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonEditPressed;";
		};
		class Import: ctrlButton
		{
			idc = 2405;
			text = "Import"; //--- ToDo: Localize;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 79 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonImportPressed;";
		};
		class Export: ctrlButton
		{
			idc = 2406;
			text = "Export"; //--- ToDo: Localize;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 105 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonExportPressed;";
		};
	};
};

class macp_campaignManagerSingleValuePopup
{
	idd = -1;
	class ControlsBackground
	{
		//Background controls

		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 53 * GRID_W;
			h = 21 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 5340;
			text = "MACP...";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 19 * GRID_H;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		//Controls

		class Text: ctrlStatic
		{
			idc = 5341;
			text = "Changing a Value";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 51 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Value: ctrlEdit
		{
			idc = 5342;
			x = CENTER_X - 0.5 * 52 * GRID_W;
			y = WINDOW_TOPAbs + 13 * GRID_H;
			w = 51 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 26) * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 52) * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_campaignManagerConfirmDelete
{
	idd = -1;
	class ControlsBackground
	{
		//Background controls

		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 53 * GRID_W;
			h = 21 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 5340;
			text = "MACP Confirm Delete";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 19 * GRID_H;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		//Controls

		class Text: ctrlStaticMulti
		{
			idc = 5341;
			text = "Are you sure you want to delete this?";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 51 * GRID_W;
			h = 2 * CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 26) * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			text = "Delete";
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 52) * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_campaignManagerImport
{
	idd = -1;
	class ControlsBackground
	{
		//Background controls

		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Header: ctrlStaticTitle
		{
			text = "MACP Import Campaign";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs;
			w = WINDOW_W_WIDE * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = WINDOW_W_WIDE * GRID_W;
			h = WINDOW_HAbs - 3 * CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - 2 * GRID_H;
			w = WINDOW_W_WIDE * GRID_W;
			h = 7 * GRID_H;
		};
	};
	class Controls
	{
		//Controls
		class TextInput: ctrlEditMulti
		{
			idc = 1006;
			text = "";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 2 * CTRL_DEFAULT_H + 2 * GRID_H;
			w = WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = WINDOW_HAbs - 29 * GRID_H;
		};
		class TextOutput: ctrlEdit
		{
			idc = 1007;
			text = "Tool output...";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + GRID_H;
			w = WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = CTRL_DEFAULT_H;
			canModify = 0;
		};
		class Import: ctrlButton
		{
			idc = 2487;
			text = "Import"; //--- ToDo: Localize;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonImportActualPressed;";
		};
		class Close: ctrlButtonClose
		{
			x = CENTER_X + 0.5 * WINDOW_W_WIDE * GRID_W - 26 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_adminMenu
{
	idd = -1;
	class ControlsBackground
	{
		//Background controls

		class Header: ctrlStaticTitle
		{
			text = "MACP Admin Menu";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs;
			w = WINDOW_W_WIDE * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = WINDOW_W_WIDE * GRID_W;
			h = WINDOW_HAbs - 3 * CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - 2 * GRID_H;
			w = WINDOW_W_WIDE * GRID_W;
			h = 7 * GRID_H;
		};
	};
	class Controls
	{
		//Controls

		class allOrOnline: ctrlCombo
		{
			idc = 1021;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + GRID_H;
			w = 0.25 * WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = CTRL_DEFAULT_H;
			onLBSelChanged = "params ['_control', '_lbCurSel', '_lbSelection']; private _display = ctrlParent _control; [_display] call macp_core_fnc_updatePlayerList;";
			class Items
			{
				class onlinePlayers
				{
					text = "Online Players";
					default = 1;
				};
				class allPlayers
				{
					text = "All Players";
				};
			};
		};
		class searchBar: ctrlEdit
		{
			idc = 1020;
			text = "Search...";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 2 * CTRL_DEFAULT_H + 2 * GRID_H;
			w = 0.5 * WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = CTRL_DEFAULT_H;
			onSetFocus = "params ['_control']; if ((ctrlText _control) isEqualTo 'Search...') then {_control ctrlSetText '';};";
			onKillFocus = "params ['_control']; if ((ctrlText _control) isEqualTo '') then {_control ctrlSetText 'Search...';};";
			onEditChanged = "params ['_control', '_newText']; private _display = ctrlParent _control; [_display] call macp_core_fnc_updatePlayerList;";
		};
		class playerListBox: ctrlListbox
		{
			idc = 1500;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 3 * CTRL_DEFAULT_H + 3 * GRID_H;
			w = 0.5 * WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = 0.5 * WINDOW_HAbs - 3 * CTRL_DEFAULT_H - 3 * GRID_H;
			onLBSelChanged = "params ['_control', '_lbCurSel', '_lbSelection']; private _display = ctrlParent _control; [_display] call macp_core_fnc_updatePrevInvList; [_display] call macp_core_fnc_updateCustomValuesList;";
			class Items
			{
				class noSelection
				{
					text = "No Selection";
					data = "NOSELECTION";
					default = 1;
				};
			};
		};
		class PrevInventoryTitle: ctrlStatic
		{
			text = "Previous Inventories:";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 0.5 * WINDOW_HAbs + GRID_H;
			w = 0.5 * WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class PrevInventorysListBox: ctrlListbox
		{
			idc = 1501;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 0.5 * WINDOW_HAbs + GRID_H + CTRL_DEFAULT_H;
			w = 0.5 * WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = 0.5 * WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 4 * GRID_H;
		};


		class CustomValuesTitle: ctrlStatic
		{
			text = "Custom Values:";
			x = CENTER_X;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + GRID_H;
			w = 0.5 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class CustomValuesListBox: ctrlListbox
		{
			idc = 1502;
			x = CENTER_X;
			y = WINDOW_TOPAbs + 2 * CTRL_DEFAULT_H + GRID_H;
			w = 0.5 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = 0.5 * WINDOW_HAbs - 2 * CTRL_DEFAULT_H - GRID_H;
		};
		class ButtonRestoreInventory: ctrlButton
		{
			text = "Restore Inventory";
			x = CENTER_X;
			y = WINDOW_TOPAbs + GRID_H + 0.5 * WINDOW_HAbs;
			w = 0.25 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonRestoreInvPressed;";
		};
		class ButtonOpenVault: ctrlButton
		{
			text = "Open Vault";
			x = CENTER_X + 0.25 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + GRID_H + 0.5 * WINDOW_HAbs;
			w = 0.25 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonOpenVaultPressed;";
		};
		class ButtonEditCustomValue: ctrlButton
		{
			text = "Edit Custom Value";
			x = CENTER_X + 0.25 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + 2 * GRID_H + CTRL_DEFAULT_H + 0.5 * WINDOW_HAbs;
			w = 0.25 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonEditCustomValuePressed;";
		};
		class EditCustomValueInput: ctrlEdit
		{
			idc = 1022;
			text = "New Value...";
			x = CENTER_X;
			y = WINDOW_TOPAbs + 2 * GRID_H + CTRL_DEFAULT_H + 0.5 * WINDOW_HAbs;
			w = 0.25 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
			onSetFocus = "params ['_control']; if ((ctrlText _control) isEqualTo 'New Value...') then {_control ctrlSetText '';};";
			onKillFocus = "params ['_control']; if ((ctrlText _control) isEqualTo '') then {_control ctrlSetText 'New Value...';};";
		};

		class ButtonOpenGarage: ctrlButton
		{
			text = "Open Personal Garage";
			x = CENTER_X;
			y = WINDOW_TOPAbs + 3 * GRID_H + 2 * CTRL_DEFAULT_H + 0.5 * WINDOW_HAbs;
			w = 0.25 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonOpenGaragePressed;";
		};
		class ButtonOpenSharedGarage: ctrlButton
		{
			text = "Open Shared Garage";
			x = CENTER_X + 0.25 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + 3 * GRID_H + 2 * CTRL_DEFAULT_H + 0.5 * WINDOW_HAbs;
			w = 0.25 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_buttonOpenSharedGaragePressed;";
		};

		class ButtonSaveAndSync: ctrlButton
		{
			text = "Manual Save & Sync";
			x = CENTER_X + 0.125 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H + 3 * CTRL_DEFAULT_H + 0.5 * WINDOW_HAbs;
			w = 0.25 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
			onButtonClick = "call macp_core_fnc_buttonSaveAndSyncPressed;";
		};


		class Close: ctrlButtonClose
		{
			x = CENTER_X + 0.5 * WINDOW_W_WIDE * GRID_W - 26 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_customGivingMenu
{
	idd = -1;
	class ControlsBackground
	{
		//Background controls

		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 53 * GRID_W;
			h = 26 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 5340;
			text = "MACP Give Custom Value";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 24 * GRID_H;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		//Controls

		class Text: ctrlStaticMulti
		{
			idc = 5341;
			text = "How much would you like to give?";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 51 * GRID_W;
			h = 2 * CTRL_DEFAULT_H;
		};
		class Value: ctrlEdit
		{
			idc = 5342;
			x = CENTER_X - 0.5 * 52 * GRID_W;
			y = WINDOW_TOPAbs + 17 * GRID_H;
			w = 51 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 26) * GRID_W;
			y = WINDOW_TOPAbs + 25 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			text = "Give";
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 52) * GRID_W;
			y = WINDOW_TOPAbs + 25 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_campaignManagerDropdownPopup
{
	idd = -1;
	class ControlsBackground
	{
		//Background controls

		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 53 * GRID_W;
			h = 20 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 5340;
			text = "MACP...";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 18 * GRID_H;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		//Controls

		class Text: ctrlStatic
		{
			idc = 5341;
			text = "Changing a Value";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 51 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Value: ctrlCombo
		{
			idc = 5342;
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 26) * GRID_W;
			y = WINDOW_TOPAbs + 12 * GRID_H;
			w = 51 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 26) * GRID_W;
			y = WINDOW_TOPAbs + 19 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 52) * GRID_W;
			y = WINDOW_TOPAbs + 19 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_campaignManagerConfirmPropagate
{
	idd = -1;
	class ControlsBackground
	{
		//Background controls

		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 53 * GRID_W;
			h = 21 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 5340;
			text = "MACP Propagate Changes";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 19 * GRID_H;
			w = 53 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		//Controls

		class Text: ctrlStaticMulti
		{
			idc = 5341;
			text = "Propagate this change to all player profiles?";
			x = CENTER_X - 0.5 * 53 * GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 51 * GRID_W;
			h = 2 * CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			text = "No";
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 26) * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			text = "Yes";
			x = CENTER_X - 0.5 * 53 * GRID_W + (53 - 52) * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_campaignManagerNewCustomValue
{
	idd = -1;
	class ControlsBackground
	{
		//Background controls

		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 70 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 70 * GRID_W;
			h = 62 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 5340;
			text = "MACP New Custom Value";
			x = CENTER_X - 0.5 * 70 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 70 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 70 * GRID_W;
			y = WINDOW_TOPAbs + 60 * GRID_H;
			w = 70 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		//Controls

		class TypeLabel: ctrlStatic
		{
			text = "Type:";
			x = CENTER_X - 0.5 * 70 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 24 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class TypeCombo: ctrlCombo
		{
			idc = 5341;
			x = CENTER_X - 0.5 * 70 * GRID_W + 26 * GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 42 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class NameLabel: ctrlStatic
		{
			text = "Name:";
			x = CENTER_X - 0.5 * 70 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 12 * GRID_H;
			w = 24 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class NameEdit: ctrlEdit
		{
			idc = 5342;
			x = CENTER_X - 0.5 * 70 * GRID_W + 26 * GRID_W;
			y = WINDOW_TOPAbs + 12 * GRID_H;
			w = 42 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class DisplayFormatLabel: ctrlStatic
		{
			idc = 5343;
			text = "Display Format:";
			x = CENTER_X - 0.5 * 70 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 18 * GRID_H;
			w = 24 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class DisplayFormatEdit: ctrlEdit
		{
			idc = 5344;
			text = "%1";
			x = CENTER_X - 0.5 * 70 * GRID_W + 26 * GRID_W;
			y = WINDOW_TOPAbs + 18 * GRID_H;
			w = 42 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class DefaultValueLabel: ctrlStatic
		{
			idc = 5345;
			text = "Default Value:";
			x = CENTER_X - 0.5 * 70 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 24 * GRID_H;
			w = 24 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class DefaultValueEdit: ctrlEdit
		{
			idc = 5346;
			text = "0";
			x = CENTER_X - 0.5 * 70 * GRID_W + 26 * GRID_W;
			y = WINDOW_TOPAbs + 24 * GRID_H;
			w = 42 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class ParentFolderLabel: ctrlStatic
		{
			idc = 5347;
			text = "Parent Folder:";
			x = CENTER_X - 0.5 * 70 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 30 * GRID_H;
			w = 24 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class ParentFolderCombo: ctrlCombo
		{
			idc = 5348;
			x = CENTER_X - 0.5 * 70 * GRID_W + 26 * GRID_W;
			y = WINDOW_TOPAbs + 30 * GRID_H;
			w = 42 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class VisibleLabel: ctrlStatic
		{
			idc = 5349;
			text = "Visible:";
			x = CENTER_X - 0.5 * 70 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 36 * GRID_H;
			w = 24 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class VisibleCheckbox: ctrlCheckbox
		{
			idc = 5350;
			x = CENTER_X - 0.5 * 70 * GRID_W + 26 * GRID_W;
			y = WINDOW_TOPAbs + 36 * GRID_H;
			w = CTRL_DEFAULT_H;
			h = CTRL_DEFAULT_H;
		};
		class TransferableLabel: ctrlStatic
		{
			idc = 5351;
			text = "Transferable:";
			x = CENTER_X - 0.5 * 70 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 42 * GRID_H;
			w = 24 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class TransferableCheckbox: ctrlCheckbox
		{
			idc = 5352;
			x = CENTER_X - 0.5 * 70 * GRID_W + 26 * GRID_W;
			y = WINDOW_TOPAbs + 42 * GRID_H;
			w = CTRL_DEFAULT_H;
			h = CTRL_DEFAULT_H;
		};
		class PropagateLabel: ctrlStaticMulti
		{
			idc = 5353;
			text = "Propagate to Players:";
			x = CENTER_X - 0.5 * 70 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 48 * GRID_H;
			w = 24 * GRID_W;
			h = 2 * CTRL_DEFAULT_H;
		};
		class PropagateCheckbox: ctrlCheckbox
		{
			idc = 5354;
			x = CENTER_X - 0.5 * 70 * GRID_W + 26 * GRID_W;
			y = WINDOW_TOPAbs + 48 * GRID_H;
			w = CTRL_DEFAULT_H;
			h = CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			x = CENTER_X - 0.5 * 70 * GRID_W + (70 - 26) * GRID_W;
			y = WINDOW_TOPAbs + 61 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			text = "Create";
			x = CENTER_X - 0.5 * 70 * GRID_W + (70 - 69) * GRID_W;
			y = WINDOW_TOPAbs + 61 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_garageDialog
{
	idd = 61000;
	class ControlsBackground
	{
		class Header: ctrlStaticTitle
		{
			idc = 6101;
			text = "MACP - Garage";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs;
			w = WINDOW_W_WIDE * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = WINDOW_W_WIDE * GRID_W;
			h = WINDOW_HAbs - 3 * CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - 2 * GRID_H;
			w = WINDOW_W_WIDE * GRID_W;
			h = 7 * GRID_H;
		};

		class PreviewBackground: ctrlStatic
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 0.34 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + GRID_H;
			w = 0.66 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = 0.50 * (WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 3 * GRID_H);
			colorBackground[] = {0.06, 0.06, 0.06, 0.95};
		};

		class DetailsBackground: ctrlStatic
		{
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 0.34 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + 2 * GRID_H + 0.50 * (WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 3 * GRID_H);
			w = 0.66 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = 0.50 * (WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 3 * GRID_H) - 2 * GRID_H;
			colorBackground[] = {0.08, 0.08, 0.08, 0.85};
		};
	};
	class Controls
	{
		class CategoryFilter: ctrlCombo
		{
			idc = 6102;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + GRID_H;
			w = 0.34 * WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = CTRL_DEFAULT_H;
			onLBSelChanged = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_updateGarageList;";
			class Items
			{
				class catAll { text = "All Vehicles"; data = "ALL"; default = 1; };
				class catCar { text = "Cars / Wheeled"; data = "CAR"; };
				class catArmor { text = "Armor / Tracked"; data = "TANK"; };
				class catHeli { text = "Helicopters"; data = "HELI"; };
				class catPlane { text = "Planes"; data = "PLANE"; };
				class catShip { text = "Naval / Ships"; data = "SHIP"; };
				class catStatic { text = "Static / Drones"; data = "STATIC"; };
			};
		};

		class SearchBar: ctrlEdit
		{
			idc = 6103;
			text = "Search...";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 2 * CTRL_DEFAULT_H + 2 * GRID_H;
			w = 0.34 * WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = CTRL_DEFAULT_H;
			onSetFocus = "params ['_control']; if ((ctrlText _control) isEqualTo 'Search...') then {_control ctrlSetText '';};";
			onKillFocus = "params ['_control']; if ((ctrlText _control) isEqualTo '') then {_control ctrlSetText 'Search...';};";
			onEditChanged = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_updateGarageList;";
		};

		class VehicleList: ctrlListbox
		{
			idc = 6104;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 3 * CTRL_DEFAULT_H + 3 * GRID_H;
			w = 0.34 * WINDOW_W_WIDE * GRID_W - 2 * GRID_W;
			h = WINDOW_HAbs - 6 * CTRL_DEFAULT_H - 6 * GRID_H;
			onLBSelChanged = "params ['_control']; private _display = ctrlParent _control; [_display] call macp_core_fnc_updateGarageDetails;";
		};

		class PreviewRTT: ctrlStaticPicture
		{
			idc = 6105;
			text = "#(rgb,8,8,3)color(0.06,0.06,0.06,1)";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 0.34 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + GRID_H;
			w = 0.66 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = 0.50 * (WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 3 * GRID_H);
		};

		class PreviewStatic: ctrlStaticPictureKeepAspect
		{
			idc = 6106;
			text = "";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 0.34 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + GRID_H;
			w = 0.66 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = 0.50 * (WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 3 * GRID_H);
		};

		class PreviewHint: ctrlStatic
		{
			idc = 6108;
			text = "";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 0.34 * WINDOW_W_WIDE * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + GRID_H + 0.50 * (WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 3 * GRID_H) - CTRL_DEFAULT_H;
			w = 0.66 * WINDOW_W_WIDE * GRID_W - GRID_W;
			h = CTRL_DEFAULT_H;
			colorBackground[] = {0, 0, 0, 0.55};
		};

		class DetailsGroup: ctrlControlsGroup
		{
			idc = 6109;
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 0.34 * WINDOW_W_WIDE * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H + 3 * GRID_H + 0.50 * (WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 3 * GRID_H);
			w = 0.66 * WINDOW_W_WIDE * GRID_W - 3 * GRID_W;
			h = 0.50 * (WINDOW_HAbs - 4 * CTRL_DEFAULT_H - 3 * GRID_H) - 4 * GRID_H;
			class Controls
			{
				class DetailsText: ctrlStructuredText
				{
					idc = 6110;
					text = "";
					x = 0;
					y = 0;
					w = 0.66 * WINDOW_W_WIDE * GRID_W - 6 * GRID_W;
					h = 0.4;
				};
			};
		};

		class ButtonRetrieve: ctrlButton
		{
			idc = 6111;
			text = "Retrieve (Place)";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 34 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class ButtonTransfer: ctrlButton
		{
			idc = 6112;
			text = "Transfer...";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 37 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 28 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class ButtonDelete: ctrlButton
		{
			idc = 6113;
			text = "Delete";
			x = CENTER_X - WINDOW_W_WIDE * 0.5 * GRID_W + 67 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Close: ctrlButtonClose
		{
			x = CENTER_X + 0.5 * WINDOW_W_WIDE * GRID_W - 26 * GRID_W;
			y = WINDOW_TOPAbs + WINDOW_HAbs - 3 * CTRL_DEFAULT_H - GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_garageConfirmPopup
{
	idd = -1;
	class ControlsBackground
	{
		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 60 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 60 * GRID_W;
			h = 22 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 6201;
			text = "MACP - Confirm Delete";
			x = CENTER_X - 0.5 * 60 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 60 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 60 * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 60 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		class Text: ctrlStaticMulti
		{
			idc = 6202;
			text = "Are you sure you want to delete this vehicle?";
			x = CENTER_X - 0.5 * 60 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 58 * GRID_W;
			h = 2 * CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			text = "Delete";
			x = CENTER_X - 0.5 * 60 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 21 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			x = CENTER_X + 0.5 * 60 * GRID_W - 26 * GRID_W;
			y = WINDOW_TOPAbs + 21 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_garageConfirmPlacementPopup
{
	idd = -1;
	class ControlsBackground
	{
		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 60 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 60 * GRID_W;
			h = 22 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 6401;
			text = "MACP - Confirm Place";
			x = CENTER_X - 0.5 * 60 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 60 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 60 * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 60 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		class Text: ctrlStaticMulti
		{
			idc = 6402;
			text = "Are you sure you want to place this vehicle? Placement is probably unsafe!!!";
			x = CENTER_X - 0.5 * 60 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 58 * GRID_W;
			h = 2 * CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			text = "Place";
			x = CENTER_X - 0.5 * 60 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 21 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			x = CENTER_X + 0.5 * 60 * GRID_W - 26 * GRID_W;
			y = WINDOW_TOPAbs + 21 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class macp_garageTransferPopup
{
	idd = -1;
	class ControlsBackground
	{
		class BackgroundDisable: ctrlStaticBackgroundDisable {};
		class BackgroundDisableTiles: ctrlStaticBackgroundDisableTiles {};

		class Background: ctrlStaticBackground
		{
			x = CENTER_X - 0.5 * 74 * GRID_W;
			y = WINDOW_TOPAbs + CTRL_DEFAULT_H;
			w = 74 * GRID_W;
			h = 22 * GRID_H;
		};

		class Header: ctrlStaticTitle
		{
			idc = 6211;
			text = "MACP - Transfer Vehicle";
			x = CENTER_X - 0.5 * 74 * GRID_W;
			y = WINDOW_TOPAbs;
			w = 74 * GRID_W;
			h = CTRL_DEFAULT_H;
		};

		class Footer: ctrlStaticFooter
		{
			x = CENTER_X - 0.5 * 74 * GRID_W;
			y = WINDOW_TOPAbs + 20 * GRID_H;
			w = 74 * GRID_W;
			h = CTRL_DEFAULT_H + 2 * GRID_H;
		};
	};
	class Controls
	{
		class Text: ctrlStatic
		{
			idc = 6212;
			text = "Select destination garage:";
			x = CENTER_X - 0.5 * 74 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 6 * GRID_H;
			w = 72 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class DestCombo: ctrlCombo
		{
			idc = 6213;
			x = CENTER_X - 0.5 * 74 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 12 * GRID_H;
			w = 72 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Save: ctrlButtonOK
		{
			text = "Transfer";
			x = CENTER_X - 0.5 * 74 * GRID_W + GRID_W;
			y = WINDOW_TOPAbs + 21 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
		class Cancel: ctrlButtonCancel
		{
			x = CENTER_X + 0.5 * 74 * GRID_W - 26 * GRID_W;
			y = WINDOW_TOPAbs + 21 * GRID_H;
			w = 25 * GRID_W;
			h = CTRL_DEFAULT_H;
		};
	};
};

class RscTitles
{
	class macp_garagePlacementHUD
	{
		idd = -1;
		duration = 1e10;
		fadeIn = 0;
		fadeOut = 0;
		onLoad = "uiNamespace setVariable ['macp_garagePlacementHUD', _this select 0];";
		onUnload = "uiNamespace setVariable ['macp_garagePlacementHUD', displayNull];";
		class Controls
		{
			class StatusBar: ctrlStructuredText
			{
				idc = 6301;
				text = "";
				x = safeZoneX + safeZoneW * 0.25;
				y = safeZoneY + safeZoneH - 22 * GRID_H;
				w = safeZoneW * 0.5;
				h = 16 * GRID_H;
				colorBackground[] = {0, 0, 0, 0.72};
			};
		};
	};
};
