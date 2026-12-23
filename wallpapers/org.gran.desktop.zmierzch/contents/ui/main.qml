/* Zmierzch — spokojna tapeta: pasma gór o zmierzchu, sierp księżyca,
   mgła powoli przepływa między grzbietami, kilka gwiazd delikatnie migocze.
   Jeden zegar ~20 kl./s napędza wszystko (ruch jest bardzo wolny).
   Gdy pulpit zasłania zmaksymalizowane lub pełnoekranowe okno, animacja
   się zatrzymuje (nikt jej nie widzi, a oszczędza CPU/GPU). */
import QtQuick
import org.kde.plasma.plasmoid
import org.kde.taskmanager as TaskManager
import "layout.js" as L

WallpaperItem {
    id: root

    readonly property int fps: 20
    property real t: 0
    // skala i kadr: obraz wypełnia ekran, dół (góry) zawsze widoczny
    readonly property real s: Math.max(width / L.srcW, height / L.srcH)

    Timer {
        interval: 1000 / root.fps
        running: root.visible && !root.covered
        repeat: true
        onTriggered: root.t += 1 / root.fps
    }

    // ── czy pulpit jest zasłonięty? (tylko w plasmashell; ekran blokady
    //    zawsze animuje, bo okna i tak są wtedy schowane) ──────────────────
    readonly property bool watchWindows: Qt.application.name === "plasmashell"
    property bool covered: false

    TaskManager.VirtualDesktopInfo { id: desktopInfo }
    TaskManager.ActivityInfo { id: activityInfo }
    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        virtualDesktop: desktopInfo.currentDesktop
        activity: activityInfo.currentActivity
        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: false
        filterMinimized: true
        filterHidden: true
        onCountChanged: coverCheck.restart()
        onDataChanged: coverCheck.restart()
    }
    Timer {
        id: coverCheck
        interval: 250
        onTriggered: {
            if (!root.watchWindows) { root.covered = false; return }
            const R = TaskManager.AbstractTasksModel
            let c = false
            for (let i = 0; i < tasks.count && !c; i++) {
                const idx = tasks.makeModelIndex(i)
                c = tasks.data(idx, R.IsWindow) && (tasks.data(idx, R.IsMaximized) || tasks.data(idx, R.IsFullScreen))
            }
            root.covered = c
        }
    }
    Component.onCompleted: coverCheck.start()

    Rectangle { anchors.fill: parent; color: "#0B0E1C" }

    Item {
        id: scene
        width: L.srcW * root.s
        height: L.srcH * root.s
        x: (root.width - width) * 0.55
        y: root.height - height

        Image {
            anchors.fill: parent
            source: "sky.jpg"
            smooth: true
            asynchronous: true
        }

        // migoczące gwiazdy (pozostałe są wtopione w niebo)
        Repeater {
            model: 28
            Rectangle {
                id: star
                required property int index
                function rnd(n) { const v = Math.sin((index + 1) * 12.9898 + n * 78.233) * 43758.5453; return v - Math.floor(v) }
                readonly property real px: rnd(1) * scene.width
                readonly property real py: Math.pow(rnd(2), 1.6) * scene.height * 0.45
                x: px; y: py
                width: Math.max(1.5, (1.2 + rnd(3) * 1.6) * root.s * 1.4); height: width; radius: width / 2
                color: rnd(4) < 0.3 ? "#E4DDFF" : "#FFFFFF"
                opacity: (0.25 + 0.55 * rnd(5)) * (0.55 + 0.45 * Math.sin(root.t * (0.4 + rnd(6) * 0.9) + index * 1.7))
            }
        }

        // rzadka spadająca gwiazda (co ~70 s, ledwo widoczna)
        Item {
            id: meteor
            readonly property real period: 70
            readonly property real phase: (root.t + 20) % period
            readonly property real k: Math.min(1, phase / 1.1)          // przelot trwa 1,1 s
            readonly property int n: Math.floor((root.t + 20) / period)
            function rnd(m) { const v = Math.sin((n + 3) * 91.17 + m * 47.3) * 24634.6345; return v - Math.floor(v) }
            visible: phase < 1.1
            x: scene.width * (0.15 + rnd(1) * 0.6) + k * scene.width * 0.12
            y: scene.height * (0.06 + rnd(2) * 0.18) + k * scene.height * 0.07
            opacity: Math.sin(k * Math.PI) * 0.7
            rotation: 30
            Rectangle {
                width: 150 * root.s; height: 2 * root.s; radius: height / 2
                x: -width
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#00FFFFFF" }
                    GradientStop { position: 1; color: "#EEE8FF" }
                }
            }
        }

        // grzbiety i mgła — od najdalszego
        Repeater {
            model: [
                { ridge: 0 },
                { mist: "mist0.png", cy: 0.735, thick: 0.16, op: 0.55, speed: 9 },
                { ridge: 1 },
                { ridge: 2 },
                { mist: "mist1.png", cy: 0.835, thick: 0.15, op: 0.50, speed: -13 },
                { ridge: 3 },
                { ridge: 4 },
                { mist: "mist2.png", cy: 0.935, thick: 0.13, op: 0.32, speed: 17 }
            ]
            Item {
                id: layer
                required property var modelData
                readonly property bool isMist: modelData.mist !== undefined
                width: scene.width
                height: scene.height

                Image {
                    visible: !layer.isMist
                    source: layer.isMist ? "" : "ridge" + layer.modelData.ridge + ".png"
                    y: layer.isMist ? 0 : L.ridgeTops[layer.modelData.ridge] * scene.height
                    width: scene.width
                    height: implicitHeight * root.s
                    smooth: true
                    asynchronous: true
                }

                Item {
                    id: mist
                    visible: layer.isMist
                    readonly property real tileW: scene.width * 1.4
                    readonly property real off: layer.isMist
                        ? ((root.t * layer.modelData.speed * root.s) % tileW + tileW) % tileW : 0
                    width: scene.width
                    height: layer.isMist ? layer.modelData.thick * scene.height : 0
                    y: layer.isMist ? layer.modelData.cy * scene.height - height / 2 : 0
                    clip: true
                    opacity: layer.isMist ? layer.modelData.op * (0.85 + 0.15 * Math.sin(root.t * 0.13 + layer.modelData.cy * 10)) : 0
                    Repeater {
                        model: layer.isMist ? 2 : 0
                        Image {
                            required property int index
                            source: layer.modelData?.mist ?? ""
                            width: mist.tileW
                            height: mist.height
                            x: -mist.off + index * mist.tileW
                            smooth: true
                            asynchronous: true
                        }
                    }
                }
            }
        }
    }

    // spokojne pojawienie się
    Rectangle {
        anchors.fill: parent
        color: "#0B0E1C"
        NumberAnimation on opacity { from: 1; to: 0; duration: 1600; easing.type: Easing.OutCubic }
    }
}
