-- Rex config: Rex のデフォルトのキー割り当てを基本とし、以下だけ足す。

-- shift+enter で改行を送る（Claude Code などで使う）
rex.bind("shift+enter", "pane.send_key", { key = "ctrl+j" })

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
