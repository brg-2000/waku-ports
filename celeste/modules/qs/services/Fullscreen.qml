pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool active: false
    property bool ready: false

    Process {
        id: detector

        running: true

        command: [
            Quickshell.shellDir
            + "/tools/fullscreen/CelesteFullscreen.exe"
        ]

        stdout: SplitParser {
            splitMarker: "\n"

            onRead: data => {
                const state = data.trim();

                if (state !== "NORMAL" &&
                    state !== "FULLSCREEN")
                    return;

                root.active = state === "FULLSCREEN";
                root.ready = true;

                console.info(
                    "CELESTE_FULLSCREEN | " + state
                );
            }
        }

        onExited: exitCode => {
            root.active = false;
            root.ready = false;

            console.warn(
                "CELESTE_FULLSCREEN | EXIT | " + exitCode
            );
        }
    }
}