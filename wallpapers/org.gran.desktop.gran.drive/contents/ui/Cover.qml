import QtQuick
import org.kde.taskmanager as Tasks
import org.kde.kwindowsystem 1.0
Item {
    id: cover
    property int blockers: 0
    property int working: 0
    readonly property bool inBackground: working>0 && !KWindowSystem.showingDesktop
    readonly property bool hiddenByWindow: blockers>0 && !KWindowSystem.showingDesktop
    Tasks.VirtualDesktopInfo {id: desktops}
    Tasks.ActivityInfo {id: activities}
    Tasks.TasksModel {
        id: windows
        virtualDesktop: desktops.currentDesktop
        activity: activities.currentActivity
        filterByVirtualDesktop: true
        filterByActivity: true
        filterMinimized: true
        filterByScreen: true
        screenGeometry: Qt.rect(cover.Screen.virtualX,cover.Screen.virtualY,cover.Screen.width,cover.Screen.height)
        groupMode: Tasks.TasksModel.GroupDisabled
    }
    Repeater {
        model: windows
        delegate: Item {
            property bool counted: false
            property bool included: false
            readonly property bool occupied: !!model.IsWindow && !model.IsMinimized && (model.IsActive || (model.Geometry.width * model.Geometry.height > cover.Screen.width * cover.Screen.height * .25))
            function updateWork(){
                if(included!==occupied){included=occupied;cover.working+=occupied?1:-1}
            }
            onOccupiedChanged:updateWork()
            readonly property bool blocks: !!(model.IsMaximized || model.IsFullScreen || (model.IsActive && /geforcenow/i.test(String(model.AppId)+" "+String(model.AppName))))
            function updateCount(){
                if(counted!==blocks){counted=blocks;cover.blockers+=blocks?1:-1}
            }
            onBlocksChanged: updateCount()
            Component.onCompleted:{updateCount();updateWork()}
            Component.onDestruction:{if(counted)cover.blockers--;if(included)cover.working--}
        }
    }
}
