pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Widgets
import Celeste.Config
import qs.components
import qs.services
import qs.modules.launcher.services

Column {
    id: root
    spacing: Tokens.spacing.extraSmall
    readonly property var favourites: {
        const result = [];
        const patterns = GlobalConfig.launcher.favouriteApps;
        const apps = Apps.list;
        for (let i = 0; i < patterns.length; i++) {
            let regex;
            try { regex = new RegExp(patterns[i]); } catch (e) { continue; }
            for (let j = 0; j < apps.length; j++) {
                const entry = apps[j].entry;
                if (entry && regex.test(entry.id) && result.indexOf(entry) === -1)
                    result.push(entry);
            }
        }
        return result;
    }
    Repeater {
        model: root.favourites
        delegate: Item {
            id: tile
            required property var modelData
            width: Tokens.sizes.bar.innerWidth
            height: width
            StyledRect {
                anchors.fill: parent
                radius: Tokens.rounding.full
                color: mouse.containsMouse ? Colours.palette.m3surfaceContainerHigh : "transparent"
            }
            IconImage {
                anchors.centerIn: parent
                implicitSize: Math.round(tile.width * 0.6)
                source: Quickshell.iconPath(tile.modelData.icon, "image-missing")
                asynchronous: true
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Apps.launch(tile.modelData)
            }
        }
    }
}

