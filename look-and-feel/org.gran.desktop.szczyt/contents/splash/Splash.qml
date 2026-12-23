import QtQuick
Rectangle {
    id: screen
    color: "#07192e"
    property int stage: 0
    readonly property real unit: Math.min(width,height)
    Image {
        anchors.fill: parent
        source: "peaks.png"
        fillMode: Image.PreserveAspectCrop
    }
    Item {
        anchors.fill: parent
        opacity: screen.stage >= 5 ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 150 } }
        Image {
            id: peak
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height*.5 - screen.unit*.11
            width: screen.unit*.15
            height: width*2/3
            source: "znak.svg"
            sourceSize: Qt.size(width,height)
            Rectangle {
                x:parent.width*54/72; y:parent.height*2/48
                width:parent.width*10/72; height:width; radius:width/2
                color:"#FFC292"
                transform:Translate {
                    NumberAnimation on y { from: peak.height*.23; to:0; duration:520; easing.type:Easing.OutCubic }
                }
                NumberAnimation on opacity { from:0;to:1;duration:340 }
            }
        }
        Rectangle {
            anchors.horizontalCenter:parent.horizontalCenter
            y:parent.height*.5 + screen.unit*.052
            width:Math.round(screen.unit*.13);height:4;radius:2
            color:"#365E73"
            Rectangle {
                height:4; radius:2;color:"#99EFE0"
                width:parent.width*Math.min(1,Math.max(.18,screen.stage/5))
                Behavior on width {NumberAnimation{duration:160;easing.type:Easing.OutCubic}}
            }
        }
    }
}
