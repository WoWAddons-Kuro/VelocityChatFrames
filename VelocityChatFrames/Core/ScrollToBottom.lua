-- Velocity Chat Frames: the corner scroll-to-bottom indicator. Visible only while a window is
-- scrolled up (not AtBottom()), pulsing like Forever's stock button; gone the moment it is back at
-- the bottom. See SPECS\03_Behaviour.md "Scroll-to-bottom indicator".
--
-- Forever: the stock frame.ScrollToBottomButton is driven by ChatFrameMixin:OnUpdate; we do nothing.
-- Era: Client_ClassicEra builds one (button.vcfOwned) and this module drives it from a hook on
-- SetScrollOffset, the single choke point for every scroll change (ScrollingMessageFrame.lua 202).
local ADDON_NAME, NS = ...
local Settings, Windows = NS.Settings, NS.Windows

local ScrollToBottom = {}
NS.ScrollToBottom = ScrollToBottom

local function Update(rec)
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
ScrollToBottom.Update = Update

function ScrollToBottom.ApplyAll()
  for _, rec in ipairs(Windows.All()) do Update(rec) end
end

local function Hook(rec)
  local b = rec.scrollToBottom
  if not (b and b.vcfOwned) or rec.frame.vcfScrollHooked then return end
  rec.frame.vcfScrollHooked = true
  hooksecurefunc(rec.frame, "SetScrollOffset", function() Update(rec) end)
  -- Show/Hide of the window (dock tab switch) does not touch the offset; follow it too.
  rec.frame:HookScript("OnShow", function() Update(rec) end)
  rec.frame:HookScript("OnHide", function() Update(rec) end)
  Update(rec)
end

function ScrollToBottom.Init()
  for _, rec in ipairs(Windows.All()) do Hook(rec) end
  Windows.OnNewRecord(Hook)
end

Settings.OnChange("Enabled", ScrollToBottom.ApplyAll)