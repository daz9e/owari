import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Long text option, saved when the field loses focus
 */
SettingsRow {
    id: root
    stacked: true

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.min(field.implicitHeight, 260)
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer3Base

        StyledFlickable {
            anchors.fill: parent
            clip: true
            contentHeight: field.implicitHeight

            StyledTextArea {
                id: field
                width: parent.width
                padding: 14
                wrapMode: TextEdit.Wrap
                color: Appearance.colors.colOnLayer3
                property string textBefore: "" // To tell an edit from a value that changed elsewhere meanwhile
                onActiveFocusChanged: {
                    if (activeFocus) textBefore = text;
                    else if (text !== textBefore) root.edit(text);
                }

                Binding {
                    target: field
                    property: "text"
                    value: root.value ?? ""
                    when: !field.activeFocus
                    restoreMode: Binding.RestoreNone
                }
            }
        }
    }
}
