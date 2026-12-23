import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as DBus
WallpaperItem {
 id:root
 GranLink{id:info;endpoint:"sky";interval:30000}
 DBus.DBusServiceWatcher {
  busType:DBus.BusType.Session
  watchedService:"org.gran.desktop.GranLive.Weather"
  onRegisteredChanged:if(info.online)info.run()
 }
 Cover{id:cover}
 Drive {
  anchors.fill:parent
  busy:cover.inBackground
  paused:cover.hiddenByWindow || info.focused
  saving:info.data.plug!==true
  rain:info.data.sky==="rain"
 }
 Rectangle{anchors.fill:parent;color:"#061123";opacity:info.focused ? 0.23:0;visible:opacity>0
  Behavior on opacity{NumberAnimation{duration:480;easing.type:Easing.InOutQuad}}}
}
