import QtQuick
import qs.services
import qs.modules.settings.components

SettingsPage {
    id: root
    title: Translation.tr("Fonts")

    // Compared like fontconfig does it, without case and spaces
    function normalizeFontName(name) {
        return name.toLowerCase().replace(/\s+/g, "");
    }
    readonly property var installedFonts: new Set(Qt.fontFamilies().map(normalizeFontName))

    component FontRow: SettingsText {
        required property string purpose
        readonly property bool missing: (value ?? "").length > 0 && !root.installedFonts.has(root.normalizeFontName(value))
        description: missing ? Translation.tr("This font is not installed") : purpose
        placeholderText: Translation.tr("Font family name")
        keywords: "font typeface"
    }

    SettingsCard {
        FontRow {
            key: "appearance.fonts.main"
            icon: "text_format"
            title: Translation.tr("Main font")
            purpose: Translation.tr("Used for general UI text")
        }
        FontRow {
            key: "appearance.fonts.title"
            icon: "title"
            title: Translation.tr("Title font")
            purpose: Translation.tr("Used for headings and titles")
        }
        FontRow {
            key: "appearance.fonts.numbers"
            icon: "123"
            title: Translation.tr("Numbers font")
            purpose: Translation.tr("Used for displaying numbers")
        }
        FontRow {
            key: "appearance.fonts.monospace"
            icon: "code"
            title: Translation.tr("Monospace font")
            purpose: Translation.tr("Used for code and terminal")
        }
        FontRow {
            key: "appearance.fonts.iconNerd"
            icon: "emoji_symbols"
            title: Translation.tr("Nerd font icons")
            purpose: Translation.tr("Font used for Nerd Font icons")
        }
        FontRow {
            key: "appearance.fonts.reading"
            icon: "menu_book"
            title: Translation.tr("Reading font")
            purpose: Translation.tr("Used for reading large blocks of text")
        }
        FontRow {
            key: "appearance.fonts.expressive"
            icon: "brush"
            title: Translation.tr("Expressive font")
            purpose: Translation.tr("Used for decorative/expressive text")
        }
    }
}
