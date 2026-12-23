import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as C
import org.kde.kirigami as K
Rectangle {
    GranLanguage { id:granLang }
    id: page
    implicitWidth: 400; implicitHeight: 490
    radius: 19; clip:true
    gradient:Gradient {
        GradientStop{position:0;color:"#142c42"}
        GradientStop{position:0.42;color:"#0e1e31"}
        GradientStop{position:1;color:"#0a192a"}
    }
    border.color:"#36556c"
    property var s: ({})
    property bool open:true
    property bool recording:false
    property bool camera:false
    property bool supported:true
    signal send(string action,string value)
    property int tab:0
    readonly property color ink:"#f0f7ff"
    readonly property color dim:"#adc4d9"
    readonly property color sky:s.colors && (new Date().getHours()<7 || new Date().getHours()>=19) ? "#ffbf87":"#8cdeff"
    readonly property var t:s.timer||{}
    property double now:Date.now()/1000
    readonly property int seconds:t.end?Math.max(0,Math.ceil(t.end-now)):(t.left||0)
    onTChanged:now=Date.now()/1000
    Timer{running:page.open&&page.tab===1&&!!page.t.end;repeat:true;interval:1000;onTriggered:page.now=Date.now()/1000}
    function run(a,v){send(a,String(v??""))}
    function slide(){if(open)enter.restart()}
    onOpenChanged: slide()
    onTabChanged: slide()
    Component.onCompleted: slide()
    ParallelAnimation {
        id:enter
        NumberAnimation {target:body;property:"opacity";from:0.35;to:1;duration:165}
        NumberAnimation {target:shift;property:"y";from:9;to:0;duration:210;easing.type:Easing.OutCubic}
    }
    component Label:Text {
        color:page.ink;font.family:"IBM Plex Sans";font.pixelSize:14;font.weight:Font.Medium
        textFormat:Text.PlainText;elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter
    }
    component Glyph:K.Icon { width:20;height:width;isMask:true;color:page.sky }
    component Key:C.AbstractButton {
        id:key
        property string iconName:""
        property bool active:false
        property bool flat:false
        property color tint:page.sky
        implicitHeight:39
        opacity:enabled?1:0.45
        scale:down?0.965:1
        Behavior on scale {NumberAnimation{duration:85}}
        background:Rectangle{
            radius:12
            color:key.active ? (key.hovered?Qt.lighter(key.tint,1.1):key.tint) : key.hovered ? "#284660":key.flat?"transparent":"#192f46"
            Behavior on color {ColorAnimation{duration:135}}
            border.width:key.visualFocus?2:0;border.color:"white"
        }
        contentItem: Item {
            Row {
                anchors.centerIn:parent;spacing:7
                Glyph{visible:!!key.iconName;source:key.iconName;width:18;color:caption.color;anchors.verticalCenter:parent.verticalCenter}
                Label{id:caption;text:key.text;color:key.active?"#0e2032":page.ink;font.pixelSize:13;font.weight:Font.DemiBold}
            }
        }
        HoverHandler {cursorShape:Qt.PointingHandCursor}
    }
    component Level: Item {
        id:level
        property string glyph
        property string action
        property string title
        property int amount:page.s[action]??0
        width:parent.width;height:39
        Key {width:39;height:39;flat:true;iconName:level.glyph;Accessible.name:level.title
            onClicked:level.action==="volume"?page.run("mute"):page.run("settings","powerdevilprofilesconfig")}
        C.Slider {
            id:knob;x:48;width:parent.width-101;height:39
            Accessible.name:level.title
            from:level.action==="light"?2:0;to:100;stepSize:1
            enabled:page.s[level.action]!=null
            value:level.amount
            onMoved:wait.restart()
            Timer{id:wait;interval:85;onTriggered:page.run(level.action,Math.round(knob.value))}
            background:Rectangle{
                x:knob.leftPadding;y:16;height:7;width:knob.availableWidth;radius:4;color:"#314961"
                Rectangle{height:parent.height;width:parent.width*knob.visualPosition;radius:4;color:level.action==="light"?"#ffc78e":page.sky}
            }
            handle:Rectangle {width:14;height:14;radius:7;color:"white";x:knob.leftPadding+knob.visualPosition*(knob.availableWidth-width);y:12;scale:knob.pressed?1.24:1;Behavior on scale{NumberAnimation{duration:100}}}
        }
        Label {anchors.right:parent.right;height:39;text:knob.enabled?Math.round(knob.value)+"%":"—";font.pixelSize:13}
    }
    Column {
        anchors.fill:parent;anchors.margins:17;spacing:10
        Item {
            width:parent.width;height:66
            Image{source:"ridge.svg";width:144;height:60;anchors.right:parent.right}
            Key{x:168;y:2;width:34;height:30;
                Image{anchors.centerIn:parent;source:"lock.svg";width:18;height:18}
                Accessible.name:granLang.english?"Lock screen":"Zablokuj ekran"
                C.ToolTip.visible:hovered
                C.ToolTip.text:Accessible.name
                C.ToolTip.delay:350
                onClicked:page.run("lock")
            }
            Key{x:84;y:2;width:76;height:30;text:granLang.english?"EN  /  PL":"PL  /  EN"
                Accessible.name:granLang.english?"Switch to Polish":"Włącz język angielski"
                onClicked:page.run("language",granLang.english?"pl":"en")
            }
            Label{text:"Grań";font.pixelSize:28;font.weight:Font.Bold}
            Label{y:39;text:(s.ac?granLang.t("Zasilacz"):granLang.t("Bateria"))+"  ·  "+(s.battery||"—")+"%   /   "+(s.temp?Math.round(s.temp)+" °C":"—");font.pixelSize:13;color:(s.hot||s.temp>=90)?"#ffab92":dim}
        }
        Rectangle{
            width:parent.width;height:42;color:"#091728";radius:14
            Rectangle {x:3+page.tab*(parent.width-6)/3;y:3;height:36;width:(parent.width-6)/3;color:"#26445d";radius:11
                Behavior on x{NumberAnimation{duration:195;easing.type:Easing.OutCubic}}}
            Row {
                anchors.fill:parent;anchors.margins:3
                Repeater{model:[granLang.t("Sterowanie"),granLang.t("Narzędzia"),granLang.t("Dysk")]
                    Key{required property int index;required property string modelData;width:parent.width/3;height:36;text:modelData;flat:true;onClicked:page.tab=index}}
            }
        }
        Item {
            id:body;width:parent.width;height:307
            transform:Translate{id:shift}
            Column {
                visible:page.tab===0;width:parent.width;spacing:9
                Row {
                    width:parent.width;spacing:10
                    Repeater {model:[["Wi-Fi","wifi","network-wireless","networkmanagement"],["Bluetooth","bt",Qt.resolvedUrl("bluetooth.svg").toString(),"bluetooth"]]
                        Row {
                            required property var modelData
                            spacing:3;width:(parent.width-10)/2
                            Key{width:parent.width-40;height:49;iconName:modelData[2];text:modelData[0];active:!!s[modelData[1]];enabled:s[modelData[1]]!=null;onClicked:page.run(modelData[1],!active)}
                            Key{width:37;height:49;iconName:"go-next";Accessible.name:granLang.t("Ustawienia ")+modelData[0];onClicked:page.run("settings",modelData[3])}
                        }
                    }
                }
                Level{glyph:s.muted?"audio-volume-muted":"audio-volume-high";title:granLang.t("Głośność i wyciszenie");action:"volume"}
                Level{glyph:"brightness-high";title:granLang.t("Jasność ekranu");action:"light"}
                Rectangle{width:parent.width;height:1;color:"#294158"}
                Item{
                    width:parent.width;height:24
                    Label{text:granLang.t("Zasilanie");font.weight:Font.DemiBold}
                    Label{anchors.right:parent.right;color:(s.hot||s.temp>=90)?"#ffb17c":sky;font.pixelSize:13;text:(s.auto&&s.hot?granLang.t("Chłodzenie  ·  "):"")+({"power-saver":granLang.t("Oszczędny"),"balanced":granLang.t("Zrównoważony"),"performance":granLang.t("Wydajny")}[s.profile]||"—")}
                }
                Row{
                    width:parent.width;spacing:5
                    Repeater{model:[["Auto","auto"],[granLang.t("Eko"),"power-saver"],[granLang.t("Balans"),"balanced"],["Turbo","performance"]]
                        Key{required property var modelData;width:(parent.width-15)/4;text:modelData[0];active:s.auto?modelData[1]==="auto":s.profile===modelData[1];onClicked:page.run("profile",modelData[1])}}
                }
                Row {
                    width:parent.width;spacing:8
                    Key{width:(parent.width-8)/2;iconName:"contrast";text:granLang.t("Barwy dnia");active:!!s.colors;onClicked:page.run("colors")}
                    Key{width:(parent.width-8)/2;iconName:s.mic?"microphone-sensitivity-muted":"audio-input-microphone";text:s.mic?granLang.t("Mikrofon wycisz."):granLang.t("Wycisz mikrofon");enabled:s.mic!=null;active:!!s.mic;onClicked:page.run("mic")}
                }
            }
            Column{
                visible:page.tab===1;width:parent.width;spacing:12
                Label{text:(t.breakStarted?granLang.t("Przerwa"):granLang.t("Skupienie"))+"   ·   "+Math.floor(page.seconds/60)+":"+String(page.seconds%60).padStart(2,"0");font.pixelSize:22}
                Row{width:parent.width;spacing:6
                    Key{width:112;text:t.end?granLang.t("Pauza"):"Start";active:true;onClicked:page.run("start")}
                    Key{width:84;text:"Reset";onClicked:page.run("reset")}
                    Key{width:parent.width-208;text:granLang.t("Nie przeszkadzać");active:!!t.focus;onClicked:page.run("focus")}
                }
                Label{text:granLang.t("Połącz i uruchom");color:dim}
                Grid{
                    columns:2;spacing:8;width:parent.width
                    Repeater{model:[["KDE Connect","smartphone","phone",""],["Terminal  F12","system-run","terminal",""],[granLang.t("Dźwięk"),"audio-volume-high","settings","pulseaudio"],[granLang.t("Energia"),"speedometer","settings","powerdevilprofilesconfig"]]
                        Key{required property var modelData;width:(parent.width-8)/2;height:51;text:modelData[0];iconName:modelData[1];onClicked:page.run(modelData[2],modelData[3])}}
                }
                Label{text:granLang.t("Podczas skupienia Grań wycisza powiadomienia.");font.pixelSize:13;color:dim}
            }
            Column {
                visible:page.tab===2;width:parent.width;spacing:6
                Label{text:(s.free??"—")+granLang.t(" GiB wolnego  ·  ")+(s.used??0)+granLang.t("% zajęte");font.pixelSize:19}
                Rectangle{width:parent.width;height:6;radius:3;color:"#294158";Rectangle{width:parent.width*(s.used||0)/100;height:6;radius:3;color:sky}}
                Row{spacing:12
                    Key{width:132;text:s.scanning?granLang.t("Sprawdzam…"):granLang.t("Sprawdź dysk");enabled:!s.scanning;active:true;onClicked:page.run("scan")}
                    Label{height:39;text:s.cache>=0?"Cache  ·  "+s.cache+" GiB":granLang.t("Bez usuwania plików");color:dim}
                }
                Label{width:parent.width;text:s.cache>=0&&!s.files?.length?granLang.t("Brak plików ≥ 512 MiB w głównych folderach"):granLang.t("Pliki ≥ 512 MiB w głównych folderach  ·  kliknij, by pokazać");color:dim;font.pixelSize:12}
                Repeater{model:s.files||[]
                    C.AbstractButton{
                        required property var modelData;required property int index
                        height:25;width:parent.width;onClicked:page.run("show",index)
                        background:Rectangle{radius:6;color:parent.hovered?"#26445d":"transparent"}
                        Label{width:parent.width-86;height:25;text:modelData.name;font.pixelSize:13}
                        Label{anchors.right:parent.right;height:25;text:modelData.size+" GiB";color:sky;font.pixelSize:13}
                    }
                }
            }
        }
        Label{width:parent.width;horizontalAlignment:Text.AlignHCenter;font.pixelSize:13;color:s.error||recording||camera?"#ffbc8f":dim
            text:granLang.t(s.error)||((recording?granLang.t("Mikrofon w użyciu"):granLang.t("Mikrofon nieaktywny"))+"   ·   "+(!supported?granLang.t("Kamera bez danych"):camera?granLang.t("Kamera aktywna"):granLang.t("Kamera nieaktywna")))}
    }
}
