/* Tatry · System — przyciemniona szklana karta: trzy cienkie pierścienie
   (CPU, RAM, dysk) w barwach nieba o zmierzchu oraz ruch sieci z małym
   wykresem z ostatnich ~160 s. Bez ciągłych animacji. */
import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    GranLanguage { id:granLang }
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property color fg: "#F0F4FF"
    readonly property color muted: "#B7C7E4"
    readonly property color lavender: "#B9C9FF"
    readonly property color rose: "#FFBEAC"
    readonly property color moonBlue: "#80D6DC"
    readonly property color warn: "#F4A3A8"

    function num(v) { const n = Number(v); return isFinite(n) ? n : 0 }
    function rate(v) {
        const b = num(v)
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB/s"
        if (b >= 1024) return Math.round(b / 1024) + " kB/s"
        return Math.round(b) + " B/s"
    }

    Sensors.Sensor { id: cpu; sensorId: "cpu/all/usage"; updateRateLimit: 4000 }
    Sensors.Sensor { id: ram; sensorId: "memory/physical/usedPercent"; updateRateLimit: 4000 }
    Sensors.Sensor { id: disk; sensorId: "disk/all/usedPercent"; updateRateLimit: 30000 }
    Sensors.Sensor { id: down; sensorId: "network/all/download"; updateRateLimit: 4000 }
    Sensors.Sensor { id: up; sensorId: "network/all/upload"; updateRateLimit: 4000 }


    DBus.DBusServiceWatcher {
        id: silent
        busType:DBus.BusType.Session
        watchedService:"org.gran.desktop.GranLive.Focus"
    }
    fullRepresentation: Item {
        id: full
        Layout.minimumWidth: 320
        Layout.minimumHeight: 140
        Layout.preferredWidth: 528
        Layout.preferredHeight: 208
        Item {
            id: surface
            layer.enabled: scale>1.01
            layer.smooth: true
            layer.textureSize: Qt.size(Math.ceil(width*scale), Math.ceil(height*scale))
            visible:!silent.registered
            width: 528; height: 208
            scale: Math.min(1.5,full.width/528,full.height/208)
            transformOrigin: Item.TopLeft
            Item {anchors.fill:parent
                Rectangle {x:23; y:0; width:parent.width-46; height:1; color:"#36a2ddff"; visible:true}
            }
            component Label: Text { renderType: surface.scale===1 ? Text.NativeRendering : Text.CurveRendering; font.hintingPreference: Font.PreferVerticalHinting; 
                font.family: "IBM Plex Sans"; font.pixelSize: 16; font.weight: Font.Medium
                color: "#F1F6FF"
            }
            component Caption: Label {
                font.pixelSize: 14; font.letterSpacing: 1.0; font.weight: Font.DemiBold
                color: "#CDDEF3"
            }

            Caption { x: 25; y: 21; text: "SYSTEM" }
            Rectangle { x: 265; y: 23; width: 1; height: 162; color: "#2CB5DBFF" }
            Repeater {
                model: 3
                Item {
                    required property int index
                    x: 25; y: 51+index*47; width: 216; height: 37
                    readonly property real pct: Math.min(100,Math.max(0,root.num(index===0?cpu.value:index===1?ram.value:disk.value)))
                    readonly property color ink: pct>=95?"#FF969B":["#8ADFFF","#B8BDFF","#FFB976"][index]
                    Label { text: [granLang.t("Procesor"),granLang.t("Pamięć RAM"),granLang.t("Dysk")][parent.index] }
                    Label { anchors.right: parent.right; font.family:"IBM Plex Sans"; font.weight:Font.DemiBold; text: Math.round(parent.pct)+"%"; color:parent.ink }
                    Rectangle { y: 28; width:216; height:5; radius:3; color:"#34455E" }
                    Rectangle { y: 28; width:2.16*parent.pct; height:5; radius:3; color:parent.ink }
                }
            }
            Caption { x: 287; y: 21; text: granLang.t("SIEĆ") }
            Label { x: 469; y: 20; color:"#CDDEF3"; font.pixelSize:13; text:"160 s" }
            Repeater {
                model: 2
                Item {
                    required property int index
                    x: 287; y: 50+index*26; width:216
                    Label { text: parent.index?granLang.t("↑  Wysyłanie"):granLang.t("↓  Pobieranie"); color:parent.index?"#FFB976":"#8ADFFF"; font.pixelSize:14 }
                    Label { anchors.right:parent.right; font.family:"IBM Plex Sans"; font.weight:Font.DemiBold; font.pixelSize:15; text:root.rate(parent.index?up.value:down.value) }
                }
            }
            Canvas {
                id: chart
                x:287; y:110
                readonly property int density:surface.scale>1?2:1
                width:216*density;height:74*density
                transformOrigin:Item.TopLeft;scale:1/density
                onDensityChanged: requestPaint()
                property var series: [[],[]]
                Timer {
                    interval:4000; running:surface.visible; repeat:true; triggeredOnStart:true
                    onTriggered: {
                        for(let i=0;i<2;i++){
                            const a=chart.series[i]; a.push(root.num(i?up.value:down.value))
                            if(a.length>40)a.shift()
                        }
                        chart.requestPaint()
                    }
                }
                onPaint: {
                    const c=getContext("2d");c.reset();c.scale(density,density)
                    let peak=1024
                    for(let a of series) for(let value of a) peak=Math.max(peak,value)
                    for(let y of [6,38,70]){
                        c.beginPath();c.moveTo(0,y);c.lineTo(216,y);c.strokeStyle="#304661";c.stroke()
                    }
                    for(let i=0;i<2;i++){
                        const a=series[i]; c.beginPath()
                        for(let j=0;j<a.length;j++){
                            const x=216*(40-a.length+j)/39, y=70-64*Math.max(0,a[j])/peak
                            if(!j)c.moveTo(x,y); else c.lineTo(x,y)
                        }
                        c.strokeStyle=i?"#FFB976":"#8ADFFF"; c.lineWidth=2; c.lineJoin="round";c.stroke()
                        c.lineTo(216,72); c.lineTo(216*(40-a.length)/39,72)
                        c.fillStyle=i?"#16FFB976":"#208ADFFF"; c.fill()
                    }
                }
            }
        }
    }
}
