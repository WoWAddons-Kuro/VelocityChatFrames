-- Velocity Chat Frames: WoW Forever (Mainline-shaped UI, 16001).
local ADDON_NAME, NS = ...

local impl = {}
NS.ClientFlavours.forever = impl

function impl.PlayerKey() return UnitGUID("player") end

function impl.PlayerDisplayName()
  local name, surname = UnitNameUnmodified("player")
  if surname and surname ~= "" then return name .. " " .. surname end
  return name
end

function impl.PlayerFirstName() return UnitName("player") end
-- Forever is a single realm; every character on the account shares the journal.
function impl.WhisperScopeKey() return "account" end

-- Mainline stores per-tab alphas; GetTabAlphas returns mouseOver, noMouse.
function impl.TabRestAlpha(tab, isSelected)
  if ChatFrameUtil and ChatFrameUtil.GetTabAlphas then
    local _, noMouse = ChatFrameUtil.GetTabAlphas(tab)
    if noMouse then return noMouse end
  end
  return isSelected and CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA or CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA
end

-- Forever: all four buttons are children of ChatFrameNButtonFrame (FloatingChatFrame.Mainline.xml 491-506).
local FOREVER_BUTTON_SUFFIXES = { "ButtonFrameUpButton", "ButtonFrameDownButton", "ButtonFrameBottomButton", "ButtonFrameMinimizeButton" }
function impl.ScrollColumnButtons(chatFrameName)
  local out = {}
  for _, suffix in ipairs(FOREVER_BUTTON_SUFFIXES) do
    local f = _G[chatFrameName .. suffix]; if f then table.insert(out, f) end
  end
  return out
end

-- Forever: ScrollingMessageFrame has SetPropagateMouseMotion / SetMouseMotionEnabled, so a window can
-- see OnEnter/OnLeave while the world beneath still gets the pointer (hover cursor, tooltips).
function impl.CanSenseHover()
  return ChatFrame1 ~= nil and ChatFrame1.SetPropagateMouseMotion ~= nil
end

function impl.SetHoverSensing(frame, on)
  if frame.SetMouseMotionEnabled then frame:SetMouseMotionEnabled(on) end
  if frame.SetPropagateMouseMotion then frame:SetPropagateMouseMotion(on) end
end

-- Forever: ScrollingMessageFrameMixin:SetFadeDuration (ScrollingMessageFrame.lua 278).
function impl.SetLineFadeDuration(frame, secs)
  if frame.SetFadeDuration then frame:SetFadeDuration(secs) end
end

-- Forever: stock corner button (FloatingChatFrame.Mainline.xml 511); ChatFrameMixin:OnUpdate
-- pulses its Flash while not AtBottom(). Nothing for us to drive.
function impl.ScrollToBottomButton(frame) return frame.ScrollToBottomButton end