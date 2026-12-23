/* Zmierzch Start — menu aplikacji z płaskimi, przygaszonymi kaflami.
   Pisz, żeby szukać · strzałki + Enter · Esc zamyka. */
import QtQuick
import "GranSolar.js" as Solar
import QtQuick.Layouts
import QtQuick.Controls.Basic as Basic
import QtQuick.Controls as QQC
import org.kde.kcmutils as KCM
import org.kde.kirigamiaddons.components as Extras
import org.kde.kirigami as Kirigami
import org.kde.coreaddons as KCoreAddons
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions

PlasmoidItem {
    GranLanguage { id:granLang }
    id: root

    signal reset

    readonly property color accent: "#8ADFFF"
    readonly property color ink: "#F3F7FF"
    readonly property color muted: "#CDDEF3"
    readonly property color tile: "#152B46"
    readonly property color tileHover: "#254866"
    readonly property string fontName: "IBM Plex Sans"

    property QtObject allApps: null
    property QtObject globalFavorites: rootModel.favoritesModel

    preferredRepresentation: compactRepresentation
    activationTogglesExpanded: true
    Plasmoid.icon: Qt.resolvedUrl("logo.svg")

    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        appletInterface: root
        showAllApps: true
        showAllAppsCategorized: false
        showTopLevelItems: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        onRefreshed: root.allApps = modelForRow(0)
        Component.onCompleted: {
            favoritesModel.initForClient("org.gran.desktop.mintnoir.menu.favorites.instance-" + Plasmoid.id)
            refresh()
        }
    }

    Kicker.RunnerModel {
        id: runnerModel
        appletInterface: root
        favoritesModel: root.globalFavorites
        mergeResults: true
        runners: ["krunner_services", "krunner_systemsettings"]
    }

    Sessions.SessionManagement { id: session }
    KCoreAddons.KUser { id: user }

    compactRepresentation: Item {
        Layout.minimumWidth:262
        Layout.preferredWidth:262
        Layout.maximumWidth:262
        Pulse {x:96;width:166;height:Math.min(30,parent.height);anchors.verticalCenter:parent.verticalCenter}
        MouseArea {
        width:86; height:parent.height
        id: button
        property bool wasExpanded: false
        hoverEnabled: true
        onPressed: wasExpanded = root.expanded
        onClicked: root.expanded = !wasExpanded

        Layout.minimumWidth: 86
        Layout.preferredWidth: 86
        Layout.maximumWidth: 86
        cursorShape: Qt.PointingHandCursor
        Accessible.name: granLang.t("Menu aplikacji")
        Rectangle {
            anchors.centerIn: parent
            width: parent.width; height: Math.min(30,parent.height); radius: height/2
            color: root.expanded ? "#CDF2FF" : button.containsMouse ? "#A7E9FF" : "#86D7FF"
            readonly property color foreground: "#0A2435"
            Canvas {
                id: peak
                width:24; height:20; x:10; anchors.verticalCenter:parent.verticalCenter
                property color ink: parent.foreground
                onInkChanged: requestPaint()
                onPaint: {
                    const c=getContext("2d"); c.reset()
                    c.lineWidth=1.8;c.lineJoin="round";c.lineCap="round"
                    c.strokeStyle=ink;c.beginPath();c.moveTo(2,16);c.lineTo(10,4);c.lineTo(18,16)
                    c.moveTo(14,10);c.lineTo(17,7);c.lineTo(23,16);c.stroke()
                    c.fillStyle="#AE4C26";c.beginPath();c.arc(19,3,2,0,6.284);c.fill()
                }
            }
            Text { renderType: Text.NativeRendering;  
                x:40; anchors.verticalCenter:parent.verticalCenter
                text:"Start"; font.family:"IBM Plex Sans"; font.pixelSize:14; font.weight:Font.DemiBold
                color:parent.foreground
            }
        }
    }

    }
    fullRepresentation: Item {
        id: full

        property bool pinned: false
        readonly property int columns: 4
        readonly property int cellW: 192
        readonly property int cellH: 66
        readonly property bool searching: search.text.length > 0

        Layout.minimumWidth: columns * cellW + 48
        Layout.preferredWidth: Layout.minimumWidth
        Layout.maximumWidth: Layout.minimumWidth
        Layout.minimumHeight: 6 * cellH + 248
        Layout.preferredHeight: Layout.minimumHeight
        Layout.maximumHeight: Layout.minimumHeight

        function launch(index) {
            if (grid.model && index >= 0 && index < grid.count) {
                grid.model.trigger(index, "", null)
                root.expanded = false
            }
        }

        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) {
                    search.text = ""
                    groups.currentIndex=0
                    grid.currentIndex = 0
                    grid.positionViewAtBeginning()
                    search.forceActiveFocus()
                    intro.restart()
                }
            }
        }

        // całość wjeżdża z prawej, jak ekran kafli
        transform: Translate { id: slide }
        ParallelAnimation {
            id: intro
            NumberAnimation { target: slide; property: "x"; from: 9; to: 0; duration: 180; easing.type: Easing.OutQuart }
            NumberAnimation { target: full; property: "opacity"; from: 0; to: 1; duration: 160; easing.type: Easing.OutCubic }
        }

        property date moment: new Date()
        readonly property real sunMinutes: {
            const t=moment.getTime(), sun=Solar.events(moment,52.2,21)
            return Math.min(t-sun.rise,sun.set-t)/60000
        }
        Timer { interval:60000; running:root.expanded; repeat:true; triggeredOnStart:true; onTriggered:full.moment=new Date() }
        Image {
            x:12; y:11; width:792; height:106
            source: Qt.resolvedUrl(full.sunMinutes < -35 ? "noc.svg" : full.sunMinutes < 48 ? "zmierzch.svg" : "dzien.svg")
            sourceSize:Qt.size(width,height)
        }
        Extras.AvatarButton {
            id: profile
            opacity: user.faceIconUrl.toString().length ? 1 : 0
            x: 33; y: 40; width: 48; height: 48
            text: granLang.t("Ustawienia konta")
            name: user.fullName || user.loginName
            source: user.faceIconUrl
            cache: false
            onClicked: { root.expanded=false; KCM.KCMLauncher.openSystemSettings("kcm_users") }
        }
        Rectangle {
            visible:profile.opacity===0
            x:profile.x; y:profile.y; width:profile.width; height:profile.height; radius:24
            color:profile.hovered?"#B6F9EA":"#86D7FF"
            Text { renderType: Text.NativeRendering;   anchors.centerIn:parent; text:(user.fullName||user.loginName).charAt(0).toUpperCase()
                color:"#112A3A"; font.family:root.fontName; font.pixelSize:21; font.weight:Font.DemiBold }
        }
        Column {
            x: 94; anchors.verticalCenter: profile.verticalCenter; spacing: 2
            Text { renderType: Text.NativeRendering;  
                text: (full.moment.getHours()>=18 || full.moment.getHours()<5 ? granLang.t("Dobry wieczór, ") : granLang.t("Dzień dobry, ")) + (user.fullName || user.loginName).split(" ")[0]
                font.family: root.fontName; font.pixelSize: 19; font.weight: Font.DemiBold
                color: root.ink; elide: Text.ElideRight; width: 223
            }
            Text { renderType: Text.NativeRendering;  
                text: profile.hovered ? granLang.t("Ustawienia konta") : Qt.locale(granLang.t("pl_PL")).toString(full.moment,"dddd, d MMMM")
                font.family: root.fontName; font.pixelSize:14; color: root.muted
            }
        }
        Row {
            anchors.right: parent.right; anchors.rightMargin:27
            anchors.verticalCenter: profile.verticalCenter; spacing:6
            Repeater {
                model: [
                    { icon: "system-switch-user", tip: granLang.t("Zmień użytkownika"), act: "switch", ok: session.canSwitchUser },
                    { icon: "system-lock-screen", tip: granLang.t("Zablokuj"), act: "lock", ok: session.canLock },
                    { icon: "system-log-out", tip: granLang.t("Wyloguj"), act: "logout", ok: session.canLogout },
                    { icon: "system-reboot", tip: granLang.t("Uruchom ponownie"), act: "reboot", ok: session.canReboot },
                    { icon: "system-shutdown", tip: granLang.t("Wyłącz"), act: "shutdown", ok: session.canShutdown }
                ]
                Rectangle {
                    id: pb
                    required property var modelData
                    visible: modelData.ok
                    width: 37; height: 37
                    radius: 13
                    QQC.ToolTip.visible: pbArea.containsMouse
                    QQC.ToolTip.text: modelData.tip
                    QQC.ToolTip.delay: 300
                    color: pbArea.containsMouse ? (modelData.act==="shutdown"?"#FFADA7":root.accent) : "#D810243A"
                    Behavior on color { ColorAnimation { duration: 120 } }
                    scale: pbArea.pressed ? 0.92 : pbArea.containsMouse ? 1.05 : 1
                    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Image {
                        anchors.centerIn: parent
                        width: 20; height: 20
                        source: Qt.resolvedUrl(pb.modelData.act+(pbArea.containsMouse?"-ink":"")+".svg")
                    }
                    MouseArea {
                        id: pbArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            root.expanded = false
                            if (pb.modelData.act === "switch") session.switchUser()
                            else if (pb.modelData.act === "lock") session.lock()
                            else if (pb.modelData.act === "logout") session.requestLogout()
                            else if (pb.modelData.act === "reboot") session.requestReboot()
                            else session.requestShutdown()
                        }
                    }
                }
            }
        }

        // ── wyszukiwanie ──────────────────────────────────────────────────
        Rectangle {
            id: searchBox
            x: 27; y: 129
            width: parent.width - 54
            height: 42
            radius: 14
            color: root.tile
            border.color: search.activeFocus ? root.accent : "transparent"

            TextInput { renderType:TextInput.NativeRendering; font.hintingPreference:Font.PreferVerticalHinting;
                id: search
                anchors.fill: parent
                anchors.leftMargin: 46
                anchors.rightMargin: 46
                verticalAlignment: TextInput.AlignVCenter
                color: root.ink
                selectionColor: root.accent
                selectedTextColor: "#102038"
                font.family: root.fontName
                font.pixelSize: 16
                clip: true
                focus: true
                onTextChanged: {
                    runnerModel.query = text
                    grid.currentIndex = 0
                }
                Keys.onDownPressed: { grid.forceActiveFocus(); if (grid.currentIndex < 0) grid.currentIndex = 0 }
                Keys.onReturnPressed: full.launch(Math.max(0, grid.currentIndex))
                Keys.onEnterPressed: full.launch(Math.max(0, grid.currentIndex))
                Keys.onEscapePressed: { if (text.length > 0) text = ""; else root.expanded = false }

                Text { renderType: Text.NativeRendering;  
                    visible: search.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: granLang.t("Szukaj aplikacji i ustawień…")
                    color: root.muted
                    font: search.font
                }
            }
            Kirigami.Icon {
                x: 15; width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter
                source: "search"; isMask: true; color: root.accent
            }
            QQC.ToolButton {
                anchors.right: parent.right; anchors.rightMargin: 6; anchors.verticalCenter: parent.verticalCenter
                icon.name:"edit-clear"; visible:full.searching; onClicked: {search.clear();search.forceActiveFocus()}
                Accessible.name: granLang.t("Wyczyść")
            }
        }
        Row {
            x:27; y:184; spacing:6; visible: !full.searching
            Repeater {
                model:[granLang.t("Wszystkie"), granLang.t("Ulubione")]
                Rectangle {
                    id:tab
                    required property int index
                    required property string modelData
                    property bool selected: groups.currentIndex<=0 && full.pinned === (index===1)
                    width: label.implicitWidth+32; height:32; radius:11
                    color: selected ? root.accent : tabHit.containsMouse ? root.tileHover : root.tile
                    Text { renderType: Text.NativeRendering;  
                        id:label; anchors.centerIn:parent; text:tab.modelData
                        font.family:root.fontName; font.pixelSize:14; font.weight:Font.DemiBold
                        color:tab.selected?"#102038":root.ink
                    }
                    MouseArea {
                        id:tabHit; anchors.fill:parent; hoverEnabled:true; cursorShape:Qt.PointingHandCursor
                        onClicked: {groups.currentIndex=0;full.pinned=tab.index===1;grid.positionViewAtBeginning();grid.currentIndex=0;search.forceActiveFocus()}
                    }
                }
            }
        }
        Basic.ComboBox {
            id: groups
            x: 300; y:184; height:32; width:246
            visible: !full.searching
            model: rootModel
            textRole: "display"
            Accessible.name: granLang.t("Rodzaj aplikacji")
            property var names: ({"Development":granLang.t("Programowanie"),"Graphics":granLang.t("Grafika"),"Games":granLang.t("Gry"),"Help":granLang.t("Pomoc"),"Internet":"Internet","Multimedia":"Multimedia","Office":granLang.t("Biuro"),"Science & Maths":granLang.t("Nauka i matematyka"),"System":"System","Utilities":granLang.t("Narzędzia")})
            function labelFor(i) {
                if (i<=0) return granLang.t("Kategorie")
                const s = textAt(i)
                return names[s] || s
            }
            function choose(i) {
                currentIndex=i
                full.pinned=false
                grid.currentIndex=0
                grid.positionViewAtBeginning()
                search.forceActiveFocus()
            }
            onActivated: i=>choose(i)
            background: Rectangle {
                radius: 11; color: groups.currentIndex>0 ? root.accent : groups.hovered ? root.tileHover : root.tile
                border.color: groups.activeFocus ? root.accent : "transparent"
            }
            contentItem: Text { renderType: Text.NativeRendering;  
                leftPadding: 10; verticalAlignment:Text.AlignVCenter
                text:groups.labelFor(groups.currentIndex)
                color:groups.currentIndex>0 ? "#102038" : root.ink
                font.family:root.fontName; font.pixelSize:14; font.weight:Font.DemiBold
            }
            indicator: Text { renderType: Text.NativeRendering;  
                anchors.right:parent.right; anchors.rightMargin:12; anchors.verticalCenter:parent.verticalCenter
                text:groups.down?"▴":"▾"; color:groups.currentIndex>0?"#102038":root.accent
            }
            delegate: QQC.ItemDelegate {
                id:option
                required property int index
                width:groups.width-12; height:33
                highlighted: groups.highlightedIndex===index
                background:Rectangle {radius:7;color:option.highlighted?root.accent:"transparent"}
                contentItem:Text { renderType: Text.NativeRendering;  
                    text:option.index?groups.labelFor(option.index):granLang.t("Wszystkie aplikacje")
                    font.family:root.fontName; font.pixelSize:14; color:option.highlighted?"#102437":root.ink
                    verticalAlignment:Text.AlignVCenter
                    Text { renderType: Text.NativeRendering;  
                        anchors.right:parent.right; anchors.verticalCenter:parent.verticalCenter
                        text: groups.popup.visible ? (rootModel.modelForRow(option.index)?.count ?? "") : ""
                        font.family:root.fontName; font.pixelSize:14; color:option.highlighted?"#102437":root.muted
                    }
                }
            }
            popup: QQC.Popup {
                y:groups.height+4; width:groups.width; padding:6
                height:Math.min(392,groups.count*33+12)
                background:Rectangle {color:"#132437";border.color:"#426170";radius:11}
                contentItem:ListView {
                    clip:true; model:groups.popup.visible?groups.delegateModel:null
                    currentIndex:groups.highlightedIndex
                    boundsBehavior:Flickable.StopAtBounds
                    QQC.ScrollBar.vertical:QQC.ScrollBar{width:4}
                }
            }
        }
        Shortcut {
            sequence:"Ctrl+Tab"; enabled:root.expanded && !full.searching && !groups.popup.visible
            onActivated:groups.choose((Math.max(0,groups.currentIndex)+1)%Math.max(1,groups.count))
        }
        Text { renderType: Text.NativeRendering;  
            x:27; y:190; visible:full.searching; text:granLang.t("Wyniki wyszukiwania")
            color:root.accent; font.family:root.fontName; font.pixelSize:15
        }
        Text { renderType: Text.NativeRendering;  
            anchors.right:parent.right; anchors.rightMargin:28; y:192
            text: full.searching || full.pinned ? String(grid.count) : grid.count+"   ·   Ctrl+Tab  ›"
            font.family:root.fontName; font.pixelSize:14; color:root.muted
        }
        GridView {
            id: grid
            x: 24
            y: 226
            width: full.columns * full.cellW
            height: parent.height - y - 20
            cellWidth: full.cellW
            cellHeight: full.cellH
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            QQC.ScrollBar.vertical: QQC.ScrollBar { width:5 }
            keyNavigationEnabled: true
            highlightFollowsCurrentItem: true
            highlightMoveDuration: 0
            model: full.searching ? (runnerModel.count > 0 ? runnerModel.modelForRow(0) : null) : (full.pinned ? root.globalFavorites : (groups.currentIndex>0 ? rootModel.modelForRow(groups.currentIndex) : root.allApps))

            Keys.onReturnPressed: full.launch(currentIndex)
            Keys.onEnterPressed: full.launch(currentIndex)
            Keys.onEscapePressed: root.expanded = false
            Keys.onUpPressed: event => {
                if (currentIndex < full.columns) search.forceActiveFocus()
                else event.accepted = false
            }
            Keys.onPressed: event => {
                if (event.text.length > 0 && event.text.charCodeAt(0) > 31 && event.key !== Qt.Key_Delete) {
                    search.forceActiveFocus()
                    search.text += event.text
                    event.accepted = true
                }
            }

            delegate: Item {
                id: cell
                required property int index
                required property var model
                width: full.cellW
                height: full.cellH

                readonly property bool current: GridView.isCurrentItem && (grid.activeFocus || full.searching)

                property string fid: model.favoriteId || ""
                readonly property bool marked: {
                    const total = root.globalFavorites.count
                    return fid.length>0 && root.globalFavorites.isFavorite(fid)
                }
                function pin(){
                    if(!fid)return
                    if(marked) root.globalFavorites.removeFavorite(fid)
                    else root.globalFavorites.addFavorite(fid)
                }
                Rectangle {
                    id:face
                    scale:area.pressed ? 0.965 : 1
                    Behavior on scale { NumberAnimation { duration:90 } }
                    anchors.fill:parent; anchors.margins:3; radius:14
                    color: area.containsMouse || star.containsMouse || cell.current ? root.tileHover : "transparent"
                    border.width: cell.current ? 1 : 0; border.color: root.accent
                    Behavior on color { ColorAnimation { duration:100 } }
                    Kirigami.Icon {
                        x:11; anchors.verticalCenter:parent.verticalCenter; width:35; height:35
                        source:cell.model.decoration; fallback:"application-x-executable"; animated:false
                    }
                    Text { renderType: Text.NativeRendering;  
                        x:55; width:parent.width-(cell.marked || area.containsMouse || star.containsMouse || cell.current ? 82 : 60); anchors.verticalCenter:parent.verticalCenter
                        text:cell.model.display; font.family:root.fontName; font.pixelSize:14; font.weight:Font.Medium
                        color:root.ink; wrapMode:Text.Wrap; elide:Text.ElideRight; maximumLineCount:2
                    }
                    MouseArea {
                        id:area; anchors.fill:parent; hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse=>{ if(mouse.button===Qt.RightButton)cell.pin(); else full.launch(cell.index) }
                        QQC.ToolTip.visible:containsMouse
                        QQC.ToolTip.delay:700
                        QQC.ToolTip.text:cell.model.display
                    }
                    MouseArea {
                        id:star; anchors.right:parent.right; anchors.verticalCenter:parent.verticalCenter
                        visible:cell.fid.length>0
                        width:30; height:38;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                        onClicked:cell.pin()
                        QQC.ToolTip.visible:containsMouse
                        QQC.ToolTip.text:cell.marked?granLang.t("Usuń z ulubionych"):granLang.t("Dodaj do ulubionych")
                        QQC.ToolTip.delay:300
                        Text { renderType: Text.NativeRendering;  
                            anchors.centerIn:parent; text:cell.marked?"★":"☆";font.pixelSize:18
                            color:cell.marked?"#FFCA90":star.containsMouse?root.accent:root.muted
                            opacity:cell.marked || star.containsMouse || area.containsMouse || cell.current ? 1:0
                        }
                    }
                }
            }
        }

        Text { renderType: Text.NativeRendering;  
            visible: (full.searching || full.pinned) && grid.count === 0
            anchors.centerIn: grid
            text: full.searching ? granLang.t("Brak wyników") : granLang.t("Kliknij gwiazdkę przy aplikacji, aby dodać ją do ulubionych.")
            color: root.muted
            font.family: root.fontName
            font.pixelSize: 18
            font.weight: Font.Normal
        }
    }
}
