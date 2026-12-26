-- Copyright (c) 2026 AqueGen. All rights reserved. See LICENSE.
local Addon = dofile("tests/addon.lua")

local MENU, PAD, BAR, BOX = 150, 8, 22, 36

describe("page previews", function()
  local addon, window, pages

  local function load(db)
    db.groupFinder = db.groupFinder or false
    addon = Addon.load(db, {})
    pages = {}
    local new = addon.ns.Widgets.NewPage
    addon.ns.Widgets.NewPage = function(...)
      local page = new(...)
      pages[#pages + 1] = page
      return page
    end
  end
  after_each(function() addon.unload() end)

  local function previewOf(key)
    for _, module in ipairs(addon.ns.ModulesFor(key)) do
      if module.Preview then return module.Preview end
    end
  end

  local function under(frame, root)
    while frame do
      if frame == root then return true end
      frame = frame.parentFrame
    end
    return false
  end

  local function stageOf(key)
    local pane, UI = nil, LibStub("LibVelvet-1.0")
    local real = UI.PreviewPane
    UI.PreviewPane = function(...) pane = real(...) return pane end
    addon.ns.Window.Show(key)
    UI.PreviewPane = real
    return pane
  end

  it("leave room for the widest row of the page at every window width", function()
    load({})
    local layout = LibStub("LibVelvet-1.0").PreviewLayout
    local seen = 0
    for _, row in ipairs(addon.ns.MODULES) do
      local preview = not row.parent and previewOf(row.key)
      if preview then
        seen = seen + 1
        local count = #pages
        addon.ns.Window.Show(row.key)
        assert.equals(count + 1, #pages)
        for _, width in ipairs({ 790, 1000, 1043, 1044, 1200 }) do
          local column = layout(width - MENU - 2 * PAD - BAR, preview.columnMin, 260, 380).columnW
          local room = column - BOX
          pages[#pages].frame:GetParent():SetWidth(column)
          pages[#pages]:Refresh()
          for _, group in ipairs(pages[#pages].groups) do
            for _, item in ipairs(group.items) do
              assert.is_true(item.frame:GetWidth() <= room,
                row.key .. " at " .. width .. ": a row of " .. item.frame:GetWidth() .. " in " .. room)
            end
          end
        end
      end
    end
    assert.is_true(seen >= 10)
  end)

  it("have a caption that fits one line beside the settings", function()
    load({})
    local UI, captions = LibStub("LibVelvet-1.0"), {}
    for _, row in ipairs(addon.ns.MODULES) do
      local preview = not row.parent and previewOf(row.key)
      if preview then
        local pane = UI.PreviewPane(CreateFrame("Frame"))
        preview.Attach(pane)
        captions[#captions + 1] = pane.caption:GetText()
      end
    end
    assert.is_true(#captions >= 9)
    for _, caption in ipairs(captions) do assert.is_true(#caption <= 46, caption) end
  end)

  local function resize(width)
    for _, frame in ipairs(addon.frames.all) do
      if frame.name == "LittleThingsSettings" then
        frame:SetSize(width, 560)
        frame.scripts.OnSizeChanged(frame, width, 560)
      end
    end
  end

  for _, key in ipairs({ "bagGear", "groupFinder", "battleResGuard", "characterPanel" }) do
    it("of " .. key .. " takes its other arrangement as soon as the window crosses the switch point", function()
      local fresh = {}
      for _, width in ipairs({ 933, 934 }) do
        load({ [key] = true, window = { width = width, height = 560 } })
        local pane = stageOf(key)
        fresh[width] = { pane.fitting.w, pane.fitting.h }
        addon.unload()
      end
      assert.are_not.same(fresh[933], fresh[934])
      load({ [key] = true, window = { width = 1000, height = 560 } })
      local pane = stageOf(key)
      for _, width in ipairs({ 933, 934, 933 }) do
        resize(width)
        assert.same(fresh[width], { pane.fitting.w, pane.fitting.h })
      end
    end)
  end

  for _, corner in ipairs({ "bottomleft", "topleft" }) do
    it("of the character panel shows a whole edge piece in the low band, bars at " .. corner, function()
      load({ characterPanel = true, window = { width = 933, height = 560 } })
      local pane = stageOf("characterPanel")
      for _, key in ipairs({ "specBar", "lootBar" }) do
        addon.ns.db[key].corner, addon.ns.db[key].y = corner, corner == "topleft" and 10 or -10
      end
      previewOf("characterPanel").Refresh()
      local host, body = pane.fitting.content, nil
      for _, frame in ipairs(addon.frames.all) do
        if frame.text == "Character panel" and under(frame, host) then body = frame.parentFrame end
      end
      local bottom = body.points[1][5]
      assert.is_true(body:GetHeight() < 100)
      assert.is_true(bottom >= 0 and bottom + body:GetHeight() <= host:GetHeight())
    end)
  end

  it("leave room around the sample, and no empty line while the module is on", function()
    load({ bagGear = true })
    local pane = stageOf("bagGear")
    local content = pane.fitting.content
    assert.equals(content:GetWidth() + 16, pane.fitting.w)
    assert.equals(content:GetHeight() + 16, pane.fitting.h)
    local last = pane.stage.points[#pane.stage.points]
    assert.equals(12, last[5])
  end)

  for _, key in ipairs({ "partyCalls", "bagGear", "groupFinder", "battleResGuard" }) do
    it("of " .. key .. " is a still picture and says when the module is off", function()
      load({ [key] = false })
      local pane = stageOf(key)
      assert.same({}, addon.errors)
      assert.is_true(pane.offLine:IsShown())
      local found = 0
      for _, frame in ipairs(addon.frames.all) do
        if frame ~= pane.stage and under(frame, pane.stage) then
          found = found + 1
          assert.is_nil(next(frame.scripts))
          assert.is_nil(frame.events)
          if frame.kind == "Button" then assert.is_false(frame.mouse) end
        end
      end
      assert.is_true(found > 4)
    end)
  end

  local function texts(root)
    local found = {}
    for _, frame in ipairs(addon.frames.all) do
      if frame.kind == "FontString" and frame.text and frame:IsVisible() and under(frame, root) then found[frame.text] = true end
    end
    return found
  end

  it("of Party calls follows the calls that are switched on", function()
    load({ partyCalls = true })
    local pane = stageOf("partyCalls")
    assert.is_true(texts(pane.stage).Wipe)
    addon.db.partyCallOptions.calls.wipe.enabled = false
    addon.ns.PartyCalls.Refresh()
    assert.is_nil(texts(pane.stage).Wipe)
    assert.is_true(texts(pane.stage).BRB)
    for _, call in pairs(addon.db.partyCallOptions.calls) do call.enabled = false end
    addon.ns.PartyCalls.Refresh()
    assert.is_nil(next(texts(pane.stage)))
    assert.equals("Preview: no call is switched on", pane.caption:GetText())
  end)

  it("of Gear in bags dims the mark of a tool that is off", function()
    load({ bagGear = true, lowLevelGear = true, warbandGear = false })
    stageOf("bagGear")
    local alpha = {}
    for _, frame in ipairs(addon.frames.all) do
      if frame.atlas == "common-icon-redx" or frame.atlas == "warbands-icon" then alpha[frame.atlas] = frame.alpha end
    end
    assert.equals(1, alpha["common-icon-redx"])
    assert.is_true(alpha["warbands-icon"] < 1)
  end)
end)
