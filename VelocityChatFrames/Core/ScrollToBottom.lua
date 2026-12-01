-- Velocity Chat Frames: scrolled-up windows.
--
-- 1. The corner scroll-to-bottom indicator. Visible only while a window is scrolled up (not
--    AtBottom()), pulsing like Forever's stock button; gone the moment it is back at the bottom.
--    Forever: the stock frame.ScrollToBottomButton is driven by ChatFrameMixin:OnUpdate; we do nothing.
--    Era: Client_ClassicEra builds one (button.vcfOwned) and this module drives it.
-- 2. The scrolled-up timeout. A window left scrolled up for ScrolledUpTimeoutSeconds with no scroll
--    wheel input in ANY window and no typing snaps to the bottom with every line stamped "due", so
--    the page fades out from that moment under stock per-line fading.
-- The indicator hangs off hooksecurefunc(frame, "SetScrollOffset"); the timeout is reset only by
-- explicit input (wheel, click, typing). See SPECS\03_Behaviour.md "Scroll-to-bottom indicator".
local ADDON_NAME, NS = ...
local Settings, Windows = NS.Settings, NS.Windows

local ScrollToBottom = {}
NS.ScrollToBottom = ScrollToBottom

-- Indicator ------------------------------------------------------------------------------------
local function UpdateIndicator(rec)
  local b = rec and rec.scrollToBottom
  if not (b and b.vcfOwned) then return end
  local shown = Settings.IsEnabled() and rec.frame:IsShown() and not rec.frame:AtBottom()
  if shown then
    b:Show()
    b:SetAlpha(1)
    b:EnableMouse(true)
    b.Flash:Show()
    if not b.Flash.FlashAnim:IsPlaying() then b.Flash.FlashAnim:Play() end
  else
    b.Flash.FlashAnim:Stop()
    b.Flash:Hide()
    b:EnableMouse(false)
    b:Hide()
  end
end
ScrollToBottom.Update = UpdateIndicator

-- Timeout --------------------------------------------------------------------------------------
local VCF_ScrolledUpTimer = nil          -- C_Timer handle; one for all windows
local VCF_FadingOut = {}                 -- rec -> true while its return-to-bottom fade is in flight

local function TimeoutSecs()
  local v = Settings.Get().ScrolledUpTimeoutSeconds
  if v == nil then v = 90 end
  return v
end

local function AnyScrolledUp()
  for _, rec in ipairs(Windows.All()) do
    if rec.frame:IsShown() and not rec.frame:AtBottom() then return true end
  end
  return false
end

local function Typing()
  local box = ACTIVE_CHAT_EDIT_BOX or (ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow())
  return box ~= nil and box:IsShown() and box:HasFocus()
end

local function CancelTimer()
  if VCF_ScrolledUpTimer then VCF_ScrolledUpTimer:Cancel(); VCF_ScrolledUpTimer = nil end
end

-- Snap to the bottom, then let the stock per-line fade take everything out. Order matters: a frame
-- alpha fade followed by the snap popped the window back, because lines that arrived while scrolled
-- up are younger than LineFadeSeconds and show at full alpha the moment they are in view. Instead:
--   1. stamp every history entry AND overrideFadeTimestamp to (now - TimeVisible): every line is
--      exactly "due" (ScrollingMessageFrame.lua 646-647 uses max(entry.timestamp, override));
--   2. SetScrollOffset(0) (NOT ScrollToBottom(), which calls ResetAllFadeTimes and would undo 1);
--   3. the deferred RefreshDisplay computes alpha 1 falling to 0 over LineFadeDurationSeconds.
-- Lines that were already faded stay faded; the new page fades out from the moment it appears.
local function ReturnToBottom(rec)
  local f = rec.frame
  if VCF_FadingOut[rec] or not f:IsShown() or f:AtBottom() then return end
  local due = GetTime() - (f.GetTimeVisible and f:GetTimeVisible() or 15)
  if f.ForEachMessage then
    f:ForEachMessage(function(entry)
      if entry.timestamp and entry.timestamp > due then entry.timestamp = due end
    end)
  end
  if (f.overrideFadeTimestamp or 0) > due then f.overrideFadeTimestamp = due end
  f:SetScrollOffset(0)
  f.oldestFadingLineTimestamp = due    -- stock UpdateFading recomputes at once rather than waiting for the old "due" time
end

local function OnTimeout()
  VCF_ScrolledUpTimer = nil
  if not Settings.IsEnabled() or TimeoutSecs() <= 0 then return end
  if Typing() or (NS.Reveal and NS.Reveal.InEditMode and NS.Reveal.InEditMode()) then
    ScrollToBottom.ResetTimer(); return      -- not idle: try again after another full period
  end
  for _, rec in ipairs(Windows.All()) do
    if rec.frame:IsShown() and not rec.frame:AtBottom() then ReturnToBottom(rec) end
  end
end

-- Any scroll in any window, or any typing, restarts the clock for every scrolled-up window.
function ScrollToBottom.ResetTimer()
  CancelTimer()
  if not Settings.IsEnabled() then return end
  local secs = TimeoutSecs()
  if secs <= 0 or not AnyScrolledUp() then return end
  VCF_ScrolledUpTimer = C_Timer.NewTimer(secs, OnTimeout)
end

-- Wiring ---------------------------------------------------------------------------------------
-- Offset changes drive the INDICATOR only. They are not "input": stock AddMessage calls ScrollUp()
-- on a scrolled-up window to keep the view in place (ScrollingMessageFrame.lua 12-13), so in combat
-- the offset changes every line and a timer keyed on it never expired. Input = the mouse wheel over
-- a window (or its tab) and typing; both are explicit user acts.
local function OnUserInput() ScrollToBottom.ResetTimer() end

function ScrollToBottom.ApplyAll()
  for _, rec in ipairs(Windows.All()) do UpdateIndicator(rec) end
  ScrollToBottom.ResetTimer()
end

local function Hook(rec)
  if rec.frame.vcfScrollHooked then return end
  rec.frame.vcfScrollHooked = true
  hooksecurefunc(rec.frame, "SetScrollOffset", function() UpdateIndicator(rec) end)
  -- Show/Hide of the window (dock tab switch) does not touch the offset; follow it too.
  rec.frame:HookScript("OnShow", function() UpdateIndicator(rec) end)
  rec.frame:HookScript("OnHide", function() UpdateIndicator(rec); ScrollToBottom.ResetTimer() end)
  -- The wheel is the input. Reveal.lua gives tabs an OnMouseWheel too, so hook both.
  rec.frame:HookScript("OnMouseWheel", OnUserInput)
  if rec.tab then
    if rec.tab:GetScript("OnMouseWheel") then rec.tab:HookScript("OnMouseWheel", OnUserInput)
    else rec.tab:EnableMouseWheel(true); rec.tab:SetScript("OnMouseWheel", OnUserInput) end
  end
  if rec.scrollToBottom then rec.scrollToBottom:HookScript("OnClick", OnUserInput) end
  UpdateIndicator(rec)
end

local function HookTyping()
  for i = 1, (NUM_CHAT_WINDOWS or 10) do
    local box = _G["ChatFrame" .. i .. "EditBox"]
    if box and not box.vcfScrollTimeoutHooked then
      box.vcfScrollTimeoutHooked = true
      box:HookScript("OnEditFocusGained", OnUserInput)
      box:HookScript("OnTextChanged", OnUserInput)
      box:HookScript("OnEditFocusLost", OnUserInput)      -- done typing: the idle period starts now
    end
  end
end

function ScrollToBottom.Init()
  for _, rec in ipairs(Windows.All()) do Hook(rec) end
  Windows.OnNewRecord(Hook)
  HookTyping()
  ScrollToBottom.ResetTimer()
end

Settings.OnChange("Enabled", ScrollToBottom.ApplyAll)
Settings.OnChange("ScrolledUpTimeoutSeconds", ScrollToBottom.ResetTimer)