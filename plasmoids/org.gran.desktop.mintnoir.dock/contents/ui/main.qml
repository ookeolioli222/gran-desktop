/* Zmierzch Dock — animowany dock w spokojnych barwach zmierzchu (dawniej Aurora / Mint Noir).
   - ikony powiększają się pod kursorem (jak w macOS), bez przesuwania sąsiadów,
   - ikona podskakuje przy uruchamianiu i gdy okno prosi o uwagę,
   - lawendowa pigułka sprężyście przeskakuje do aktywnego okna,
   - kropki pokazują liczbę otwartych okien (maks. 3),
   - okna minimalizują się do swojej ikony (efekt „magiczna lampa”),
   - na końcu jest kosz.
   Lewy klik: przełącz/zminimalizuj, środkowy: nowe okno, prawy: menu. */
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtCore
import Qt.labs.folderlistmodel
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras
import org.kde.taskmanager as TaskManager
import org.kde.plasma.private.taskmanager as TaskManagerApplet

PlasmoidItem {
    GranLanguage { id:granLang }
    id: dock

    readonly property color accent: "#8ADFFF"
    readonly property color warn: "#E9C77B"

    // Geometria: stałe sloty, ikona rośnie w miejscu, od dolnej krawędzi.
    readonly property real maxZoom: 1.22
    readonly property int iconSize: Math.max(16, Math.round((height - 14) / maxZoom))
    readonly property int slot: Math.ceil(iconSize * 1.35)
    readonly property real spread: slot * 0.76
    readonly property int iconBottom: height - 12
    readonly property int dotY: height - 8
    readonly property int sidePad: 10

    property real pointerX: -1          // pozycja kursora w układzie `row`; -1 = poza dockiem
    property Item activeItem: null
    property real pillCenter: 0

    signal publishGeometry()

    preferredRepresentation: fullRepresentation
    Plasmoid.constraintHints: Plasmoid.CanFillArea
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    // Szerokość panelu nadąża płynnie za liczbą ikon.
    property real shownWidth: row.width
    Behavior on shownWidth { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    Layout.fillHeight: true
    Layout.minimumWidth: shownWidth
    Layout.preferredWidth: shownWidth
    Layout.maximumWidth: shownWidth

    onWidthChanged: publishGeometry()
    onActiveItemChanged: updatePill()

    function updatePill(): void {
        if (activeItem) {
            pillCenter = list.x + activeItem.x + activeItem.width / 2;
        }
    }

    function zoomFor(centerX: real): real {
        if (pointerX < 0) {
            return 1;
        }
        const d = centerX - pointerX;
        return 1 + (maxZoom - 1) * Math.exp(-(d * d) / (2 * spread * spread));
    }

    function windowsWord(n: int): string {
        if (n === 1) {
            return granLang.t("okno");
        }
        const t = n % 10, h = n % 100;
        return (t >= 2 && t <= 4 && (h < 12 || h > 14)) ? granLang.t("okna") : granLang.t("okien");
    }

    // ---- Model zadań (jak w systemowym pasku zadań, tryb samych ikon) ----

    TaskManager.VirtualDesktopInfo { id: virtualDesktopInfo }
    TaskManager.ActivityInfo { id: activityInfo }
    TaskManagerApplet.Backend { id: backend }

    TaskManager.TasksModel {
        id: tasksModel

        virtualDesktop: virtualDesktopInfo.currentDesktop
        screenGeometry: Plasmoid.containment.screenGeometry
        activity: activityInfo.currentActivity

        filterByVirtualDesktop: true
        filterByActivity: true
        filterByScreen: false

        groupMode: TaskManager.TasksModel.GroupApplications
        groupInline: false
        sortMode: TaskManager.TasksModel.SortManual
        separateLaunchers: true
        launchInPlace: true
        hideActivatedLaunchers: true

        // Listę przypiętych zmienia tylko menu docka. Jeśli model sam zgubi
        // launcher (np. przy starcie aplikacji), przywracamy listę z konfiguracji.
        onLauncherListChanged: {
            if (dock.editingLaunchers) {
                Plasmoid.configuration.launchers = launcherList;
            } else {
                launcherRestore.restart();
            }
        }

        Component.onCompleted: {
            launcherList = Plasmoid.configuration.launchers;
            list.model = tasksModel; // widok podpinamy dopiero po wczytaniu listy
        }
    }

    property bool editingLaunchers: false

    function sameList(a, b) {
        return JSON.stringify(Array.from(a || [])) === JSON.stringify(Array.from(b || []));
    }

    function editLaunchers(change) {
        editingLaunchers = true;
        change();
        editingLaunchers = false;
        Plasmoid.configuration.launchers = tasksModel.launcherList;
    }

    Timer {
        id: launcherRestore
        interval: 1500
        onTriggered: {
            if (!dock.sameList(Plasmoid.configuration.launchers, tasksModel.launcherList)) {
                tasksModel.launcherList = Plasmoid.configuration.launchers;
            }
        }
    }

    Connections {
        target: Plasmoid.configuration
        function onLaunchersChanged(): void {
            if (!dock.sameList(Plasmoid.configuration.launchers, tasksModel.launcherList)) {
                tasksModel.launcherList = Plasmoid.configuration.launchers;
            }
        }
    }

    Connections {
        target: Plasmoid.containment
        function onScreenGeometryChanged(): void { dock.publishGeometry(); }
    }

    FolderListModel {
        id: trashFiles
        folder: StandardPaths.writableLocation(StandardPaths.GenericDataLocation) + "/Trash/files"
        showHidden: true
        showDirs: true
        showDotAndDotDot: false
    }

    function activateTask(item: Item, row: int): void {
        const R = TaskManager.AbstractTasksModel;
        const mi = tasksModel.makeModelIndex(row);

        if (tasksModel.data(mi, R.IsLauncher)) {
            item.launched();
            tasksModel.requestActivate(mi);
            return;
        }
        if (tasksModel.data(mi, R.IsStartup)) {
            return;
        }
        if (tasksModel.data(mi, R.IsGroupParent)) {
            // Kilka okien jednej aplikacji: najpierw ostatnio używane, potem po kolei.
            const n = tasksModel.rowCount(mi);
            const kids = [];
            let top = null, best = -1, current = -1;
            for (let i = 0; i < n; ++i) {
                const c = tasksModel.makeModelIndex(row, i);
                kids.push(c);
                const s = tasksModel.data(c, R.StackingOrder);
                if (s > best) {
                    best = s;
                    top = c;
                }
                if (tasksModel.data(c, R.IsActive)) {
                    current = i;
                }
            }
            if (n > 0) {
                tasksModel.requestActivate(current < 0 ? top : kids[(current + 1) % n]);
            }
            return;
        }
        if (tasksModel.data(mi, R.IsMinimized)) {
            tasksModel.requestToggleMinimized(mi);
            tasksModel.requestActivate(mi);
        } else if (tasksModel.data(mi, R.IsActive)) {
            tasksModel.requestToggleMinimized(mi);
        } else {
            tasksModel.requestActivate(mi);
        }
    }

    function showMenu(item: Item, row: int): void {
        const R = TaskManager.AbstractTasksModel;
        const mi = tasksModel.makeModelIndex(row);
        const menu = menuComponent.createObject(item, {
            modelIndex: mi,
            visualParent: item,
            isLauncher: !!tasksModel.data(mi, R.IsLauncher),
            isWindow: !!tasksModel.data(mi, R.IsWindow),
            pinned: !!(tasksModel.data(mi, R.IsLauncher) || tasksModel.data(mi, R.HasLauncher)),
            launcherUrl: String(tasksModel.data(mi, R.LauncherUrl) || ""),
            launcherUrlPlain: String(tasksModel.data(mi, R.LauncherUrlWithoutIcon) || "")
        });
        menu.openRelative();
    }

    // Skróty Meta+1…9 z Plazmy.
    function activateTaskAtIndex(index: int): void {
        const item = list.itemAtIndex(index);
        if (item) {
            activateTask(item, index);
        }
    }

    function newInstanceForTaskAtIndex(index: int): void {
        tasksModel.requestNewInstance(tasksModel.makeModelIndex(index));
    }

    // ---- Wspólny wygląd ikony: powiększenie, podskok, poświata ----

    component Bubble: Item {
        id: bubble

        property var source
        property real zoom: 1
        property real maxZoom: 1.22
        property real baseSize: 40
        property real bottomY: 0
        property real lift: 0
        property real glow: 0
        property color glowColor: "#8ADFFF"
        property bool pressed: false
        property real squash: pressed ? 0.9 : 1
        Behavior on squash { NumberAnimation { duration: 90 } }

        // Ikona jest rysowana w największym rozmiarze i zmniejszana,
        // więc pozostaje ostra przy powiększeniu.
        width: baseSize * maxZoom
        height: width
        y: bottomY - height

        Kirigami.Icon {
            anchors.fill: parent
            source: bubble.source
            roundToIconSize: false
            smooth: true
            layer.enabled: bubble.glow > 0.015 || bubble.pressed
            layer.smooth: true
            layer.effect: MultiEffect {
                autoPaddingEnabled: true
                shadowEnabled: true
                shadowColor: bubble.glowColor
                shadowOpacity: bubble.glow
                shadowBlur: 0.65
                blurMax: 12
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
                brightness: bubble.pressed ? -0.18 : 0
            }
        }

        transform: [
            Scale {
                origin.x: bubble.width / 2
                origin.y: bubble.height
                xScale: bubble.zoom * bubble.squash / bubble.maxZoom
                yScale: bubble.zoom * bubble.squash / bubble.maxZoom
            },
            Translate { y: -bubble.lift }
        ]
    }

    component Ripple: Rectangle {
        id: ring
        property real centerY: 0
        function play(): void { anim.restart(); }
        width: 40
        height: width
        radius: width / 2
        x: (parent.width - width) / 2
        y: centerY - height / 2
        color: "transparent"
        border.color: "#8ADFFF"
        border.width: 2
        opacity: 0
        scale: 0.6
        ParallelAnimation {
            id: anim
            NumberAnimation { target: ring; property: "scale"; from: 0.6; to: 1.5; duration: 480; easing.type: Easing.OutCubic }
            NumberAnimation { target: ring; property: "opacity"; from: 0.85; to: 0; duration: 480; easing.type: Easing.OutCubic }
        }
    }

    Component {
        id: menuComponent

        PlasmaExtras.Menu {
            id: menu

            property var modelIndex
            property bool isLauncher: false
            property bool isWindow: false
            property bool pinned: false
            property string launcherUrl: ""
            property string launcherUrlPlain: ""

            placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup

            onStatusChanged: {
                if (status === PlasmaExtras.Menu.Closed) {
                    menu.destroy();
                }
            }

            PlasmaExtras.MenuItem {
                text: menu.isLauncher ? granLang.t("Uruchom") : granLang.t("Nowe okno")
                icon: "list-add"
                onClicked: tasksModel.requestNewInstance(menu.modelIndex)
            }
            PlasmaExtras.MenuItem {
                text: menu.pinned ? granLang.t("Odepnij od docka") : granLang.t("Przypnij do docka")
                icon: menu.pinned ? "window-unpin" : "window-pin"
                enabled: menu.pinned ? menu.launcherUrlPlain !== "" : menu.launcherUrl !== ""
                onClicked: {
                    const pinned = menu.pinned, plain = menu.launcherUrlPlain, full = menu.launcherUrl;
                    dock.editLaunchers(() => {
                        if (pinned) {
                            tasksModel.requestRemoveLauncher(plain);
                        } else {
                            tasksModel.requestAddLauncher(full);
                        }
                    });
                }
            }
            PlasmaExtras.MenuItem {
                separator: true
                visible: menu.isWindow
            }
            PlasmaExtras.MenuItem {
                text: granLang.t("Zamknij")
                icon: "window-close"
                visible: menu.isWindow
                onClicked: tasksModel.requestClose(menu.modelIndex)
            }
        }
    }

    // ---- Zawartość docka ----

    Item {
        id: row

        anchors.horizontalCenter: parent.horizontalCenter
        width: dock.sidePad * 2 + list.width + 13 + trash.width
        height: dock.height

        HoverHandler {
            id: hover
            onPointChanged: dock.pointerX = hovered ? point.position.x : -1
            onHoveredChanged: {
                if (!hovered) {
                    dock.pointerX = -1;
                }
            }
        }

        ListView {
            id: list

            x: dock.sidePad
            width: contentWidth
            height: parent.height
            orientation: ListView.Horizontal
            interactive: false
            cacheBuffer: 10000
            delegate: taskDelegate

            add: Transition {
                NumberAnimation { property: "grow"; from: 0; to: 1; duration: 205; easing.type: Easing.OutCubic }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 240 }
            }
            remove: Transition {
                NumberAnimation { property: "grow"; to: 0; duration: 220; easing.type: Easing.InCubic }
                NumberAnimation { property: "opacity"; to: 0; duration: 180 }
            }
            displaced: Transition {
                NumberAnimation { properties: "x"; duration: 280; easing.type: Easing.OutCubic }
            }
        }

        // Pigułka aktywnego okna — przeskakuje sprężyście między ikonami.
        Rectangle {
            id: pill
            width: Math.round(dock.iconSize*.66)
            height: 3
            radius: 2.5
            y: dock.dotY - 0.5
            x: dock.pillCenter - width / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#4DBEFF" }
                GradientStop { position: 0.5; color: "#DDF7FF" }
                GradientStop { position: 1; color: "#4DBEFF" }
            }
            opacity: dock.activeItem ? 1 : 0
            Behavior on x { NumberAnimation {duration:185; easing.type:Easing.OutCubic} }
            Behavior on opacity { NumberAnimation { duration: 220 } }

        }

        Rectangle {
            id: separator
            x: list.x + list.width + 6
            width: 1
            height: dock.iconSize * 0.74
            y: dock.iconBottom - dock.iconSize / 2 - height / 2
            color: "#FFFFFF"
            opacity: 0.26
        }

        PlasmaCore.ToolTipArea {
            id: trash

            readonly property bool full: trashFiles.count > 0
            readonly property real zoom: dock.zoomFor(x + width / 2)

            x: separator.x + separator.width + 6
            width: dock.slot
            height: dock.height
            mainText: granLang.t("Kosz")
            subText: full ? granLang.t("Elementy w koszu: ") + trashFiles.count : granLang.t("Kosz jest pusty")
            location: Plasmoid.location

            property real shownZoom: zoom
            Behavior on shownZoom { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            Ripple {
                id: trashRipple
                width: dock.iconSize
                centerY: dock.iconBottom - dock.iconSize / 2
            }

            Bubble {
                x: (parent.width - width) / 2
                source: trash.full ? "user-trash-full" : "user-trash"
                zoom: trash.shownZoom
                maxZoom: dock.maxZoom
                baseSize: dock.iconSize
                bottomY: dock.iconBottom
                glow: Math.min(1, (trash.shownZoom - 1) / (dock.maxZoom - 1) * 0.45)
                pressed: trashTap.pressed
            }

            TapHandler {
                id: trashTap
                acceptedButtons: Qt.LeftButton
                onTapped: {
                    trashRipple.play();
                    Qt.openUrlExternally("trash:/");
                }
            }
        }
    }

    // ---- Delegat jednej aplikacji ----

    Component {
        id: taskDelegate

        PlasmaCore.ToolTipArea {
            id: task

            property real grow: 1
            property real jump: 0
            property bool clickLaunch: false

            readonly property bool isLauncher: model.IsLauncher === true
            readonly property bool isStartup: model.IsStartup === true
            readonly property bool isWindow: model.IsWindow === true
            readonly property bool isActive: model.IsActive === true && isWindow
            readonly property bool attention: model.IsDemandingAttention === true
            readonly property int windows: isWindow ? Math.max(1, model.ChildCount || 0) : 0
            readonly property bool bouncing: isStartup || clickLaunch || attention

            readonly property real zoom: dock.zoomFor(list.x + x + width / 2)
            property real shownZoom: zoom
            Behavior on shownZoom { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            // Ile miejsca zostaje nad powiększoną ikoną — od tego zależy wysokość podskoku.
            readonly property real headroom: dock.iconBottom - dock.iconSize * shownZoom

            signal launched()
            onLaunched: {
                clickLaunch = true;
                launchTimer.restart();
                ripple.play();
            }

            width: dock.slot * grow
            height: dock.height

            mainText: model.AppName || model.display || ""
            subText: isLauncher ? "" : (windows > 1 ? windows + " " + dock.windowsWord(windows) : (model.display || ""))
            location: Plasmoid.location
            active: !tap.pressed

            onIsActiveChanged: syncActive()
            onXChanged: {
                if (isActive) {
                    dock.updatePill();
                }
                geoTimer.restart();
            }
            onWidthChanged: {
                if (isActive) {
                    dock.updatePill();
                }
            }
            onIsWindowChanged: geoTimer.restart()
            Component.onCompleted: {
                syncActive();
                geoTimer.restart();
            }
            Component.onDestruction: {
                if (dock.activeItem === task) {
                    dock.activeItem = null;
                }
            }

            function syncActive(): void {
                if (isActive) {
                    dock.activeItem = task;
                    dock.updatePill();
                } else if (dock.activeItem === task) {
                    dock.activeItem = null;
                }
            }

            // Pozycja ikony na ekranie dla efektu „magiczna lampa” przy minimalizacji.
            function publish(): void {
                if (isWindow && index >= 0) {
                    tasksModel.requestPublishDelegateGeometry(tasksModel.makeModelIndex(index),
                        backend.globalRect(task), task);
                }
            }
            Timer { id: geoTimer; interval: 350; onTriggered: task.publish() }
            Connections {
                target: dock
                function onPublishGeometry(): void { geoTimer.restart(); }
            }

            Timer { id: launchTimer; interval: 1900; onTriggered: task.clickLaunch = false }

            SequentialAnimation {
                running: task.bouncing
                loops: Animation.Infinite
                alwaysRunToEnd: true
                NumberAnimation {
                    target: task; property: "jump"
                    to: task.attention ? 7 : Math.max(6, Math.min(14, task.headroom + 6))
                    duration: 230; easing.type: Easing.OutQuad
                }
                NumberAnimation { target: task; property: "jump"; to: 0; duration: 255; easing.type: Easing.OutCubic }
                PauseAnimation { duration: task.attention ? 650 : 60 }
            }

            Rectangle {
                anchors.horizontalCenter:parent.horizontalCenter
                y:dock.iconBottom-dock.iconSize-3
                width:dock.iconSize+6; height:width; radius:13
                gradient:Gradient{
                    GradientStop{position:0;color:"#474da7fa"}
                    GradientStop{position:1;color:"#194da7fa"}
                }
                border.color:"#818adfff"
                opacity:task.isActive ? 1 : Math.min(.38,(task.shownZoom-1)*1.8)
                Behavior on opacity { NumberAnimation { duration:130 } }
            }
            Ripple {
                id: ripple
                width: dock.iconSize
                centerY: dock.iconBottom - dock.iconSize / 2
            }

            Bubble {
                x: (parent.width - width) / 2
                source: model.decoration
                zoom: task.shownZoom
                maxZoom: dock.maxZoom
                baseSize: dock.iconSize
                bottomY: dock.iconBottom
                lift: task.jump
                glowColor: task.attention ? dock.warn : dock.accent
                glow: Math.min(1, (task.shownZoom - 1) / (dock.maxZoom - 1) * 0.45 + (task.attention ? 0.5 : 0))
                pressed: tap.pressed
                opacity: task.isStartup ? 0.75 : 1
            }

            // Kropki otwartych okien (dla aktywnej aplikacji zastępuje je pigułka).
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                y: dock.dotY
                spacing: 3
                opacity: task.isActive ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Repeater {
                    model: Math.min(3, task.windows)
                    Rectangle {
                        width: 4
                        height: 4
                        radius: 2
                        color: task.attention ? dock.warn : dock.accent
                        opacity: 0.86
                    }
                }
            }

            TapHandler {
                id: tap
                acceptedButtons: Qt.LeftButton
                onTapped: {
                    if (!task.isLauncher) {
                        ripple.play();
                    }
                    dock.activateTask(task, index);
                }
            }
            TapHandler {
                acceptedButtons: Qt.MiddleButton
                onTapped: {
                    task.launched();
                    tasksModel.requestNewInstance(tasksModel.makeModelIndex(index));
                }
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onPressedChanged: {
                    if (pressed) {
                        dock.showMenu(task, index);
                    }
                }
            }
        }
    }
}
