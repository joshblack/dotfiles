-- Keep Rex defaults; add custom bindings and actions here.
rex.bind("cmd+alt+h", "pane.focus.left")
rex.bind("cmd+alt+j", "pane.focus.down")
rex.bind("cmd+alt+k", "pane.focus.up")
rex.bind("cmd+alt+l", "pane.focus.right")

rex.action{
  name = "copilot_tab",
  title = "Open Copilot Tab",
  run = function(ctx)
    local terminal = "com.superlogical.terminal"
    local process = rex.block.call(terminal, "process", {})
    local foreground = process and process.foreground

    local window = assert(rex.session.new_window{
      window_label = "Copilot",
      focus = true,
      layout = rex.layout.block{
        flavor = terminal .. ".shell",
        options = {
          command = { "copilot" },
          cwd = foreground and foreground.cwd,
          interactive = true,
        },
      },
    })

    -- The app restores the previous tab when the palette closes, so select
    -- the new tab after this action returns.
    if ctx.client_id then
      local app_bin = os.getenv("HOME")
        .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"

      assert(rex.exec.start({
        "/bin/sh",
        "-c",
        'PATH="$PATH:$4"; sleep 0.3; exec rex -C "$1" do session.select session_id="$2" window_id="$3"',
        "sh",
        ctx.client_id,
        ctx.session_id,
        window.window_id,
        app_bin,
      }, {
        detach = true,
      }))
    end

    return window
  end,
}
