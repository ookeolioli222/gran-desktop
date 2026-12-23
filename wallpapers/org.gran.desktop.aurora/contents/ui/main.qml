/* Aurora — animowana tapeta: kolorowe smugi zorzy powoli płyną po fioletowym
   niebie, a w górę unoszą się migoczące iskierki.
   Wszystko napędza jeden zegar ~30 kl./s, żeby nie obciążać karty graficznej. */
import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    readonly property int fps: 30
    property real t: 0          // sekundy od startu

    Timer {
        interval: 1000 / root.fps
        running: root.visible
        repeat: true
        onTriggered: root.t += 1 / root.fps
    }

    // ── niebo ───────────────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#1A1040" }
            GradientStop { position: 0.5; color: "#241452" }
            GradientStop { position: 1.0; color: "#0D1B3E" }
        }
    }

    // ── smugi zorzy ─────────────────────────────────────────────────────
    Repeater {
        model: [
            // kolor, środek x/y, rozmiar (× wys.), rozciągnięcie, obrót, krycie, tempo, faza
            { c: "violet", x: 0.30, y: 0.30, s: 1.25, sx: 1.9, r: -14, o: 0.70, v: 0.050, p: 0.0 },
            { c: "pink",   x: 0.78, y: 0.22, s: 1.05, sx: 1.6, r:  10, o: 0.62, v: 0.042, p: 1.7 },
            { c: "cyan",   x: 0.62, y: 0.80, s: 1.10, sx: 2.1, r:  -6, o: 0.48, v: 0.036, p: 3.1 },
            { c: "indigo", x: 0.12, y: 0.82, s: 1.00, sx: 1.5, r:  18, o: 0.60, v: 0.046, p: 4.4 },
            { c: "peach",  x: 0.92, y: 0.70, s: 0.80, sx: 1.3, r: -20, o: 0.40, v: 0.058, p: 2.3 },
            { c: "teal",   x: 0.48, y: 0.48, s: 0.70, sx: 2.4, r: -24, o: 0.30, v: 0.064, p: 5.2 }
        ]
        Image {
            id: blob
            required property var modelData
            readonly property real k: root.t * modelData.v + modelData.p
            source: "blob-" + modelData.c + ".png"
            smooth: true
            height: root.height * modelData.s
            width: height * modelData.sx
            x: root.width * modelData.x - width / 2 + Math.sin(k) * root.width * 0.07
            y: root.height * modelData.y - height / 2 + Math.cos(k * 1.3) * root.height * 0.06
            rotation: modelData.r + Math.sin(k * 0.7) * 9
            scale: 1 + Math.sin(k * 1.7) * 0.08
            opacity: modelData.o * (0.82 + 0.18 * Math.sin(k * 2.1))
        }
    }

    // ── iskierki unoszące się w górę ───────────────────────────────────
    Repeater {
        model: 46
        Image {
            id: spark
            required property int index
            // pseudolosowe, ale stałe parametry dla każdej iskierki
            function rnd(n) { const v = Math.sin((index + 1) * 12.9898 + n * 78.233) * 43758.5453; return v - Math.floor(v) }
            readonly property real speed: 10 + rnd(1) * 26            // px/s
            readonly property real baseX: rnd(2) * root.width
            readonly property real startY: rnd(3) * (root.height + 80)
            readonly property real size: (6 + rnd(4) * 14) * root.height / 1440
            readonly property var tints: ["#FBCFE8", "#DDD6FE", "#A5F3FC", "#FED7AA", "#C7D2FE", "#FFFFFF"]
            source: "spark.png"
            smooth: true
            width: size; height: size
            x: baseX + Math.sin(root.t * (0.3 + rnd(5) * 0.5) + index) * 40
            y: root.height + 40 - ((startY + root.t * speed) % (root.height + 80))
            opacity: (0.35 + 0.65 * Math.abs(Math.sin(root.t * (0.6 + rnd(6) * 1.4) + index * 2.1)))
                     * Math.min(1, y / (root.height * 0.25))      // gasną przy górnej krawędzi
            Rectangle {   // kolorowa poświata pod iskierką
                anchors.centerIn: parent
                width: parent.width * 2.2; height: width; radius: width / 2
                color: spark.tints[spark.index % spark.tints.length]
                opacity: 0.16
                z: -1
            }
        }
    }

    // ── łagodna winieta ─────────────────────────────────────────────────
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#33000010" }
            GradientStop { position: 0.25; color: "#00000000" }
            GradientStop { position: 0.80; color: "#00000000" }
            GradientStop { position: 1.0; color: "#40000010" }
        }
    }

    // płynne pojawienie się po zalogowaniu
    Rectangle {
        anchors.fill: parent
        color: "#1A1040"
        NumberAnimation on opacity { from: 1; to: 0; duration: 1400; easing.type: Easing.OutCubic }
    }
}
