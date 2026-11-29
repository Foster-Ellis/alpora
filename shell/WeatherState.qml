pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var data: ({})
    property string error: ""
    property string requestedLocation: ""
    readonly property bool active: WidgetState.loaded && WidgetState.values.weather.enabled && Quickshell.screens.length > 0
    readonly property bool busy: reader.running
    readonly property var current: data.coordinates && data.coordinates[0] === WidgetState.values.location.latitude && data.coordinates[1] === WidgetState.values.location.longitude ? data.current || null : null
    function refresh(): void {
        if (reader.running) return;
        requestedLocation = JSON.stringify(WidgetState.values.location);
        reader.running = true;
    }
    function label(code: int): string {
        if (code === 0) return "Clear";
        if (code < 3) return "Partly cloudy";
        if (code === 3) return "Cloudy";
        if (code < 50) return "Fog";
        if (code < 60) return "Drizzle";
        if (code < 70) return "Rain";
        if (code < 80 || code === 85 || code === 86) return "Snow";
        if (code < 85) return "Showers";
        return "Thunderstorm";
    }
    function day(value: string): string {
        return new Date(value + "T12:00:00").toLocaleDateString(Qt.locale("en_US"), "ddd");
    }
    onActiveChanged: if (active) refresh()
    Connections {
        target: WidgetState
        function onValuesChanged(): void { if (root.active) root.refresh(); }
    }
    Timer { interval: root.error ? 60000 : 1800000; repeat: true; running: root.active; onTriggered: root.refresh() }
    Process {
        id: reader
        command: [Session.controller, "widgets", "weather"]
        stdout: StdioCollector { onStreamFinished: {
            try { root.data = JSON.parse(text); root.error = root.data.error || ""; }
            catch (_) { root.error = "Could not read the weather"; }
        } }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.error = text.trim().replace(/^poly-shell: /, "") }
        onExited: if (root.active && root.requestedLocation !== JSON.stringify(WidgetState.values.location)) Qt.callLater(root.refresh)
    }
}
