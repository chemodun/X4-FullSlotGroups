-- Full Slot Groups - right-click actions in the ship and station-module loadout screens that fill a turret or shield
-- group, or copy an item to every matching group or slot; optionally a group pick fills the whole group.
-- Design notes: claude/mod-full_slot_groups.md.

---@diagnostic disable-next-line: unresolved-require
local ffi = require("ffi")
local C = ffi.C

ffi.cdef [[
  typedef uint64_t UniverseID;
  UniverseID GetPlayerID(void);
  float GetTextWidth(const char*const text, const char*const fontname, const float fontsize);
]]

local SHIP_MENU = "ShipConfigurationMenu"
local STATION_MENU = "StationConfigurationMenu"
local PAGE = 1972092456

-- single slot types with actions; vanilla already sets engines and thrusters as one
local SLOT_TYPES = { weapon = true, turret = true, shield = true }

local GROUP_MODES = { off = true, empty = true, always = true }

local UIX_CARD_CALLBACK = "displaySlots_on_create_upgrade_button"

-- current: only on the card of the item the group or slot holds; other: only on any other card;
-- empty: only when the slot holds nothing; matching: other groups or slots of this tab; global: both group tabs
local GROUP_ENTRIES = {
  { text = 100, hint = 110, fill = true },
  { text = 101, hint = 111, fill = true, matching = true, other = true },
  { text = 102, hint = 112, fill = true, matching = true, replace = true, other = true },
  { text = 105, hint = 130, fill = true, matching = true, global = true, other = true },
  { text = 106, hint = 131, fill = true, matching = true, replace = true, global = true, other = true },
  { text = 103, hint = 113, matching = true, current = true },
  { text = 104, hint = 114, matching = true, replace = true, current = true },
  { text = 107, hint = 132, matching = true, current = true, global = true },
  { text = 108, hint = 133, matching = true, replace = true, current = true, global = true },
}
-- single slots of a type share one tab, so they have no global entries
local SLOT_ENTRIES = {
  { text = 120, hint = 115, fill = true, matching = true, empty = true },
  { text = 121, hint = 116, fill = true, matching = true, replace = true, empty = true },
  { text = 122, hint = 117, matching = true, current = true },
  { text = 123, hint = 118, matching = true, replace = true, current = true },
}

---@class FullSlotGroups
local fsg = {
  configBlackboard = "$FullSlotGroupsConfig",
  debugLevel = "none",
  -- off: vanilla's count of one; empty: an empty group gets all its slots; always: also a group that changes item
  groupMode = "off",
  -- per menu name: true when group card clicks go through the UIX callback
  uixCards = {},
  -- per menu name: { row, col } of the card last right-clicked
  cardCells = {},
}

-- *** logging ***

local function format(fmt, ...)
  if select("#", ...) > 0 then fmt = string.format(fmt, ...) end
  return "FullSlotGroups: " .. fmt
end

function fsg.Error(fmt, ...) UIError(format(fmt, ...)) end
function fsg.Debug(fmt, ...) if fsg.debugLevel ~= "none" then UIDebug(format(fmt, ...)) end end
function fsg.Trace(fmt, ...) if fsg.debugLevel == "trace" then UITrace(format(fmt, ...)) end end

-- *** config ***

function fsg.ReadConfig()
  local playerId = ConvertStringTo64Bit(tostring(C.GetPlayerID()))
  if playerId == 0 then return end
  local cfg = GetNPCBlackboard(playerId, fsg.configBlackboard)
  if type(cfg) ~= "table" then cfg = {} end
  fsg.debugLevel = cfg.debugLevel and tostring(cfg.debugLevel) or "none"
  local mode = cfg.groupMode and tostring(cfg.groupMode)
  fsg.groupMode = GROUP_MODES[mode] and mode or "off"
end

-- *** helpers ***

local function isShip(menu) return menu.name == SHIP_MENU end

local function planOf(menu)
  if isShip(menu) then return menu.upgradeplan end
  return menu.constructionplan[menu.loadoutMode].upgradeplan
end

local function contains(list, value)
  for _, v in ipairs(list or {}) do
    if v == value then return true end
  end
  return false
end

local function findWare(menu, utype, macro)
  local j = menu.findUpgradeMacro(utype, macro)
  return j and menu.upgradewares[utype][j]
end

local function isVolatile(menu, utype, macro)
  if macro == "" then return false end
  local upgradeware = findWare(menu, utype, macro)
  return (upgradeware and upgradeware.ware and GetWareData(upgradeware.ware, "volatile")) and true or false
end

-- *** automatic group fill (left click) ***

-- Runs before vanilla, which keeps a count other than 0 and still caps it for an installed item it does not sell.
function fsg.AutoFillGroup(menu, utype, group, macro)
  local upgradetype = Helper.findUpgradeType(utype)
  if not upgradetype or upgradetype.supertype ~= "group" then return end
  local entry = planOf(menu)[utype] and planOf(menu)[utype][group]
  if not entry or entry.macro == macro then return end
  if fsg.groupMode == "empty" and entry.count ~= 0 then return end
  local slots = menu.groups[group] and menu.groups[group][upgradetype.grouptype]
  local total = slots and slots.total or 0
  if entry.count >= total then return end
  fsg.Debug("%s %s: %s, count %s -> %s", utype, group, macro, entry.count, total)
  entry.count = total
end

local function runAutoFill(menu, utype, group, macro)
  fsg.ReadConfig()
  if fsg.groupMode ~= "off" and macro ~= "" then
    local ok, err = pcall(fsg.AutoFillGroup, menu, utype, group, macro)
    if not ok then fsg.Error("group fill failed: %s", tostring(err)) end
  end
end

-- Covers every group pick; returns vanilla's function for the UIX card path.
local function hookAutoFill(menu)
  local selectGroup = menu.buttonSelectGroupUpgrade
  if type(selectGroup) ~= "function" then
    fsg.Error("%s: buttonSelectGroupUpgrade not found, no automatic group fill", menu.name)
    return
  end
  menu.buttonSelectGroupUpgrade = function(utype, group, macro, ...)
    runAutoFill(menu, utype, group, macro)
    return selectGroup(utype, group, macro, ...)
  end
  return selectGroup
end

-- the row and column of a clicked button, found as vanilla's buttonOver does
local function buttonCell(menu, button)
  for _, entry in ipairs(menu.buttonScriptMap or {}) do
    if entry.button == button then return entry.row, entry.col end
  end
end

-- UIX: a group card's click fills, then picks as vanilla's own click; nil keeps vanilla's click.
function fsg.OnCreateUpgradeButton(menu, selectGroup, data)
  if not (data.grouped and data.active and data.useable) or (data.macro or "") == "" then return nil end
  fsg.ReadConfig()
  if fsg.groupMode == "off" then return nil end
  local utype, group, macro = data.upgradetype, data.slot, data.macro
  return {
    onclick = function(button)
      runAutoFill(menu, utype, group, macro)
      local row, col = buttonCell(menu, button)
      return selectGroup(utype, group, macro, row, col)
    end,
  }
end

-- Card clicks go through the UIX callback where UIX lists it; the wrap still covers the 3D-model slot list.
local function hookCardCallback(menu, selectGroup)
  local supported = menu.uix_isCallbackSupported
  if not selectGroup or type(supported) ~= "function" or type(menu.registerCallback) ~= "function" then return false end
  if not supported(UIX_CARD_CALLBACK) then return false end
  menu.registerCallback(UIX_CARD_CALLBACK, function(data)
    local ok, result = pcall(fsg.OnCreateUpgradeButton, menu, selectGroup, data)
    if ok then return result end
    fsg.Error("%s failed: %s", UIX_CARD_CALLBACK, tostring(result))
  end, "full_slot_groups")
  return true
end

-- *** what an action changes ***

-- The most of macro a group can hold under vanilla's rules for its cards and slider; 0: the group must not change.
function fsg.GroupCap(menu, gtype, info, macro)
  if not info or (info.total or 0) == 0 or not contains(info.possiblemacros, macro) then return 0 end
  if not isShip(menu) then return info.total end
  if menu.checkMod(gtype, info.currentcomponent, true) then return 0 end
  local installed = info.currentmacro == macro
  local cap = info.total
  if not menu.checkLicence(macro) then
    if not installed then return 0 end
    cap = math.min(cap, info.count)
  end
  local upgradeware = findWare(menu, gtype, macro)
  if not upgradeware then return 0 end
  if not upgradeware.isFromShipyard then
    if not installed or info.hasstock == false or menu.objectgroup then return 0 end
    cap = math.min(cap, info.count)
  end
  return cap
end

-- vanilla lists a group with engines under Engine Groups, any other under Turret Groups
local function isEngineGroup(group)
  return group.engine ~= nil and (group.engine.total or 0) > 0
end

-- whether another group of this tab, and a group of the other tab, can take the item
function fsg.GroupReach(menu, utype, index, macro)
  local gtype = Helper.findUpgradeType(utype).grouptype
  local engine = isEngineGroup(menu.groups[index])
  local inTab, otherTab = false, false
  for g, group in ipairs(menu.groups) do
    if g ~= index and fsg.GroupCap(menu, gtype, group[gtype], macro) > 0 then
      if isEngineGroup(group) == engine then inTab = true else otherTab = true end
    end
  end
  return inTab, otherTab
end

-- Without replace nothing planned goes away: a group with another item is skipped, one with this item only grows.
-- Without global only the groups of the source group's tab are taken.
function fsg.GroupChanges(menu, action)
  local gtype = Helper.findUpgradeType(action.utype).grouptype
  local plan = planOf(menu)[action.utype]
  local count = action.fill and math.huge or plan[action.index].count
  local engine = isEngineGroup(menu.groups[action.index])
  local changes = {}
  for g, group in ipairs(menu.groups) do
    local entry = plan[g]
    local source = g == action.index
    local inScope = action.global or isEngineGroup(group) == engine
    if entry and inScope and ((source and action.fill) or (not source and action.matching)) then
      local want = math.min(count, fsg.GroupCap(menu, gtype, group[gtype], action.macro))
      if want > 0 then
        local target
        if source or action.replace or entry.macro == "" then
          target = want
        elseif entry.macro == action.macro then
          target = math.max(entry.count, want)
        end
        if target and (entry.macro ~= action.macro or entry.count ~= target) then
          table.insert(changes, { index = g, count = target })
        end
      end
    end
  end
  return changes
end

-- vanilla's tests for a single slot card: fits, no weapon mod, licence and stock (an installed item needs neither)
function fsg.SlotUsable(menu, utype, slot, macro)
  if not contains(slot.possiblemacros, macro) then return false end
  if menu.checkMod(utype, slot.component) then return false end
  local installed = slot.currentmacro == macro
  if not installed and not menu.checkLicence(macro, nil, false) then return false end
  local upgradeware = findWare(menu, utype, macro)
  return upgradeware ~= nil and (upgradeware.isFromShipyard or (installed and slot.hasstock ~= false))
end

-- whether another single slot can take the item; single slots never reach another tab
function fsg.SlotReach(menu, utype, index, macro)
  local slots = menu.slots[utype]
  local merged = slots.mergedslotindices or {}
  for i, slot in ipairs(slots) do
    if i ~= index and not slot.isgroup and not merged[i] and fsg.SlotUsable(menu, utype, slot, macro) then
      return true, false
    end
  end
  return false, false
end

-- Vanilla's merged missile slots are only touched as the source; a volatile item is never replaced unasked.
function fsg.SlotChanges(menu, action)
  local slots, plan = menu.slots[action.utype], menu.upgradeplan[action.utype]
  local merged = slots.mergedslotindices or {}
  local changes = {}
  for i, slot in ipairs(slots) do
    local current = plan[i] and plan[i].macro
    if current and current ~= action.macro then
      local take
      if i == action.index then
        take = action.fill
      elseif action.matching and not slot.isgroup and not merged[i] then
        take = current == "" or (action.replace and not isVolatile(menu, action.utype, current))
      end
      if take and fsg.SlotUsable(menu, action.utype, slot, action.macro) then
        table.insert(changes, { index = i })
      end
    end
  end
  return changes
end

function fsg.Changes(menu, action)
  if action.kind == "group" then return fsg.GroupChanges(menu, action) end
  return fsg.SlotChanges(menu, action)
end

-- *** applying an action ***

local function setSlotMacro(menu, utype, slot, macro)
  if menu.setSlotMacro then return menu.setSlotMacro(utype, slot, macro) end
  -- 8.00 has no setSlotMacro: this is the same step inline in its buttonSelectUpgradeMacro
  if menu.mode == "upgrade" and menu.slots[utype][slot].component then
    menu.removeRepairedComponent(menu.object, menu.slots[utype][slot].component)
  end
  menu.upgradeplan[utype][slot] = { macro = macro, ammomacro = "", weaponmode = "" }
end

-- as vanilla on a group change in upgrade mode: the replaced components leave the repair plan
function fsg.ReleaseGroupRepairs(menu, utype, entry)
  local gtype = Helper.findUpgradeType(utype).grouptype
  for i, slot in ipairs(menu.slots[gtype] or {}) do
    if slot.component then
      local info = C.GetUpgradeSlotGroup(menu.object, menu.macro, gtype, i)
      if ffi.string(info.path) == entry.path and ffi.string(info.group) == entry.group then
        menu.removeRepairedComponent(menu.object, slot.component)
      end
    end
  end
end

local function setGroup(menu, utype, g, macro, count)
  local entry = planOf(menu)[utype][g]
  if entry.macro ~= macro and isShip(menu) then
    if menu.mode == "upgrade" then
      local ok, err = pcall(fsg.ReleaseGroupRepairs, menu, utype, entry)
      if not ok then fsg.Error("repair plan update failed: %s", tostring(err)) end
    end
    entry.ammomacro, entry.weaponmode = "", ""
  end
  entry.macro, entry.count = macro, count
end

-- The right-clicked card stays selected, as after vanilla's own card click.
local function refresh(menu)
  local cell = fsg.cardCells[menu.name]
  if isShip(menu) then
    menu.addUndoStep()
    menu.newShipStats = false
    if cell then menu.selectedRows.slots, menu.selectedCols.slots = cell.row, cell.col end
    menu.refreshMenu()
    if menu.holomap and (menu.holomap ~= 0) then
      Helper.callLoadoutFunction(menu.upgradeplan, nil, function(loadout, _) return C.UpdateObjectConfigurationMap(menu.holomap, menu.object, 0, menu.macro, false, loadout) end)
    end
  else
    menu.topRows.modules = GetTopRow(menu.moduletable)
    if cell then
      menu.selectedRows.modules, menu.selectedCols.modules = cell.row, cell.col
    else
      menu.selectedRows.modules = Helper.currentTableRow[menu.moduletable]
      menu.selectedCols.modules = Helper.currentTableCol[menu.moduletable]
    end
    menu.storePlanTableState()
    menu.refreshPlan()
    menu.displayMenu()
    if menu.holomap and (menu.holomap ~= 0) then
      Helper.callLoadoutFunction(planOf(menu), nil, function(loadout, _) return C.UpdateObjectConfigurationMap(menu.holomap, menu.container, menu.loadoutModule.component, menu.loadoutModule.macro, true, loadout) end)
    end
  end
end

local function actionName(action)
  return string.format("%s %s%s%s%s", action.utype, action.fill and "fill" or "copy",
    action.matching and " matching" or "", action.global and " global" or "", action.replace and " replace" or "")
end

function fsg.Apply(menu, action)
  menu.closeContextMenu()
  local changes = fsg.Changes(menu, action)
  fsg.Debug("%s, %s %s: %s, %s changed", actionName(action), action.kind, action.index, action.macro, #changes)
  if #changes == 0 then return end
  if action.kind == "group" then
    for _, change in ipairs(changes) do
      fsg.Trace("group %s: %s x%s", change.index, action.macro, change.count)
      setGroup(menu, action.utype, change.index, action.macro, change.count)
    end
  else
    local merged = menu.slots[action.utype].mergedslotindices
    for _, change in ipairs(changes) do
      fsg.Trace("slot %s: %s", change.index, action.macro)
      if change.index == action.index and merged and merged[change.index] then
        for index in pairs(merged) do setSlotMacro(menu, action.utype, index, action.macro) end
      else
        setSlotMacro(menu, action.utype, change.index, action.macro)
      end
    end
  end
  refresh(menu)
end

-- *** context menu ***

-- the actions for the card right-clicked, each with the number of groups or slots it would change
function fsg.ContextActions(menu)
  local actions = {}
  local card, index = menu.selectedUpgrade, menu.currentSlot
  if menu.isReadOnly or type(card) ~= "table" or (card.macro or "") == "" or not index then return actions end
  local upgradetype = Helper.findUpgradeType(card.type)
  if not upgradetype or upgradetype.mergeslots then return actions end
  local kind, list, entry
  if upgradetype.supertype == "group" then
    entry = menu.groups[index] and planOf(menu)[card.type] and planOf(menu)[card.type][index]
    kind, list = "group", GROUP_ENTRIES
  elseif isShip(menu) and upgradetype.supertype == "macro" and SLOT_TYPES[card.type] then
    local slot = menu.slots[card.type] and menu.slots[card.type][index]
    entry = slot and not slot.isgroup and menu.upgradeplan[card.type][index]
    kind, list = "slot", SLOT_ENTRIES
  end
  if not entry or not list then return actions end
  local current, empty = entry.macro == card.macro, entry.macro == ""
  -- matching entries only where another group or slot takes the item, global ones only for the other tab
  local reach = kind == "group" and fsg.GroupReach or fsg.SlotReach
  local inTab, otherTab = reach(menu, card.type, index, card.macro)
  for _, def in ipairs(list) do
    local reaches = not def.matching or (def.global and otherTab) or (not def.global and inTab)
    if (not def.current or current) and (not def.other or not current) and (not def.empty or empty) and reaches then
      local action = { kind = kind, utype = card.type, index = index, macro = card.macro, fill = def.fill,
        matching = def.matching, replace = def.replace, global = def.global,
        text = ReadText(PAGE, def.text), hint = ReadText(PAGE, def.hint) }
      action.count = #fsg.Changes(menu, action)
      table.insert(actions, action)
    end
  end
  return actions
end

function fsg.AddContextRows(menu, frame, ftable, actions)
  for _, action in ipairs(actions) do
    local active = action.count > 0
    local row = ftable:addRow(true, { fixed = true })
    local color = active and Color["text_normal"] or Color["text_inactive"]
    row[1]:createButton({ active = active, bgColor = Color["button_background_hidden"], mouseOverText = action.hint }):setText(action.text, { color = color })
    row[1].handlers.onClick = function()
      local ok, err = pcall(fsg.Apply, menu, action)
      if not ok then fsg.Error("%s failed: %s", actionName(action), tostring(err)) end
    end
  end
  local height = ftable:getFullHeight() + 2 * Helper.borderSize
  if frame.properties.y + height > Helper.viewHeight then
    frame.properties.y = math.max(0, Helper.viewHeight - height)
  end
end

-- vanilla sizes the menu for the Encyclopedia entry only
local function widenContext(menu, actions)
  local mode = menu.contextMode
  if not mode then return end
  local font = Helper.standardFont
  local size = Helper.scaleFont(font, Helper.standardFontSize)
  local width = 0
  for _, action in ipairs(actions) do
    width = math.max(width, C.GetTextWidth(action.text, font, size))
  end
  ---@type number
  local offset = Helper.scaleX(Helper.standardTextOffsetx)
  -- the title row shares its line with the close button
  local props = menu.subHeaderTextProperties or Helper.subHeaderTextProperties
  local tfont = props.font or font
  local tsize = menu.subHeaderTextProperties and props.fontsize or Helper.scaleFont(tfont, props.fontsize or Helper.standardFontSize)
  local name = menu.selectedUpgrade and menu.selectedUpgrade.name or ""
  local title = C.GetTextWidth(name, tfont, tsize) + offset + 2 * Helper.scaleY(Helper.standardTextHeight)
  width = math.ceil(math.max(width + 2 * offset, title) + 4 * Helper.borderSize)
  if width > mode.width then
    mode.width = width
    mode.x = math.max(0, math.min(mode.x, Helper.viewWidth - width))
  end
end

-- The rows go in when vanilla displays its frame, below its Encyclopedia entry.
local function hookContext(menu)
  local create = menu.createEquipmentContext
  if type(create) ~= "function" then
    fsg.Error("%s: createEquipmentContext not found, no right-click actions", menu.name)
    return
  end
  local interact = menu.buttonInteract
  if type(interact) == "function" then
    menu.buttonInteract = function(selectedData, button, row, col, ...)
      fsg.cardCells[menu.name] = { row = row, col = col }
      return interact(selectedData, button, row, col, ...)
    end
  end
  menu.createEquipmentContext = function(...)
    fsg.ReadConfig()
    local ok, actions = pcall(fsg.ContextActions, menu)
    if not ok then
      fsg.Error("context actions failed: %s", tostring(actions))
      actions = {}
    end
    if #actions == 0 then return create(...) end
    local widened, err = pcall(widenContext, menu, actions)
    if not widened then fsg.Error("context width failed: %s", tostring(err)) end
    local createFrameHandle = Helper.createFrameHandle
    Helper.createFrameHandle = function(...)
      Helper.createFrameHandle = createFrameHandle
      local frame = createFrameHandle(...)
      local ftable
      frame.addTable = function(self, ...)
        self.addTable = nil
        ftable = self:addTable(...)
        return ftable
      end
      frame.display = function(self, ...)
        self.display, self.addTable = nil, nil
        if ftable then
          local added, aerr = pcall(fsg.AddContextRows, menu, self, ftable, actions)
          if not added then fsg.Error("context rows failed: %s", tostring(aerr)) end
        end
        return self:display(...)
      end
      return frame
    end
    local done, cerr = pcall(create, ...)
    Helper.createFrameHandle = createFrameHandle
    if not done then error(cerr, 0) end
  end
end

-- *** init ***

local function findMenu(name)
  for _, m in ipairs(Menus) do
    if m.name == name then return m end
  end
  fsg.Error("menu %s not found", name)
end

local function init()
  RegisterEvent("FullSlotGroups.ConfigChanged", fsg.ReadConfig)
  fsg.ReadConfig()
  for _, name in ipairs({ SHIP_MENU, STATION_MENU }) do
    local menu = findMenu(name)
    if menu then
      local selectGroup = hookAutoFill(menu)
      fsg.uixCards[name] = hookCardCallback(menu, selectGroup)
      fsg.Debug("%s: group card clicks %s", name, fsg.uixCards[name] and ("through UIX " .. UIX_CARD_CALLBACK) or "through the wrap")
      hookContext(menu)
    end
  end
end

---@diagnostic disable-next-line: lowercase-global
FullSlotGroups = fsg

init()
