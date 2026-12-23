import QtQuick.Controls as QQC
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as K
import org.kde.plasma.plasmoid
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.private.volume as Pulse
import org.kde.pipewire.monitor as Monitor
PlasmoidItem {
    GranLanguage { id:granLang }
    id:root
    preferredRepresentation:compactRepresentation
    activationTogglesExpanded:true
    Plasmoid.icon:Qt.resolvedUrl("center.svg")
    toolTipMainText:granLang.t("Grań  ·  Centrum sterowania")
    toolTipSubText:(root.track?root.track+"  ·  ":"")+(micOn?granLang.t("Mikrofon w użyciu  "):"")+(camOn?granLang.t("Kamera w użyciu"):"")
    Link {id:api;enabled:root.expanded;interval:api.data.scanning?1200:4000}
    Monitor.MediaMonitor{id:cam;role:Monitor.MediaRole.Camera}
    Pulse.SourceOutputModel{id:captures}
    Pulse.PulseObjectFilterModel{id:inputs;sourceModel:captures;filters:[{role:"VirtualStream",value:false},{role:"Corked",value:false}]}
    readonly property bool micOn:inputs.count>0
    readonly property bool camOn:cam.runningCount>0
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
    Mpris.Mpris2Model { id: mpris }
    Instantiator {
        id: players
        model: mpris
        delegate: QtObject {
            required property var container
            required property bool isMultiplexer
        }
    }
    compactRepresentation:Item{
        Layout.minimumWidth:strip.implicitWidth
        Layout.preferredWidth:strip.implicitWidth
        Layout.maximumWidth:strip.implicitWidth
        Row{
            id:strip;anchors.centerIn:parent;spacing:3
            Row{
                visible:!!root.track
                Rectangle{
                    width:24;height:24;radius:6;color:"#23445e";anchors.verticalCenter:parent.verticalCenter
                    K.Icon{anchors.centerIn:parent;width:16;height:16;visible:cover.status!==Image.Ready;source:"audio-x-generic"}
                    Image{id:cover;anchors.fill:parent;sourceSize:Qt.size(32,32);asynchronous:true;fillMode:Image.PreserveAspectCrop;source:root.art.startsWith("file:///")?root.art:""}
                }
                Repeater{
                    model:["media-skip-backward",root.playing?"media-playback-pause":"media-playback-start","media-skip-forward"]
                    MouseArea{
                        required property string modelData;required property int index
                        width:29;height:30;hoverEnabled:true;cursorShape:ready?Qt.PointingHandCursor:Qt.ArrowCursor
                        readonly property bool ready:root.available(index)
                        opacity:ready?1:0.38
                        QQC.ToolTip.visible:containsMouse
                        QQC.ToolTip.delay:420
                        QQC.ToolTip.text:root.hint(index)
                        scale:pressed && ready?0.86:1
                        Behavior on scale{NumberAnimation{duration:95}}
                        K.Icon{anchors.centerIn:parent;source:parent.modelData;width:16;height:16;isMask:true;color:parent.containsMouse?"#8adfff":"#ebf5ff"}
                        onClicked:root.press(index)
                    }
                }
            }
            K.Icon{visible:root.micOn;source:"audio-input-microphone";width:17;height:17;isMask:true;color:"#ffbd87";anchors.verticalCenter:parent.verticalCenter}
            K.Icon{visible:root.camOn;source:"camera-web";width:17;height:17;isMask:true;color:"#ffbd87";anchors.verticalCenter:parent.verticalCenter}
            MouseArea{
                id:toggle;width:38;height:30;hoverEnabled:true;cursorShape:Qt.PointingHandCursor
                property bool wasOpen
                onPressed:wasOpen=root.expanded
                onClicked:root.expanded=!wasOpen
                Rectangle{anchors.fill:parent;radius:12;border.color:root.expanded?"#8adfff":"#386994af";color:toggle.pressed?"#467591":toggle.containsMouse||root.expanded?"#375874":"#1c374e";Behavior on color{ColorAnimation{duration:120}}}
                Image{anchors.centerIn:parent;source:"center.svg";width:19;height:19;rotation:root.expanded?180:0;Behavior on rotation{NumberAnimation{duration:240;easing.type:Easing.OutCubic}}}
            }
        }
    }
    fullRepresentation:Center{
        Layout.preferredWidth:400;Layout.preferredHeight:490
        Layout.minimumWidth:380;Layout.minimumHeight:490
        open:root.expanded
        s:api.online?api.data:({error:granLang.t("Łączenie z usługą Grań…")})
        camera:root.camOn;recording:root.micOn;supported:cam.detectionAvailable
        onSend:(action,value)=>{api.run(action,value);if(["lock","settings","phone","terminal","show"].includes(action))root.expanded=false}
    }
}
