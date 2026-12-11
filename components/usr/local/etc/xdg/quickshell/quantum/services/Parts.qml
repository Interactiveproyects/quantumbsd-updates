pragma Singleton

import QtQuick
import Quickshell

// Qué partes del escritorio se usan. Por defecto, las del estilo elegido (Caelestial, Serpantium, Nimbus o Aurora);
// en Personalizar → Estilos → «Mezclar» se puede tomar cada parte de un estilo distinto, por ejemplo la barra de
// Aurora con el dock de Caelestial. Vacío = «según el estilo».
Singleton {
    id: root

    readonly property string shell: Settings.ui.shell
    readonly property bool metro: Settings.layout.launcher === "metro" || Settings.ui.style === "neon"
    // barra de arriba: caelestial | serpantium | nimbus | aurora | none
    readonly property string top: metro ? "caelestial" : Settings.ui.mixTop || ({ caelestial: "caelestial", serpantium: "serpantium", nimbus: "nimbus", aurora: "aurora" })[shell] || "caelestial"
    // abajo: quantum (el dock de Quantum) | aurora (el dock de cristal de Aurora) | none
    readonly property string dock: metro ? "quantum" : Settings.ui.mixDock
        || (shell === "aurora" ? "aurora" : shell === "serpantium" ? (Settings.ui.serpApps === "dock" ? "quantum" : "none") : "quantum")
    // íconos del escritorio: quantum | aurora
    readonly property string desk: metro ? "quantum" : Settings.ui.mixDesk || (shell === "aurora" ? "aurora" : "quantum")
    // centro de control y menú Inicio: los de Quantum, o los de Aurora (estilo macOS / Spotlight)
    readonly property string cc: metro ? "quantum" : Settings.ui.mixCc || (top === "aurora" ? "aurora" : "quantum")
    readonly property string launcher: metro ? "quantum" : Settings.ui.mixLauncher || (top === "aurora" ? "aurora" : "quantum")
    readonly property bool mixed: !!(Settings.ui.mixTop || Settings.ui.mixDock || Settings.ui.mixDesk || Settings.ui.mixCc || Settings.ui.mixLauncher)

    // qué partes de Aurora hay que encender (Aurora corre como un proceso aparte)
    readonly property var auroraParts: [top === "aurora" ? "bar" : "", dock === "aurora" ? "dock" : "", desk === "aurora" ? "desk" : "",
                                       cc === "aurora" ? "cc" : "", launcher === "aurora" ? "spot" : ""].filter(x => x)

    function reset(): void { Settings.setMany({ ui: { mixTop: "", mixDock: "", mixDesk: "", mixCc: "", mixLauncher: "" } }); }
}
