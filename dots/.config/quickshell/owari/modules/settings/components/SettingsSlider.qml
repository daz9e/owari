import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

SettingsRow {
    id: root
    property real from: 0
    property real to: 1
    property real stepSize: 0.01
    property bool percent: true
    property string suffix: percent ? "%" : ""
    property string valueText: `${Math.round((value ?? 0) * (percent ? 100 : 1))}${suffix}`

    StyledSlider {
        id: slider
        Layout.fillWidth: root.stacked
        Layout.preferredWidth: 200
        configuration: StyledSlider.Configuration.S
        stopIndicatorValues: []
        from: root.from
        to: root.to
        stepSize: root.stepSize
        value: root.value ?? root.from
        tooltipContent: label.text
        onMoved: root.edit(Number((Math.round(value / root.stepSize) * root.stepSize).toFixed(4)))
    }
    StyledText {
        id: label
        Layout.minimumWidth: 56
        horizontalAlignment: Text.AlignRight
        text: root.valueText
        color: Appearance.colors.colOnLayer1
        font.family: Appearance.font.family.numbers
        font.variableAxes: Appearance.font.variableAxes.numbers
    }
}
