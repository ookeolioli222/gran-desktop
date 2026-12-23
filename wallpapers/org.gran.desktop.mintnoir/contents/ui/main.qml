/* Mint Noir — tapeta „Ziemia ASCII".
   Kula rysowana znakami, oświetlona z lewej u góry, obraca się wokół
   pochylonej osi. Lądy = jasna mięta, siatka oceanu i krawędź = ciemna zieleń. */
import QtQuick
import org.kde.plasma.plasmoid
import "EarthMask.js" as Earth

WallpaperItem {
    id: root

    readonly property int rows: 58
    readonly property int cols: rows * 2
    readonly property int fontPx: Math.max(8, Math.floor(height * 0.80 / (rows * 1.2)))
    readonly property string ramp: ".:-=+*#%@"
    readonly property real secondsPerTurn: 60
    readonly property int fps: 10

    property real spin: 0
    property var cells: []

    Rectangle { anchors.fill: parent; color: "#060807" }

    // ── tło: gwiazdy ze znaków (rysowane raz) ─────────────────────────────
    function starField(seed, density, glyphs) {
        const px = root.fontPx
        const sc = Math.ceil(width / (px * 0.6)), sr = Math.ceil(height / (px * 1.2))
        let state = seed, out = ""
        function rnd() { state = (state * 1103515245 + 12345) % 2147483648; return state / 2147483648 }
        for (let r = 0; r < sr; r++) {
            for (let c = 0; c < sc; c++)
                out += rnd() < density ? glyphs[Math.floor(rnd() * glyphs.length)] : " "
            out += "\n"
        }
        return out
    }
    Repeater {
        model: [
            { seed: 7, density: 0.011, glyphs: "...·", color: "#24503A", low: 0.75, high: 1.0, time: 5200 },
            { seed: 91, density: 0.0035, glyphs: ".+", color: "#3E8F65", low: 0.25, high: 1.0, time: 3100 },
            { seed: 233, density: 0.0016, glyphs: "+*", color: "#6FD9A2", low: 0.15, high: 0.9, time: 4300 }
        ]
        Text {
            id: stars
            required property var modelData
            text: root.height > 0 ? root.starField(modelData.seed, modelData.density, modelData.glyphs) : ""
            color: modelData.color
            textFormat: Text.PlainText
            font.family: "JetBrains Mono"
            font.pixelSize: root.fontPx
            lineHeightMode: Text.FixedHeight
            lineHeight: root.fontPx * 1.2
            // migotanie skokowe (bez ciągłego przerysowywania ekranu)
            Timer {
                interval: stars.modelData.time / 3
                running: true
                repeat: true
                onTriggered: stars.opacity = stars.modelData.low + Math.random() * (stars.modelData.high - stars.modelData.low)
            }
        }
    }
    // poświata atmosfery i ciemna tarcza planety (zasłania gwiazdy)
    Image {
        source: "glow.png"
        width: globe.height * 1.75; height: width
        x: globe.x + globe.width / 2 - width / 2
        y: globe.y + globe.height / 2 - height / 2
        opacity: 0.34
    }
    Rectangle {
        width: globe.height * 1.02; height: width; radius: width / 2
        x: globe.x + globe.width / 2 - width / 2
        y: globe.y + globe.height / 2 - height / 2
        color: "#050A07"
        antialiasing: true
    }

    function prepare() {
        const out = []
        let halo = ""
        const roll = -0.41, pitch = 0.22
        const cr = Math.cos(roll), sr = Math.sin(roll)
        const cp = Math.cos(pitch), sp = Math.sin(pitch)
        const lx = -0.55, ly = 0.45, lz = 0.70
        const ln = Math.sqrt(lx * lx + ly * ly + lz * lz)
        for (let r = 0; r < rows; r++) {
            for (let c = 0; c < cols; c++) {
                const x = (c + 0.5) / cols * 2 - 1
                const y = 1 - (r + 0.5) / rows * 2
                const d = x * x + y * y
                if (d > 1) { out.push(null); halo += (d < 1.07 && (r + c) % 2 === 0) ? "." : " "; continue }
                halo += " "
                const z = Math.sqrt(1 - d)
                const light = Math.max(0, (x * lx + y * ly + z * lz) / ln)
                // pochylenie osi: obrót wokół osi widoku, potem lekki skłon ku widzowi
                const x1 = x * cr - y * sr
                const y1 = x * sr + y * cr
                const y2 = y1 * cp - z * sp
                const z2 = y1 * sp + z * cp
                const lat = Math.asin(Math.max(-1, Math.min(1, y2))) * 180 / Math.PI
                const lon = Math.atan2(x1, z2) * 180 / Math.PI
                const row = Math.max(0, Math.min(Earth.H - 1, Math.floor((90 - lat) / 180 * Earth.H)))
                out.push({
                    row: row,
                    lon: lon,
                    shade: light < 0.04 ? 0 : 1 + Math.min(ramp.length - 2, Math.floor(light * (ramp.length - 1))),
                })
            }
            halo += "\n"
        }
        cells = out
        seaText.text = halo
    }

    function draw() {
        if (cells.length === 0) return
        const landLines = []
        const W = Earth.W
        for (let r = 0; r < rows; r++) {
            let land = ""
            for (let c = 0; c < cols; c++) {
                const cell = cells[r * cols + c]
                if (!cell) { land += " "; continue }
                let col = Math.floor((cell.lon + spin + 180) / 360 * W) % W
                if (col < 0) col += W
                land += Earth.rows[cell.row].charCodeAt(col) === 49 ? ramp[cell.shade] : " "
            }
            landLines.push(land)
        }
        landText.text = landLines.join("\n")
    }

    Timer {
        interval: 1000 / root.fps
        running: true
        repeat: true
        onTriggered: {
            root.spin = (root.spin - 360 / (root.secondsPerTurn * root.fps)) % 360
            root.draw()
        }
    }

    Item {
        id: globe
        width: root.cols * root.fontPx * 0.6
        height: root.rows * root.fontPx * 1.2
        x: root.width * 0.62 - width / 2
        y: root.height * 0.52 - height / 2
        opacity: 0
        NumberAnimation on opacity { from: 0; to: 1; duration: 1800; easing.type: Easing.OutCubic }

        Text {
            id: seaText
            color: "#1E5C3C"
            textFormat: Text.PlainText
            font.family: "JetBrains Mono"
            font.pixelSize: root.fontPx
            lineHeightMode: Text.FixedHeight
            lineHeight: root.fontPx * 1.2
        }
        Text {
            id: landText
            color: "#3DDC84"
            textFormat: Text.PlainText
            font.family: "JetBrains Mono"
            font.pixelSize: root.fontPx
            lineHeightMode: Text.FixedHeight
            lineHeight: root.fontPx * 1.2
        }
    }

    onHeightChanged: { prepare(); draw() }
    Component.onCompleted: { prepare(); draw() }
}
