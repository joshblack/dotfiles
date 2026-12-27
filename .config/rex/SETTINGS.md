# Rex client settings

`client-settings.json` is the shared profile for the Rex Mac app. Rex does not
load it. Copilot applies it on request through the Rex CLI. Keep server settings,
keybindings, and custom actions in `init.lua`.

On another Mac, ask Copilot:

> Apply `~/.config/rex/client-settings.json` using the guide next to it.

Install JetBrainsMono Nerd Font Mono on the destination Mac before applying
the font setting.

## Apply a profile

1. Use the Rex skill. Run `rex client ls` and select the app on the intended
   device. If the target is unclear, ask before running any setters. The target
   is the app client, not necessarily the machine running the Rex server.
2. Read the profile. Version `1` maps Mac action names to JSON argument objects
   under `macos`. Check each entry against `.actions[].args` from
   `rex -C CLIENT actions --json`. Only use actions that set explicit values.
   For `macosThemeImports`, check `client.theme.import` and the palette setter
   for each listed mode too. Report unsupported actions, missing theme files,
   or invalid arguments before applying anything.
3. Run each setter with `rex -C CLIENT do ACTION --args 'JSON' --json`, using the
   entry's argument object as `JSON`. Do not run setters with empty arguments:
   some toggle or cycle the current setting. Leave unlisted preferences alone.
   If Remote Control is off, report the app's error instead of enabling it.
4. Apply `macosThemeImports` from the destination Mac. Each mode names a
   custom theme and a file relative to the profile. If the same palette exists,
   reuse it; otherwise import it with
   `rex -C CLIENT do client.theme.import path=/absolute/path/to/file --json`.
   The path must exist on the Mac running the app. The import selects the theme.
   If needed, use `client.setting.themes.dark.palette` (or `.light.palette`)
   with the destination theme's ID. Do not copy a `custom-...` ID from the
   source Mac. If a theme with the same name has different colors, report the
   conflict rather than overwriting it.
5. Read back the applied values where Rex exposes them. For the channel and
   automation level, run `rex -C CLIENT do client.update.status --json` and
   compare `channel` and `automation`. On the destination Mac, verify the saved
   preferences using the keys below or check them in Rex Settings. Report
   which changes could not be verified.

## Capture settings

Read the updater via `client.update.status`. For other settings,
check Rex Settings or read the source Mac's preferences with
`defaults read com.superlogical.rex KEY`. Rex 1.0.2 stores the appearance and
theme IDs under `Workspace.appearance`, `Workspace.lightThemeID`, and
`Workspace.darkThemeID`. It stores the font family, size, line spacing,
ligatures, and smoothing under `Workspace.terminalFontName`,
`Workspace.terminalFontPointSize`, `Workspace.terminalCellHeightPercent`,
`Workspace.terminalAllowsLigatures`, and `Workspace.terminalFontSmoothing`.
It stores pane style, the sidebar toggle gesture, animation style, and Display
P3 under `Workspace.paneDensity`, `Workspace.sidebarSwipe`,
`Workspace.animationStyle`, and `Workspace.terminalUsesDisplayP3`, respectively.
For Display P3, record `1` and `0` as JSON `true` and `false`.
These keys are for readback only. Use client actions to apply changes.

Rex 1.0.2 stores custom theme records as JSON data in `Workspace.customThemes`.
To inspect them locally, run:

```sh
plutil -extract 'Workspace\.customThemes' raw -o - \
  "$HOME/Library/Preferences/com.superlogical.rex.plist" | base64 -D
```

Match the selected theme ID to its saved palette. Store the palette as a
portable theme file, not the local ID or the app's full preferences.
