-- Rex config migrated from zellij, Herdr, Ghostty, WezTerm and iTerm2.
-- By decision, alt+up, alt+down, ctrl+t (Herdr vs zellij) and alt+left, alt+right
-- (zellij vs WezTerm) are left to Rex's defaults at the top level.

rex.action{
  name  = "then_normal",
  title = "Run an action and return to normal mode",
  args  = { action = "string", args = "object?" },
  run   = function(ctx, args)
    rex.client.queue(args.action, args.args or {})
    rex.client.queue("client.mode.exit_all")
  end,
}

----------------------------------------------------------------------
-- Ghostty (~/.config/ghostty/config.ghostty)
----------------------------------------------------------------------
rex.bind("cmd+up", "pane.focus", { direction = "up" })
rex.bind("cmd+down", "pane.focus", { direction = "down" })
rex.bind("cmd+left", "pane.focus", { direction = "left" })
rex.bind("cmd+right", "pane.focus", { direction = "right" })

----------------------------------------------------------------------
-- WezTerm (~/.config/wezterm/wezterm.lua)
----------------------------------------------------------------------
rex.bind("shift+enter", "pane.send_key", { key = "ctrl+j" }) -- :47 SendString("\n")

----------------------------------------------------------------------
-- zellij (~/.config/zellij/config.kdl)
----------------------------------------------------------------------
local modes = { "resize", "pane", "move", "tab", "tmux" }
for _, m in ipairs(modes) do
  rex.mode(m, { exclusive = true })
end

-- Normal mode (no Rex mode): mode entry keys and shared_except "locked"
rex.bind("ctrl+p", "client.mode.enter", { name = "pane" })   -- :191
rex.bind("ctrl+n", "client.mode.enter", { name = "resize" }) -- :194
rex.bind("ctrl+h", "client.mode.enter", { name = "move" })   -- :206
rex.bind("ctrl+b", "client.mode.enter", { name = "tmux" })   -- :209
rex.bind("alt+n", "pane.split", { direction = "auto" })      -- :175
rex.bind("alt+i", "client.tab.move", { direction = "backward" }) -- :176
rex.bind("alt+o", "client.tab.move", { direction = "forward" })  -- :177
rex.bind("alt+h", "pane.focus", { direction = "left" })      -- :178
rex.bind("alt+l", "pane.focus", { direction = "right" })     -- :179
rex.bind("alt+j", "pane.focus", { direction = "down" })      -- :180
rex.bind("alt+k", "pane.focus", { direction = "up" })        -- :181

-- Keys shared by every Rex mode made from a zellij mode
local enter_keys = {
  pane = "ctrl+p", resize = "ctrl+n", move = "ctrl+h", tab = "ctrl+t", tmux = "ctrl+b",
}
for _, m in ipairs(modes) do
  -- shared_except "locked" (:172-185)
  rex.bind(m .. "/alt+n", "pane.split", { direction = "auto" })
  rex.bind(m .. "/alt+i", "client.tab.move", { direction = "backward" })
  rex.bind(m .. "/alt+o", "client.tab.move", { direction = "forward" })
  rex.bind(m .. "/alt+h", "pane.focus", { direction = "left" })
  rex.bind(m .. "/alt+left", "pane.focus", { direction = "left" })
  rex.bind(m .. "/alt+l", "pane.focus", { direction = "right" })
  rex.bind(m .. "/alt+right", "pane.focus", { direction = "right" })
  rex.bind(m .. "/alt+j", "pane.focus", { direction = "down" })
  rex.bind(m .. "/alt+down", "pane.focus", { direction = "down" })
  rex.bind(m .. "/alt+k", "pane.focus", { direction = "up" })
  rex.bind(m .. "/alt+up", "pane.focus", { direction = "up" })
  -- shared_except "normal" "locked" (:188)
  rex.bind(m .. "/enter", "client.mode.exit_all")
  rex.bind(m .. "/esc", "client.mode.exit_all")
  -- shared_except "<mode>" "locked" (:191-209): enter the other modes
  for target, key in pairs(enter_keys) do
    if target ~= m then
      rex.bind(m .. "/" .. key, "client.mode.enter", { name = target })
    end
  end
end

-- resize (:12-24)
rex.bind("resize/ctrl+n", "client.mode.exit_all")
for key, dir in pairs({ h = "left", left = "left", j = "down", down = "down",
                        k = "up", up = "up", l = "right", right = "right" }) do
  rex.bind("resize/" .. key, "pane.resize", { direction = dir })
end

-- pane (:25-42)
rex.bind("pane/ctrl+p", "client.mode.exit_all")
for key, dir in pairs({ h = "left", left = "left", l = "right", right = "right",
                        j = "down", down = "down", k = "up", up = "up" }) do
  rex.bind("pane/" .. key, "pane.focus", { direction = dir })
end
rex.bind("pane/p", "pane.focus_next")
rex.bind("pane/n", "then_normal", { action = "pane.split", args = { direction = "auto" } })
rex.bind("pane/d", "then_normal", { action = "pane.split", args = { direction = "down" } })
rex.bind("pane/r", "then_normal", { action = "pane.split", args = { direction = "right" } })
rex.bind("pane/x", "then_normal", { action = "pane.close" })
rex.bind("pane/f", "then_normal", { action = "pane.zoom" })
rex.bind("pane/c", "then_normal", { action = "pane.rename" })

-- move (:43-51)
rex.bind("move/ctrl+h", "client.mode.exit_all")
for key, dir in pairs({ h = "left", left = "left", j = "down", down = "down",
                        k = "up", up = "up", l = "right", right = "right" }) do
  rex.bind("move/" .. key, "pane.move", { direction = dir })
end

-- tab (:52-73)
rex.bind("tab/ctrl+t", "client.mode.exit_all")
rex.bind("tab/r", "then_normal", { action = "client.tab.rename" })
for _, key in ipairs({ "h", "left", "up", "k" }) do
  rex.bind("tab/" .. key, "client.tab.previous")
end
for _, key in ipairs({ "l", "right", "down", "j" }) do
  rex.bind("tab/" .. key, "client.tab.next")
end
rex.bind("tab/n", "then_normal", { action = "client.tab.new" })
rex.bind("tab/x", "then_normal", { action = "client.tab.close" })
rex.bind("tab/b", "then_normal", { action = "pane.move_to_new_tab" })
for i = 1, 9 do
  rex.bind("tab/" .. i, "then_normal", { action = "client.tab.goto", args = { index = i } })
end

-- tmux (:148-170)
rex.bind("tmux/ctrl+b", "then_normal", { action = "pane.send_key", args = { key = "ctrl+b" } })
rex.bind("tmux/shift+'", "then_normal", { action = "pane.split", args = { direction = "down" } })
rex.bind("tmux/shift+5", "then_normal", { action = "pane.split", args = { direction = "right" } })
rex.bind("tmux/z", "then_normal", { action = "pane.zoom" })
rex.bind("tmux/c", "then_normal", { action = "client.tab.new" })
rex.bind("tmux/,", "then_normal", { action = "client.tab.rename" })
rex.bind("tmux/p", "then_normal", { action = "client.tab.previous" })
rex.bind("tmux/n", "then_normal", { action = "client.tab.next" })
for key, dir in pairs({ left = "left", right = "right", down = "down", up = "up",
                        h = "left", l = "right", j = "down", k = "up" }) do
  rex.bind("tmux/" .. key, "then_normal", { action = "pane.focus", args = { direction = dir } })
end
rex.bind("tmux/o", "pane.focus_next")
rex.bind("tmux/x", "then_normal", { action = "pane.close" })

----------------------------------------------------------------------
-- cmd+n: フォーカス中のペインのディレクトリで新しいセッションを開く
----------------------------------------------------------------------
rex.action{
  name  = "session_new_here",
  title = "New Session Here",
  run   = function(ctx, args)
    local options = {}
    if ctx.block_id ~= nil then
      local r, err = rex.call("block.method", {
        session_id = ctx.session_id, block_id = ctx.block_id, method = "pwd",
      })
      if err ~= nil then error("pwd failed: " .. err, 0) end
      if r.pwd == nil then error("focused pane has not reported a directory", 0) end
      local dir = r.pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(h)
        return string.char(tonumber(h, 16))
      end)
      options.cwd = dir
    end
    local s, err = rex.call("session.create", {
      initial_windows = { { layout = { block = {
        flavor = "com.superlogical.terminal.shell", options = options,
      } } } },
    })
    if err ~= nil then error("session.create failed: " .. err, 0) end
    rex.client.queue("session.select", { session_id = s.session_id })
  end,
}
rex.bind("cmd+n", "session_new_here")
