-- Option-key app launchers, from a raw keyDown tap.
--
--   alt+1         Google Chrome
--   alt+2         Rex
--   alt+3         Notes
--   alt+t         ExcalidrawZ, the offline Excalidraw app
--   alt+m         Wispr Flow (its window; dictation stays on ctrl+alt+cmd+h, see wispr.lua)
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
  m = "com.electron.wispr-flow",
}

-- Apps started through a script instead of a plain launch, when not running.
-- chrome-silent adds --silent-debugger-extension-api, which hides the
-- "browser-use started debugging this browser" bar.
M.launchers = {
  ["com.google.Chrome"] = os.getenv("HOME") .. "/.local/bin/chrome-silent",
}

function M.toggle(bundleID)
  local app = hs.application.get(bundleID)
  if app and app:isFrontmost() then return app:hide() end
  local launcher = M.launchers[bundleID]
  if not app and launcher and hs.fs.attributes(launcher) then
    return hs.task.new(launcher, nil):start()
  end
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
