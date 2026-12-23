.pragma library
// 75% ANSI board, 16 units wide, with a shorter function row. sym: niri key names (lowercase) that map to the key.
const k = (label, sym = label.toLowerCase(), w = 1) => ({ label, sym, w, mod: 0 });
const mod = (label, bit, w) => ({ label, sym: "", w, mod: bit });
const chars = s => s.split("").map(c => k(c));

const SHIFT = 1, CTRL = 4, ALT = 8, SUPER = 64;

const FN_HEIGHT = 0.68;
const rows = [
    [k("Esc", "escape"), ...[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(n => k(`F${n}`)), k("PrtSc", "print"), k("Ins", "insert"), k("Del", "delete")],
    [k("`", "grave"), ...chars("1234567890"), k("-", "minus"), k("=", "equal"), k("Backspace", "backspace", 2), k("Home")],
    [k("Tab", "tab", 1.5), ...chars("QWERTYUIOP"), k("[", "bracketleft"), k("]", "bracketright"), k("\\", "backslash", 1.5), k("PgUp", "page_up")],
    [k("Caps", "caps_lock", 1.75), ...chars("ASDFGHJKL"), k(";", "semicolon"), k("'", "apostrophe"), k("Enter", "return", 2.25), k("PgDn", "page_down")],
    [mod("Shift", SHIFT, 2.25), ...chars("ZXCVBNM"), k(",", "comma"), k(".", "period"), k("/", "slash"), mod("Shift", SHIFT, 1.75), k("↑", "up"), k("End")],
    [mod("Ctrl", CTRL, 1.25), mod("Super", SUPER, 1.25), mod("Alt", ALT, 1.25), k("Space", "space", 6.25), mod("Alt", ALT, 1), k("Menu"), mod("Ctrl", CTRL, 1), k("←", "left"), k("↓", "down"), k("→", "right")],
];
const known = [].concat(...rows).map(key => key.sym).filter(s => s);

const MOD_NAMES = [[CTRL, "Ctrl"], [SUPER, "Super"], [SHIFT, "Shift"], [ALT, "Alt"]];
const modBits = mask => MOD_NAMES.map(([bit]) => bit).filter(bit => mask & bit);
const modName = bit => MOD_NAMES.find(([b]) => b === bit)[1];

// Scan codes of the modifiers, for when the symbol is not enough: Alt turns into Meta while Shift is down.
const SCAN_CODES = { 50: SHIFT, 62: SHIFT, 37: CTRL, 105: CTRL, 64: ALT, 108: ALT };

const EXTRA_NAMES = {
    "mouse_up": "Scroll ↑", "mouse_down": "Scroll ↓", "mouse:272": "LMB", "mouse:273": "RMB", "mouse:274": "MMB",
    "alt_r": "Right Alt", "alt_l": "Left Alt",
};
function extraName(key) {
    return EXTRA_NAMES[key.toLowerCase()]
        ?? key.replace(/^XF86(Audio|Mon)?/, "").replace(/([a-z])([A-Z])/g, "$1 $2");
}
