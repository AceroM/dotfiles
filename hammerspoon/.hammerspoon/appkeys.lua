-- Option-key app launchers, from a raw keyDown tap.
--
--   alt+1         Google Chrome
--   alt+2         Rex
--   alt+3         Notes
--   alt+t         ExcalidrawZ, the offline Excalidraw app
--
-- Each key focuses its app, launching it if needed, and hides it when it is
-- already frontmost. These replaced Raycast's app hotkeys.
--
-- Option-A types å again (agent pages moved to `af`), and Option-Shift-A is
-- left to Lid Awake's own hotkey (~/temp/dots/apps/lid-awake).
--
-- An event tap sees the key before app hotkeys (Raycast's included), so these
-- win even if another app still claims the same keys. Secure Input blinds the
-- tap, as it does every tap here (see secureinput.lua).
--
-- Usage from init.lua:
--   appkeys = require("appkeys")
--   appkeys.start()

local M = {}

M.apps = {
  ["1"] = "com.google.Chrome",
  ["2"] = "com.superlogical.rex",
  ["3"] = "com.apple.Notes",
  t = "com.chocoford.excalidraw", -- ExcalidrawZ (brew cask excalidrawz)
}

function M.toggle(bundleID)
  local app = hs.application.get(bundleID)
  if app and app:isFrontmost() then return app:hide() end
  hs.application.launchOrFocusByBundleID(bundleID)
end

function M.start()
  if M.tap then M.tap:stop() end
  local byKeyCode = {}
  for key, bundleID in pairs(M.apps) do
    byKeyCode[hs.keycodes.map[key]] = bundleID
  end
  M.tap = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, function(e)
    local bundleID = byKeyCode[e:getKeyCode()]
    if not bundleID or not e:getFlags():containExactly({ "alt" }) then return false end
    -- Swallow key repeat so holding the keys doesn't type ¡ ™ £ †.
    if e:getProperty(hs.eventtap.event.properties.keyboardEventAutorepeat) == 0 then
      hs.timer.doAfter(0, function() M.toggle(bundleID) end)
    end
    return true
  end):start()
  return M
end

return M
