import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Text field of a settings row. Shows `value` and reports what the user made of it on Enter
 * or when the focus leaves.
 */
ToolbarTextField {
    id: root
    property string value: ""
    property string textBefore: "" // To tell an edit from a value that changed elsewhere meanwhile
    signal committed(string newText)

    Layout.fillHeight: false
    implicitHeight: 38
    leftPadding: 14
    rightPadding: 14
    colBackground: Appearance.colors.colLayer3Base
    color: Appearance.colors.colOnLayer3

    onActiveFocusChanged: {
        if (activeFocus) textBefore = text;
        else cursorPosition = 0;
    }
    onTextChanged: if (!activeFocus) cursorPosition = 0 // Long text shows its start
    onEditingFinished: {
        if (text === textBefore) return;
        textBefore = text;
        root.committed(text.trim());
    }

    Binding {
        target: root
        property: "text"
        value: root.value
        when: !root.activeFocus
        restoreMode: Binding.RestoreNone
    }
}
