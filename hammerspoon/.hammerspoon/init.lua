require("hs.ipc") -- enables the `hs` CLI (hs -c "...") and config reloads

-- Keep the native Hammerspoon menu, with a simpler template icon.
-- Retain the image globally so Lua's collector doesn't remove its cached name.
menuBarIcon = hs.image.imageFromPath(hs.configdir .. "/icons/hammer.svg")
if menuBarIcon then
  menuBarIcon:size({ w = 18, h = 18 }):template(true)
  local previousIcon = hs.image.imageFromName("statusicon")
  if previousIcon then
    previousIcon:name("statusicon-previous-" .. hs.timer.absoluteTime())
  end
  assert(menuBarIcon:name("statusicon"), "Could not replace Hammerspoon menu icon")
  hs.menuIcon(false)
  hs.menuIcon(true)
end

toast = require("toast")
notifications = require("notifications")

-- Toast Slack notifications straight from the notification database, Focus or
-- not (needs Full Disk Access; see notifications.lua). Also feeds `sn`.
notifications.start()

-- Secure Input blinds every keyboard event tap (all the fn shortcuts below).
-- Shows 🔒 in the menu bar while it's on, toasts the holder if it sticks, and
-- logs on/off/wake/unlock to ~/.cache/hammerspoon-secure-input.log.
secureinput = require("secureinput")
secureinput.start()

-- Generic toast entry point for scripts:
--   open -g "hammerspoon://toast?title=nvim&msg=done&placement=center&timeout=5"
-- A promise toast: give it an id and a state (loading, success, error), and
-- each later one with that id redraws it in place (see toast.lua):
--   open -g "hammerspoon://toast?id=deploy&state=loading&msg=Deploying…"
--   open -g "hammerspoon://toast?id=deploy&state=success&msg=Deployed&maxLines=2"
hs.urlevent.bind("toast", function(_, params)
  local opts = {
    title = params.title,
    placement = params.placement,
    timeout = tonumber(params.timeout),
    state = params.state,
    maxLines = tonumber(params.maxLines),
  }
  if params.id and params.id ~= "" then
    toast.update(params.id, params.msg or "", opts)
  else
    toast.show(params.msg or "", opts)
  end
end)

-- Kept for ~/.claude/hooks/toast.sh.
hs.urlevent.bind("claudedone", function(_, params)
  toast.show(params.msg or "Claude finished", {
    title = params.title,
    timeout = tonumber(params.timeout),
  })
end)

-- DJI mic button (and the hotkey) toggle hands-free dictation into the
-- frontmost app: Wispr Flow, unless a private module changes wispr.scheme.
-- The old coordinator capture box is shelved; see wispr.lua.
wispr = require("wispr")
wispr.start({ hotkey = { { "ctrl", "alt", "cmd" }, "h" } })

-- In Rex.app, fn chords become the ctrl+alt chords Rex's keys.lua binds; see
-- herdrkeys.lua (named for herdr, whose fn layer it was).
-- fn+q toggles Quick Record from any app through the same Fn-key handler.
-- fn+b toggles vertical wheel/trackpad movement into horizontal scrolling.
herdrkeys = require("herdrkeys")
herdrkeys.start()

-- Window tiling on fn keys herdrkeys leaves free: fn+,/. halves (shift = other
-- screen), fn+g center, fn+f apply app size + center, fn+shift+f save size.
-- Option-F fills the current screen with the focused window; again restores it.
windowtiler = require("windowtiler")
windowtiler.start()

-- Option-1/2/3 toggle Chrome, Rex and Notes; Option-T toggles ExcalidrawZ;
-- Option-Shift-A is left to Lid Awake.
appkeys = require("appkeys")
appkeys.start()

-- Command-shift-1 screenshots Chrome's page content only; other apps keep Shottr's window capture.
chromeshot = require("chromeshot")
chromeshot.start()

-- Rex: cmd-click a file path (~/x, a/b.ts:12, …) to open it in a centered
-- floating Neovim; ctrl-click opens it in the Neovim already in the tab.
-- A mouse tap only: Rex can't bind clicks. See rexlinks.lua and rex-open.
rexlinks = require("rexlinks")
rexlinks.start()

-- Rex: hammerspoon://rex-filter?q=… writes the sidebar's tab Filter box, which
-- Rex has no API for. Rex's cmd+shift+f (dir_focus) uses it to narrow the
-- sidebar to the focused pane's project. Not a key binding; see rexfilter.lua.
rexfilter = require("rexfilter")

-- Option-minus toggles external displays; Option-equals toggles the laptop.
-- Both use Lunar to switch between 0% and 80%.
-- Run asynchronously so Lunar's DDC calls don't block other global hotkeys.
-- A Lunar call that hangs would otherwise swallow every later press, so a
-- task older than 10s is killed and the next press starts fresh.
local brightnessTask, brightnessStarted
local function toggleBrightness(displayFilter)
  if brightnessTask and brightnessTask:isRunning() then
    if hs.timer.secondsSinceEpoch() - brightnessStarted < 10 then return end
    brightnessTask:terminate()
  end
  local task
  task = hs.task.new("/bin/bash", function(exitCode, stdout, stderr)
    if brightnessTask == task then brightnessTask = nil end
    if exitCode ~= 0 then
      local reason = ((stderr or "") .. (stdout or "")):gsub("%s+$", "")
      hs.alert.show("Lunar brightness toggle failed" .. (reason ~= "" and (": " .. reason) or ""), 4)
      print("Lunar brightness toggle (" .. displayFilter .. "): " .. reason)
    end
  end, { os.getenv("HOME") .. "/Code/extensions/toggle-brightness.sh", displayFilter })
  brightnessTask, brightnessStarted = task, hs.timer.secondsSinceEpoch()
  task:start()
end

hs.hotkey.bind({ "alt" }, "-", function()
  toggleBrightness("external")
end)
hs.hotkey.bind({ "alt" }, "=", function()
  toggleBrightness("builtin")
end)

-- Machine-local modules that stay out of Git: every *.lua in
-- ~/.config/hammerspoon/private/ (stowed from a private dotfiles dir) runs here,
-- in name order, after everything above, so it can adjust those modules
-- (e.g. wispr.scheme). An error in one is printed to the console and skipped.
local privateDir = os.getenv("HOME") .. "/.config/hammerspoon/private"
if hs.fs.attributes(privateDir, "mode") == "directory" then
  local files = {}
  for name in hs.fs.dir(privateDir) do
    if name:match("%.lua$") then table.insert(files, name) end
  end
  table.sort(files)
  for _, name in ipairs(files) do
    local ok, err = pcall(dofile, privateDir .. "/" .. name)
    if not ok then print("private/" .. name .. ": " .. tostring(err)) end
  end
end

hs.alert.show("Hammerspoon loaded")
