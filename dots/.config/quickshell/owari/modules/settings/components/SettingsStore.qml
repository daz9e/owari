pragma Singleton
import QtQuick
import Quickshell
import qs.modules.common

/**
 * Access to Config.options by path, like "bar.workspaces.shown"
 */
Singleton {
    id: root

    function get(key) {
        return key.split(".").reduce((node, name) => node?.[name], Config.options);
    }

    function getDefault(key) {
        return key.split(".").reduce((node, name) => node?.[name], Config.defaults);
    }

    function set(key, value) {
        const names = key.split(".");
        const last = names.pop();
        names.reduce((node, name) => node[name], Config.options)[last] = value;
    }

    function same(a, b) {
        if (typeof a === "number" && typeof b === "number") return Math.abs(a - b) < 1e-6;
        if (typeof a === "object" || typeof b === "object") return JSON.stringify(a) === JSON.stringify(b);
        return a === b;
    }

    // Name of a language in that language, for lists of language codes
    function languageName(code) {
        const locale = Qt.locale(code);
        // Unknown codes fall back to the C locale
        const name = locale.name === "C" ? "" : locale.nativeLanguageName;
        return name.length > 0 ? `${name.charAt(0).toUpperCase()}${name.slice(1)} (${code})` : code;
    }

    function isModified(key) {
        const defaultValue = getDefault(key);
        return defaultValue !== undefined && !same(get(key), defaultValue);
    }
}
