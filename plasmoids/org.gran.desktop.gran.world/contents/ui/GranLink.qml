import QtQuick
import org.kde.plasma.workspace.dbus as DBus
QtObject {
    id: api
    property var data: ({})
    property string endpoint: "state"
    property string error: ""
    property bool online:false
    property bool enabled:true
    property int interval:10000
    property var watcher: DBus.DBusServiceWatcher {
        busType:DBus.BusType.Session
        watchedService:"org.gran.desktop.GranLive"
        onRegisteredChanged: if(registered && api.enabled) tick.restart()
    }
    property var regionWatch: DBus.DBusServiceWatcher {
        busType:DBus.BusType.Session
        watchedService:"org.gran.desktop.GranLive.Region"
        onRegisteredChanged: if(api.enabled && api.online) tick.restart()
    }
    property var focusWatch: DBus.DBusServiceWatcher {
        busType:DBus.BusType.Session
        watchedService:"org.gran.desktop.GranLive.Focus"
    }
    readonly property bool focused: focusWatch.registered
    signal updated()
    property var timer: Timer {interval:api.interval;running:api.enabled;repeat:true;onTriggered:api.run()}
    property var delay: Timer {id:tick;interval:120;running:api.enabled;onTriggered:api.run()}
    function run(action,arg){
        let key=action||endpoint
        let p=DBus.SessionBus.asyncCall({service:"org.gran.desktop.GranLive",path:"/Gran",iface:"org.gran.desktop.GranLive",member:"Run",signature:"(ss)",arguments:[key,String(arg??"")]})
        function done(){
            if(!p.isValid){error=p.error.message;online=false;return}
            error="";online=true
            if(key==="screen")return
            const result=JSON.parse(p.value.value??p.value)
            if(endpoint==="panel"||key===endpoint){data=result;updated()}
            else tick.restart()
        }
        if(p.isFinished)done();else p.finished.connect(done)
    }
}
