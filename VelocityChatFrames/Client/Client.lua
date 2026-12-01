-- Velocity Chat Frames: the client interface. Flavour files implement exactly these methods;
-- Client_Select.lua binds the right one onto NS.Client. Never branch on flavour at a use site.
local ADDON_NAME, NS = ...

local Client = {}
NS.Client = Client
NS.ClientFlavours = {}

Client.INTERFACE = {
  "PlayerKey",            -- UnitGUID("player")
  "PlayerDisplayName",    -- Era "Kuro"; Forever "Kuro Oakheart"
  "PlayerFirstName",      -- UnitName("player"): what chat sender names compare against
  "TabRestAlpha",         -- (tab, isSelected) -> the stock no-mouse alpha for that tab
  "ScrollColumnButtons",  -- (chatFrameName) -> list of the window's scroll/minimize buttons (names differ per client)
  "WhisperScopeKey",      -- the set of characters that share a whisper journal: Era = realm, Forever = account
  "CanSenseHover",        -- () -> true if a chat frame can get OnEnter/OnLeave while passing motion to the world
  "SetHoverSensing",      -- (frame, on) -> apply/remove pass-through motion sensing on a chat frame
  "SetLineFadeDuration",  -- (frame, secs) -> per-line fade-out duration, where the client exposes it
  "ScrollToBottomButton", -- (frame) -> the corner scroll-to-bottom Button: Forever = stock frame.ScrollToBottomButton; Era = ours (.vcfOwned)
}