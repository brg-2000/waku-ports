pragma ComponentBehavior: Bound
import QtQuick
import Celeste.Config
import qs.components
import qs.services
import qs.modules.launcher.services

Column {
    id: root
    required property PopoutState popouts
    readonly property var target: popouts.appMenuData
    spacing: Tokens.spacing.small
    width: 260
    StyledText {
        width: root.width
        text: root.target ? root.target.name : ""
        elide: Text.ElideRight
        font: Tokens.font.body.medium
    }
    Repeater {
        model: root.target ? (root.target.entry ? (root.target.group ? ["Afficher la fenêtre", "Nouvelle fenêtre", root.target.pinned ? "Désépingler" : "Épingler"] : ["Ouvrir", "Désépingler"]) : ["Afficher la fenêtre"]) : []
        delegate: StyledRect {
            required property string modelData
            width: root.width
            height: 38
            radius: Tokens.rounding.small
            StyledText { anchors.centerIn: parent; text: parent.modelData }
            StateLayer {
                onClicked: {
                    const t = root.target;
                    const action = parent.modelData;
                    root.popouts.hasCurrent = false;
                    if (!t) return;
                    if (action === "Épingler" || action === "Désépingler") Apps.toggleFavourite(String(t.entry.id));
                    else if (action === "Nouvelle fenêtre") Apps.launchNew(t.entry);
                    else if (t.group) Hypr.clickGroup(t.group);
                    else if (t.entry) Apps.launch(t.entry);
                }
            }
        }
    }
}
