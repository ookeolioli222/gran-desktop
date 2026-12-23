import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
PlasmoidItem {
 Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
 preferredRepresentation:fullRepresentation
 fullRepresentation: World {
    Layout.minimumWidth:348;Layout.minimumHeight:108
    Layout.preferredWidth:528;Layout.preferredHeight:176
 }
}
