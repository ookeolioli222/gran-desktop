import QtQuick
import org.kde.taskmanager as Tasks
import org.kde.kwindowsystem 1.0
Item {
    id: cover
    property int blockers: 0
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
            readonly property bool blocks: !!(model.IsMaximized || model.IsFullScreen)
            function updateCount(){
                if(counted!==blocks){counted=blocks;cover.blockers+=blocks?1:-1}
            }
            onBlocksChanged: updateCount()
            Component.onCompleted: updateCount()
            Component.onDestruction: if(counted)cover.blockers--
        }
    }
}
