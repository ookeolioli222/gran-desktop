import QtQuick.Controls as QQC
/* Tatry • Teraz gra. Okładka jest wczytywana tylko w rozmiarze widżetu. */
import QtQuick
import org.kde.plasma.workspace.dbus as DBus
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.private.mpris as Mpris

PlasmoidItem {
    GranLanguage { id:granLang }
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property color fg: "#F0F4FF"
    readonly property color muted: "#C9DDF1"
    readonly property color accent: "#8ADFFF"

    // Wybór odtwarzacza: Plasma czasem uznaje za bieżący kartę przeglądarki
    // bez tytułu (wtedy widżet by się chował). Bierzemy więc najpierw
    // odtwarzacz, który gra i ma tytuł, potem wstrzymany z tytułem.
    readonly property var player: {
        const cur=mpris.currentPlayer
        let best=null, score=0
        for(let i=0;i<players.count;i++){
            const item=players.objectAt(i), c=item?.container
            if(!c||item.isMultiplexer||c.playbackStatus===Mpris.PlaybackStatus.Stopped)continue
            const rank=(c.playbackStatus===Mpris.PlaybackStatus.Playing?16:1)+(c.track?4:0)+(c===cur?2:0)+(c.canGoNext?1:0)
            if(rank>score){best=c;score=rank}
        }
        return best??(cur?.playbackStatus>Mpris.PlaybackStatus.Stopped?cur:null)
    }
    function available(i){
        const c=player
        return !!c && c.canControl && (i===0?c.canGoPrevious:i===2?c.canGoNext:playing?c.canPause:c.canPlay)
    }
    function hint(i){
        return available(i)?[granLang.t("Poprzedni utwór"),playing?granLang.t("Pauza"):granLang.t("Odtwórz"),granLang.t("Następny utwór")][i]:
            [granLang.t("Odtwarzacz nie udostępnia poprzedniego utworu"),granLang.t("Sterowanie niedostępne"),granLang.t("Brak następnego utworu lub obsługi kolejki")][i]
    }
    function press(i){
        if(!available(i))return
        if(i===2)player.Next()
        else if(i===0)player.Previous()
        else player.PlayPause()
    }
    readonly property string track:player?.track||player?.identity||""
    readonly property string artist: player?.artist ?? ""
    readonly property string source: player?.identity ?? ""
    readonly property string art: player?.artUrl ?? ""
    readonly property bool playing: (player?.playbackStatus ?? 0) === Mpris.PlaybackStatus.Playing
    readonly property real length: player?.length ?? 0        // mikrosekundy
    readonly property real position: player?.position ?? 0

    function clock(us) {
        const s = Math.max(0, Math.floor(us / 1000000))
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(r).padStart(2, "0")
    }

    Mpris.Mpris2Model { id: mpris }
    Instantiator {
        id: players
        model: mpris
        delegate: QtObject {
            required property var container
            required property bool isMultiplexer
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: !silent.registered && root.playing && root.length > 0 && root.visible && root.track !== ""
        onTriggered: if (root.player) root.player.updatePosition()
    }

    DBus.DBusServiceWatcher {
        id: silent
        busType:DBus.BusType.Session
        watchedService:"org.gran.desktop.GranLive.Focus"
    }
    fullRepresentation: Item {
        id: full
        Layout.minimumWidth: 320
        Layout.minimumHeight: 130
        Layout.preferredWidth: 528
        Layout.preferredHeight: 176

        readonly property real u: Math.max(0.5, Math.min(height / 208, width / 528))

        // Wskaźnik korzysta z istniejącego zegara odtwarzacza.
        readonly property int beat: Math.floor(root.position / 1000000) % 4
        readonly property var levels: [0.46, 0.90, 0.67, 0.36]

        Item {
            id: body
            width: parent.width
            height: parent.height
            visible: opacity > 0
            opacity: !silent.registered && root.track !== "" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
            transform: Translate {
                y: root.track !== "" ? 0 : 14 * full.u
                Behavior on y { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
            }

            // przyciemnione szkło
            Item {anchors.fill:parent
                Rectangle {x:23; y:0; width:parent.width-46; height:1; color:"#36a2ddff"; visible:true}
            }

            // okładka (lub ciemny kafelek z nutką)
            Item {
                id: cover
                width: 116 * full.u; height: width
                anchors.left: parent.left
                anchors.leftMargin: 28 * full.u
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.playing ? 1 : 0.75
                Behavior on opacity { NumberAnimation { duration: 600 } }

                Rectangle {
                    anchors.fill: parent
                    radius: 62 * full.u
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#2F4775" }
                        GradientStop { position: 1; color: "#151F3C" }
                    }
                    border.color: Qt.rgba(1, 1, 1, 0.08)
                    Text { renderType: Text.NativeRendering; font.hintingPreference: Font.PreferVerticalHinting; 
                        anchors.centerIn: parent
                        visible: artImg.status !== Image.Ready
                        text: "♪"
                        color: root.accent
                        opacity: 0.85
                        font.pixelSize: 64 * full.u
                    }
                }
                Image {
                    id: artImg
                    anchors.fill: parent
                    source: root.track ? root.art : ""
                    cache: false
                    sourceSize: Qt.size(384, 384)
                    fillMode: Image.PreserveAspectCrop
                    visible: false
                    asynchronous: true
                }
                Rectangle { id: coverMask; anchors.fill: parent; radius: 62 * full.u; visible: false }
                OpacityMask {
                    anchors.fill: parent
                    source: artImg
                    maskSource: coverMask
                    cached: true
                    visible: artImg.status === Image.Ready
                }
            }

            ColumnLayout {
                anchors.left: cover.right
                anchors.leftMargin: 26 * full.u
                anchors.right: parent.right
                anchors.rightMargin: 28 * full.u
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3 * full.u

                // „TERAZ GRA · Odtwarzacz" + korektor
                RowLayout {
                    spacing: 10 * full.u
                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: 7 * full.u
                        Layout.preferredHeight: 7 * full.u
                        radius: width / 2
                        color: root.playing ? root.accent : root.muted
                        opacity: root.playing ? 1 : 0.6
                    }
                    Text { renderType: Text.NativeRendering; font.hintingPreference: Font.PreferVerticalHinting; 
                        Layout.maximumWidth: 225 * full.u
                        text: (root.playing ? granLang.t("TERAZ GRA") : granLang.t("PAUZA")) + (root.source !== "" ? "  ·  " + root.source.toUpperCase() : "")
                        color: root.muted
                        elide: Text.ElideRight
                        font.family: "IBM Plex Sans"; font.weight: Font.DemiBold
                        font.pixelSize: Math.max(13,Math.round(15 * full.u))
                        font.letterSpacing: 1.1
                    }
                    Row {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredHeight: 14 * full.u
                        spacing: 3 * full.u
                        visible: root.playing
                        Repeater {
                            model: 4
                            Rectangle {
                                required property int index
                                width: 3 * full.u
                                radius: width / 2
                                anchors.bottom: parent.bottom
                                height: Math.max(3 * full.u, full.levels[(index + full.beat) % 4] * 14 * full.u)
                                color: root.accent
                                opacity: 0.55 + 0.45 * full.levels[(index + full.beat) % 4]
                            }
                        }
                    }
                }

                Text { renderType: Text.NativeRendering; font.hintingPreference: Font.PreferVerticalHinting; 
                    Layout.fillWidth: true
                    Layout.topMargin: 2 * full.u
                    text: root.track
                    color: root.fg
                    elide: Text.ElideRight
                    font.family: "IBM Plex Sans"; font.weight: Font.DemiBold
                    font.pixelSize: 20 * full.u
                }
                Text { renderType: Text.NativeRendering; font.hintingPreference: Font.PreferVerticalHinting; 
                    Layout.fillWidth: true
                    visible: root.artist !== ""
                    text: root.artist
                    color: root.muted
                    elide: Text.ElideRight
                    font.family: "IBM Plex Sans"; font.pixelSize: Math.max(14,Math.round(17 * full.u)); font.weight:Font.Medium
                }

                // postęp: cienka linia z jasnym punktem
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4 * full.u
                    visible: root.length > 0
                    spacing: 12 * full.u
                    Item {
                        id: bar
                        Layout.fillWidth: true
                        Layout.preferredHeight: 12 * full.u
                        readonly property real pos: width * Math.min(1, root.position / Math.max(1, root.length))
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: Math.max(1, 3 * full.u); radius: height / 2
                            color: "#40B5DBFF"
                        }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: bar.pos; height: Math.max(1, 3 * full.u); radius: height / 2
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: "#6D72C9" }
                                GradientStop { position: 1; color: root.accent }
                            }
                        }
                        Rectangle {
                            width: 9 * full.u; height: width; radius: width / 2
                            x: bar.pos - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            color: "#F3F0FF"
                        }
                    }
                    Text { renderType: Text.NativeRendering; font.hintingPreference: Font.PreferVerticalHinting; 
                        text: root.clock(root.position) + " / " + root.clock(root.length)
                        color: root.muted
                        font.family: "IBM Plex Sans"; font.pixelSize: Math.max(14,Math.round(17 * full.u)); font.weight:Font.Medium
                    }
                }

                // przyciski
                Row {
                    Layout.topMargin: 4 * full.u
                    spacing: 8 * full.u
                    Repeater {
                        model: [
                            { icon: "media-skip-backward", act: "prev", main: false },
                            { icon: root.playing ? "media-playback-pause" : "media-playback-start", act: "toggle", main: true },
                            { icon: "media-skip-forward", act: "next", main: false }
                        ]
                        Rectangle {
                            id: key
                            required property var modelData
                            required property int index
                            readonly property bool ready:root.available(index)
                            width: Math.max(44,56*full.u);height: Math.max(35,44*full.u)
                            opacity:ready?1:0.42
                            activeFocusOnTab:ready
                            Accessible.role:Accessible.Button
                            Accessible.name:root.hint(index)
                            Accessible.onPressAction:root.press(index)
                            Keys.onReturnPressed:root.press(index)
                            Keys.onSpacePressed:root.press(index)
                            QQC.ToolTip.visible:keyArea.containsMouse
                            QQC.ToolTip.delay:400
                            QQC.ToolTip.text:root.hint(index)
                            anchors.verticalCenter: parent.verticalCenter
                            radius: width / 2
                            color: modelData.main
                                ? (keyArea.containsMouse ? "#D6CCFE" : root.accent)
                                : Qt.rgba(1, 1, 1, keyArea.containsMouse ? 0.12 : 0.0)
                            border.color: activeFocus ? "white" : modelData.main ? "transparent" : Qt.rgba(1, 1, 1, 0.14)
                            scale: keyArea.pressed && ready ? 0.92 : 1
                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: parent.height * 0.54; height: width
                                source: key.modelData.icon
                                color: key.modelData.main ? "#102038" : "#DCD7F2"
                                isMask: true
                            }
                            MouseArea {
                                id: keyArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: key.ready?Qt.PointingHandCursor:Qt.ArrowCursor
                                onClicked: root.press(key.index)
                            }
                        }
                    }
                }
            }
        }
    }
}
