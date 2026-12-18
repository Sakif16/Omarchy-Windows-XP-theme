-- Luna XP: window chrome for Hyprland.
--
-- Omarchy loads this file from the current theme while Hyprland reads its
-- config, before the user's own overrides and before the floating-window
-- titlebars are configured. So instead of setting the look once (and having
-- it overwritten a few lines later), it wraps hl.config and the titlebar
-- plugin's add_button for the rest of this config load: whatever sets a
-- window-chrome option after this file gets the Luna value instead.
-- Switching to another theme reloads Hyprland, which drops every wrapper.
--
-- Settings live in ~/.config/omarchy/luna-xp/config (KEY=value lines, see
-- the README). STRICT_LOOK=0 keeps your own borders, opacity and rounding.

-- Everything runs inside pcall: a problem here must never stop the rest of
-- the Hyprland config (keybindings included) from loading.
local function luna()
  local home = os.getenv("HOME") or ""

  local function read_settings()
    local settings = { STRICT_LOOK = "1", KEYBINDS = "1", EXPLORER = "1" }
    local file = io.open(home .. "/.config/omarchy/luna-xp/config", "r")
    if file then
      for line in file:lines() do
        local key, value = line:match("^%s*([%u_]+)%s*=%s*\"?([^\"#]-)\"?%s*$")
        if key then settings[key] = value end
      end
      file:close()
    end
    return settings
  end

  local settings = read_settings()
  local strict = settings.STRICT_LOOK ~= "0"

  -- Luna (blue) at 96 dpi.
  local LUNA = {
    frame_active = "rgb(0831D9)",
    frame_inactive = "rgb(7A96DF)",
    caption_active = "rgb(0055EA)",
    caption_inactive = "rgb(7A96DF)",
    caption_text = "rgb(FFFFFF)",
    button_blue = "rgb(2663E0)",
    button_red = "rgb(E0461F)",
    button_border = "rgb(FFFFFF)",
    button_inactive = "rgb(9DB1EB)",
  }

  -- Window chrome. Applied now and re-applied over any later setting of the
  -- same key while this config loads.
  local chrome = {
    general = {
      border_size = 3,
      col = {
        active_border = LUNA.frame_active,
        inactive_border = LUNA.frame_inactive,
      },
    },
    group = {
      col = {
        border_active = LUNA.frame_active,
        border_inactive = LUNA.frame_inactive,
      },
    },
    decoration = {
      rounding = 0,
      active_opacity = 1.0,
      inactive_opacity = 1.0,
      fullscreen_opacity = 1.0,
      dim_inactive = false,
      blur = { enabled = false },
      shadow = {
        enabled = true,
        range = 8,
        render_power = 2,
        offset = "3 3",
        color = "rgba(00000059)",
      },
    },
  }

  -- The titlebar: Luna caption blue, white bold Trebuchet MS 10 pt title,
  -- 21 px buttons with a white hairline, rounded 3 px.
  local titlebar = {
    bar_height = 30,
    bar_color = LUNA.caption_active,
    bar_color_inactive = LUNA.caption_inactive,
    col = { text = LUNA.caption_text },
    bar_text_font = "Trebuchet MS",
    bar_text_size = 11,
    bar_text_weight = "bold",
    bar_text_align = "left",
    bar_title_enabled = true,
    bar_buttons_alignment = "right",
    bar_padding = 6,
    bar_button_padding = 2,
    button_rounding = 3,
    button_border_color = LUNA.button_border,
    button_border_size = 1,
    inactive_button_color = LUNA.button_inactive,
    icon_on_hover = false,
    bar_blur = false,
  }

  -- Overwrites, in `target`, only the keys `values` also has. Tables recurse.
  local function override_present(target, values)
    for key, value in pairs(values) do
      local current = target[key]
      if current ~= nil then
        if type(value) == "table" and type(current) == "table" then
          override_present(current, value)
        else
          target[key] = value
        end
      end
    end
  end

  -- Copies every key of `values` into `target`. Tables recurse.
  local function merge_all(target, values)
    for key, value in pairs(values) do
      if type(value) == "table" then
        if type(target[key]) ~= "table" then target[key] = {} end
        merge_all(target[key], value)
      else
        target[key] = value
      end
    end
  end

  local original_config = hl.config

  -- An option a loaded titlebar plugin does not know (an older build) would make
  -- the whole call fail, so the Luna extras are tried first and dropped if refused.
  local function apply_titlebar(tbl)
    local with_extras = tbl
    merge_all(with_extras.plugin.hyprbars, titlebar)
    local ok = pcall(original_config, with_extras)
    if ok then return end
    for _, key in ipairs({ "bar_color_inactive", "button_border_color", "button_border_size", "inactive_button_color", "bar_blur" }) do
      with_extras.plugin.hyprbars[key] = nil
    end
    original_config(with_extras)
  end

  hl.config = function(tbl)
    if type(tbl) ~= "table" then return original_config(tbl) end
    if strict then override_present(tbl, chrome) end
    if type(tbl.plugin) == "table" and type(tbl.plugin.hyprbars) == "table" then
      return apply_titlebar(tbl)
    end
    return original_config(tbl)
  end

  if strict then original_config(chrome) end

  -- XP draws three caption buttons: minimize, maximize, close. Omarchy adds a
  -- fourth (tile), which stays on Super + T instead. Buttons are added right to
  -- left, so close comes first.
  local function wrap_titlebar_buttons()
    local bars = hl.plugin and hl.plugin.hyprbars
    if type(bars) ~= "table" or bars.__luna_wrapped then return end
    local add = bars.add_button
    if type(add) ~= "function" then return end
    bars.add_button = function(button)
      if type(button) ~= "table" then return add(button) end
      if button.shape == "tile" then return end
      button.size = 21
      button.fg_color = "rgb(FFFFFF)"
      button.bg_color = button.shape == "close" and LUNA.button_red or LUNA.button_blue
      return add(button)
    end
    bars.__luna_wrapped = true
  end

  wrap_titlebar_buttons()

  if hl.plugin and type(hl.plugin.load) == "function" then
    local load = hl.plugin.load
    hl.plugin.load = function(...)
      local result = load(...)
      wrap_titlebar_buttons()
      return result
    end
  end

  -- The file manager keys (Super + Shift + F, and any binding of the user's
  -- to Omarchy's "files" launcher, such as Super + E) open the XP Explorer.
  -- Omarchy's default bindings were made before this file loads, so those two
  -- are bound again; the user's own come later and pass through the wrapper.
  local explorer = home .. "/.local/bin/omarchy-luna-xp-explorer"
  local explorer_file = io.open(explorer, "r")
  if explorer_file then explorer_file:close() end
  if settings.EXPLORER ~= "0" and explorer_file and hl.dsp and type(hl.dsp.exec_cmd) == "function" then
    local redirect = {
      ["omarchy-launch-files"] = "omarchy-luna-xp-explorer",
      ["omarchy-launch-files-cwd"] = "omarchy-luna-xp-explorer \"$(omarchy-cmd-terminal-cwd)\"",
    }
    local exec_cmd = hl.dsp.exec_cmd
    hl.dsp.exec_cmd = function(command, ...)
      if type(command) == "string" and redirect[command] then
        return exec_cmd(redirect[command], ...)
      end
      return exec_cmd(command, ...)
    end
    if _G.omarchy_default_bindings ~= false and type(hl.unbind) == "function" then
      hl.unbind("SUPER + SHIFT + F")
      hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd("omarchy-launch-files"), { description = "File manager" })
      hl.unbind("SUPER + ALT + SHIFT + F")
      hl.bind("SUPER + ALT + SHIFT + F", hl.dsp.exec_cmd("omarchy-launch-files-cwd"), { description = "File manager (cwd)" })
    end
  end

  -- Ctrl + Esc opens the Start menu and Super + R the Run box, as on XP.
  if settings.KEYBINDS ~= "0" then
    hl.bind("CTRL + ESCAPE", hl.dsp.exec_cmd("omarchy-shell lunaxp.taskbar start"), { description = "Start menu" })
    hl.bind("SUPER + R", hl.dsp.exec_cmd("omarchy-shell lunaxp.taskbar run"), { description = "Run" })
  end
end

local ok, err = pcall(luna)
if not ok then
  print("luna-xp hyprland.lua: " .. tostring(err))
end
