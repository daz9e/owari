.pragma library
// Decides how a keybind is drawn on its keycap: a small animated scene, an app icon or a symbol.

// Scenes are two lists of windows, before and after the action. Coordinates are fractions of a tiny
// screen; f is how focused the window is, o its opacity, t an optional label, s an optional symbol,
// frame draws only the outline (a monitor or a selection).
const win = (x, y, w, h, f = 0, extra = {}) => Object.assign({ x, y, w, h, f, o: 1, t: "", s: "", frame: false }, extra);
const at = (w, changes) => Object.assign({}, w, changes);

const LEFT = win(0.06, 0.09, 0.42, 0.82);
const RIGHT = win(0.52, 0.09, 0.42, 0.82);
const TOP = win(0.06, 0.09, 0.88, 0.38);
const BOTTOM = win(0.06, 0.53, 0.88, 0.38);
const FULL = win(0.06, 0.09, 0.88, 0.82);
const on = w => at(w, { f: 1 });

// rest: the moment (0-1) shown while the animation is not playing
const scene = (from, to, badge = "", rest = 0) => ({ kind: "scene", from, to, badge, rest });

const dirIcon = { left: "back", right: "forward", up: "upward", down: "downward" };
const pairs = { left: [RIGHT, LEFT], right: [LEFT, RIGHT], up: [BOTTOM, TOP], down: [TOP, BOTTOM] };
const focusScene = dir => scene(
    [on(pairs[dir][0]), pairs[dir][1]], [pairs[dir][0], on(pairs[dir][1])], `arrow_${dirIcon[dir]}`);
const moveScene = dir => scene(
    [pairs[dir][1], at(on(pairs[dir][0]), { s: `arrow_${dirIcon[dir]}` })], [pairs[dir][0], on(pairs[dir][1])]);

function workspaceScene(dir, label) {
    const d = dir === "up" ? -1 : 1;
    const next = at(on(FULL), { t: label ?? "" });
    const shift = (w, n) => at(w, { y: w.y + n });
    return scene([LEFT, on(RIGHT), shift(next, d)], [shift(LEFT, -d), shift(on(RIGHT), -d), next],
        label ? "" : (d > 0 ? "keyboard_double_arrow_down" : "keyboard_double_arrow_up"), label ? 1 : 0.3);
}

function sendScene(dir, label) {
    const d = dir === "up" ? -1 : 1;
    const sent = at(on(RIGHT), label ? { t: label } : { s: d > 0 ? "arrow_downward" : "arrow_upward" });
    return scene([LEFT, sent], [on(FULL), at(sent, { y: sent.y + d })],
        d > 0 ? "move_down" : "move_up");
}

// Two monitors side by side (or stacked) with windows in them; bare hides the usual screen outline
const MONITORS = {
    left: win(0, 0.04, 0.47, 0.92), right: win(0.53, 0.04, 0.47, 0.92),
    up: win(0.14, 0, 0.72, 0.46), down: win(0.14, 0.54, 0.72, 0.46),
};
const opposite = { left: "right", right: "left", up: "down", down: "up" };
const inside = (m, extra = {}) => win(m.x + 0.06, m.y + 0.1, m.w - 0.12, m.h - 0.2, 0, extra);
function monitorScene(dir, badge, moved) {
    const source = MONITORS[opposite[dir]], target = MONITORS[dir];
    const frames = [at(source, { frame: true }), at(target, { frame: true })];
    const lit = [at(frames[0], { f: 1 }), frames[1]], litAfter = [frames[0], at(frames[1], { f: 1 })];
    if (moved === "nothing")
        return Object.assign(scene([...lit, on(inside(source)), inside(target)],
            [...litAfter, inside(source), on(inside(target))], badge), { bare: true });
    if (moved === "window")
        return Object.assign(scene([...lit, on(inside(source))], [...litAfter, on(inside(target))], badge), { bare: true });
    // A whole workspace: two windows travel together
    const halves = m => {
        const w = inside(m);
        return [at(w, { w: w.w * 0.44 }), at(w, { x: w.x + w.w * 0.56, w: w.w * 0.44, f: 1 })];
    };
    return Object.assign(scene([...lit, ...halves(source)], [...litAfter, ...halves(target)], badge), { bare: true });
}

const THIRDS = [0.05, 0.36, 0.67].map(x => win(x, 0.09, 0.28, 0.82));
const ROWS = [0.07, 0.37, 0.67].map(y => win(0.06, y, 0.88, 0.26));
// Focus jumps between the first and last of three
const jumpScene = (three, toFirst, badge) => {
    const lit = i => three.map((w, n) => n === i ? on(w) : w);
    return scene(lit(toFirst ? 2 : 0), lit(toFirst ? 0 : 2), badge);
};
// The focused column travels to an end, the others make room
const travelScene = (toFirst, badge) => toFirst
    ? scene([THIRDS[0], THIRDS[1], on(THIRDS[2])], [THIRDS[1], THIRDS[2], on(THIRDS[0])], badge)
    : scene([THIRDS[1], THIRDS[2], on(THIRDS[0])], [THIRDS[0], THIRDS[1], on(THIRDS[2])], badge);

const upper = w => at(w, { h: 0.38 });
const lower = w => at(w, { y: 0.53, h: 0.38 });
const SMALL = win(0.27, 0.24, 0.46, 0.52);
const reversed = (s, badge) => Object.assign({}, s, { from: s.to, to: s.from, badge, rest: 0 });

const widthScene = (to, badge) => scene([on(LEFT), RIGHT],
    [at(on(LEFT), { w: to }), at(RIGHT, { x: 0.1 + to, w: 0.84 - to })], badge);
const heightScene = (to, badge) => scene([on(TOP), BOTTOM],
    [at(on(TOP), { h: to }), at(BOTTOM, { y: 0.15 + to, h: 0.76 - to })], badge);
function sizeScene(resize, arg, badges) {
    if (arg.startsWith("-")) return resize(0.24, badges[0]);
    if (arg.startsWith("+")) return resize(0.56, badges[1]);
    return resize(0.56, badges[2]);
}

const floatScene = () => scene([LEFT, on(RIGHT)], [FULL, on(SMALL)], "picture_in_picture");
const overviewScene = () => scene(
    [win(0.06, -0.9, 0.88, 0.82), on(FULL), win(0.06, 1.08, 0.88, 0.82)],
    [win(0.3, -0.12, 0.4, 0.34), win(0.3, 0.33, 0.4, 0.34, 1), win(0.3, 0.78, 0.4, 0.34)], "", 1);
const urgentScene = () => scene([LEFT, RIGHT], [LEFT, on(RIGHT)], "notification_important");
const blankScene = badge => scene([LEFT, on(RIGHT)], [at(LEFT, { o: 0 }), at(on(RIGHT), { o: 0 })], badge);
// An outline closes in on what is captured
const captureScene = (target, badge) => scene(
    [LEFT, on(RIGHT), win(-0.1, -0.1, 1.2, 1.2, 1, { o: 0, frame: true })],
    [LEFT, RIGHT, at(target, { f: 1, frame: true })], badge);
const SCREEN = win(0.01, 0.02, 0.98, 0.96);
const AROUND_RIGHT = win(0.49, 0.04, 0.48, 0.92);
const nameTag = win(0.3, 0.36, 0.4, 0.28, 1);
const nameScene = () => scene([FULL, at(nameTag, { o: 0, y: 0.6 })], [FULL, nameTag], "label");

const SCENES = {
    "quit": () => blankScene("logout"),
    "power-off-monitors": () => blankScene("tv_off"),
    "power-on-monitors": () => reversed(blankScene(""), "tv"),
    "do-screen-transition": () => scene([LEFT, RIGHT, at(on(FULL), { o: 0 })], [at(LEFT, { o: 0 }), at(RIGHT, { o: 0 }), on(FULL)], "transition_fade"),
    "screenshot": () => captureScene(win(0.2, 0.2, 0.55, 0.55), "screenshot_region"),
    "screenshot-screen": () => captureScene(SCREEN, "photo_camera"),
    "screenshot-window": () => captureScene(AROUND_RIGHT, "photo_camera"),
    "set-dynamic-cast-window": () => captureScene(AROUND_RIGHT, "cast"),
    "set-dynamic-cast-monitor": () => captureScene(SCREEN, "cast"),
    "clear-dynamic-cast-target": () => reversed(captureScene(SCREEN, ""), "cancel_presentation"),
    "stop-cast": () => reversed(captureScene(SCREEN, ""), "cancel_presentation"),
    "show-hotkey-overlay": () => scene([FULL, win(0.45, 0.45, 0.1, 0.1, 1, { o: 0 })], [FULL, win(0.2, 0.2, 0.6, 0.6, 1)], "help"),
    "switch-layout": () => scene([at(on(FULL), { t: "A" }), at(on(FULL), { x: 1.06, t: "\u6587" })],
        [at(on(FULL), { x: -0.94 }), on(FULL)], "language"),

    "close-window": () => scene([LEFT, on(RIGHT)], [on(FULL), win(0.68, 0.42, 0.1, 0.16, 1, { o: 0 })], "close"),
    "fullscreen-window": () => scene([on(LEFT), RIGHT], [win(0, 0, 1, 1, 1), at(RIGHT, { x: 1.1 })], "fullscreen"),
    "toggle-windowed-fullscreen": () => scene([on(LEFT), RIGHT], [win(0, 0, 1, 1, 1), at(RIGHT, { x: 1.1 })], "fullscreen_portrait"),
    "maximize-window-to-edges": () => scene([on(LEFT), RIGHT], [win(0, 0, 1, 1, 1), at(RIGHT, { x: 1.1 })], "open_in_full"),
    "maximize-column": () => scene([on(LEFT), RIGHT], [on(FULL), at(RIGHT, { x: 1.1 })], "width_full"),
    "expand-column-to-available-width": () => scene(
        [at(on(LEFT), { w: 0.28 }), at(RIGHT, { x: 0.7, w: 0.24 })], [at(on(LEFT), { w: 0.6 }), at(RIGHT, { x: 0.7, w: 0.24 })], "expand"),
    "switch-preset-column-width": () => widthScene(0.56, "arrow_range"),
    "switch-preset-column-width-back": () => widthScene(0.24, "arrow_range"),
    "switch-preset-window-width": () => widthScene(0.56, "arrow_range"),
    "switch-preset-window-width-back": () => widthScene(0.24, "arrow_range"),
    "switch-preset-window-height": () => heightScene(0.56, "height"),
    "switch-preset-window-height-back": () => heightScene(0.2, "height"),
    "reset-window-height": () => reversed(heightScene(0.56, ""), "restart_alt"),

    "focus-window": () => jumpScene(THIRDS, false, "tag"),
    "focus-window-previous": () => Object.assign(focusScene("left"), { badge: "history" }),
    "focus-window-in-column": () => jumpScene(ROWS, false, "tag"),
    "focus-window-top": () => jumpScene(ROWS, true, "vertical_align_top"),
    "focus-window-bottom": () => jumpScene(ROWS, false, "vertical_align_bottom"),
    "focus-column": () => jumpScene(THIRDS, false, "tag"),
    "focus-column-first": () => jumpScene(THIRDS, true, "first_page"),
    "focus-column-last": () => jumpScene(THIRDS, false, "last_page"),
    "move-column-to-first": () => travelScene(true, "first_page"),
    "move-column-to-last": () => travelScene(false, "last_page"),
    "move-column-to-index": () => travelScene(false, "tag"),
    "swap-window-left": () => Object.assign(moveScene("left"), { badge: "swap_horiz" }),
    "swap-window-right": () => Object.assign(moveScene("right"), { badge: "swap_horiz" }),

    "consume-or-expel-window-left": () => scene([LEFT, on(RIGHT)], [upper(LEFT), on(lower(LEFT))], "arrow_back"),
    "consume-or-expel-window-right": () => scene([RIGHT, on(LEFT)], [upper(RIGHT), on(lower(RIGHT))], "arrow_forward"),
    "consume-window-into-column": () => scene([on(LEFT), RIGHT], [on(upper(LEFT)), lower(LEFT)], "input"),
    "expel-window-from-column": () => scene([on(upper(LEFT)), lower(LEFT)], [on(LEFT), RIGHT], "output"),
    "toggle-column-tabbed-display": () => scene(
        [BOTTOM, on(TOP), win(0.06, 0.09, 0.05, 0.38, 1, { o: 0 }), win(0.06, 0.53, 0.05, 0.38, 0, { o: 0 })],
        [win(0.17, 0.09, 0.77, 0.82), win(0.17, 0.09, 0.77, 0.82, 1), win(0.06, 0.09, 0.05, 0.38, 1), win(0.06, 0.53, 0.05, 0.38)], "tab"),
    "center-column": () => scene([on(LEFT), RIGHT], [at(on(LEFT), { x: 0.29 }), at(RIGHT, { x: 0.75 })], "align_horizontal_center"),
    "center-window": () => scene([FULL, win(0.08, 0.12, 0.4, 0.44, 1)], [FULL, win(0.3, 0.28, 0.4, 0.44, 1)], "filter_center_focus"),
    "center-visible-columns": () => scene(
        [win(0.04, 0.09, 0.28, 0.82, 1), win(0.36, 0.09, 0.28, 0.82)], [win(0.2, 0.09, 0.28, 0.82, 1), win(0.52, 0.09, 0.28, 0.82)], "align_horizontal_center"),

    "toggle-window-floating": floatScene,
    "move-window-to-floating": floatScene,
    "move-window-to-tiling": () => reversed(floatScene(), "splitscreen_right"),
    "focus-floating": () => scene([on(FULL), SMALL], [FULL, on(SMALL)], "flip_to_front"),
    "focus-tiling": () => scene([FULL, on(SMALL)], [on(FULL), SMALL], "flip_to_back"),
    "switch-focus-between-floating-and-tiling": () => scene([on(FULL), SMALL], [FULL, on(SMALL)], "swap_vert"),
    "move-floating-window": () => scene([FULL, win(0.12, 0.16, 0.4, 0.44, 1)], [FULL, win(0.46, 0.4, 0.4, 0.44, 1)], "open_with"),
    "toggle-window-rule-opacity": () => scene([LEFT, on(RIGHT)], [LEFT, at(on(RIGHT), { o: 0.35 })], "opacity"),
    "toggle-window-urgent": urgentScene,
    "set-window-urgent": urgentScene,
    "unset-window-urgent": () => reversed(urgentScene(), "notifications_off"),

    "focus-workspace-previous": () => Object.assign(workspaceScene("up"), { badge: "history" }),
    "move-workspace-up": () => scene([TOP, on(BOTTOM)], [BOTTOM, on(TOP)], "move_up"),
    "move-workspace-down": () => scene([BOTTOM, on(TOP)], [TOP, on(BOTTOM)], "move_down"),
    "move-workspace-to-index": () => scene([ROWS[1], ROWS[2], on(ROWS[0])], [ROWS[0], ROWS[1], on(ROWS[2])], "tag"),
    "set-workspace-name": nameScene,
    "unset-workspace-name": () => reversed(nameScene(), "label_off"),

    "toggle-overview": overviewScene,
    "open-overview": overviewScene,
    "close-overview": () => reversed(overviewScene(), "close_fullscreen"),
};

const SHELL_SCENES = {
    sidebarLeft: () => scene([FULL, win(-0.45, 0.06, 0.38, 0.88, 1)], [FULL, win(0.04, 0.06, 0.38, 0.88, 1)], "", 1),
    sidebarRight: () => scene([FULL, win(1.07, 0.06, 0.38, 0.88, 1)], [FULL, win(0.58, 0.06, 0.38, 0.88, 1)], "", 1),
    bar: () => scene([FULL, win(0, -0.2, 1, 0.16, 1)], [win(0.06, 0.25, 0.88, 0.66), win(0, 0, 1, 0.16, 1)], "", 1),
    osk: () => scene([FULL, win(0.12, 1.05, 0.76, 0.36, 1)], [FULL, win(0.12, 0.58, 0.76, 0.36, 1)], "keyboard", 1),
};

// First match wins. Tested against the command line.
const SYMBOLS = [
    [/toggleDetach/, "open_in_new"],
    [/clipboardToggle/, "content_paste_search"],
    [/emojiToggle/, "add_reaction"],
    [/call search/, "search"],
    [/call dictation/, "mic"],
    [/call cheatsheet/, "keyboard_command_key"],
    [/call mediaControls/, "music_note"],
    [/call overlay/, "widgets"],
    [/call session|poweroff/, "power_settings_new"],
    [/wallpaperSelector random/, "shuffle"],
    [/call wallpaperSelector/, "wallpaper"],
    [/call theme/, "dark_mode"],
    [/call panelFamily/, "style"],
    [/restart-shell/, "refresh"],
    [/region search|snip_to_search/, "image_search"],
    [/region ocr/, "document_scanner"],
    [/region record|record\.sh/, "videocam"],
    [/region screenshot/, "screenshot_region"],
    [/screenshot/, "screenshot_monitor"],
    [/screenTranslator/, "translate"],
    [/pick-color|hyprpicker/, "colorize"],
    [/primary-buffer-query/, "auto_awesome"],
    [/brightness decrement/, "brightness_low"],
    [/brightness/, "brightness_high"],
    [/set-mute.*SOURCE/, "mic_off"],
    [/set-mute/, "volume_off"],
    [/set-volume.*-["\s]*$/, "volume_down"],
    [/set-volume/, "volume_up"],
    [/playerctl next/, "skip_next"],
    [/playerctl prev/, "skip_previous"],
    [/playerctl/, "play_pause"],
    [/scratchpad/, "inventory_2"],
    [/kill-focused/, "dangerous"],
    [/lock\.sh|hyprlock|swaylock|loginctl lock/, "lock"],
    [/suspend|hibernate/, "bedtime"],
    [/settings\.qml/, "settings"],
    [/welcome\.qml/, "waving_hand"],
    [/notify-send/, "notifications"],
    // Actions with nothing to see on the screen
    [/^toggle-keyboard-shortcuts-inhibit/, "keyboard_off"],
    [/^(toggle-debug|debug)-/, "bug_report"],
    [/^load-config-file/, "sync"],
];

// Tested against the title: custom commands and apps that are not installed
const TITLE_SYMBOLS = [
    [/\bcopy\b/i, "content_copy"],
    [/\bpaste\b/i, "content_paste"],
    [/terminal/i, "terminal"],
    [/office/i, "description"],
    [/text editor/i, "edit_note"],
    [/code editor/i, "code"],
    [/browser/i, "public"],
    [/file manager/i, "folder"],
];

function commandLine(bind) {
    return `${bind.action} ${bind.args.join(" ")}`;
}

// appIcon: icon of the app the bind opens, or "" if it does not open one
function resolve(bind, appIcon) {
    const action = bind.action;
    const arg = bind.args.find(a => !/^[\w-]+=/.test(a)) ?? "";
    if (SCENES[action]) return SCENES[action]();

    let m = action.match(/^(focus|move-window|move-column|move-workspace)(?:-to)?-monitor(?:-(left|right|up|down|previous|next))?$/);
    if (m) {
        const dir = opposite[m[2]] ? m[2] : m[2] === "previous" ? "left" : "right";
        const badge = m[2] === "previous" ? "history" : m[2] === "next" ? "redo" : m[2] ? `arrow_${dirIcon[dir]}` : "tag";
        return monitorScene(dir, badge, m[1] === "focus" ? "nothing" : m[1] === "move-workspace" ? "workspace" : "window");
    }
    m = action.match(/^focus-(?:column|window)(?:-or-[\w-]+)?-(left|right|up|down)/);
    if (m) return focusScene(m[1]);
    m = action.match(/^move-(?:column|window)-(left|right|up|down)/);
    if (m) return moveScene(m[1]);
    m = action.match(/^focus-workspace-(up|down)/);
    if (m) return workspaceScene(m[1]);
    if (action === "focus-workspace") return workspaceScene("down", arg);
    m = action.match(/^move-(?:window|column)-to-workspace-(up|down)/);
    if (m) return sendScene(m[1]);
    if (/^move-(?:window|column)-to-workspace$/.test(action))
        return sendScene("down", arg.length <= 2 ? arg : "");
    if (action === "set-column-width" || action === "set-window-width")
        return sizeScene(widthScene, arg, ["remove", "add", "arrow_range"]);
    if (action === "set-window-height")
        return sizeScene(heightScene, arg, ["remove", "add", "height"]);
    if (action === "set-column-display")
        return arg === "normal" ? reversed(SCENES["toggle-column-tabbed-display"](), "table_rows") : SCENES["toggle-column-tabbed-display"]();

    const command = commandLine(bind);
    m = command.match(/ipc call (\w+) toggle\b(?!\w)/);
    if (m && SHELL_SCENES[m[1]]) return SHELL_SCENES[m[1]]();

    const match = (symbols, text) => symbols.find(([regex]) => regex.test(text));
    const known = match(SYMBOLS, command);
    if (!known && appIcon) return { kind: "app", icon: appIcon };
    const found = known ?? match(TITLE_SYMBOLS, bind.description);
    if (found) return { kind: "symbol", symbol: found[1] };
    return { kind: "symbol", symbol: action.startsWith("spawn") ? "terminal" : "bolt" };
}

function isDestructive(bind) {
    return ["close-window", "quit"].includes(bind.action) || /kill-focused|poweroff/.test(commandLine(bind));
}

function describe(bind) {
    if (bind.description) return bind.description.replace(/^[^:]{1,20}:\s*/, "");
    if (bind.action.startsWith("spawn")) {
        const ipc = commandLine(bind).match(/ipc call (\w+) (\w+)/);
        return ipc ? `${ipc[1]}: ${ipc[2]}` : bind.args.join(" ");
    }
    const words = bind.action.replace(/-/g, " ");
    return `${words.charAt(0).toUpperCase()}${words.slice(1)} ${bind.args.filter(a => !a.includes("=")).join(" ")}`.trim();
}
