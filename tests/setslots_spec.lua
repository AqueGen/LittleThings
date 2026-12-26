-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
describe("equipment set slots", function()
  local ns, module, frames, mask, sets, saves, pane, popup, timers, onEvent, hooks

  local frame
  function frame()
    local f = { scripts = {}, shown = false }
    for _, name in ipairs({ "SetSize", "SetPoint", "SetText", "SetFrameLevel", "RegisterEvent", "SetAllPoints", "SetTexture",
      "SetColorTexture", "EnableMouse", "SetHighlightTexture", "SetHitRectInsets", "IsMouseOver" }) do f[name] = function() end end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(on) self.shown = on and true or false end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    function f:SetAlpha(alpha) self.alpha = alpha end
    function f:Enable() self.enabled = true end
    function f:CreateTexture() return frame() end
    function f:CreateFontString() return frame() end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:HookScript(name, fn) self.scripts[name] = fn end
    frames[#frames + 1] = f
    return f
  end

  local function flush()
    while #timers > 0 do table.remove(timers, 1)() end
  end

  -- Blizzard's order: open the window, clear, ignore the shirt and the tabard
  local function newSet()
    popup.mode, popup.shown = "new", true
    popup.scripts.OnShow(popup)
    C_EquipmentSet.ClearIgnoredSlotsForSave()
    C_EquipmentSet.IgnoreSlotForSave(4)
    C_EquipmentSet.IgnoreSlotForSave(19)
    flush()
  end

  -- Hiding clears the slots before the set is created
  local function okay(name)
    popup.shown = false
    C_EquipmentSet.ClearIgnoredSlotsForSave()
    popup.scripts.OnHide(popup)
    C_EquipmentSet.CreateEquipmentSet(name)
    flush()
  end

  local function buttons()
    local found = {}
    for _, f in ipairs(frames) do if f.kind == "Button" then found[#found + 1] = f end end
    return found[2], found[1]
  end

  before_each(function()
    onEvent = nil
    frames, mask, sets, saves, timers, hooks = {}, {}, { [0] = { name = "Diab", slots = {} } }, {}, {}, {}
    ns = { db = { setSlots = true, setSlotsIgnoreAll = false } }
    function ns.IsOn(key) return ns.db[key] end
    function ns.RegisterModule(_, m) module = m end
    _G.CreateFrame = function(kind)
      local f = frame()
      f.kind = kind
      return f
    end
    pane, popup = frame(), frame()
    pane.SaveSet = frame()
    pane.shown = true
    _G.PaperDollFrame, _G.GearManagerPopupFrame, _G.CharacterModelScene = { EquipmentManagerPane = pane }, popup, frame()
    _G.IconSelectorPopupFrameModes = { New = "new", Edit = "edit" }
    for _, slot in ipairs({ "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Finger0", "Finger1",
      "Trinket0", "Trinket1", "Back", "MainHand", "SecondaryHand", "Tabard" }) do
      _G["Character" .. slot .. "Slot"] = frame()
      _G["Character" .. slot .. "Slot"].ignoreTexture = frame()
    end
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    _G.CopyTable = function(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
    -- Blizzard reads the slots of the selected set again on every bag update
    _G.PaperDollEquipmentManagerPane_Update = function()
      if pane.selectedSetID then
        mask = CopyTable(sets[pane.selectedSetID].slots)
        pane.SaveSet.enabled = false
      end
    end
    _G.C_EquipmentSet = {
      IgnoreSlotForSave = function(slot) mask[slot] = true end,
      UnignoreSlotForSave = function(slot) mask[slot] = nil end,
      ClearIgnoredSlotsForSave = function() mask = {} end,
      IsSlotIgnoredForSave = function(slot) return mask[slot] == true end,
      -- The game fires EQUIPMENT_SETS_CHANGED inside the create and save calls, before any hook on them runs
      CreateEquipmentSet = function(name) sets[-1] = { name = name, slots = CopyTable(mask) } if onEvent then onEvent() end end,
      GetEquipmentSetID = function(name) for id, set in pairs(sets) do if set.name == name then return id end end end,
      GetEquipmentSetInfo = function(id) return sets[id].name, 1 end,
      GetIgnoredSlots = function(id) return sets[id].slots end,
      SaveEquipmentSet = function(id) saves[#saves + 1] = id sets[id].slots = CopyTable(mask) if onEvent then onEvent() end end,
    }
    _G.hooksecurefunc = function(owner, name, fn)
      if type(owner) == "string" then
        hooks[owner] = name
        local old = _G[owner]
        if old then _G[owner] = function(...) old(...) name(...) end end
        return
      end
      local old = owner[name]
      owner[name] = function(...) old(...) fn(...) end
    end
    assert(loadfile("Modules/SetSlots.lua"))("LittleThings", ns)
    module.Enable()
    onEvent = frames[#frames].scripts.OnEvent
  end)

  it("keeps the picked slots of a new set and leaves the other sets alone", function()
    newSet()
    local ignoreAll = buttons()
    ignoreAll.scripts.OnClick(ignoreAll)
    C_EquipmentSet.UnignoreSlotForSave(13)
    okay("Raid")
    assert.same({ -1 }, saves)
    assert.is_nil(sets[-1].slots[13])
    assert.is_true(sets[-1].slots[16])
    assert.same({}, sets[0].slots)
  end)

  it("does not save again when the game kept the slots", function()
    newSet()
    C_EquipmentSet.CreateEquipmentSet("Raid")
    assert.same({}, saves)
  end)

  it("starts a new set with every slot ignored when the option is on", function()
    ns.db.setSlotsIgnoreAll = true
    newSet()
    assert.is_true(mask[1] and mask[17])
  end)

  it("replaces Blizzard's sign only while a set is edited", function()
    hooks.PaperDollItemSlotButton_Update()
    flush()
    assert.not_equal(0, CharacterHeadSlot.ignoreTexture.alpha)
    newSet()
    local ignoreAll = buttons()
    ignoreAll.scripts.OnClick(ignoreAll)
    assert.equal(0, CharacterHeadSlot.ignoreTexture.alpha)
    okay("Raid")
    assert.not_equal(0, CharacterHeadSlot.ignoreTexture.alpha)
  end)

  it("opens Blizzard's Save for an existing set, and does nothing when off", function()
    pane.selectedSetID = 0
    local _, includeAll = buttons()
    includeAll.scripts.OnClick(includeAll)
    assert.is_true(pane.SaveSet.enabled)
    ns.db.setSlots = false
    C_EquipmentSet.CreateEquipmentSet("Raid")
    assert.same({}, saves)
  end)

  it("keeps an unsaved change of an existing set through a bag update", function()
    pane.selectedSetID = 0
    local ignoreAll = buttons()
    ignoreAll.scripts.OnClick(ignoreAll)
    PaperDollEquipmentManagerPane_Update()
    assert.is_true(mask[1] and mask[19])
    assert.is_true(pane.SaveSet.enabled)
    C_EquipmentSet.SaveEquipmentSet(0)
    PaperDollEquipmentManagerPane_Update()
    assert.is_true(sets[0].slots[1])
    assert.is_false(pane.SaveSet.enabled)
  end)

  it("drops an unsaved change when another set is selected or the tab closes", function()
    sets[1] = { name = "Aff", slots = {} }
    pane.selectedSetID = 0
    local ignoreAll = buttons()
    ignoreAll.scripts.OnClick(ignoreAll)
    pane.selectedSetID = 1
    PaperDollEquipmentManagerPane_Update()
    assert.same({}, mask)
    pane.selectedSetID = 0
    PaperDollEquipmentManagerPane_Update()
    assert.same({}, mask)
    ignoreAll.scripts.OnClick(ignoreAll)
    pane.scripts.OnHide(pane)
    PaperDollEquipmentManagerPane_Update()
    assert.same({}, mask)
  end)

  it("does not touch a later save of the set it created", function()
    newSet()
    okay("Raid")
    pane.selectedSetID = -1
    local ignoreAll = buttons()
    ignoreAll.scripts.OnClick(ignoreAll)
    C_EquipmentSet.SaveEquipmentSet(-1)
    assert.is_true(sets[-1].slots[1])
  end)

  it("switches one slot with a click on its mark", function()
    pane.selectedSetID = 0
    _G.GameTooltip = { SetOwner = function() end, SetText = function(_, text) GameTooltip.title = text end, AddLine = function() end, Show = function() end }
    local mark
    for _, f in ipairs(frames) do
      if f.kind == "Button" and f.Tip and f.Tip() == "In this set" then mark = f end
    end
    mark.scripts.OnClick(mark)
    assert.equal("Ignored", GameTooltip.title)
    mark.scripts.OnClick(mark)
    assert.equal("In this set", GameTooltip.title)
    assert.is_true(pane.SaveSet.enabled)
  end)

  it("draws the sample", function()
    _G.GetInventoryItemTexture = function() end
    assert.truthy(module.Sample(frame()))
  end)
end)
