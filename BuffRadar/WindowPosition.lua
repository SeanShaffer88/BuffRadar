-- BuffRadar - saved anchors and panel placement.
-- Copyright (C) 2026 Malikor. GPLv3 or later.

local _, addon = ...
local X = addon.X
local db
X.OnDBLoaded(function(value) db = value end)
local HEADER_H = 24
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end

-- Anchor at the growing edge's opposite corner so row count changes never
-- move the saved position. Legacy anchors are converted when restored.
local function SavePosition(frame)
  -- A self-sizing grid sits alignOffset inside its full-width spot; the
  -- saved point always describes the full-width spot (see ApplyGeometry).
  local offset = frame.alignOffset or 0
  if db.growUp then
    -- Grow-up form: the bottom-left corner is the anchor (see X.ApplyAnchor).
    local left, bottom = frame:GetLeft(), frame:GetBottom()
    if left and bottom then
      frame:ClearAllPoints()
      frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
      db.point = { "BOTTOMLEFT", "BOTTOMLEFT", left - offset, bottom }
      if db.charPoint then
        local k = X.CharKey()
        X.SaveCharacterPoint(k)
      end
      return
    end
  end
  local left, top = frame:GetLeft(), frame:GetTop()
  if left and top then
    -- Store the top-left corner in screen coordinates (origin bottom-left;
    -- GetLeft/GetTop and SetPoint offsets use the same coordinate system
    -- for this frame). Re-anchor in that form right away, too:
    -- StopMovingOrSizing can leave the frame anchored by whatever point
    -- the drag used, which would bring the jumping back until next reload.
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    db.point = { "TOPLEFT", "BOTTOMLEFT", left - offset, top }
  else
    -- Position not measurable yet (frame never laid out): keep whatever
    -- anchor the drag left rather than saving nothing. RestorePosition
    -- converts a non-TOPLEFT anchor like this one on the next load.
    local p, _, rp, x, y = frame:GetPoint()
    if p then db.point = { p, rp, x, y } end
  end
  if db.charPoint then
    local k = X.CharKey()
    if db.point then X.SaveCharacterPoint(k) end
  end
end

-- Where a named anchor point sits inside a frame, as fractions of its
-- width (from the left edge) and height (from the bottom edge).
local POINT_FRACTION = {
  TOPLEFT = { 0, 1 },     TOP = { 0.5, 1 },   TOPRIGHT = { 1, 1 },
  LEFT = { 0, 0.5 },      CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 },
  BOTTOMLEFT = { 0, 0 },  BOTTOM = { 0.5, 0 },   BOTTOMRIGHT = { 1, 0 },
}

local function UsablePoint(point, widget)
  if not X.Settings.CopyPoint(point) then return false end
  local to, from = POINT_FRACTION[point[1]], POINT_FRACTION[point[2]]
  local width = X.ReadUnitNumber(UIParent.GetWidth, UIParent)
  local height = X.ReadUnitNumber(UIParent.GetHeight, UIParent)
  if not width or width <= 0 or not height or height <= 0 then return true end
  local scale = X.ReadUnitNumber(widget.GetScale, widget) or 1
  local w, h = X.ReadUnitNumber(widget.GetWidth, widget), X.ReadUnitNumber(widget.GetHeight, widget)
  if not w or not h or w <= 0 or h <= 0 then return true end
  local left = from[1] * width + (point[3] - to[1] * w) * scale
  local bottom = from[2] * height + (point[4] - to[2] * h) * scale
  return left < width and bottom < height and left + w * scale > 0 and bottom + h * scale > 0
end

-- Forget the saved window spot (shared and per-character), so the next
-- RestorePosition lands on the default anchor.
local function ClearSavedPoint()
  db.point = nil
  if db.charPoint then
    local k = X.CharKey()
    if k then db.pointByChar[k] = nil end
  end
end

local function PlaceSavedPosition(frame)
  if db.charPoint then
    local k = X.CharKey()
    if k and db.pointByChar[k] then db.point = db.pointByChar[k] end
  end
  frame:ClearAllPoints()
  if db.point and not UsablePoint(db.point, frame) then ClearSavedPoint() end
  local offset = frame.alignOffset or 0  -- self-sizing grid alignment (ApplyGeometry)
  if db.growUp and db.point and db.point[1] == "BOTTOMLEFT" then
    -- Grow-up form (1.8.0): restore the bottom anchor as saved.
    frame:SetPoint("BOTTOMLEFT", UIParent, db.point[2], db.point[3] + offset, db.point[4])
    return
  end
  if not db.point then
    -- Default spot, in top-left form: the pre-1.3.1 default anchored the
    -- frame's LEFT point at (40, 80) from the screen's left edge; at the
    -- height the frame is built with, that puts the top-left corner half
    -- a build-height above it.
    frame:SetPoint("TOPLEFT", UIParent, "LEFT", 40 + offset, 80 + (HEADER_H + 30) / 2)
    return
  end
  local p, rp, x, y = db.point[1], db.point[2], db.point[3], db.point[4]
  local f = POINT_FRACTION[p]
  if p == "TOPLEFT" or not f then
    frame:SetPoint(p, UIParent, rp, x + offset, y)
    return
  end
  -- Legacy save (1.3.0 and earlier stored the drag anchor verbatim, e.g.
  -- LEFT or CENTER): convert it to a TOPLEFT anchor against the same
  -- point of UIParent. The top-left corner sits (-fx * W, (1 - fy) * H)
  -- from the old anchor point, so with the frame's current size the
  -- window does not move at all in this conversion -- it just stops
  -- moving afterwards, when its height starts changing. The height at
  -- drag time was never saved, so this preserves the position as
  -- restored now, not necessarily the exact top edge seen while dragging.
  local w, h = frame:GetWidth(), frame:GetHeight()
  db.point = { "TOPLEFT", rp, x - f[1] * w, y + (1 - f[2]) * h }
  frame:SetPoint("TOPLEFT", UIParent, rp, db.point[3], db.point[4])
end

local function RestorePosition(frame)
  if not X.SecureWriteAllowed() then return end
  if not pcall(PlaceSavedPosition, frame) then
    ClearSavedPoint()
    PlaceSavedPosition(frame)
  end
end

function X.SaveCharacterPoint(key)
  if key and X.Settings.PlainString(key, 128) and X.Settings.CanAdd(db.pointByChar, "pointByChar", key) then
    db.pointByChar[key] = X.Settings.CopyPoint(db.point)
  end
end

local function ResetWindowPosition(frame)
  if not X.SecureWriteAllowed() then return false end
  ClearSavedPoint()
  if frame then RestorePosition(frame) end
  return true
end



-- Grow-up (1.8.0): normally the window hangs from its top-left corner and
-- the list grows downward. With grow-up on, the window stands on its
-- bottom-left corner instead, so the list grows upward and the bottom
-- edge never moves. The saved point records which form it holds.
local function ApplyAnchor(frame)
  -- The main frame is protected: no anchor writes during combat lockdown.
  if not frame or not X.SecureWriteAllowed() then return false end
  local left = frame:GetLeft()
  if not left then return end
  local offset = frame.alignOffset or 0  -- saved point = the full-width spot
  if db.growUp then
    local bottom = frame:GetBottom()
    if not bottom then return end
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
    db.point = { "BOTTOMLEFT", "BOTTOMLEFT", left - offset, bottom }
  else
    local top = frame:GetTop()
    if not top then return end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    db.point = { "TOPLEFT", "BOTTOMLEFT", left - offset, top }
  end
  if db.charPoint then
    local k = X.CharKey()
    X.SaveCharacterPoint(k)
  end
end


function X.PanelWidget(kind, name, parent, template)
  local ok, widget = pcall(CreateFrame, kind, name, parent, template)
  if not ok or not widget then
    widget = CreateFrame(kind, name, parent)
    if template == "UIPanelCloseButton" then widget:SetSize(22, 22) end
  end
  if kind == "EditBox" and widget.SetFontObject then widget:SetFontObject(GameFontHighlight) end
  local role
  if template == "UIPanelCloseButton" then role = "close"
  elseif template == "UIPanelButtonTemplate" or template == "PanelTabButtonTemplate" then role = "button"
  elseif template == "InputBoxTemplate" then role = "edit"
  elseif template == "ButtonFrameTemplate" then role = "panel" end
  if role then X.UIStyle.Register(widget, role) end
  return widget
end

do
  local panels = {}
  local function RestorePanel(widget, key, offset)
    local point = db.rememberPanelPositions and db.panelPoints[key]
    widget:ClearAllPoints()
    if point and UsablePoint(point, widget) and pcall(widget.SetPoint, widget, point[1], UIParent, point[2], point[3], point[4]) then return end
    db.panelPoints[key] = nil
    widget:SetPoint("CENTER", UIParent, "CENTER", 0, offset)
  end

  function X.BindPanelPosition(widget, key, offset)
    panels[key] = { frame = widget, offset = offset }
    RestorePanel(widget, key, offset)
    widget:HookScript("OnShow", function(self) RestorePanel(self, key, offset) end)
    widget:SetScript("OnDragStop", function(self)
      self:StopMovingOrSizing()
      if db.rememberPanelPositions then
        local p, relative, rp, x, y = self:GetPoint(1)
        if relative == UIParent then db.panelPoints[key] = X.Settings.CopyPoint({ p, rp, x, y }) end
      end
    end)
  end

  function X.PanelPositions(mode)
    if mode == "on" then db.rememberPanelPositions = true
    elseif mode == "off" or mode == "reset" then
      if mode == "off" then db.rememberPanelPositions = false end
      wipe(db.panelPoints)
      for key, info in pairs(panels) do RestorePanel(info.frame, key, info.offset) end
    else return false end
    return true
  end
end

X.WindowPosition = { Save = SavePosition, Place = PlaceSavedPosition, Restore = RestorePosition,
  Reset = ResetWindowPosition, ApplyAnchor = ApplyAnchor }
