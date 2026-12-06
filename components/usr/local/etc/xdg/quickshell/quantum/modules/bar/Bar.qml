import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// Barra superior: app activa | bandeja, estado, hora y apagado. Flotante (secciones
// sueltas) o pegada (franja completa), según Personalizar. Con el modo «una sola
// barra» no se muestra: todo va en la barra de tareas (Dock.qml).
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: bar

        required property ShellScreen modelData

        readonly property bool neon: Parts.top === "neon"
        readonly property bool floating: Settings.layout.topBar.floating
        // Ocultar automáticamente: se asoma al llevar el mouse al borde de arriba (las ventanas usan toda la altura)
        readonly property bool autohide: Settings.layout.topBar.autohide ?? false
        property bool hovering: false
        readonly property bool revealed: !autohide || hovering || Shell.controlCenterOpen || Shell.dashboardOpen
        // transparencia elegida (0 = invisible) o la del vidrio
        readonly property real bgOpacity: (Settings.layout.topBar.opacity ?? -1) >= 0 ? Settings.layout.topBar.opacity : Theme.glassOpacity("bar")

        screen: modelData
        visible: Settings.layout.style !== "single" && Settings.dock.position !== "top"
        WlrLayershell.namespace: "quantum-bar"
        anchors { top: true; left: true; right: true }
        implicitHeight: floating ? 54 : 46
        exclusiveZone: autohide ? 0 : implicitHeight
        color: "transparent"
        mask: Region { item: bar.revealed ? fullArea : peek }
        Item { id: fullArea; anchors.fill: parent }
        // franja invisible de 3 px arriba para asomar la barra oculta
        Item {
            id: peek
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            height: 3
            HoverHandler { onHoveredChanged: if (hovered) { bar.hovering = true; hideTimer.interval = 1500; hideTimer.restart(); } }
        }
        Timer { id: hideTimer; interval: 700; onTriggered: bar.hovering = false }

        Item {
            id: content
            anchors.fill: parent
            opacity: bar.revealed ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.anim } }
            transform: Translate {
                y: bar.revealed ? 0 : -(bar.implicitHeight + 6)
                Behavior on y { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
            }
            HoverHandler {
                enabled: bar.autohide
                onHoveredChanged: { if (hovered) { hideTimer.stop(); bar.hovering = true; } else { hideTimer.interval = 700; hideTimer.restart(); } }
            }

        // franja completa (modo pegada)
        Rectangle {
            anchors.fill: parent
            visible: !bar.floating
            color: Theme.alpha(Theme.panelBase, bar.bgOpacity)
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.alpha(Theme.fg, 0.08 * Math.min(1, bar.bgOpacity * 2)) }
        }

        component Section: Card {
            radius: bar.neon ? 4 : height / 2
            color: bar.floating ? Theme.alpha(Theme.panelBase, bar.bgOpacity) : "transparent"
            border.width: bar.floating && bar.bgOpacity > 0.05 ? 1 : 0
            implicitHeight: 42
            implicitWidth: row.implicitWidth + 12
            default property alias content: row.data
            RowLayout {
                id: row
                anchors.centerIn: parent
                spacing: 4
            }
        }

        Row {
            visible: bar.neon && bar.bgOpacity > 0.05
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            spacing: 2
            height: 3
            opacity: Math.min(1, bar.bgOpacity * 1.4)
            Repeater {
                model: Theme.neonTiles
                Rectangle {
                    required property color modelData
                    width: (content.width - 4) / 3
                    height: 3
                    color: modelData
                }
            }
        }

        // Izquierda: la app activa (o el logo si no hay ninguna)
        Section {
            id: activeApp
            readonly property var win: Wm.active && !Wm.active.minimized ? Wm.active : null
            visible: Settings.layout.topBar.showApp
            anchors.left: parent.left
            anchors.leftMargin: bar.floating ? 10 : 6
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: bar.floating ? 3 : 0
            Item {
                implicitWidth: 26
                implicitHeight: 26
                Image {
                    anchors.fill: parent
                    visible: !activeApp.win
                    source: Quickshell.shellDir + "/assets/quantum-mark.svg"
                    sourceSize: Qt.size(52, 52)
                }
                AppIcon {
                    anchors.fill: parent
                    visible: !!activeApp.win
                    size: 22
                    name: activeApp.win ? Wm.iconFor(activeApp.win.appId) : ""
                }
            }
            Txt {
                Layout.leftMargin: 4
                Layout.rightMargin: 6
                Layout.maximumWidth: bar.width * 0.3 - 40
                text: activeApp.win ? Wm.nameFor(activeApp.win.appId) : I18n.t("Quantum")
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
        }

        // Derecha: bandeja, estado, hora, notificaciones y apagado
        Section {
            anchors.right: parent.right
            anchors.rightMargin: bar.floating ? 10 : 6
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: bar.floating ? 3 : 0
            SystemArea { window: bar; compact: bar.width < 1300 }
        }
        }
    }
}
