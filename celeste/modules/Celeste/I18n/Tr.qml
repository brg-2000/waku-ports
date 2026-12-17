pragma Singleton

import QtQuick
import "TrHelpers.js" as TrHelpers

QtObject {
    id: root
    final property bool __trsChanged: false
    readonly final property var supportedLanguages: ["en", "fr"]
    readonly final property var locale: Qt.locale()
    readonly final property bool french: locale.name.toLowerCase().indexOf("fr") === 0
    readonly final property string language: french ? "fr" : "en"

    function formatDateTime(date: date, fmt: var): string {
        return date.toLocaleString(locale, fmt);
    }
    function _subst(text: string, args: var): string {
        return TrHelpers.substitute(text, args);
    }
    function _plural(text: string, plural: string, n: int): string {
        return tr((french ? (n === 0 || n === 1) : n === 1) ? text : plural).replace("%n", String(n));
    }
    function tr(text: string): string {
        return TrHelpers.translate(text, french);
    }
    function trCtx(text: string, context: string): string {
        return tr(text);
    }
    function trN(text: string, plural: string, n: int): string {
        return _plural(text, plural, n);
    }
    function trCtxN(text: string, plural: string, n: int, context: string): string {
        return _plural(text, plural, n);
    }
    function trMarked(text: string): string {
        return tr(text);
    }
    function mark(text: string, args: var): string {
        return _subst(tr(text), args);
    }
    function markCtx(text: string, context: string, args: var): string {
        return _subst(trCtx(text, context), args);
    }
    function markN(text: string, plural: string, n: int, args: var): string {
        return _subst(_plural(text, plural, n), args);
    }
    function markCtxN(text: string, plural: string, n: int, context: string, args: var): string {
        return _subst(_plural(text, plural, n), args);
    }
}
