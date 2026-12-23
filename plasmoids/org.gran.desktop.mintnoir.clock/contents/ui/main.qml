/* Tatry • Zegar z fazą Księżyca i postępem dnia. */
import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import "GranSolar.js" as Solar
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    GranLanguage { id:granLang }
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property color fg: "#F0F4FF"
    readonly property color muted: "#B7C7E4"
    readonly property color accent: "#B9C9FF"

    property date now: new Date()
    readonly property real dayPart: (now.getHours() * 60 + now.getMinutes()) / 1440
    readonly property string greeting: {
        const h = now.getHours()
        if (h < 5) return granLang.t("Dobranoc")
        if (h < 12) return granLang.t("Dzień dobry")
        if (h < 18) return granLang.t("Miłego popołudnia")
        if (h < 22) return granLang.t("Dobry wieczór")
        return granLang.t("Dobranoc")
    }

    // faza Księżyca: 0 = nów, 0,5 = pełnia (miesiąc synodyczny od nowiu 6.01.2000)
    readonly property real synodic: 29.530588853
    readonly property real phase: {
        const days = (now.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000
        let p = (days % synodic) / synodic
        if (p < 0) p += 1
        return Math.round(p * 1000) / 1000      // zmienia się co ~40 min, nie co sekundę
    }
    readonly property string moonText: {
        const p = phase
        if (Math.abs(p - 0.5) < 0.017) return granLang.t("dziś pełnia")
        if (p < 0.017 || p > 0.983) return granLang.t("dziś nów")
        const n = Math.round((p < 0.5 ? 0.5 - p : 1 - p) * synodic)
        const what = p < 0.5 ? granLang.t("pełnia") : granLang.t("nów")
        return n <= 1 ? what + granLang.t(" jutro") : what + granLang.t(" za ") + n + granLang.t(" dni")
    }

    // Przeliczaj napisy tylko po zmianie minuty.
    Timer {
        interval: 5000
        repeat: true
        running: root.visible
        onTriggered: {
            const ms = Date.now()
            if (Math.floor(ms / 60000) !== Math.floor(root.now.getTime() / 60000))
                root.now = new Date(ms)
        }
    }


    property bool calendarMode: false
    GranLink {id:locationData;endpoint:"sky";interval:60000}
    DBus.DBusServiceWatcher {
        busType:DBus.BusType.Session
        watchedService:"org.gran.desktop.GranLive.Weather"
        onRegisteredChanged:if(locationData.online)locationData.run()
    }
    readonly property real lat: locationData.data.city?.lat ?? 52.2
    readonly property real lon: locationData.data.city?.lon ?? 21
    readonly property var solar: Solar.state(now.getTime(),root.lat,root.lon)
    readonly property real progress: (now.getTime()-solar.rise)/(solar.set-solar.rise)
    readonly property bool sunny: progress>=0 && progress<=1
    function hm(ms) { return Qt.formatTime(new Date(ms),"HH:mm") }
    function dateName(fmt) {
        const name = now.toLocaleDateString(Qt.locale(granLang.t("pl_PL")),fmt)
        return name.charAt(0).toUpperCase()+name.slice(1)
    }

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
        Layout.preferredHeight: 224
        Item {
            id: surface
            layer.enabled: scale>1.01
            layer.smooth: true
            layer.textureSize: Qt.size(Math.ceil(width*scale), Math.ceil(height*scale))
            visible:!silent.registered
            width: 528; height: 224
            scale: Math.min(1.5,full.width/528,full.height/224)
            transformOrigin: Item.TopLeft
            Item {anchors.fill:parent
                Rectangle {x:23; y:0; width:parent.width-46; height:1; color:"#36a2ddff"; visible:false}
            }
            component Label: Text { renderType: surface.scale===1 ? Text.NativeRendering : Text.CurveRendering; font.hintingPreference: Font.PreferVerticalHinting; 
                font.family: "IBM Plex Sans"; font.pixelSize: 16; font.weight: Font.Medium
                color: "#F1F6FF"
            }
            component Caption: Label {
                font.pixelSize: 14; font.letterSpacing: 1.0; font.weight: Font.DemiBold
                color: "#CDDEF3"
            }

            Caption { x: 25; y: 22; text: root.greeting.toUpperCase(); color: "#8ADFFF" }
            Label {
                x: 21; y: 41; text: root.hm(root.now.getTime())
                font.pixelSize: 80; font.weight: Font.Normal; font.letterSpacing: -3
            }
            Label { x: 25; y: 143; text: root.dateName("dddd, d MMMM"); font.pixelSize: 17 }
            Label { x: 25; y: 181; text: root.moonText; color: "#CDDEF3"; font.pixelSize: 14 }
            Rectangle { x: 265; y: 26; width: 1; height: 172; color: "#2CB5DBFF" }
            Item {
                x: 286; y: 22; width: 220; height: 180
                Caption { text: root.calendarMode ? Qt.locale(granLang.t("pl_PL")).standaloneMonthName(root.now.getMonth()).toUpperCase()+" "+root.now.getFullYear() : granLang.t("SŁOŃCE") }
                Label { x: 193; y: -7; color: hover.hovered ? "#8ADFFF" : "#CDDEF3"; text: root.calendarMode ? "☼" : "▦"; font.pixelSize: 24 }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.calendarMode=!root.calendarMode }
                Item {
                    anchors.fill: parent; visible: !root.calendarMode
                    Canvas {
                        y: 28
                        readonly property int density:surface.scale>1?2:1
                        width:220*density;height:93*density
                        transformOrigin:Item.TopLeft;scale:1/density
                        onDensityChanged: requestPaint()
                        property real p: root.progress
                        onPChanged: requestPaint()
                        onVisibleChanged: if(visible) requestPaint()
                        onPaint: {
                            const c=getContext("2d"); c.reset();c.scale(density,density)
                            const u=Math.max(0,Math.min(1,p))
                            const px=t=>15+190*t, py=t=>79-61*Math.sin(Math.PI*t)
                            const gradient=c.createLinearGradient(0,15,0,80)
                            gradient.addColorStop(0,"#62FFBB86"); gradient.addColorStop(1,"#06FFBB86")
                            c.beginPath(); c.moveTo(15,79)
                            for(let i=0;i<=100;i++) c.lineTo(px(i/100),py(i/100))
                            c.fillStyle=gradient; c.fill()
                            c.strokeStyle="#8EACC9"; c.lineWidth=1.5; c.stroke()
                            c.beginPath(); c.moveTo(2,79); c.lineTo(218,79); c.strokeStyle="#526788"; c.stroke()
                            for(let j=0;j<=4;j++) {
                                const f=j/4
                                c.beginPath(); c.arc(px(f),py(f),2.6,0,6.284)
                                c.fillStyle="#DFEBFF"; c.fill()
                            }
                            if(root.sunny){
                                c.beginPath();c.moveTo(15,79)
                                for(let i=0;i<=100;i++) c.lineTo(px(u*i/100),py(u*i/100))
                                c.strokeStyle="#FFBE86"; c.lineWidth=2; c.stroke()
                            }
                            for (let r of [13,7]) {
                                c.beginPath(); c.arc(px(u),py(u),r,0,6.284)
                                c.fillStyle=r===13?"#47FFBA74":"#FFE2A4"; c.fill()
                            }
                        }
                    }
                    Label { y: 121; text: root.hm(root.solar.rise) }
                    Label { y: 121; anchors.right: parent.right; text: root.hm(root.solar.set) }
                    Label {
                        y: 157; font.pixelSize: 14; color: "#FFD1AA"
                        text: {
                            const ms=root.now.getTime()
                            const next=root.progress>1 ? Solar.state(ms+86400000,root.lat,root.lon).rise : root.sunny ? root.solar.set : root.solar.rise
                            const n=Math.max(0,Math.ceil((next-ms)/60000))
                            return (root.sunny?granLang.t("Zachód"):granLang.t("Wschód"))+granLang.t(" za ")+(n>=60?Math.floor(n/60)+granLang.t(" godz. "):"")+(n%60||n===0?n%60+" min":"")
                        }
                    }
                }
                Grid {
                    y: 26; columns: 7; visible: root.calendarMode
                    Repeater {
                        model: 49
                        Item {
                            required property int index
                            width: 31; height: 22
                            readonly property int first: (new Date(root.now.getFullYear(),root.now.getMonth(),1).getDay()+6)%7
                            readonly property int day: index-6-first
                            readonly property bool today: day===root.now.getDate()
                            Rectangle { anchors.centerIn: parent; width:22;height:22; radius:11; visible:parent.today; color:"#8ADFFF" }
                            Label {
                                anchors.centerIn: parent; font.pixelSize: 14
                                color: parent.today?"#102038":parent.index<7?"#8ADFFF":parent.index%7>4?"#FFC89E":"#EFF5FF"
                                text: parent.index<7 ? [granLang.t("Pn"),granLang.t("Wt"),granLang.t("Śr"),granLang.t("Cz"),granLang.t("Pt"),granLang.t("So"),granLang.t("Nd")][parent.index] : parent.day>0 && parent.day<=new Date(root.now.getFullYear(),root.now.getMonth()+1,0).getDate()?String(parent.day):""
                            }
                        }
                    }
                }
            }
        }
    }
}
