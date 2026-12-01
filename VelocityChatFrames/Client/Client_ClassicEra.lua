-- Velocity Chat Frames: Classic Era (1.15.x).
local ADDON_NAME, NS = ...

local impl = {}
NS.ClientFlavours.classic_era = impl

function impl.PlayerKey() return UnitGUID("player") end
function impl.PlayerDisplayName() return UnitName("player") end
function impl.PlayerFirstName() return UnitName("player") end
-- Whispers cannot cross realms on Era, so the shared journal is per realm.
function impl.WhisperScopeKey() return "realm:" .. ((GetNormalizedRealmName and GetNormalizedRealmName()) or GetRealmName() or "?") end


function impl.TabRestAlpha(tab, isSelected)
  if ChatFrameUtil and ChatFrameUtil.GetTabAlphas then
    local _, noMouse = ChatFrameUtil.GetTabAlphas(tab)
    if noMouse then return noMouse end
  end
  if tab and tab.noMouseAlpha then return tab.noMouseAlpha end
  return isSelected and CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA or CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA
end

-- Era: scroll arrows live in ChatFrameNButtonFrame, but the minimize button is a child of the chat
-- frame itself (FloatingChatFrameMinimizeButtonMixin:OnLoad uses self:GetParent() as the chat frame).
local ERA_BUTTON_SUFFIXES = { "ButtonFrameUpButton", "ButtonFrameDownButton", "ButtonFrameBottomButton", "MinimizeButton" }
function impl.ScrollColumnButtons(chatFrameName)
  local out = {}
  for _, suffix in ipairs(ERA_BUTTON_SUFFIXES) do
    local f = _G[chatFrameName .. suffix]; if f then table.insert(out, f) end
  end
  return out
end

-- Era 1.15.x ships the same live ScrollingMessageFrame.lua (byte-identical, see 00_Overview), so the
-- motion-propagation API is present too. Feature-detected in case a build drops it.
function impl.CanSenseHover()
  return ChatFrame1 ~= nil and ChatFrame1.SetPropagateMouseMotion ~= nil
end

function impl.SetHoverSensing(frame, on)
  if frame.SetMouseMotionEnabled then frame:SetMouseMotionEnabled(on) end
  if frame.SetPropagateMouseMotion then frame:SetPropagateMouseMotion(on) end
end

-- Era: ScrollingMessageFrameMixin:SetFadeDuration (ScrollingMessageFrame.lua 278).
function impl.SetLineFadeDuration(frame, secs)
  if frame.SetFadeDuration then frame:SetFadeDuration(secs) end
end

-- Era has no corner scroll-to-bottom button (its "scroll to end" is in the button column, which
-- HideScrollButtons removes). Build one shaped like Forever's (FloatingChatFrame.Mainline.xml 511):
-- 17x15 at the window's bottom-right, a Flash texture with a looping FlashAnim so Reveal.ApplyChrome's
-- "leave it alone while flashing" check works unchanged. Stored as frame.vcfScrollToBottom, NEVER as
-- frame.ScrollToBottomButton, which Era's FCF_UpdateScrollbarAnchors reads.
local ATLAS_NORMAL, ATLAS_OVER, ATLAS_DOWN =
  "minimal-scrollbar-arrow-returntobottom", "minimal-scrollbar-arrow-returntobottom-over", "minimal-scrollbar-arrow-returntobottom-down"
local FALLBACK_UP, FALLBACK_DOWN = "Interface\\ChatFrame\\UI-ChatIcon-ScrollEnd-Up", "Interface\\ChatFrame\\UI-ChatIcon-ScrollEnd-Down"

local function HasAtlas(name)
  return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function SetArt(tex, atlas, file)
  if HasAtlas(atlas) then tex:SetAtlas(atlas, true) else tex:SetTexture(file) end
end

function impl.ScrollToBottomButton(frame)
  if frame.vcfScrollToBottom then return frame.vcfScrollToBottom end
  local b = CreateFrame("Button", nil, frame)
  b.vcfOwned = true
  b:SetSize(17, 15)
  b:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
  b:SetFrameLevel(frame:GetFrameLevel() + 5)
  b:SetNormalTexture(HasAtlas(ATLAS_NORMAL) and "" or FALLBACK_UP)
  SetArt(b:GetNormalTexture(), ATLAS_NORMAL, FALLBACK_UP)
  b:SetPushedTexture(HasAtlas(ATLAS_DOWN) and "" or FALLBACK_DOWN)
  SetArt(b:GetPushedTexture(), ATLAS_DOWN, FALLBACK_DOWN)
  b:SetHighlightTexture(HasAtlas(ATLAS_OVER) and "" or "Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  SetArt(b:GetHighlightTexture(), ATLAS_OVER, "Interface\\Buttons\\UI-Common-MouseHilight")
  if not HasAtlas(ATLAS_NORMAL) then
    for _, t in ipairs({ b:GetNormalTexture(), b:GetPushedTexture(), b:GetHighlightTexture() }) do t:SetAllPoints(b) end
  end

  local flash = b:CreateTexture(nil, "OVERLAY")
  flash:SetBlendMode("ADD")
  SetArt(flash, ATLAS_NORMAL, FALLBACK_UP)
  if not HasAtlas(ATLAS_NORMAL) then flash:SetAllPoints(b) end
  flash:Hide()
  local anim = flash:CreateAnimationGroup()
  anim:SetLooping("REPEAT")
  local interval = (ChatFrameConstants and ChatFrameConstants.ScrollToBottomFlashInterval) or 0.5
  local fadeIn = anim:CreateAnimation("Alpha"); fadeIn:SetOrder(1); fadeIn:SetDuration(0.1); fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1); fadeIn:SetEndDelay(interval)
  local fadeOut = anim:CreateAnimation("Alpha"); fadeOut:SetOrder(2); fadeOut:SetDuration(0.1); fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0); fadeOut:SetEndDelay(interval)
  flash.FlashAnim = anim
  b.Flash = flash

  b:SetScript("OnClick", function(self)
    PlaySound(SOUNDKIT.IG_CHAT_BOTTOM)
    self:GetParent():ScrollToBottom()
  end)
  b:Hide()
  frame.vcfScrollToBottom = b
  return b
end