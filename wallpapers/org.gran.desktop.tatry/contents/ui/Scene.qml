import QtQuick
import "Solar.js" as Solar
import "Ridge.js" as Ridge

Item {
    id: root
    // Ustawienia trybu nocnego w KDE, bez odczytywania lokalizacji z sieci.
    property real latitude: 52.2
    property real longitude: 21.0
    property double instant: Date.now()
    property bool live: true
    property int skyMode: 0
    property bool saving: false
    property bool paused: false
    property bool freezeWind: false
    readonly property bool falling: skyMode===2 || skyMode===4
    readonly property bool windy: falling || skyMode===1 || skyMode===3
    readonly property bool activeWeather: live && visible && hardware && ready && windy && !freezeWind && !paused && width>0 && height>0
    property real windTime: 0
    property real fallTime: 0
    Timer {
        interval: root.saving ? 1600 : 500
        running: root.activeWeather
        repeat: true
        onTriggered: root.windTime+=interval/1000
    }
    Timer {
        interval: root.saving ? 160 : (root.width>2400 ? 100 : 80)
        running: root.activeWeather && root.falling
        repeat: true
        property double last: 0
        onRunningChanged: last=Date.now()
        onTriggered: {
            const now=Date.now()
            root.fallTime+=Math.min(.21,Math.max(0,(now-last)/1000))
            last=now
        }
    }
    readonly property var sky: Solar.state(instant, latitude, longitude)
    readonly property real aspect: width / Math.max(1, height)
    readonly property real photo: 1938/811
    readonly property real cropW: Math.min(1, aspect/photo)
    readonly property real cropH: Math.min(1, photo/Math.max(0.1,aspect))
    readonly property bool hardware: GraphicsInfo.api !== GraphicsInfo.Software
    readonly property bool ready: picture.status === Image.Ready && horizon.painted
    Timer {
        interval: root.saving ? 30000 : 8000
        repeat: true
        running: !root.paused && root.live && root.visible && root.hardware && root.width > 0 && root.height > 0
        triggeredOnStart: true
        onTriggered: root.instant = Date.now()
    }
    Rectangle { anchors.fill: parent; color: "#0b1329" }
    Image {
        id: picture
        anchors.fill: parent
        source: "panorama.png"
        fillMode: Image.Stretch
        visible: !root.hardware || !root.ready || effect.status === ShaderEffect.Error
        asynchronous: true
        smooth: true
    }
    // Zapis wysokości grani w małej teksturze. Tworzona tylko raz.
    Canvas {
        id: horizon
        width: Ridge.y.length; height: 4; visible: false
        property bool painted: false
        onPaint: {
            const c=getContext("2d")
            for (let x=0; x<width; ++x) {
                const h=Ridge.y[x]
                c.fillStyle=Qt.rgba(Math.floor(h/4)/255, (h%4)*64/255, 0, 1)
                c.fillRect(x,0,1,4)
            }
            painted=true
        }
    }
    ShaderEffect {
        id: effect
        layer.enabled: root.falling && root.hardware && root.ready
        anchors.fill: parent
        visible: root.hardware && root.ready
        property variant landscape: picture
        property variant ridge: horizon
        property vector4d bodies: Qt.vector4d(root.sky.sx, root.sky.sy, root.sky.mx, root.sky.my)
        property vector4d luminosity: Qt.vector4d(root.sky.daylight,root.sky.glow,root.sky.twilight,root.sky.evening)
        property vector4d liveData: Qt.vector4d(root.sky.sun,root.sky.moon,root.sky.wave,1/Math.max(1,root.height))
        property vector4d crop: Qt.vector4d((1-root.cropW)*0.55,(1-root.cropH)*0.33,root.cropW,root.cropH)
        property vector4d meteo: Qt.vector4d(root.skyMode,root.aspect,root.windTime,0)
        fragmentShader: Qt.resolvedUrl("Lake.frag.qsb")
        onStatusChanged: if (status===ShaderEffect.Error) console.warn("Tatry",log)
    }
    ShaderEffect {
        anchors.fill: parent
        visible: root.hardware && root.ready && root.falling
        readonly property real t: root.fallTime
        property vector4d viewCrop: effect.crop
        property vector4d motion: Qt.vector4d(root.aspect,root.skyMode,t*.19,t*.31)
        property vector4d drift: Qt.vector4d(-.008*t+.005*Math.sin(t*.92),.029*t,
                                             -.014*t+.009*Math.sin(t*1.21+1),.053*t)
        fragmentShader: Qt.resolvedUrl("Fall.frag.qsb")
        onStatusChanged: if(status===ShaderEffect.Error) console.warn("GranFall",log)
    }
}
