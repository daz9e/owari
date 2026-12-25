pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.owari.sidebarRight
import qs.modules.owari.sidebarRight.volumeMixer

SidebarPage {
    id: root
    title: Translation.tr("Sound")
    detailsCommand: Config.options.apps.volumeMixer

    PwObjectTracker { // The properties of a stream are only known while it is tracked
        objects: [...Audio.outputAppNodes, ...Audio.inputAppNodes]
    }

    component DeviceGroup: SidebarGroup {
        id: group
        required property bool isSink
        readonly property PwNode current: isSink ? Audio.sink : Audio.source

        SidebarRow {
            icon: group.current?.audio?.muted ? (group.isSink ? "volume_off" : "mic_off") : (group.isSink ? "volume_up" : "mic")
            clickable: false
            iconClickable: true
            iconTooltip: group.current?.audio?.muted ? Translation.tr("Click to unmute") : Translation.tr("Click to mute")
            onIconClicked: group.isSink ? Audio.toggleMute() : Audio.toggleMicMute()
            SidebarSlider {
                value: group.current?.audio?.volume ?? 0
                onMoved: if (group.current?.audio) group.current.audio.volume = value
            }
        }
        Repeater {
            model: ScriptModel {
                values: group.isSink ? Audio.outputDevices : Audio.inputDevices
            }
            SidebarRow {
                id: deviceRow
                required property PwNode modelData
                tone: 1
                on: modelData === group.current
                selected: on
                icon: group.isSink ? "speaker" : "mic_external_on"
                title: Audio.friendlyDeviceName(modelData)
                onClicked: group.isSink ? Audio.setDefaultSink(modelData) : Audio.setDefaultSource(modelData)
                SidebarSymbol {
                    visible: deviceRow.on
                    text: "check"
                }
            }
        }
    }

    DeviceGroup {
        title: Translation.tr("Audio output")
        isSink: true
    }
    DeviceGroup {
        title: Translation.tr("Audio input")
        isSink: false
    }
    SidebarGroup {
        id: appGroup
        // Streams without an app are internal, like the speaker protection of some laptops
        readonly property var appNodes: Audio.outputAppNodes.filter(node => node.properties["application.name"])
        visible: appNodes.length > 0
        title: Translation.tr("Applications")

        Repeater {
            model: ScriptModel {
                values: appGroup.appNodes
            }
            VolumeMixerEntry {
                required property var modelData
                node: modelData
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
            }
        }
    }
}
