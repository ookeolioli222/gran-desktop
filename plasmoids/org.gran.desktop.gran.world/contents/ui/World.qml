import QtQuick
import QtQuick.Controls as QQC
import org.kde.kirigami as K
Item {
    GranLanguage { id:granLang }
 id:root
 implicitWidth:528; implicitHeight:176
 property var entries:[]
 property int topic:0
 readonly property var rows:topic===0?entries:entries.filter(item=>item.topic===topic)
 function selectTopic(n){
    if(transition.running)transition.complete()
    pos=0
    topic=n
    if(canRotate)cycle.restart()
 }
 property int pos:0
 property bool stopped:false
 readonly property var story:rows[pos]||{}
 readonly property bool canRotate:visible&&!api.focused&&!stopped&&!hover.hovered&&rows.length>1
 property int delay:api.data.plug===false?26000:16000
 function move(by){
    if(rows.length<2)return
    if(transition.running)transition.complete()
    past.text=title.text
    pos=(pos+rows.length+by)%rows.length
    transition.restart()
    if(canRotate)cycle.restart()
 }
 function openStory(){
    if(story.url && /^https:\/\/(www\.bbc\.co\.uk|news\.sky\.com|www\.france24\.com|www\.cbsnews\.com|www\.tagesschau\.de|www\.rte\.ie|nos\.nl|www\.rainews\.it|www\.srf\.ch|www\.abc\.net\.au|www\.channelnewsasia\.com|www\.cbc\.ca|tvn24\.pl|www\.rmf24\.pl|www\.polsatnews\.pl|sekurak\.pl|cert\.pl|thehackernews\.com|www\.yeswehack\.com|news\.google\.com)\//.test(story.url))Qt.openUrlExternally(story.url)
 }
 GranLink {
    id:api;endpoint:"headlines";enabled:!focused
    interval:data.loadingNews?1600:300000
    onEnabledChanged:if(enabled&&online)run()
    onUpdated:{
        if(data.news && JSON.stringify(data.news)!==JSON.stringify(root.entries)){
            let current=root.story.url
            root.entries=data.news
            root.pos=Math.max(0,root.rows.findIndex(n=>n.url===current))
        }
    }
 }
 Timer{id:cycle;interval:root.delay;repeat:true;running:root.canRotate;onTriggered:root.move(1)}
 component LabelText:Text {renderType:root.width===528&&root.height===176?Text.NativeRendering:Text.CurveRendering;font.hintingPreference:Font.PreferVerticalHinting;font.weight:Font.Medium;font.family:"IBM Plex Sans";font.pixelSize:15;color:"#cedff3";textFormat:Text.PlainText}
 component Button:Rectangle {
    id:b
    property string label
    property string tip
    signal hit()
    width:34;height:32;radius:11;color:mouse.pressed?"#466982":mouse.containsMouse?"#385774":"#80203b56"
    Behavior on color {ColorAnimation{duration:110}}
    LabelText{anchors.centerIn:parent;text:b.label;color:"#acecdf";font.pixelSize:17;font.weight:Font.DemiBold}
    Accessible.role:Accessible.Button;Accessible.name:tip;Accessible.onPressAction:hit()
    activeFocusOnTab:true;Keys.onReturnPressed:hit();Keys.onSpacePressed:hit()
    border.color:activeFocus?"#8adfff":"transparent"
    MouseArea{id:mouse;anchors.fill:parent;cursorShape:Qt.PointingHandCursor;hoverEnabled:true;onClicked:b.hit()}
    QQC.ToolTip.visible:mouse.containsMouse;QQC.ToolTip.text:tip;QQC.ToolTip.delay:550
 }
 Rectangle{
    visible:!api.focused
    width:528;height:176;radius:21;scale:Math.min(root.width/528,root.height/176);transformOrigin:Item.TopLeft
            layer.enabled: scale>1.01
            layer.smooth: true
            layer.textureSize: Qt.size(Math.ceil(width*scale), Math.ceil(height*scale))
    color:"#52091929"
    border.color:"#2458b2cf"
        Rectangle{x:23;y:0;width:parent.width-46;height:1;color:"#36a2ddff"}
    HoverHandler{id:hover;blocking:false}
    Row{x:16;y:14;spacing:5
        Repeater{model:["Mix",granLang.t("Fakty"),"Cyber","Bug Bounty"]
            Rectangle{
                required property int index
                required property string modelData
                width:[54,70,75,120][index];height:32;radius:11
                color:root.topic===index?"#384e8aa8":tab.containsMouse?"#44365774":"transparent"
                Behavior on color {ColorAnimation{duration:125}}
                Rectangle{anchors.bottom:parent.bottom;anchors.horizontalCenter:parent.horizontalCenter;width:parent.width*.62;height:2;color:"#8adfff";visible:root.topic===index}
                LabelText{anchors.centerIn:parent;text:modelData;color:root.topic===index?"#8adfff":"#d6e5f7";font.weight:Font.DemiBold}
                Accessible.role:Accessible.Button;Accessible.name:modelData;Accessible.onPressAction:root.selectTopic(index)
                activeFocusOnTab:true;Keys.onReturnPressed:root.selectTopic(index);Keys.onSpacePressed:root.selectTopic(index)
                border.color:activeFocus?"#ffbd82":"transparent"
                MouseArea{id:tab;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:root.selectTopic(index)}
            }
        }
    }
    Row{x:389;y:14;spacing:6
        Button{label:"‹";tip:granLang.t("Poprzedni nagłówek");onHit:root.move(-1)}
        Button{label:root.stopped?"▶":"Ⅱ";tip:root.stopped?granLang.t("Wznów zmianę nagłówków"):granLang.t("Zatrzymaj zmianę nagłówków");onHit:root.stopped=!root.stopped}
        Button{label:"›";tip:granLang.t("Następny nagłówek");onHit:root.move(1)}
    }
    Item{id:content;x:18;y:57;width:492;height:82;clip:true
        readonly property int inset:photo.status===Image.Ready?141:0
        Image{id:photo;width:128;height:82;sourceSize:Qt.size(224,144);property bool fallback:false
            property string original:root.story.photo||""
            onOriginalChanged:fallback=false
            source:original&&!fallback?original:Qt.resolvedUrl("art/"+(root.story.art||"world")+".png")
            onStatusChanged:if(status===Image.Error&&original&&!fallback)fallback=true
            asynchronous:true
            opacity:status===Image.Ready?1:0
            Behavior on opacity{NumberAnimation{duration:170}}
        }
        component Headline:LabelText{x:content.inset;width:content.width-x;height:82;verticalAlignment:Text.AlignVCenter;wrapMode:Text.WordWrap;maximumLineCount:3;elide:Text.ElideRight;font.pixelSize:content.inset?17:18;font.weight:Font.DemiBold;color:"#eff6ff"}
        Headline{id:past;opacity:0}
        Headline{id:title;text:(granLang.english&&root.story.original?root.story.original:root.story.title)||(root.entries.length?granLang.t("Brak nowych wiadomości w tej kategorii"):api.data.newsError||api.error?granLang.t("Wiadomości są chwilowo niedostępne"):granLang.t("Pobieranie wiadomości…"));color:link.containsMouse?"#a8eee2":"#eff6ff"}
        ParallelAnimation {
            id:transition
            NumberAnimation{target:past;property:"opacity";from:1;to:0;duration:150}
            NumberAnimation{target:past;property:"y";from:0;to:-16;duration:175;easing.type:Easing.OutCubic}
            NumberAnimation{target:title;property:"opacity";from:0;to:1;duration:310}
            NumberAnimation{target:title;property:"y";from:18;to:0;duration:330;easing.type:Easing.OutCubic}
        }
        MouseArea{id:link;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:root.openStory()
            QQC.ToolTip.visible:containsMouse&&(title.truncated||!!root.story.original);QQC.ToolTip.delay:500
            QQC.ToolTip.text:(title.text+(root.story.original?(granLang.english?"\nPL: "+root.story.title:"\nOryginał: "+root.story.original):"")).replace(/</g,"&lt;")
            activeFocusOnTab:true;Keys.onReturnPressed:root.openStory();Accessible.name:title.text;Accessible.role:Accessible.Link}
    }
    LabelText{x:19;y:146;width:165;elide:Text.ElideRight;font.pixelSize:14;color:"#8adfff";font.weight:Font.DemiBold;text:root.story.source||""}
    LabelText{x:189;y:146;font.pixelSize:14;text:(root.story.date||"")+(api.data.newsError?"  offline":root.story.original?(granLang.english?"  · EN":"  · PL"):"")}
    Row{x:344;y:153;spacing:2
        Repeater{model:root.rows.length
            Rectangle{required property int index;width:index===root.pos?12:4;height:4;radius:2;color:index===root.pos?"#96f1de":"#65849d"
                Behavior on width {NumberAnimation{duration:170;easing.type:Easing.OutCubic}}}
        }
    }
    LabelText{anchors.right:parent.right;anchors.rightMargin:19;y:146;text:root.rows.length?(root.pos+1)+" / "+root.rows.length:"";font.pixelSize:14}
 }
}
