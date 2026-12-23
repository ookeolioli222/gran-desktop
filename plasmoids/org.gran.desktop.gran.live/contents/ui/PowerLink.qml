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
        watchedService:"org.gran.desktop.GranControl"
        onRegisteredChanged: if(registered && api.enabled) tick.restart()
    }
    property var powerWatch: DBus.DBusServiceWatcher {
        busType:DBus.BusType.Session
        watchedService:"org.gran.desktop.GranControl.PowerUpdate"
        onRegisteredChanged: if(api.enabled)tick.restart()
    }
    signal updated()
    property var timer: Timer {interval:api.interval;running:api.enabled && api.endpoint!=="energy";repeat:true;onTriggered:api.run()}
    property var delay: Timer {id:tick;interval:40;onTriggered:if(api.enabled)api.run()}
    onEnabledChanged:if(enabled)tick.restart()
    Component.onCompleted:if(enabled)tick.restart()
    function run(action,arg){
        let key=action||endpoint
        let p=DBus.SessionBus.asyncCall({service:"org.gran.desktop.GranControl",path:"/Gran",iface:"org.gran.desktop.GranControl",member:"Run",signature:"(ss)",arguments:[key,String(arg??"")]})
        function done(){
            if(!p.isValid){error=p.error.message;online=false;return}
            error="";online=true
            const result=JSON.parse(p.value.value??p.value)
            data=result;updated()
        }
        if(p.isFinished)done();else p.finished.connect(done)
    }
}
