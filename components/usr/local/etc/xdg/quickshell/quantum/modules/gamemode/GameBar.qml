import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs.services
import qs.components

PanelWindow {
    id: bar
    screen: Wm.screen
    color: "transparent"
    anchors { top: true; left: true; bottom: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quantum-game-bar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var appAudio: Pipewire.nodes.values.filter(node => node.isStream && node.isSink && node.audio)
    property var gpu: ({})
    PwObjectTracker { objects: bar.appAudio }
    Component.onCompleted: SysInfo.users += 1
    Component.onDestruction: SysInfo.users -= 1
    Timer { interval: 2500; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!gpuProbe.running) gpuProbe.running = true }
    Process {
        id: gpuProbe
        command: [GameTools.helper, "gpu"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { bar.gpu = JSON.parse(text); } catch (error) { bar.gpu = {}; }
            }
        }
    }

    component ButtonChip: Button {
        id: button
        property bool selected: false
        padding: 12
        contentItem: Text {
            text: button.text
            color: button.enabled ? Theme.fg : Theme.fgMuted
            font.pixelSize: 14
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 14
            color: button.selected ? Theme.alpha(Theme.primary, 0.28)
                 : Theme.alpha(Theme.fg, button.hovered ? 0.16 : 0.07)
        }
    }

    component Card: Rectangle {
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Theme.alpha(Theme.fg, 0.12)
        radius: 20
        implicitHeight: 240
    }

    component Meter: ColumnLayout {
        id: meter
        property string caption
        property real level
        property string reading
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            Txt { text: meter.caption; color: Theme.fgMuted; Layout.fillWidth: true }
            Txt { text: meter.reading; color: Theme.fg }
        }
        Rectangle {
            Layout.fillWidth: true
            height: 5
            radius: 3
            color: Theme.alpha(Theme.fg, 0.12)
            Rectangle { width: parent.width * Math.max(0, Math.min(1, meter.level)); height: parent.height; radius: 3; color: Theme.primary }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#39030b16"
        MouseArea { anchors.fill: parent; onClicked: Shell.gameBarOpen = false }
    }

    FocusScope {
        id: controls
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(12, parent.height * 0.07)
        width: Math.min(parent.width - 24, 1050)
        height: layout.implicitHeight
        focus: true
        Keys.onEscapePressed: Shell.gameBarOpen = false

        ColumnLayout {
            id: layout
            anchors.fill: parent
            spacing: 12

            Card {
                Layout.fillWidth: true
                implicitHeight: toolbar.implicitHeight + 20
                RowLayout {
                    id: toolbar
                    anchors { fill: parent; margins: 10 }
                    spacing: 8
                    Icon { text: "sports_esports"; size: 22; color: Theme.primary }
                    Txt { text: I18n.t("Barra de juego"); font.pixelSize: 20; font.weight: Font.Bold; Layout.fillWidth: true }
                    ButtonChip { text: I18n.t("Rendimiento"); selected: Shell.gameMode; onClicked: Shell.setGameMode(!Shell.gameMode) }
                    ButtonChip { text: I18n.t("No molestar"); selected: Settings.notifications.dnd; onClicked: Settings.set("notifications", "dnd", !Settings.notifications.dnd) }
                    ButtonChip { text: Audio.micMuted ? I18n.t("Micrófono silenciado") : I18n.t("Micrófono"); enabled: !!Audio.source?.audio; onClicked: Audio.toggleMic() }
                    ButtonChip { text: I18n.t("Cerrar"); onClicked: Shell.gameBarOpen = false }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: controls.width >= 790 ? 3 : controls.width >= 540 ? 2 : 1
                columnSpacing: 12
                rowSpacing: 12

                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 270
                    ColumnLayout {
                        anchors { fill: parent; margins: 16 }
                        spacing: 13
                        Txt { text: I18n.t("Rendimiento del sistema"); font.pixelSize: 17; font.weight: Font.Bold }
                        Meter {
                            Layout.fillWidth: true
                            caption: I18n.t("Procesador")
                            level: SysInfo.cpu
                            reading: Math.round(SysInfo.cpu * 100) + "%" + (SysInfo.temp > 0 ? " · " + Math.round(SysInfo.temp) + " °C" : "")
                        }
                        Meter {
                            Layout.fillWidth: true
                            caption: I18n.t("Memoria")
                            level: SysInfo.ram
                            reading: SysInfo.ramUsedGb.toFixed(1) + " / " + SysInfo.ramTotalGb.toFixed(1) + " GiB"
                        }
                        Meter { Layout.fillWidth: true; caption: I18n.t("Disco"); level: SysInfo.disk; reading: Math.round(SysInfo.disk * 100) + "%" }
                        Meter {
                            Layout.fillWidth: true
                            visible: bar.gpu.utilization !== undefined
                            caption: I18n.t("Gráfica")
                            level: (bar.gpu.utilization ?? 0) / 100
                            reading: (bar.gpu.utilization ?? 0) + "% · " + (bar.gpu.temperature ?? 0) + " °C"
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 320
                    ColumnLayout {
                        anchors { fill: parent; margins: 16 }
                        spacing: 8
                        Txt { text: I18n.t("Capturas y clips"); font.pixelSize: 17; font.weight: Font.Bold }
                        RowLayout {
                            Layout.fillWidth: true
                            ButtonChip { Layout.fillWidth: true; text: I18n.t("Captura"); onClicked: GameTools.action("screenshot") }
                            ButtonChip { Layout.fillWidth: true; text: GameTools.recording ? I18n.t("Detener") : I18n.t("Grabar"); selected: GameTools.recording; onClicked: GameTools.action("record") }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            ButtonChip { Layout.fillWidth: true; text: I18n.t("Repetición"); selected: GameTools.replaying; onClicked: GameTools.action("replay") }
                            ButtonChip { Layout.fillWidth: true; text: I18n.t("Últimos 30 s"); enabled: GameTools.replaying; onClicked: GameTools.action("save") }
                        }
                        Txt {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: GameTools.replaying ? I18n.t("El búfer de repetición está activo.") : GameTools.recording ? I18n.t("Grabando la pantalla.") : I18n.t("La repetición se activa manualmente.")
                            color: Theme.fgMuted
                        }
                        Item { Layout.fillHeight: true }
                        ButtonChip { text: I18n.t("Abrir carpeta"); onClicked: GameTools.action("folder") }
                    }
                }

                Card {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 285
                    ColumnLayout {
                        anchors { fill: parent; margins: 16 }
                        spacing: 8
                        Txt { text: I18n.t("Volumen por app"); font.pixelSize: 17; font.weight: Font.Bold }
                        RowLayout {
                            Layout.fillWidth: true
                            visible: !!Audio.source?.audio
                            Txt { text: I18n.t("Micrófono"); Layout.fillWidth: true }
                            Slider {
                                Layout.preferredWidth: 108
                                to: 1
                                value: Audio.source?.audio?.volume ?? 0
                                onMoved: if (Audio.source?.audio) Audio.source.audio.volume = value
                            }
                        }
                        Txt { visible: !bar.appAudio.length; color: Theme.fgMuted; text: I18n.t("Las apps aparecen cuando reproducen audio.") }
                        ScrollView {
                            id: audioScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentWidth: availableWidth
                            Column {
                                width: audioScroll.availableWidth
                                spacing: 4
                                Repeater {
                                    model: bar.appAudio
                                    RowLayout {
                                        required property var modelData
                                        width:  parent?.width ?? 0
                                        Txt {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: modelData.properties?.["application.name"] || modelData.description || modelData.name
                                        }
                                        Slider {
                                            Layout.preferredWidth: 108
                                            to: 1
                                            value: modelData.audio?.volume ?? 0
                                            enabled: modelData.ready
                                            onMoved: if (modelData.audio) modelData.audio.volume = value
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Txt {
                visible: GameTools.status.length > 0
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: GameTools.status
                color: Theme.fg
            }
        }
    }
}
