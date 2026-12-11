import QtQuick
import QtQuick.Layouts
import qs.services
import qs.components

// Menú Inicio: cómo y por dónde sale el buscador de apps (antes estaba dentro de Barra de tareas).
ColumnLayout {
    id: page
    spacing: 24

    Group {
        visible: Serp.on
        OptionRow {
            title: I18n.t("Serpantium usa su propio menú")
            help: I18n.t("Cambia la forma del shell en Estilos para elegir otro estilo de menú.")
            icon: "info"
        }
    }

    // ------------------------------------------------------------ menú de apps
    Group {
        visible: !Serp.on
        title: I18n.t("Estilo del menú")
        GridLayout {
            Layout.fillWidth: true
            columns: page.width > 700 ? 3 : 2
            columnSpacing: 14; rowSpacing: 14
            Repeater {
                model: [
                    { v: "metro", t: I18n.t("Metro"), h: I18n.t("Grilla de mosaicos cuadrados.") },
                    { v: "quantum", t: I18n.t("Quantum"), h: I18n.t("Una tarjeta al centro, sobre la barra.") },
                    { v: "windows", t: I18n.t("Windows"), h: I18n.t("Desde la esquina, como Windows 10: lista A-Z y fijadas.") },
                    { v: "full", t: I18n.t("Pantalla completa"), h: I18n.t("Todas tus apps en grande.") },
                    { v: "spotlight", t: I18n.t("Barra de búsqueda"), h: I18n.t("Solo escribe: rápido y minimalista.") },
                    { v: "side", t: I18n.t("Panel lateral"), h: I18n.t("Un panel alto desde la izquierda.") },
                    { v: "top", t: I18n.t("Desde arriba"), h: I18n.t("Baja como una cortina.") }
                ]
                ChoiceCard {
                    id: lc
                    required property var modelData
                    title: modelData.t; help: modelData.h
                    previewHeight: 86
                    selected: (Settings.layout.launcher || "quantum") === modelData.v
                    onClicked: Settings.setPath("layout.launcher", modelData.v)
                    // dibujo: pantalla con la barra y el menú en su lugar
                    Rectangle {
                        id: scr
                        anchors.fill: parent
                        radius: Theme.radius
                        clip: true
                        gradient: Gradient {
                            GradientStop { position: 0; color: Theme.alpha(Theme.primary, 0.10) }
                            GradientStop { position: 1; color: Theme.alpha(Theme.primary, 0.24) }
                        }
                        readonly property string v: lc.modelData.v
                        readonly property color ink: lc.selected ? Theme.primary : Theme.alpha(Theme.primary, 0.6)
                        // barra de tareas
                        Rectangle { visible: scr.v !== "full"; x: 6; width: parent.width - 12; height: 7; y: parent.height - 11; radius: 3; color: Theme.alpha(Theme.fg, 0.25) }
                        // el menú
                        Rectangle {
                            readonly property rect r: ({
                                metro: Qt.rect(0.08, 0.08, 0.84, 0.8),
                                quantum: Qt.rect(0.33, 0.22, 0.34, 0.6),
                                windows: Qt.rect(0.03, 0.16, 0.36, 0.66),
                                full: Qt.rect(0, 0, 1, 1),
                                spotlight: Qt.rect(0.25, 0.2, 0.5, 0.16),
                                side: Qt.rect(0.02, 0.05, 0.26, 0.77),
                                top: Qt.rect(0.1, 0, 0.8, 0.42)
                            })[scr.v]
                            x: r.x * scr.width; y: r.y * scr.height; width: r.width * scr.width; height: r.height * scr.height
                            radius: scr.v === "full" || scr.v === "metro" ? 0 : 5
                            color: scr.v === "full" ? Theme.alpha(Theme.surface, 0.55) : Theme.alpha(Theme.surface, 0.95)
                            border.width: scr.v === "full" ? 0 : 1; border.color: scr.ink
                            // buscador
                            Rectangle {
                                x: scr.v === "full" ? parent.width * 0.3 : 4
                                width: scr.v === "full" ? parent.width * 0.4 : parent.width - 8
                                y: scr.v === "windows" ? parent.height - 8 : (scr.v === "full" ? 10 : 4); height: 5; radius: 2.5; color: scr.ink
                            }
                            // apps (puntos o líneas)
                            Grid {
                                visible: scr.v !== "spotlight"
                                x: scr.v === "full" ? parent.width * 0.2 : 5; y: scr.v === "full" ? 24 : scr.v === "windows" ? 5 : 13
                                columns: scr.v === "side" || scr.v === "windows" ? 1 : scr.v === "full" ? 6 : scr.v === "top" ? 8 : 4
                                spacing: 3
                                Repeater {
                                    model: scr.v === "full" ? 12 : scr.v === "top" ? 16 : scr.v === "side" ? 8 : 8
                                    Rectangle {
                                        width: scr.v === "side" || scr.v === "windows" ? 22 : scr.v === "full" ? 10 : 6
                                        height: scr.v === "side" || scr.v === "windows" ? 4 : scr.v === "full" ? 10 : 6
                                        radius: 2; color: Theme.alpha(Theme.fg, 0.45)
                                    }
                                }
                            }
                            // Windows: cuadros de las fijadas
                            Grid {
                                visible: scr.v === "windows"
                                x: parent.width * 0.55; y: 5; columns: 2; spacing: 3
                                Repeater { model: 4; Rectangle { width: 9; height: 9; radius: 2; color: Theme.alpha(Theme.primary, 0.6) } }
                            }
                        }
                    }
                }
            }
        }
    }

    Group {
        visible: !Serp.on
        title: I18n.t("Atajo")
        OptionRow {
            title: I18n.t("Abrir el menú")
            help: I18n.t("También con el botón Inicio de la barra.")
            icon: "keyboard"
            Txt { text: I18n.t("Tecla Super"); color: Theme.fgMuted; font.weight: Font.DemiBold }
        }
    }

    Group {
        visible: (Settings.ui.hiddenApps ?? []).length > 0
        title: I18n.t("Apps quitadas del menú")
        OptionRow {
            title: (Settings.ui.hiddenApps ?? []).length + I18n.t(" apps no aparecen en el menú")
            help: I18n.t("Las quitaste con clic derecho → «Quitar del menú». Siguen instaladas.")
            icon: "visibility_off"
            PillButton { text: I18n.t("Volver a mostrarlas"); icon: "visibility"; onClicked: Apps.unhideAll() }
        }
    }
}
