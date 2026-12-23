import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus
WallpaperItem {
    id:root
    GranLink {id:weather;endpoint:"sky";interval:60000}
    DBus.DBusServiceWatcher {
        busType:DBus.BusType.Session
        watchedService:"org.gran.desktop.GranLive.Weather"
        onRegisteredChanged:if(weather.online)weather.run()
    }
    Loader {id:shield;active:landscape.windy;source:"Cover.qml"}
    Scene {
        id:landscape
        paused:!!shield.item?.hiddenByWindow
        anchors.fill:parent
        skyMode: Math.max(0,["clear","cloud","rain","fog","snow"].indexOf(weather.data.sky))
        latitude: weather.data.city?.lat ?? 52.2
        longitude: weather.data.city?.lon ?? 21
        freezeWind:weather.focused
        saving:weather.data.plug===false || weather.focused
    }
    Rectangle {
        anchors.fill: parent
        color: "#061123"
        opacity: weather.focused ? 0.23 : 0
        visible: opacity>0
        Behavior on opacity { NumberAnimation { duration: 480; easing.type: Easing.InOutQuad } }
    }
}
