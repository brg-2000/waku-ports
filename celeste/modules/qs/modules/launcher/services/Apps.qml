pragma Singleton

import Quickshell
import Celeste.Config
import Celeste.Models
import qs.utils
import waku.services as S
import "AppsHelpers.js" as AppsHelpers

Searcher {
    id: root

    function toggleFavourite(entryId: string): void {
        if (!entryId)
            return;
        const patterns = GlobalConfig.launcher.favouriteApps;
        const next = [];
        const exact = "^" + entryId.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "$";
        let found = false;
        for (let i = 0; i < patterns.length; i++) {
            const pattern = patterns[i];
            let matches = false;
            try { matches = new RegExp(pattern).test(entryId); } catch (e) {}
            if (matches) {
                found = true;
                if (pattern !== exact)
                    next.push("^(?!" + exact + ")[\\s\\S]*?(?:" + pattern + ")");
            } else {
                next.push(pattern);
            }
        }
        if (!found)
            next.push(exact);
        GlobalConfig.launcher.favouriteApps = next;
        GlobalConfig.save();
    }

    function launch(entry: var): void {
        const uri = AppsHelpers.settingsUri(entry);
        if (uri !== "") {
            S.Shell.open(uri);
            return;
        }
        AppsHelpers.launch(appDb, entry);
    }

    // Port: Shift+Enter. A new window even when the app runs (Enter raises the running one).
    // executeNew is a waku extension of DesktopEntry; plain Quickshell falls back to execute.
    function launchNew(entry: DesktopEntry): void {
        AppsHelpers.launchNew(appDb, entry);
    }

    // Port: Ctrl+Shift+Enter. Runs the "admin" action of the entry (UAC prompt). False when the
    // entry has none (Store apps without an execution alias).
    function launchAdmin(entry: DesktopEntry): bool {
        return AppsHelpers.launchAdmin(appDb, entry);
    }

    function search(search: string): var {
        return AppsHelpers.search(root, search, GlobalConfig.launcher.specialPrefix);
    }

    function selector(item: var): string {
        return AppsHelpers.selector(keys, item);
    }

    list: appDb.apps
    useFuzzy: GlobalConfig.launcher.useFuzzy.apps

    AppDb {
        id: appDb

        path: `${Paths.state}/apps.sqlite`
        favouriteApps: GlobalConfig.launcher.favouriteApps
        entries: AppsHelpers.visibleEntries(DesktopEntries.applications, GlobalConfig.launcher.hiddenApps, Strings)
    }
}
