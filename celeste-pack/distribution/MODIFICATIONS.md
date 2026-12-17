# Modifications / Changes

Date: 2026-12-17 (release preparation). Modifications made during December 2026.
Original contributions: brg-2000.

This is a modified version of the GPL-3.0 Celeste port, based on
waku-ports commit ab6a4970e87b80f33adb90730635ac0c210569e8.
Original credits and licenses are preserved.

Main changes: French localization; favorites, app matching and context
menus; fullscreen handling and launcher; calendar and local agenda;
quick controls and native Wi-Fi radio toggle; media metadata and lyrics;
theme commands and variants; release installer and native helpers.

## 36 customized files / Fichiers personnalisés

| Path | Operation relative to upstream |
|---|---|
| `modules/Celeste/Config/GlobalConfig.qml` | replace |
| `modules/Celeste/I18n/Tr.qml` | replace |
| `modules/Celeste/I18n/TrHelpers.js` | replace |
| `modules/Celeste/Services/Lyrics.qml` | replace |
| `modules/Celeste/Services/LyricsHelpers.js` | replace |
| `modules/qs/daemons/BatteryMonitorHelpers.js` | replace |
| `modules/qs/modules/bar/Bar.qml` | replace |
| `modules/qs/modules/bar/BarHelpers.js` | replace |
| `modules/qs/modules/bar/components/AppsData.js` | replace |
| `modules/qs/modules/bar/components/AppsList.qml` | replace |
| `modules/qs/modules/bar/components/PinnedApps.qml` | add |
| `modules/qs/modules/bar/popouts/AppMenu.qml` | add |
| `modules/qs/modules/bar/popouts/Content.qml` | replace |
| `modules/qs/modules/bar/popouts/PopoutState.qml` | replace |
| `modules/qs/modules/bar/popouts/Wrapper.qml` | replace |
| `modules/qs/modules/dashboard/dash/Calendar.qml` | replace |
| `modules/qs/modules/dashboard/dash/Media.qml` | replace |
| `modules/qs/modules/dashboard/media/Details.qml` | replace |
| `modules/qs/modules/dashboard/media/LyricList.qml` | replace |
| `modules/qs/modules/drawers/ContentWindow.qml` | replace |
| `modules/qs/modules/drawers/Interactions.qml` | replace |
| `modules/qs/modules/launcher/items/AppItem.qml` | replace |
| `modules/qs/modules/launcher/services/Apps.qml` | replace |
| `modules/qs/modules/launcher/services/ActionsHelpers.js` | replace |
| `modules/qs/modules/launcher/services/M3Variants.qml` | replace |
| `modules/qs/modules/launcher/services/M3VariantsHelpers.js` | replace |
| `modules/qs/modules/utilities/cards/Toggles.qml` | replace |
| `modules/qs/modules/utilities/cards/TogglesHelpers.js` | replace |
| `modules/qs/services/Agenda.qml` | add |
| `modules/qs/services/AgendaHelpers.js` | add |
| `modules/qs/services/Fullscreen.qml` | add |
| `modules/qs/services/HyprData.js` | replace |
| `modules/qs/services/HyprToplevel.qml` | replace |
| `modules/qs/services/MediaBridge.qml` | add |
| `modules/qs/services/qmldir` | replace |
| `shell.qml` | replace |
