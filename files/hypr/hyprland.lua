------------------
---- MONITORS ----
------------------

-- Per host: set `svin.hypr.monitors` in the Home Manager config.
@monitors@

-- LAPTOP LID STUFF
-- hl.bind("switch:on:Lid Switch",  hl.dsp.exec_cmd("hyprctl keyword monitor 'eDP-1, disable'"),                { locked = true })
-- hl.bind("switch:off:Lid Switch", hl.dsp.exec_cmd("hyprctl keyword monitor 'eDP-1, 1920x1080, 0x0, 1'"),      { locked = true })


-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
	-- Keyring first: consume PAM socket then expose Secret Service (Chromium, etc.)
	-- Nix substitutes the two paths below (store paths, or /usr on non-NixOS).
	hl.exec_cmd("uwsm app -- @pamKwalletInit@")
	hl.exec_cmd("uwsm app -- @ksecretd@")

	-- Desktop shell
	hl.exec_cmd("uwsm app -- noctalia")

	-- Input method, only if installed. Autostart is hidden from the module so
	-- this is the only launcher.
	hl.exec_cmd("sh -c 'command -v fcitx5 >/dev/null && exec uwsm app -- fcitx5'")

end)


-------------------
---- VARIABLES ----
-------------------

-- Colors substituted from lib/colors.nix.
local wb_accent   = "@accent@"
local wb_border   = "@outline@"

local launcher    = "uwsm app -- noctalia msg panel-toggle launcher"
local emoji       = "uwsm app -- noctalia msg panel-open launcher /emo"
local terminal    = "uwsm app -- kitty"
local fileManager = "uwsm app -- dolphin"
-- Screenshots: hyprshot captures, Satty annotates. In Satty, Enter copies to
-- the clipboard and saves to ~/Screenshots, then closes; Esc discards.
local satty = "satty --filename - --output-filename '~/Screenshots/Screenshot_%Y%m%d_%H%M%S.png'"
	.. " --copy-command wl-copy --actions-on-enter save-to-clipboard,save-to-file --early-exit all"
local function shot(mode)
	return "uwsm app -- sh -c \"hyprshot -z " .. mode .. " --raw | " .. satty .. "\""
end
local screenshot       = shot("-m region")
local screenshotWindow = shot("-m window")
local screenshotOutput = shot("-m output -m active")
-- No editor: save the region straight to ~/Screenshots (+ notification).
local screenshotQuick  = "uwsm app -- hyprshot -z -m region -o ~/Screenshots"
local lockscreen  = "uwsm app -- noctalia msg session lock"
local controlctr  = "uwsm app -- noctalia msg panel-toggle control-center"
local wallpaper   = "uwsm app -- noctalia msg panel-toggle wallpaper"
-- Theme toggle re-runs Noctalia templates (async). Always re-normalize after.
local themeToggle = "noctalia msg theme-mode-toggle"
local layoutToggle = "uwsm app -- ~/.config/scripts/hypr-layout-toggle"


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- Qt/GTK theme and input-method vars come from ~/.config/uwsm/env (the module);
-- setting them here too would override it.
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "breeze_cursors")
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("CUR_TERMINAL", terminal)


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
	general = {
		gaps_in          = 2,
		gaps_out         = 2,
		border_size      = 1,
		col              = {
			active_border   = wb_accent,
			inactive_border = wb_border,
		},
		resize_on_border = false,
		layout           = "master",
		allow_tearing    = true,
	},

	decoration = {
		rounding = 0,
		blur = {
			enabled = true,
		},
		shadow = {
			enabled = true,
			-- ARGB integer from colors.nix (same as the 0.55 example config)
			color   = @shadow@,
		},
	},

	animations = {
		enabled = true,
	},

	master = {
		new_status = "master",
		new_on_top = true,
	},

	misc = {
		-- Wallpaper is handled by Noctalia only. Without these, Hyprland
		-- draws its mascot / default wallpaper and a random splash line
		-- at the bottom until (or instead of) the real wallpaper.
		force_default_wallpaper  = 0,
		disable_hyprland_logo    = true,
		disable_splash_rendering = true,
		background_color         = "@surface@",
	},

	binds = {
		pass_mouse_when_bound = true,
		scroll_event_delay    = 0,
	},
})

hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "default", style = "slide" })


---------------
---- INPUT ----
---------------

hl.config({
	input = {
		kb_layout    = "us",
		kb_variant   = "",
		kb_model     = "",
		kb_options   = "",
		kb_rules     = "",

		follow_mouse = 1,
		sensitivity  = 0,

		touchpad     = {
			natural_scroll = true,
		},
	},
})


------------------
---- GESTURES ----
------------------
-- Default: master layout → horizontal workspace swipe.
-- hypr-layout-toggle rebinds these for master (horizontal) vs scrolling (vertical).
-- workspace_swipe_touch covers touchscreens as well as the trackpad.

hl.config({
	gestures = {
		workspace_swipe_touch = true,
	},
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })


----------------------
---- PER-DEVICE -----
----------------------

-- Wacom tablet
hl.device({ name = "wacom-intuos-s-pen", output = "HDMI-A-1" })

-- Laptop stylus / touch
hl.device({ name = "elan2514:00-04f3:2cf9-stylus", output = "eDP-1" })
hl.device({ name = "elan2514:00-04f3:2cf9", output = "eDP-1" })


----------------------
---- WINDOW RULES ----
----------------------

-- Ignore maximize requests from apps.
hl.window_rule({ match = { class = "^(com.gabm.satty)$" }, float = true })
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

-- Fix some dragging issues with XWayland
hl.window_rule({
	match = {
		class      = "^$",
		title      = "^$",
		xwayland   = true,
		float      = true,
		fullscreen = false,
		pin        = false,
	},
	no_focus = true,
})

hl.window_rule({ match = { class = "^(nm-connection-editor)$" }, float = true })
hl.window_rule({ match = { class = "^(NetworkTUI)$" }, float = true })
hl.window_rule({ match = { title = "^(nmtui)$" }, float = true })
hl.window_rule({ match = { class = "^(org.freedesktop.impl.portal.desktop.kde)$" }, float = true })
hl.window_rule({ match = { class = "^(pavucontrol-qt)$" }, float = true })
hl.window_rule({
	name = "xwayland-video-bridge-fix",
	match = { class = "xwaylandvideobridge", },
	float = true,
	no_initial_focus = true,
	no_focus = true,
	no_anim = true,
	no_blur = true,
	max_size = { 1, 1 },
	opacity = 0.0,
})
-- STEAM GAMES: allow tearing
hl.window_rule({ match = { class = "^(steam_app_.*)$" }, immediate = true })

-- Layer rules
hl.layer_rule({ match = { namespace = "noctalia.*" }, no_anim = true })


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

-- Programs
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(launcher))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(emoji))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd(launcher))
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd(controlctr))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(wallpaper))
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd(themeToggle))
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd(layoutToggle))

-- Noctalia's session menu (lock / log out / reboot / shut down). Its Log Out
-- runs `uwsm stop` (noctalia config.toml) so the portals shut down cleanly.
hl.bind(mainMod .. " + CTRL + SHIFT + M", hl.dsp.exec_cmd("noctalia msg panel-toggle session"))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind("Print", hl.dsp.exec_cmd(screenshot))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(screenshotWindow))
hl.bind("CTRL + Print", hl.dsp.exec_cmd(screenshotOutput))
hl.bind("ALT + Print", hl.dsp.exec_cmd(screenshotQuick))
hl.bind(mainMod .. " + CTRL + SHIFT + L", hl.dsp.exec_cmd(lockscreen))

-- Focus
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "d" }))

-- Special keys
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%-"))
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"))
hl.bind("XF86AudioStop", hl.dsp.exec_cmd("playerctl stop"))

-- Per-monitor workspaces: every monitor has its own 1..9. The k-th entry of
-- `svin.hypr.monitors` owns Hyprland workspaces (k-1)*10+1 .. (k-1)*10+9, named
-- "1".."9" (Noctalia shows names). Super+N / Super+Shift+N act on the focused
-- monitor's set.
local monitorOutputs = { @monitorOutputs@ }

local function monitorSlot(m)
	for k, out in ipairs(monitorOutputs) do
		if out == m.name or out == ("desc:" .. m.description) then
			return k - 1
		end
	end
	-- Unlisted monitor: a range after the listed ones.
	return #monitorOutputs + m.id
end

for k, out in ipairs(monitorOutputs) do
	for n = 1, 9 do
		hl.workspace_rule({
			workspace = tostring((k - 1) * 10 + n),
			monitor = out,
			default_name = tostring(n),
			default = (n == 1),
		})
	end
end

local function focusedWorkspace(n)
	local m = hl.get_active_monitor()
	return (m and monitorSlot(m) or 0) * 10 + n
end

for n = 1, 9 do
	hl.bind(mainMod .. " + " .. n, function()
		hl.dispatch(hl.dsp.focus({ workspace = focusedWorkspace(n) }))
	end)
	hl.bind(mainMod .. " + SHIFT + " .. n, function()
		hl.dispatch(hl.dsp.window.move({ workspace = focusedWorkspace(n) }))
	end)
end

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll/pan inside current workspace (scrolling layout)
hl.bind(mainMod .. " + mouse_down", hl.dsp.layout("move +col"))
hl.bind(mainMod .. " + mouse_up", hl.dsp.layout("move -col"))

-- Switch / pan
hl.bind(mainMod .. " + up", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + left", hl.dsp.layout("move -col"))
hl.bind(mainMod .. " + right", hl.dsp.layout("move +col"))

-- Cycle configured column widths
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.layout("colresize -conf"))
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.layout("colresize +conf"))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(mainMod .. " + SHIFT + mouse:272", hl.dsp.window.resize(), { mouse = true })

-- Pass ALT to Discord (push-to-talk)
hl.bind("ALT + ALT_L", hl.dsp.pass({ window = "class:^(discord)$" }), { release = true })
