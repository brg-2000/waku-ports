pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Celeste
import qs.compat
import "AgendaHelpers.js" as AH
Singleton {
    id: root
    property var events: []
    property string status: "Chargement de l’agenda…"
    property color markerColor: "#4285F4"
    function month(year, month) { return AH.build(events, year, month); }
    FileView {
        path: Quickshell.env("LOCALAPPDATA") + "/CelesteAgenda/agendas.json"
        printErrors: false
        onLoadFailed: root.status = "Agenda non configuré"
        onLoaded: {
            try {
                const config = JSON.parse(text());
                const agenda = config.agendas.find(a => a.enabled);
                if (!agenda || !/^https:\/\/calendar\.google\.com\//i.test(agenda.url)) { root.status = "Agenda non configuré"; return; }
                root.markerColor = agenda.color || "#4285F4";
                Requests.get(agenda.url, (body, meta) => {
                    if (!body.includes("BEGIN:VCALENDAR")) { root.status = "Calendrier invalide"; return; }
                    root.events = AH.parse(body);
                    root.status = "Agenda chargé";
                    console.log("AGENDA 6B | Entrees : " + root.events.length);
                }, () => { root.status = "Connexion impossible"; }, {});
            } catch (e) { root.status = "Configuration invalide"; }
        }
    }
}
