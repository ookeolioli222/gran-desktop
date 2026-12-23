import QtQuick
import QtQuick.Window
import QtQuick.Controls as QQC
import org.kde.kirigami as K
Item {
    GranLanguage { id:granLang }
    id:d
    implicitWidth:528;implicitHeight:832
    property bool demo:false
    readonly property color ink:"#eff6ff"
    readonly property color mist:"#c9ddf1"
    readonly property color mint:"#8adfff"
    readonly property color amber:"#ffb976"
    readonly property var w:api.data.weather||{}
    readonly property var bat:api.data.battery||{}
    readonly property bool focusOn:api.focused || api.data.focus===true || landing.running
    property double lastBreak:0
    Timer {id:landing;interval:1750}
    function updateTransition(info) {
        if(info.breakStarted && info.breakStarted!==lastBreak && Date.now()/1000-info.breakStarted<3) {
            lastBreak=info.breakStarted
            landing.restart()
            welcome.restart()
        } else if(!info.breakStarted && !info.focus) {
            landing.stop()
            welcome.stop()
        }
    }
    readonly property bool connected:!!api.data.city?.name
    readonly property var skyNames:({"clear":granLang.t("Pogodnie"),"rain":granLang.t("Deszcz"),"cloud":granLang.t("Chmury"),"snow":granLang.t("Śnieg"),"fog":granLang.t("Mgła")})
    readonly property var symbols:({"clear":"☀","rain":"☂","cloud":"☁","snow":"❄","fog":"≋"})
    property bool settings:false
    property int page:0
    property double now:Date.now()/1000
    property bool projects:true
    property var stableItems: []
    readonly property var rows:demo ? [{name:"Grań • projekt pulpitu",tag:"Kod",pinned:true},{name:"Dokumenty",tag:"Folder"},{name:"Pobrane",tag:"Folder"}] : stableItems.filter(i=>projects? i.tag!=="Plik"||i.pinned : true)
    readonly property int secondsLeft:api.data.end?Math.max(0,Math.ceil(api.data.end-now)):(api.data.left??1500)
    function two(x){return String(x).padStart(2,"0")}
    function run(action,arg){if(!demo)api.run(action,arg)}
    Timer {interval:1000;repeat:true;running:!!api.data.end;onTriggered:{d.now=Date.now()/1000;if(d.secondsLeft<=0)api.run()}}
    GranLink {id:api;endpoint:"panel";interval:data.pending?1100:15000
        onUpdated:{d.updateTransition(data);if(data.items&&JSON.stringify(data.items)!==JSON.stringify(d.stableItems))d.stableItems=data.items;d.now=Date.now()/1000;if(data.city?.name && !data.pending && data.weather?.stamp && !data.cities?.length && settings && awaitingCity){settings=false;awaitingCity=false}}
        onFocusedChanged:{
            if(!focused && data.duration===1500 && data.end && Math.abs(data.end-Date.now()/1000)<1.2)landing.restart()
            if(online)sync.restart()
        }
    }
    property bool awaitingCity:false
    Timer {id:sync;interval:200;onTriggered:api.run()}
    component Txt: Text {
        renderType: session.floating || stack.scale!==1 ? Text.CurveRendering : Text.NativeRendering
        font.hintingPreference: Font.PreferVerticalHinting
        font.weight: Font.Medium
        font.family:"IBM Plex Sans";font.pixelSize:16;color:d.ink; textFormat:Text.PlainText
    }
    component Caption: Txt {
        font.pixelSize:14;font.weight:Font.DemiBold;font.letterSpacing:1.0;color:d.mint
    }
    component Chip: Rectangle {
        id:chip
        property string label
        property bool picked:false
        property string tip:""
        signal hit()
        color:mh.containsMouse?"#53365774":"transparent"
        Rectangle{anchors.bottom:parent.bottom;anchors.horizontalCenter:parent.horizontalCenter;width:parent.width*.72;height:1;color:chip.picked?d.mint:"#5984badd"}
        scale:mh.pressed ? .95 : mh.containsMouse ? 1.035 : 1
        Behavior on scale {NumberAnimation{duration:110;easing.type:Easing.OutCubic}}
        Behavior on color {ColorAnimation{duration:150}}
        width:tx.implicitWidth+22;height:30;radius:10
        Txt {id:tx;anchors.centerIn:parent;text:chip.label;font.pixelSize:14;font.weight:Font.DemiBold;color:chip.picked?d.mint:d.ink}
        Accessible.role:Accessible.Button;Accessible.name:tip||label;Accessible.onPressAction:hit()
        activeFocusOnTab:true;Keys.onReturnPressed:hit();Keys.onSpacePressed:hit()
        border.color:activeFocus?d.amber:"transparent"
        MouseArea {id:mh;anchors.fill:parent;cursorShape:Qt.PointingHandCursor;hoverEnabled:true;onClicked:chip.hit()}
        QQC.ToolTip.visible:mh.containsMouse&&tip!=="";QQC.ToolTip.text:tip;QQC.ToolTip.delay:450
    }
    component Pane:Rectangle {
        radius:21;color:this===session && session.floating?"#ef08152b":"transparent"
        Rectangle{x:23;y:0;width:parent.width-46;height:1;color:"#36a2ddff"}
    }
    Item {
        id:stack
            layer.enabled: scale>1.01
            layer.smooth: true
            layer.textureSize: Qt.size(Math.ceil(width*scale), Math.ceil(height*scale))
        width:528;height:832;scale:Math.min(d.width/528,d.height/832)
        transformOrigin:Item.TopLeft
        Pane {
            width:528;height:224;visible:!d.focusOn
            Image {x:9;y:9;width:510;height:86;source:new Date().getHours()<6||new Date().getHours()>18?"noc.svg":"dzien.svg";opacity:.28}
            Item {
                anchors.fill:parent;visible:!d.settings
                Txt {x:22;y:20;font.pixelSize:26;font.weight:Font.DemiBold;text:d.connected?(api.data.city.name+"  "+(d.w.temp!==undefined?d.w.temp+"°":"")):granLang.t("Pogoda");width:240;elide:Text.ElideRight}
                Txt {x:23;y:60;font.pixelSize:14;color:d.mint;text:d.connected?(d.w.stamp?d.skyNames[api.data.sky]+"  ·  "+d.w.wind+" km/h":granLang.t("Brak aktualnych danych")):"Offline  ·  "+d.skyNames[api.data.sky||'clear']}
                Chip {x:381;y:34;width:124;label:d.connected?granLang.t("Ustawienia"):granLang.t("Wybierz miasto");onHit:{d.settings=true;town.forceActiveFocus()}}
                Row {
                    x:24;y:111;visible:!d.connected;spacing:5
                    Repeater {model:["clear","cloud","rain","fog","snow"]
                        Chip {required property string modelData;width:92;height:38;label:d.skyNames[modelData];picked:(api.data.sky||"clear")===modelData;onHit:d.run("offline",modelData)}
                    }
                }
                Txt {x:24;y:166;font.pixelSize:14;color:d.mist;visible:!d.connected;text:granLang.t("Wybierz efekt na tapecie. Prognoza jest wyłączona.")}
                Row {x:24;y:105;visible:d.connected
                    Repeater {model:d.w.days||[]
                        Column {required property var modelData;required property int index;width:125;spacing:6
                            Txt {text:(parent.index?Qt.locale(granLang.t("pl_PL")).toString(new Date(parent.modelData.date+"T12:00:00"),"ddd"):granLang.t("Dziś"))+"   "+d.symbols[parent.modelData.mode];color:d.mint;font.pixelSize:14}
                            Txt {text:parent.modelData.hi+"° / "+parent.modelData.lo+"°";font.weight:Font.DemiBold}
                            Txt {text:granLang.t("Opady ")+parent.modelData.rain+"%";color:d.mist;font.pixelSize:14}
                        }
                    }
                }
                Txt {x:24;y:195;visible:d.connected;text:d.w.stamp?"Open-Meteo   ·   "+Qt.formatTime(new Date(d.w.stamp*1000),"HH:mm"):(granLang.t(api.data.info)||granLang.t("Oczekiwanie na dane"));font.pixelSize:14;color:d.mist
                    MouseArea {anchors.fill:parent;onClicked:Qt.openUrlExternally("https://open-meteo.com/")}}
            }
            Rectangle {
                anchors.fill:parent;anchors.margins:2;radius:20;visible:d.settings;color:"#10263d"
                QQC.TextField {id:town;x:14;y:12;width:242;height:36;placeholderText:granLang.t("Nazwa miasta");maximumLength:64;onAccepted:d.run("find",text);Keys.onEscapePressed:d.settings=false}
                Chip{x:265;y:15;label:granLang.t("Szukaj");onHit:d.run("find",town.text)}
                Chip{x:346;y:15;label:granLang.t("Zamknij");onHit:d.settings=false}
                Txt{x:15;y:52;text:granLang.t(api.data.info)||granLang.t("Szukaj wysyła nazwę do Open-Meteo. Wybór włącza prognozę.");font.pixelSize:14;color:d.mist}
                Column {x:14;y:73;spacing:3;Repeater{model:api.data.cities||[]
                    Chip{required property var modelData;required property int index;label:modelData.label.slice(0,34);width:306;height:30;onHit:{d.awaitingCity=true;d.run("city",index)}}}}
                Chip{x:335;y:75;label:"Offline";width:108;onHit:{d.settings=false;d.awaitingCity=false;d.run("offline","clear")}}
                Chip{x:335;y:111;label:granLang.t("Odśwież");width:108;visible:d.connected;onHit:d.run("reload")}
            }
        }
        Pane {
            y:464;width:528;height:176;visible:!d.focusOn
            Caption {x:21;y:21;text:granLang.t("WRÓĆ DO PRACY")}
            Row {x:258;y:14;spacing:6
                Chip{label:granLang.t("Projekty");picked:d.projects;onHit:{d.projects=true;list.positionViewAtBeginning()}}
                Chip{label:granLang.t("Wszystkie");picked:!d.projects;onHit:{d.projects=false;list.positionViewAtBeginning()}}
                Chip{label:"↻";tip:granLang.t("Odśwież historię");width:36;onHit:d.run("refresh")}
            }
            ListView {
                id:list
                x:13;y:54;width:502;height:108;clip:true;model:d.rows;boundsBehavior:Flickable.StopAtBounds
                QQC.ScrollBar.vertical:QQC.ScrollBar{width:5}
                delegate:Rectangle {
                    id:entry;required property var modelData;width:493;height:52;radius:11
                    color:link.containsMouse?"#243f5b":"transparent"
                    K.Icon{x:9;y:8;width:36;height:36;source:entry.modelData.tag==="Kod"?"com.visualstudio.code":entry.modelData.tag==="Folder"?"folder":"text-x-generic"}
                    Txt{x:56;y:7;text:entry.modelData.name;width:371;elide:Text.ElideMiddle;font.weight:Font.Medium}
                    Txt{x:56;y:28;text:entry.modelData.tag==="Kod"?"Visual Studio Code":granLang.t(entry.modelData.tag);font.pixelSize:14;color:d.mist}
                    MouseArea{id:link;width:441;height:52;cursorShape:Qt.PointingHandCursor;hoverEnabled:true;onClicked:d.run("open",entry.modelData.key);QQC.ToolTip.visible:containsMouse && !d.demo;QQC.ToolTip.text:entry.modelData.key||"";QQC.ToolTip.delay:600}
                    Txt {x:441;width:46;horizontalAlignment:Text.AlignHCenter;y:11;text:entry.modelData.pinned?"★":"☆";font.pixelSize:22;color:pin.containsMouse||entry.modelData.pinned?d.amber:"#81a0bd"
                        MouseArea{id:pin;anchors.fill:parent;anchors.margins:-5;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:d.run("pin",entry.modelData.key)}}
                }
            }
            Txt {x:22;y:100;text:api.error?granLang.t("Moduł Grani jest niedostępny"):granLang.t("Brak ostatnich projektów");visible:!list.count;color:d.mist}
        }
        Pane {
            // Move only the card. Plasma keeps its saved applet geometry.
            readonly property Item stage: d.Window.window ? d.Window.window.contentItem : null
            readonly property bool floating: !!stage && travel>0
            property real travel: d.focusOn ? 1 : 0
            Behavior on travel { NumberAnimation { duration: 540; easing.type:Easing.InOutCubic } }
            parent: floating ? stage : stack
            z: floating ? 10 : 0
            visible: !floating || d.visible
            width:528;height:208
            transformOrigin: Item.Center
            readonly property real homeScale: stack.scale
            readonly property point home: floating ? stack.mapToItem(stage,264,344) : Qt.point(264,344)
            scale: floating ? homeScale+(Math.min(Math.max(1.09,homeScale*1.09),stage.width/590,stage.height/262)-homeScale)*travel : 1
            x: floating ? home.x+(stage.width/2-home.x)*travel-width/2 : 0
            y: floating ? home.y+(stage.height/2-home.y)*travel-height/2 : 240
            readonly property bool longRest:api.data.duration===900
            readonly property bool rest:longRest || api.data.duration===300
            readonly property int done:api.data.completed||0
            readonly property int roundNumber:done%4+1
            readonly property bool counting:!!api.data.end
            readonly property color accent:rest?d.amber:d.mint
            id:session
            Rectangle {
                id:halo;x:26;y:23;width:162;height:162;radius:81
                color:"transparent";border.width:3;border.color:d.amber;opacity:0
            }
            Rectangle {
                id:wash;anchors.fill:parent;radius:parent.radius;color:d.amber;opacity:0
            }
            ParallelAnimation {
                id:welcome
                NumberAnimation{target:halo;property:"scale";from:.83;to:1.24;duration:1150;easing.type:Easing.OutCubic}
                NumberAnimation{target:halo;property:"opacity";from:.95;to:0;duration:1150;easing.type:Easing.OutQuad}
                SequentialAnimation {
                    NumberAnimation{target:wash;property:"opacity";from:0;to:.16;duration:240}
                    NumberAnimation{target:wash;property:"opacity";to:0;duration:1050;easing.type:Easing.OutQuad}
                }
                SequentialAnimation {
                    NumberAnimation{target:ring;property:"scale";from:.92;to:1.045;duration:430;easing.type:Easing.OutCubic}
                    NumberAnimation{target:ring;property:"scale";to:1;duration:540;easing.type:Easing.InOutQuad}
                }
                onStopped:{wash.opacity=0;halo.opacity=0;ring.scale=1}
            }
            Canvas {
                id:ring
                readonly property int density:stack.scale>1?2:1
                x:107-width/2;y:104-height/2;width:176*density;height:width
                transform:Scale{origin.x:88*ring.density;origin.y:88*ring.density;xScale:1/ring.density;yScale:xScale}
                onDensityChanged:requestPaint()
                property real portion: Math.max(0,Math.min(1,d.secondsLeft/(api.data.duration||1500)))
                property color hue:session.accent
                onPortionChanged:requestPaint()
                onHueChanged:requestPaint()
                onPaint:{
                    const c=getContext("2d"),a=-Math.PI/2,b=a+Math.PI*2*portion
                    c.reset();c.scale(density,density);c.clearRect(0,0,176,176)
                    c.lineCap="round"
                    c.strokeStyle="#304861";c.lineWidth=7;c.beginPath();c.arc(88,88,79,0,Math.PI*2);c.stroke()
                    c.strokeStyle=hue;c.beginPath();c.arc(88,88,79,a,b);c.stroke()
                    c.lineWidth=1.5;c.strokeStyle="#7390ac"
                    for(let i=0;i<12;i++){
                        let t=Math.PI*i/6
                        c.beginPath();c.moveTo(88+67*Math.cos(t),88+67*Math.sin(t));c.lineTo(88+71*Math.cos(t),88+71*Math.sin(t));c.stroke()
                    }
                    c.fillStyle="#efffff";c.beginPath();c.arc(88+79*Math.cos(b),88+79*Math.sin(b),4,0,Math.PI*2);c.fill()
                }
            }
            Item{x:42;y:70;width:130;height:48;clip:true
                Repeater{model:5
                    Item{
                        required property int index
                        x:[3,30,55,72,99][index];width:index===2?18:28;height:48
                        property string digit:(d.two(Math.floor(d.secondsLeft/60))+":"+d.two(d.secondsLeft%60)).charAt(index)
                        onDigitChanged:if(session.counting&&visible)roll.restart()
                        Txt{id:num;anchors.horizontalCenter:parent.horizontalCenter;text:parent.digit;font.pixelSize:38;font.weight:Font.DemiBold}
                        ParallelAnimation{id:roll
                            NumberAnimation{target:num;property:"y";from:12;to:0;duration:215;easing.type:Easing.OutCubic}
                            NumberAnimation{target:num;property:"opacity";from:.3;to:1;duration:165}
                        }
                    }
                }
            }
            Txt{x:39;y:121;width:136;horizontalAlignment:Text.AlignHCenter;font.pixelSize:14;color:session.accent;text:session.counting?granLang.t("Do końca"):d.secondsLeft<api.data.duration?granLang.t("Wstrzymano"):granLang.t("Gotowe")}
            Caption{x:215;y:25;color:session.accent;text:landing.running&&session.rest?granLang.t("CZAS NA ODDECH"):session.longRest?granLang.t("DŁUGA PRZERWA"):session.rest?granLang.t("PRZERWA"):granLang.t("SKUPIENIE   ")+session.roundNumber+"/4"}
            Row{x:404;y:30;spacing:5
                Repeater {model:4
                    Rectangle {
                        required property int index
                        width:15;height:5;radius:2.5
                        color:index<session.done?d.mint:!session.rest&&index===session.done?d.amber:"#425974"
                    }
                }
            }
            Row{x:215;y:54;spacing:8
                Chip{width:88;label:"25 min";picked:!session.rest;onHit:if(session.rest)d.run("timer",1500)}
                Chip{width:88;label:session.longRest?"15 min":"5 min";picked:session.rest;onHit:if(!session.rest)d.run("timer",300)}
                Chip{width:72;label:"Reset";tip:granLang.t("Zatrzymaj i wyzeruj cały cykl");onHit:d.run("reset")}
            }
            Chip{x:215;y:99;width:264;height:43;radius:14;picked:true;label:session.counting?granLang.t("Ⅱ    Pauza"):d.secondsLeft<api.data.duration?granLang.t("▶    Wznów"):session.rest?granLang.t("▶    Zacznij przerwę"):granLang.t("▶    Zacznij skupienie");onHit:d.run("start")}
            Txt{x:215;y:158;font.pixelSize:14;color:d.mist;text:session.rest?granLang.t("Następna sesja   ")+session.roundNumber+"/4   ·   25 min":granLang.t("Po sesji   ·   ")+(session.done===3?"15":"5")+granLang.t(" min przerwy")}
        }
        Pane {
            y:656;width:528;height:176;visible:!d.focusOn
            PowerLink{id:power;endpoint:"energy";enabled:!d.demo}
            readonly property string current:power.data.auto?"auto":power.data.profile||""
            Caption{x:24;y:13;text:granLang.t("ZASILANIE");color:d.mint}
            Txt{x:24;y:37;text:(d.bat.level??"–")+"%";font.pixelSize:29;font.weight:Font.DemiBold}
            Txt{x:122;y:48;text:(d.bat.status==="Charging"?"↑ ":d.bat.status==="Discharging"?"↓ ":"")+(d.bat.watts??"–")+" W";color:d.mint;font.pixelSize:16}
            Row{x:24;y:79;spacing:3;Repeater{model:20;Rectangle{required property int index;width:8;height:7;radius:2;color:index<Math.round(d.bat.level/5)?(d.bat.level<20?d.amber:d.mint):"#395471"}}}
            Txt{x:24;y:94;font.pixelSize:14;color:power.data.error||power.error?d.amber:d.mist;width:233;elide:Text.ElideRight;text:{
                let b=d.bat,m=b.minutes||0
                let base=b.status==="Charging"?granLang.t("Ładowanie"):b.status==="Discharging"?granLang.t("Bateria"):b.status==="Full"?granLang.t("Naładowana"):granLang.t("Zasilacz")
                return granLang.t(power.data.error)||(power.error?granLang.t("Brak połączenia z Grań"):base+(m>0&&m<1440?"  ~ "+Math.floor(m/60)+" h "+m%60+" min":"")+"  ·  "+({"power-saver":granLang.t("Eko"),"balanced":granLang.t("Balans"),"performance":"Turbo"}[power.data.profile]||"—"))
            }}
            Rectangle{x:264;y:16;width:1;height:96;color:"#33b5dbff"}
            Row{x:23;y:124;spacing:6
                Repeater{model:[["Auto","auto",granLang.t("Automatyczny dobór mocy")],[granLang.t("Eko"),"power-saver",granLang.t("Oszczędzanie energii")],[granLang.t("Balans"),"balanced",granLang.t("Zrównoważona moc")],["Turbo","performance",granLang.t("Wysoka wydajność")]]
                    Chip{required property var modelData;width:116;height:39;label:modelData[0];picked:parent.parent.current===modelData[1];tip:modelData[2]
                        onHit:if(!d.demo)power.run("desktopProfile",modelData[1])
                        Rectangle{anchors.fill:parent;radius:11;color:parent.picked?"#258adfff":"#101c4364";border.color:parent.picked?"#668adfff":"#33496983";Behavior on color{ColorAnimation{duration:135}}}
                    }
                }
            }
            Column{x:281;y:11;spacing:1
                Repeater{model:4
                    Item{required property int index;width:224;height:26
                        Txt{text:[granLang.t("Temperatura CPU"),granLang.t("Kondycja baterii"),granLang.t("Pojemność"),granLang.t("Cykle")][parent.index];color:d.mist;font.pixelSize:15}
                        Txt{anchors.right:parent.right;text:[(d.bat.temp??"–")+"°C",(d.bat.health??"–")+"%",(d.bat.full??"–")+" Wh",String(d.bat.cycles??"–")][parent.index];font.weight:Font.DemiBold;color:parent.index===0&&d.bat.temp>85?d.amber:d.ink}
                    }
                }
            }
        }
    }
}
