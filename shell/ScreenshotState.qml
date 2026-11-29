pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Foster 2026-11-05: state for the GNOME-style screenshot picker (ScreenshotPicker.qml).
// Print and the quick settings screenshot button open it; a mode runs ~/.config/hypr/screenshot.sh <mode>.
// Keys: 1 Screen, 2 Window, 3 Selection. Screen with one monitor captures it at once. With several, every
// monitor shows its number (left to right); the current one starts selected and the others are greyed out;
// a number key captures that monitor, a click chooses one and Enter captures the chosen one.
Singleton {
    id: root
    property bool opened: false
    property string screenName: ""      // the monitor the picker card opened on
    property bool choosingScreen: false
    property string targetScreen: ""    // the monitor Enter / Capture will take
    property var pendingArgs: []
    readonly property var modes: [
        {id: "screen", title: "Screen", hint: "Whole monitor", symbol: "monitor"},
        {id: "window", title: "Window", hint: "Click a window", symbol: "window"},
        {id: "region", title: "Selection", hint: "Drag a box", symbol: "screenshot"}
    ]
    // Monitor numbers follow the physical layout: left to right, then top to bottom.
    readonly property var orderedScreens: Quickshell.screens.slice()
        .sort((a, b) => a.x - b.x || a.y - b.y).map(s => s.name)

    function screenNumber(name: string): int { return orderedScreens.indexOf(name) + 1; }

    function open(): void {
        const monitor = Hyprland.focusedMonitor;
        screenName = monitor ? monitor.name : (Quickshell.screens.length ? Quickshell.screens[0].name : "");
        choosingScreen = false;
        targetScreen = screenName;
        opened = true;
    }
    function close(): void {
        opened = false;
        choosingScreen = false;
    }
    function toggle(): void {
        if (opened) close();
        else open();
    }
    function back(): void { choosingScreen = false; }
    function chooseScreen(name: string): void {
        if (choosingScreen && orderedScreens.includes(name)) targetScreen = name;
    }
    function capture(mode: string): void {
        if (!modes.some(m => m.id === mode)) return;
        if (mode !== "screen") {
            run([mode]);
        } else if (orderedScreens.length <= 1) {
            run(["screen", screenName]);
        } else {
            targetScreen = screenName;
            choosingScreen = true;
        }
    }
    function captureScreen(name: string): void {
        if (orderedScreens.includes(name)) run(["screen", name]);
    }
    function captureNumber(number: int): void {
        if (number >= 1 && number <= orderedScreens.length) captureScreen(orderedScreens[number - 1]);
    }
    function captureTarget(): void { captureScreen(targetScreen); }
    function run(args: var): void {
        pendingArgs = args;
        close();
        // Let the picker fade out first so it is not in the picture.
        captureDelay.restart();
    }

    Timer {
        id: captureDelay
        interval: 220
        onTriggered: Quickshell.execDetached(["bash", Quickshell.env("HOME") + "/.config/hypr/screenshot.sh"].concat(root.pendingArgs))
    }
}
