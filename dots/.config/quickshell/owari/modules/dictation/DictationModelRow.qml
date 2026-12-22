pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * One selectable speech recognition model: name, details, download state and
 * a download/cancel/remove button.
 */
RowLayout {
    id: root

    required property string name
    property string details: ""
    property bool selected: false
    // Entry of DictationModels.models, null if there is nothing to download
    property var model: null
    signal selectRequested

    readonly property bool installed: model?.installed ?? false
    readonly property bool downloading: model?.downloading ?? false
    readonly property string error: model?.error ?? ""

    Layout.fillWidth: true
    spacing: 4

    RippleButton {
        Layout.fillWidth: true
        implicitHeight: contentItem.implicitHeight + 8 * 2
        onClicked: root.selectRequested()

        contentItem: RowLayout {
            spacing: 12

            MaterialSymbol {
                Layout.leftMargin: 4
                text: root.selected ? "radio_button_checked" : "radio_button_unchecked"
                iconSize: Appearance.font.pixelSize.larger
                color: root.selected ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                StyledText {
                    Layout.fillWidth: true
                    text: root.name
                    color: Appearance.colors.colOnSecondaryContainer
                    elide: Text.ElideRight
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: root.details
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                    wrapMode: Text.Wrap
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: root.error.length > 0
                    text: Translation.tr("Download failed: %1").arg(root.error)
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colError
                    wrapMode: Text.Wrap
                }
                Loader {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    active: root.downloading
                    visible: active
                    sourceComponent: (root.model?.progress ?? null) === null ? unknownProgress : knownProgress
                }
                Component {
                    id: knownProgress
                    StyledProgressBar {
                        value: root.model?.progress ?? 0
                    }
                }
                Component {
                    id: unknownProgress
                    StyledIndeterminateProgressBar {}
                }
            }
            StyledText {
                visible: root.installed || (root.downloading && (root.model?.progress ?? null) !== null)
                text: root.installed ? Translation.tr("Downloaded") : `${Math.round((root.model?.progress ?? 0) * 100)}%`
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
            }
        }
    }

    RippleButton {
        visible: root.model !== null && DictationModels.available
        implicitWidth: 36
        implicitHeight: 36
        buttonRadius: Appearance.rounding.full
        onClicked: {
            if (root.installed || root.downloading)
                DictationModels.remove(root.model.id);
            else
                DictationModels.download(root.model.id);
        }

        contentItem: MaterialSymbol {
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.installed ? "delete" : root.downloading ? "close" : "download"
            iconSize: Appearance.font.pixelSize.larger
            color: Appearance.colors.colOnSecondaryContainer
        }
        StyledToolTip {
            text: root.installed ? Translation.tr("Delete") : root.downloading ? Translation.tr("Cancel") : Translation.tr("Download")
        }
    }
}
