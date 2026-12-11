import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.services
import qs.components

// Sistema: procesador, memoria y disco en anillos que se llenan con suavidad, y el Modo juego.
NimbusPage {
    id: page
    onOnChanged: on ? SysInfo.users++ : SysInfo.users--
    Component.onDestruction: if (on) SysInfo.users--

    component Ring: NimbusCard {
        id: ring
        property string label: ""
        property string sub: ""
        property real value: 0
        property real shown: 0
        Behavior on shown { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
        onValueChanged: shown = value
        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 110; implicitHeight: 110
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: Qt.rgba(1, 1, 1, 0.1); strokeWidth: 12; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 55; centerY: 55; radiusX: 46; radiusY: 46; startAngle: -90; sweepAngle: 360 } }
                ShapePath { strokeColor: Nimbus.accent; strokeWidth: 12; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 55; centerY: 55; radiusX: 46; radiusY: 46; startAngle: -90; sweepAngle: 360 * Math.max(0.005, ring.shown) } }
            }
            Txt { anchors.centerIn: parent; text: Math.round(ring.shown * 100) + "%"; color: Nimbus.fg; font.pixelSize: 24; font.weight: Font.Black }
        }
        Txt { Layout.alignment: Qt.AlignHCenter; text: ring.label; color: Nimbus.fg; font.weight: Font.Bold }
        Txt { Layout.alignment: Qt.AlignHCenter; text: ring.sub; color: Nimbus.muted; font.pixelSize: Theme.textSmall }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 14
        Ring { label: I18n.t("Procesador"); value: SysInfo.cpu; sub: SysInfo.temp > 0 ? Math.round(SysInfo.temp) + " °C" : "" }
        Ring { label: I18n.t("Memoria"); value: SysInfo.ram; sub: SysInfo.ramUsedGb.toFixed(1) + " de " + SysInfo.ramTotalGb.toFixed(1) + " GB" }
        Ring { label: I18n.t("Disco"); value: SysInfo.disk; sub: Math.round(SysInfo.diskUsedGb) + " de " + Math.round(SysInfo.diskTotalGb) + " GB" }
    }
    NimbusCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 14
            Icon { text: "sports_esports"; size: 22; color: Nimbus.accent; fill: 1 }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 0
                Txt { text: I18n.t("Modo juego"); color: Nimbus.fg; font.weight: Font.Bold }
                Txt { text: I18n.t("Abrir barra de juego"); color: Nimbus.muted; font.pixelSize: Theme.textSmall }
            }
            Rectangle {
                implicitWidth: 52; implicitHeight: 30; radius: 15
                color: Shell.gameMode ? Nimbus.accent : Qt.rgba(1, 1, 1, 0.14)
                Behavior on color { ColorAnimation { duration: 200 } }
                Rectangle { width: 22; height: 22; radius: 11; y: 4; x: Shell.gameMode ? 26 : 4; color: Shell.gameMode ? Nimbus.accentFg : "white"
                            Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack } } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Shell.toggleGameBar() }
            }
        }
    }
}
