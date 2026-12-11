import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.components

ColumnLayout {
    id: optimizer

    signal back
    property var report: null
    property string notice: ""
    readonly property bool busy: scanner.running || stopper.running
    spacing: 10

    function gib(bytes: real): string {
        return (bytes / 1073741824).toLocaleString(Qt.locale(), "f", 2) + " GiB";
    }

    Component.onCompleted: scanner.running = true

    Process {
        id: scanner
        command: ["/usr/local/bin/quantum-optimize", "scan"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { optimizer.report = JSON.parse(text); }
                catch (error) { optimizer.report = null; }
            }
        }
        onExited: code => {
            if (code !== 0)
                optimizer.notice = I18n.t("No se pudo leer la información del sistema.");
        }
    }

    Process {
        id: stopper
        onExited: code => {
            optimizer.notice = code === 0
                ? I18n.t("Se solicitó el cierre. El listado se actualizará al terminar.")
                : I18n.t("El proceso cambió o ya se cerró.");
            refresh.restart();
        }
    }
    Timer {
        id: refresh
        interval: 850
        onTriggered: scanner.running = true
    }

    RowLayout {
        Layout.fillWidth: true
        IconButton { icon: "arrow_back"; onClicked: optimizer.back() }
        Txt { Layout.fillWidth: true; text: I18n.t("Optimización"); font.pixelSize: Theme.textTitle }
        Button {
            text: I18n.t("Analizar")
            enabled: !optimizer.busy
            onClicked: {
                optimizer.notice = "";
                scanner.running = true;
            }
        }
    }
    Txt {
        Layout.fillWidth: true
        visible: optimizer.report !== null
        text: optimizer.report ? I18n.t("RAM libre: %1 de %2")
            .arg(optimizer.gib(optimizer.report.free)).arg(optimizer.gib(optimizer.report.total)) : ""
        wrapMode: Text.WordWrap
    }
    Txt {
        visible: optimizer.notice !== ""
        Layout.fillWidth: true
        text: optimizer.notice
        wrapMode: Text.WordWrap
    }
    Txt {
        visible: optimizer.report !== null && optimizer.report.candidates.length === 0
        Layout.fillWidth: true
        text: I18n.t("No hay procesos opcionales inactivos para cerrar.")
        wrapMode: Text.WordWrap
    }
    Repeater {
        model: optimizer.report?.candidates ?? []
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            Txt {
                Layout.fillWidth: true
                text: modelData.name + " · " + Math.round(modelData.bytes / 1048576) + " MiB"
                elide: Text.ElideRight
            }
            Button {
                text: I18n.t("Cerrar")
                enabled: !optimizer.busy && !refresh.running
                onClicked: {
                    stopper.command = ["/usr/local/bin/quantum-optimize", "stop", String(modelData.pid), modelData.started];
                    stopper.running = true;
                }
            }
        }
    }
}
