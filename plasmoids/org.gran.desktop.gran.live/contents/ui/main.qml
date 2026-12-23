import QtQuick
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
PlasmoidItem {
 id:root
 Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
 preferredRepresentation:fullRepresentation
 fullRepresentation:Desk {
    Layout.minimumWidth:348;Layout.minimumHeight:552
    Layout.preferredWidth:528;Layout.preferredHeight:832
 }
}
