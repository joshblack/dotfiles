# Rex custom blocks (Lua)

Notes on the experimental Lua block API, found by probing Rex Server
`1.1.0-preview.4` (API revision 69). There are no official docs yet. The
changelog only says: "Blocks are declared with `rex.block_type` and draw their
terminal UI with `rex.tui` ... This isn't documented yet." Check these notes
again when Rex updates.

## Declare a plugin

In `init.lua`:

```lua
rex.plugin{ name = "com.example.notes", module = "notes" }
```

- `module` resolves against this folder: `notes.lua` or `notes/init.lua`.
- `require` works inside the plugin (`require("notes.parse")` loads
  `notes/parse.lua`).
- Rex runs each plugin as its own process (`rex __internal lua-plugin`).
- `rex.plugin` and `rex.block_type` work only while the file loads.

## Declare a block type

```lua
rex.block_type{
  name = "com.example.notes.viewer", -- <creator>.<flavor>, at least 3 labels
  title = "Notes",
  description = "Shows notes",
  create = function(self) end,       -- runs on create AND on restore
  draw = function(self, frame) end,
  keys = { j = function(self) end },
  repeats = { "j" },                 -- keys that repeat while held
  methods = {
    reload = { title = "Reload", keys = "r", run = function(self) end },
    open = {
      title = "Open File",
      args = { path = "string", cwd = "string?" },
      run = function(self, args) end,
    },
  },
}
```

- The name must have a creator with at least two labels plus a flavor. Plain
  `"probe"` fails with "must be a creator name with at least two labels and a
  flavor, such as \"example.demo.counter\"".
- The flavor is the full name: `rex block new com.example.notes.viewer`.
- Rex ignores unsupported fields and logs a warning for each one. Fields it
  rejected in preview.4: `init`, `setup`, `start`, `open`, `load`, `restore`,
  `resume`, `drop`, `accepts_drops`, `icon`.
- Method `args` must be declared. Without `args`, `run` gets `{}` even when the
  caller passes values. The third `run` argument is the caller
  (`client_id`, `principal`).
- Methods appear in `rex block inspect` and run with
  `rex block call -b BLOCK METHOD '{"path":"..."}'`.
- `on = { event = fn }` exists for events. Validation messages mention it, but
  these notes don't cover it.

## The block (`self`)

| Field | Notes |
| --- | --- |
| `self.id` | Full block ID. |
| `self.options` | JSON object from `rex block new FLAVOR '{...}'`. |
| `self.state` | Saved table. Rex writes it about 2 s after a callback changes it, and it survives plugin restarts. Must encode as JSON. |
| `self.cache` | Table that isn't saved. Cleared on restart, so rebuild it in `create`. |
| `self:every(seconds, fn)` | Repeating timer. `fn(self)` runs, then the block redraws. |
| `self:after`, `self:emit`, `self:input`, `self:close` | Exist; not explored. |

- After a key, method, or timer callback, Rex calls `draw` again.
- `draw` can't use the disk: `rex.fs.read` fails there. Read files in
  `create`, keys, methods, or timers, and keep the result in `self.cache`.
- Each `rex.fs` call has a 250 ms limit.
- `rex.session.set_block_label{ block_id = self.id, label = "..." }` works from
  a plugin.

## Drawing (`frame`)

- `frame.width`, `frame.height`. Coordinates start at 1.
- `frame:print(x, y, ...)` takes strings, numbers, spans, or `style, text`
  pairs, and returns the next x. Passing a style alone as the last argument is
  an error.
- `frame:print_right(y, ...)` aligns to the right edge.
- `frame:cut_top(n)`, `cut_bottom(n)`, `cut_left(n)`, `cut_right(n)` return
  both pieces in visual order:

  ```lua
  local body, status = frame:cut_bottom(1) -- body: height - 1, status: 1 row
  local header, rest = frame:cut_top(2)
  ```

- `frame:hints{ { key = "j", label = "down" }, ... }` draws a key-hint bar
  (bold key, dim label, `·` separators). Only `key` and `label` are valid.
- Also available, not explored: `frame:list`, `frame:field`,
  `frame:text_view`, `frame:row`, `frame:apply`.

## `rex.tui`

- `rex.tui.style{ ... }` fields: `fg`, `bg`, `bold`, `italic`, `underline`
  (`true` or `"curly"`), `strikethrough`, `dim`, `reverse`, `link` (an
  OSC 8 hyperlink). `faint` and `hyperlink` are not valid.
- Colors: names such as `"red"` or `"bright_magenta"`, which follow the
  terminal theme.
- A style is callable: `style("text")` makes a span.
- `rex.tui.text_view{ text = ... }` and `rex.tui.field{}` make views; not
  explored. The preview.4 build has no `rex.tui.image`.

## Other APIs in a plugin

- `rex.text`: `width`, `wrap(text, width)`, `truncate`, `truncate_left`,
  `pad`. `width` handles wide characters (CJK = 2).
- `rex.fs`: `read`, `write`, `stat` (`kind`, `mtime`, `size`, `executable`),
  `exists`, `list`, `mkdir`, `realpath`, `remove`, `symlink`, `home_dir`,
  `script_dir`.
- `rex.json.encode`, `rex.json.decode`, `rex.json.null`, `rex.log(...)`.
- The runtime is GopherLua (`Lua 5.1`): no `goto`, no `utf8` library, no `//`.

## Keys

- Names that worked: letters, `G`, `space`, `up`, `down`, `page_up`,
  `page_down`, `home`, `end`, `tab`, `shift+tab`, `enter`, `escape`,
  `ctrl+d`, `]`, `[`, `/`, `?`.
- `rex send-key -b B G` sends a `g` key code. Use `rex send -b B G` (typed
  text) or `send-key shift+g` to test capital letters.

## Workflow

```sh
rex config check                       # shows plugins, module paths, mistakes
rex api call server.plugin_restart '{"name":"com.example.notes"}'
rex block new -b "$REX_BLOCK" --focus=false com.example.notes.viewer \
  "{\"path\":\"$PWD/README.md\"}"
rex capture -b BLOCK                   # read what the block drew
rex capture -b BLOCK --format=html     # check styles
rex do notes/test.lua                  # run pure-Lua tests in the same runtime
```

- Rex restarts a plugin when its Lua files change, but it can miss edits.
  Run `server.plugin_restart` to be sure. Open blocks keep their state.
- Plugin errors and warnings go to the server log (`rex server status` shows
  the path). Search it for `luablock` or the module file name.
- `rex do SCRIPT` takes `KEY=VALUE` arguments (`rex.args.KEY`), not
  positional ones. Set `package.path` from `rex.fs.script_dir()` to `require`
  local modules.

