# Full Slot Groups

Right-click a turret or shield in the loadout screen to fill its whole group, or to copy it to every matching group or slot.

## Features

- **Fill a group**: right-click a turret or shield of a turret or shield group and pick **Fill this group**: the group gets it in all its slots at once instead of one.
- **Fill matching groups**: on an item the group does not hold yet, fills the group and every other group of the same tab the item fits; **with replace** also takes the groups that hold another item.
- **Copy to matching groups**: on the item a group already holds, copies the item and its count to every other group of the same tab it fits; **with replace** also takes the groups that hold another item.
- **Globally**: a shield fits the groups under **Turret Groups** and under **Engine Groups** alike. The **globally** entries take the groups of both tabs; they are offered only when the item fits a group of the other tab.
- **Single slots**: for the guns, turrets and shields outside groups, right-click the item a slot holds and pick **Copy to matching slots** to put it into every other empty slot it fits, or **with replace** for every slot it fits. On an empty slot any item offers **Fill matching slots**: this slot and the other slots in one step.
- **Only what applies**: the matching entries appear only when another group or slot takes the item.
- **Station modules too**: the group actions work in the loadout of a station module in the build menu.
- **Automatic fill, if wanted**: an option makes a left click on a group's item fill the whole group, off by default.
- **One step back**: the build menu's **Undo** takes a whole action back in one press.
- Works wherever the game's loadout screen is used: buying a ship at a shipyard, upgrading at a wharf or equipment dock, and the station build menu.
- **Works with SW Interworlds**: tested in the [X4 Star Wars Interworlds (SWI)](https://www.nexusmods.com/x4foundations/mods/349) total conversion, version 0.91.

## Limitations

- Without **globally** an action stays in the tab it was picked in: a shield picked under **Turret Groups** leaves the engine groups as they are.
- Without **with replace** nothing already planned is removed: a group or slot holding another item keeps it, and a group holding the same item only gets more.
- Only what a slot or group can take at that place is filled in, as for a click: an item the shipyard does not sell or you have no licence for is left out, and an installed item it cannot sell again stays at its installed count.
- Slots and groups with a modded weapon or shield are left as they are, as are slots holding an item the game asks about before removing it.
- Missile launcher slots the game shows as one entry are left to the game.
- Engines and thrusters have no actions: the game already sets them for all their slots at once.
- The actions sit in the item's right-click menu, under **Encyclopedia**: like that menu, they are not offered in the custom game start editor.

## Requirements

- **X4: Foundations**: Version **8.00** or higher.
- **Mod Support APIs**: Version **1.95** or higher by [SirNukes](https://next.nexusmods.com/profile/sirnukes?gameId=2659).
  - Available on Steam: [SirNukes Mod Support APIs](https://steamcommunity.com/sharedfiles/filedetails/?id=2042901274)
  - Available on Nexus Mods: [Mod Support APIs](https://www.nexusmods.com/x4foundations/mods/503)
- **Options Helper**: Version **1.10** or higher by [Chem O`Dun](https://next.nexusmods.com/profile/ChemODun/mods?gameId=2659).
  - Available on Steam: [Options Helper](https://steamcommunity.com/sharedfiles/filedetails/?id=3715253556)
  - Available on Nexus Mods: [Options Helper](https://www.nexusmods.com/x4foundations/mods/2089)
- **Print Extension List**: Version **1.00** or higher by [Chem O`Dun](https://next.nexusmods.com/profile/ChemODun/mods?gameId=2659).
  - Available on Steam: [Print Extension List](https://steamcommunity.com/sharedfiles/filedetails/?id=3770927339)
  - Available on Nexus Mods: [Print Extension List](https://www.nexusmods.com/x4foundations/mods/2191)
- **Lua Log API**: Version **1.00** or higher by [Chem O`Dun](https://next.nexusmods.com/profile/ChemODun/mods?gameId=2659).
  - Available on Steam: [Lua Log API](https://steamcommunity.com/sharedfiles/filedetails/?id=3823580916)
  - Available on Nexus Mods: [Lua Log API](https://www.nexusmods.com/x4foundations/mods/2473)

## Installation

You can download the latest version via Steam client - [Full Slot Groups](https://steamcommunity.com/sharedfiles/filedetails/?id=3860654449)
Or you can do it via the Nexus Mods - [Full Slot Groups](https://www.nexusmods.com/x4foundations/mods/2694)

## Save state

**No** (removing the extension does not break saves).

## Usage

Open the loadout of a ship or of a station module as usual, select a group or a slot, and right-click an item card. The actions are listed under **Encyclopedia**; one that would change nothing is greyed out. Change any slot or count afterwards as without this extension.

On an item the group does not hold yet, the menu offers **Fill this group** and the **Fill matching groups** entries. A medium shield also fits the XL1 group under **Engine Groups** of the Colossus, so the two **globally** entries are offered as well:

![The right-click menu of the M Shield Mk1 card in the empty M1 group: Fill this group and the four Fill matching groups entries, with the mouseover of Fill matching groups globally](docs/images/group_fill_menu.png)
![The loadout panel close up: the five Fill entries under Encyclopedia](docs/images/panel_group_fill_menu.png)

**Fill matching groups** on a Beam turret puts two Beam turrets into each of the seven empty M groups in one step; M3, which already holds Plasma turrets, keeps them:

![The Colossus after Fill matching groups with the Beam Mk1: M1 at 2 of 2, the Beam Mk1 card still selected](docs/images/groups_filled.png)
![The Currently editing list close up: 14 Beam turrets and the 2 Plasma turrets M3 kept](docs/images/panel_groups_filled.png)

On the item a group already holds, the **Copy to matching groups** entries copy the group's item and count to the other groups. **Fill this group** is greyed out here, as M1 is already full:

![The right-click menu of the M Shield Mk1 card M1 holds: Fill this group greyed out and the four Copy to matching groups entries, with the mouseover of Copy to matching groups globally](docs/images/group_copy_menu.png)
![The loadout panel close up: the four Copy entries under the greyed out Fill this group](docs/images/panel_group_copy_menu.png)

For slots outside the groups, such as the three extra-large shield slots of the Colossus, any item on an empty slot offers **Fill matching slots**:

![The right-click menu of the XL Shield Mk1 card on the empty XL1 slot: Fill matching slots and Fill matching slots, with replace, with the mouseover of the second](docs/images/slot_fill_menu.png)
![The loadout panel close up: the two Fill matching slots entries](docs/images/panel_slot_fill_menu.png)

On the item a slot holds, **Copy to matching slots** puts it into the other slots:

![The right-click menu of the XL Shield Mk1 card XL1 holds: Copy to matching slots and Copy to matching slots, with replace, with the mouseover of the second](docs/images/slot_copy_menu.png)
![The loadout panel close up: the two Copy to matching slots entries](docs/images/panel_slot_copy_menu.png)

The group actions work the same way in the loadout of a station module. A station has no engine groups, so no **globally** entry is offered there:

![The right-click menu of the L Beam Mk1 card in the empty L1 group of a defence module in the station build menu: Fill this group, Fill matching groups and Fill matching groups, with replace](docs/images/station_fill_menu.png)
![The module loadout panel close up: the three Fill entries, with the mouseover of Fill matching groups](docs/images/panel_station_fill_menu.png)

## Options

The **Full Slot Groups** page in **Extension Options** holds:

- **Automatic group fill**, for a left click on a group's item: **Off** (default) leaves the count of one, as without this extension; **Fill empty groups** fills an empty group to all its slots; **Always fill** also fills a group that changes to another item.
- The debug level for the game log: **None**, **Debug** (one line per action) or **Trace** (one line per changed group or slot).

![The Full Slot Groups page in Extension Options](docs/images/options_page.png)

## Credits

- Author: Chem O`Dun, on [Nexus Mods](https://next.nexusmods.com/profile/ChemODun/mods?gameId=2659) and [Steam Workshop](https://steamcommunity.com/id/chemodun/myworkshopfiles/?appid=392160)
- *"X4: Foundations"* is a trademark of [Egosoft](https://www.egosoft.com).

## Acknowledgements

- [EGOSOFT](https://www.egosoft.com) - for the X series.
- [SirNukes](https://next.nexusmods.com/profile/sirnukes?gameId=2659) - for the Mod Support APIs that power the Options page.
- [bonesbro](https://www.nexusmods.com/profile/bonesbro) - for the idea of the mod itself.

## Changelog

### [1.00] - 2026-12-??

- **Added**
  - Initial public version
