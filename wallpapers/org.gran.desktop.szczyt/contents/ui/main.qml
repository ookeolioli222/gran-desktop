import QtQuick
import org.kde.plasma.plasmoid
WallpaperItem {
    id:root
    readonly property bool pl:Qt.locale().name.indexOf("pl")===0
    readonly property real u: Math.max(.68,Math.min(1.5,width/1350,height/900))
    Scene {id:picture; anchors.fill:parent}
    Rectangle {
        anchors.fill:parent
        gradient:Gradient {
            GradientStop {position:0; color:"#A008162B"}
            GradientStop {position:.39; color:"#18091F30"}
            GradientStop {position:.72; color:"#08092131"}
            GradientStop {position:1; color:"#A608162B"}
        }
    }
    Rectangle {
        anchors.fill: parent; 
        gradient:Gradient {
            orientation:Gradient.Horizontal
            GradientStop {position:0; color:"#AC071A33"}
            GradientStop {position:0.45; color:"#00071A33"}
        }
    }
    Rectangle {
        x:42*root.u; y:38*root.u; width:246*root.u; height:58*root.u
        radius:18*root.u; color:"#BF0B1D30"; border.color:"#435DCBEC"
        visible:root.width>850
        Image {x:16*root.u; anchors.verticalCenter:parent.verticalCenter; width:44*root.u; height:30*root.u;source:"znak.svg"}
        Column {
            x:76*root.u; anchors.verticalCenter:parent.verticalCenter; spacing:2*root.u
            Text {text:"G R A Ń";font.family:"IBM Plex Sans";font.weight:Font.DemiBold;font.pixelSize:15*root.u;color:"#9AE3DE"}
            Text {text:root.pl?"Ekran zablokowany":"Screen locked";font.family:"IBM Plex Sans";font.pixelSize:14*root.u;color:"#EEF5FF"}
        }
    }
    Rectangle {
        visible:root.width>850
        anchors.right:parent.right; anchors.rightMargin:42*root.u; y:38*root.u
        width:272*root.u;height:58*root.u;radius:18*root.u;color:"#BF0B1D30";border.color:"#435DCBEC"
        Row {
            anchors.centerIn:parent; spacing:22*root.u
            Repeater {
                model:root.pl?["Wschód","Zachód"]:["Sunrise","Sunset"]
                Column {
                    required property int index
                    required property string modelData
                    spacing:2*root.u
                    Text {text:parent.modelData;font.family:"IBM Plex Sans";font.pixelSize:12*root.u;color:"#DAE5F7"}
                    Text {text:(parent.index?"↓  ":"↑  ")+Qt.formatTime(new Date(parent.index?picture.sky.set:picture.sky.rise),"HH:mm")
                          font.family:"IBM Plex Sans"; font.pixelSize:17*root.u;font.weight:Font.DemiBold;color:parent.index?"#9AE3DE":"#FFCAA1"}
                }
            }
        }
    }
    Column {
        x:44*root.u; y:root.width>850 ? 118*root.u : 30*root.u
        spacing:0
        property date current:new Date()
        Timer { interval:10000; repeat:true; running:root.visible; onTriggered:parent.current=new Date() }
        Text {
            text:Qt.formatTime(parent.current,"HH:mm")
            color:"#F1F8FF"; font.family:"IBM Plex Sans"; font.pixelSize:Math.min(104*root.u,root.width*0.19); font.weight:Font.Medium
            font.letterSpacing:-3*root.u; style:Text.Raised; styleColor:"#4F0C1C30"
        }
        Text {
            text:Qt.locale().toString(parent.current,"dddd, d MMMM")
            color:"#BAFFF1"; font.family:"IBM Plex Sans"; font.pixelSize:23*root.u; font.weight:Font.DemiBold
            leftPadding:5*root.u;style:Text.Raised; styleColor:"#600C1C30"
        }
    }
}
