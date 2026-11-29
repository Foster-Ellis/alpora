//@ pragma AppId poly-shell-settings
//@ pragma Env QSG_RENDER_LOOP=threaded
//@ pragma Env QSG_USE_SIMPLE_ANIMATION_DRIVER=1
//@ pragma UseQApplication
pragma ComponentBehavior: Bound
import QtQuick
import "theme" as PolyTheme
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

ShellRoot {
    id: root
    property bool confirmClose: false
    property string page: "overview"
    property string statusMessage: ""
    property var monitors: []
    property string wallpaperPath: Quickshell.env("POLY_SHELL_ASSETS") + "/wallpapers/alpine-dawn.png"
    readonly property url wallpaperUrl: "file://" + encodeURI(wallpaperPath).replace(/#/g, "%23").replace(/\?/g, "%3F")
    readonly property var navigation: [
        {group: "GENERAL", key: "overview", title: "Overview", icon: "home", words: "home main mode theme"},
        {group: "", key: "wifi", title: "Wi-Fi", icon: "wifi", words: "internet network wifi"},
        {group: "", key: "bluetooth", title: "Bluetooth", icon: "bluetooth", words: "bluetooth headphones"},
        {group: "DESKTOP", key: "monitors", title: "Monitors", icon: "monitor", words: "screen display resolution scale brightness"},
        {group: "", key: "wallpaper", title: "Themes and wallpapers", icon: "wallpaper", words: "background picture palette theme colors"},
        {group: "", key: "appearance", title: "Appearance", icon: "palette", words: "theme rounding corners transparency blur"},
        {group: "", key: "widgets", title: "Widgets", icon: "devices", words: "clock weather music position desktop robot facet character companion"},
        {group: "", key: "panel", title: "Panel and menu", icon: "panel", words: "bar"},
        {group: "SYSTEM", key: "sound", title: "Sound", icon: "volume", words: "microphone volume speakers audio"},
        {group: "", key: "power", title: "Power", icon: "battery", words: "battery energy"},
        {group: "", key: "notifications", title: "Notifications", icon: "bell", words: "do not disturb"},
        {group: "", key: "input", title: "Keyboard shortcuts", icon: "mouse", words: "keyboard combinations keybinds shortcuts hotkeys input"}
    ]
    readonly property string pageTitle: page === "modes" ? "Operating mode" : page === "devices" ? "Devices" : (navigation.find(n => n.key === page) || {}).title || "Settings"
    function navigate(next: string): void { if (root.page === "input" && next !== "input" && ShortcutsState.editingForm) {root.statusMessage="Finish editing the shortcut with “Done” or “Cancel editing”";return;} root.statusMessage=""; root.page = next; search.text = ""; root.statusMessage = ""; }
    function close(): void {
        if (AppearanceState.busy || ThemeState.busy || WidgetState.busy || ShortcutsState.busy || wallpaperWriter.running) return;
        if (AppearanceState.dirty || ThemeState.dirty || WidgetState.dirty || ShortcutsState.dirty || ShortcutsState.editingForm) root.confirmClose = true;
        else Qt.quit();
    }
    function show(): void {
        settingsWindow.visible = true;
        settingsWindow.minimized = false;
        Hyprland.dispatch(Hyprland.usingLua ? 'hl.dsp.focus({ window = "class:^poly-shell-settings$" })' : 'focuswindow class:^poly-shell-settings$');
    }
    // Header drag moves the window like a title bar. A DragHandler starts the move
    // only past the drag threshold, so plain clicks are never turned into a
    // compositor grab. A maximized or fullscreen window stays where it is.
    function moveWindow(): void {
        if (settingsWindow.maximized || settingsWindow.fullscreen) return;
        settingsWindow.startSystemMove();
    }
    function setWallpaper(path: string): void {
        if (wallpaperWriter.running) return;
        root.statusMessage = "Applying wallpaper…";
        wallpaperWriter.command = [Session.controller, "wallpaper", path];
        wallpaperWriter.running = true;
    }
    IpcHandler {
        target: "settings-app"
        function raiseWindow(): void { root.show(); }
        function close(): void { root.close(); }
        function navigate(page: string): void { if (root.navigation.some(n => n.key === page) || ["modes", "devices"].includes(page)) root.navigate(page); }
        function status(): string { return JSON.stringify({page: root.page, monitors: root.monitors.length, message: root.statusMessage}); }
    }
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/poly-shell/wallpaper.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { const saved = JSON.parse(text()); if (typeof saved.image === "string") root.wallpaperPath = saved.image; } catch (_) {} }
    }
    Process {
        id: monitorReader
        command: ["hyprctl", "-j", "monitors"]
        stdout: StdioCollector { onStreamFinished: { try { root.monitors = JSON.parse(text); } catch (_) { root.statusMessage = "Couldn't read the monitor list"; } } }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event): void { if (["monitoradded", "monitoraddedv2", "monitorremoved", "configreloaded"].includes(event.name)) monitorRefresh.restart(); }
    }
    Timer { id: monitorRefresh; interval: 150; onTriggered: if (!monitorReader.running) monitorReader.running = true }
    Timer { interval: 5000; repeat: true; running: settingsWindow.visible && !settingsWindow.minimized; onTriggered: Desktop.request("status", "") }
    Process {
        id: wallpaperWriter
        stderr: StdioCollector { onStreamFinished: if (text.trim()) root.statusMessage = text.trim().replace(/^poly-shell: /, "") }
        onExited: exitCode => { if (exitCode === 0) root.statusMessage = "Wallpaper saved"; else if (root.statusMessage === "Applying wallpaper…") root.statusMessage = "Couldn't apply wallpaper"; }
    }
    FileDialog {
        id: wallpaperDialog
        parentWindow: settingsWindow.contentItem.Window.window
        title: "Choose wallpaper"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: ThemeState.importImage(decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
    }
    Component.onCompleted: { monitorReader.running = true; Desktop.request("status", ""); }
    // qmllint disable uncreatable-type
    FloatingWindow {
        // qmllint enable uncreatable-type
        id: settingsWindow
        title: "Settings · ALPORA"
        // A normal application window: the compositor tiles, floats, maximizes or
        // fullscreens it. 1100x800 is only the preferred size when floated; the
        // minimum still fits a 1366x768 work area and pages scroll below their
        // natural height instead of clipping.
        implicitWidth: 1100; implicitHeight: 800
        minimumSize: Qt.size(640, 480)
        color: "transparent"; visible: true
        onClosed: {
            if (AppearanceState.busy || ThemeState.busy || WidgetState.busy || ShortcutsState.busy || AppearanceState.dirty || ThemeState.dirty || WidgetState.dirty || ShortcutsState.dirty || ShortcutsState.editingForm || wallpaperWriter.running) { visible = true; if (!AppearanceState.busy && !ThemeState.busy && !WidgetState.busy && !ShortcutsState.busy && !wallpaperWriter.running) root.confirmClose = true; }
            else Qt.quit();
        }
        Shortcut { sequence: "Escape"; onActivated: { if (root.confirmClose) root.confirmClose = false; else if (search.text) search.clear(); else if (root.page !== "overview") root.navigate("overview"); else root.close(); } }
        Shortcut { sequence: "Ctrl+F"; onActivated: search.forceActiveFocus() }
        Rectangle {
            anchors.fill: parent; radius: 18
            gradient: Gradient { GradientStop { position: 0; color: PolyTheme.Theme.color("#242a32") } GradientStop { position: 1; color: PolyTheme.Theme.color("#1c242b") } }
            border.width: 1; border.color: PolyTheme.Theme.color("#7d8b9290")
        }
        RowLayout {
            anchors.fill: parent; anchors.margins: 1; spacing: 0
            Rectangle {
                Layout.preferredWidth: 210; Layout.fillHeight: true
                color: PolyTheme.Theme.color("#4a222a30")
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 14; spacing: 10
                    Item {
                        Layout.fillWidth: true; Layout.preferredHeight: 70
                        DragHandler { target: null; onActiveChanged: if (active) root.moveWindow() }
                        Row {
                            x: 11; y: 17; spacing: 14
                            FacetedMark { width: 31; height: 34 }
                            Column {
                                spacing: 5
                                Text { text: "ALPORA"; color: PolyTheme.Theme.color("#edf1f5"); font.family: Session.fontFamily; font.pixelSize: 22; font.letterSpacing: 2 }
                                Text { text: "Settings"; color: PolyTheme.Theme.color("#c2c8d1"); font.family: Session.fontFamily; font.pixelSize: 12 }
                            }
                        }
                    }
                    TextField {
                        id: search
                        Layout.fillWidth: true; implicitHeight: 36
                        leftPadding: 37; rightPadding: 10
                        placeholderText: "Search settings"; color: PolyTheme.Theme.color("#eef1f5"); placeholderTextColor: PolyTheme.Theme.color("#aeb7c1")
                        font.family: Session.fontFamily; font.pixelSize: 11; selectByMouse: true
                        background: Rectangle { radius: 11; color: PolyTheme.Theme.color("#503d4349"); border.width: 1; border.color: search.activeFocus ? PolyTheme.Theme.color("#a7be92") : PolyTheme.Theme.color("#50575b") }
                        Icon { x: 11; anchors.verticalCenter: parent.verticalCenter; name: "search"; width: 18; height: 18 }
                        onAccepted: { const found = root.navigation.find(n => (n.title + " " + n.words).toLowerCase().includes(text.trim().toLowerCase())); if (found) root.navigate(found.key); }
                    }
                    ScrollView {
                        id: navScroll
                        // Entries scroll above the pinned theme card. When they overflow, the
                        // bar stays visible and has its own lane so no entry is unreachable.
                        readonly property bool overflowing: navColumn.implicitHeight > availableHeight
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 0
                        contentWidth: availableWidth; contentHeight: navColumn.implicitHeight; clip: true
                        rightPadding: overflowing ? ScrollBar.vertical.width + 4 : 0
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                        ScrollBar.vertical.policy: overflowing ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                        Column {
                            id: navColumn
                            width: navScroll.availableWidth; spacing: 2
                            Repeater {
                                model: root.navigation
                                Column {
                                    id: navEntry
                                    required property var modelData
                                    width: parent.width; spacing: 5
                                    visible: !search.text.trim() || (modelData.title + " " + modelData.words).toLowerCase().includes(search.text.trim().toLowerCase())
                                    Item {
                                        width: parent.width; height: navEntry.modelData.group ? 37 : 0
                                        visible: !!navEntry.modelData.group && !search.text
                                        Text { x: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 6; text: navEntry.modelData.group; color: PolyTheme.Theme.color("#a7b2af"); font.family: Session.fontFamily; font.pixelSize: 10; font.letterSpacing: 1.2 }
                                    }
                                    SettingsNav { width: parent.width; text: navEntry.modelData.title; symbol: navEntry.modelData.icon; selected: root.page === navEntry.modelData.key; onClicked: root.navigate(navEntry.modelData.key) }
                                }
                            }
                            Text { width: parent.width; topPadding: 14; text: "Nothing found"; color: Session.muted; font.family: Session.fontFamily; font.pixelSize: 12; visible: !!search.text && !root.navigation.some(n => (n.title + " " + n.words).toLowerCase().includes(search.text.trim().toLowerCase())) }
                        }
                    }
                    SettingsCard {
                        Layout.fillWidth: true; Layout.preferredHeight: 64; padding: 12
                        TapHandler { onTapped: root.navigate("appearance") }
                        RowLayout {
                            Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
                            GemMark { Layout.preferredWidth: 23; Layout.preferredHeight: 30 }
                            ColumnLayout {
                                Layout.fillWidth: true; spacing: 5
                                Text { text: PolyTheme.Theme.label; color: PolyTheme.Theme.color("#bbceaa"); font.family: Session.fontFamily; font.pixelSize: 12; font.letterSpacing: 1 }
                                Text { text: "Current theme"; color: PolyTheme.Theme.color("#b4bec6"); font.family: Session.fontFamily; font.pixelSize: 10 }
                            }
                            Icon { name: "chevron-right"; Layout.preferredWidth: 14; Layout.preferredHeight: 14 }
                        }
                    }
                }
            }
            Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; color: PolyTheme.Theme.color("#163d454a") }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: 24; spacing: 16
                Item {
                    Layout.fillWidth: true; Layout.preferredHeight: 90
                    // The decorative ridge gives way to the title on narrow windows.
                    Image { anchors.right: parent.right; anchors.bottom: parent.bottom; width: Math.min(460, Math.max(0, parent.width - Math.max(pageTitleText.implicitWidth, pageSubtitleText.implicitWidth) - 32)); height: 90; source: Session.appearance.ridge ? "file://" + Session.appearance.ridge : "file://" + Quickshell.env("POLY_SHELL_ASSETS") + "/settings-ridge.svg"; fillMode: Image.PreserveAspectFit; verticalAlignment: Image.AlignBottom; opacity: 0.85 }
                    Item { anchors.fill: parent; DragHandler { target: null; onActiveChanged: if (active) root.moveWindow() } }
                    Column {
                        y: 8; width: parent.width - 48; spacing: 8
                        Text { id: pageTitleText; width: parent.width; elide: Text.ElideRight; text: root.pageTitle; color: PolyTheme.Theme.color("#f2f3f6"); font.family: Session.fontFamily; font.pixelSize: 28; font.weight: Font.Medium }
                        Text { id: pageSubtitleText; width: parent.width; elide: Text.ElideRight; text: root.page === "overview" ? "Your desktop, made for you" : root.page === "wallpaper" ? "Pick a landscape, get your own palette" : root.page === "appearance" ? "Customize every element" : "Set everything up the way you like"; color: PolyTheme.Theme.color("#bdc6d2"); font.family: Session.fontFamily; font.pixelSize: 13 }
                    }
                    IconButton { anchors.right: parent.right; anchors.top: parent.top; symbol: "close"; hint: "Close settings"; onClicked: root.close() }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: PolyTheme.Theme.color("#34545e62") }
                }
                ScrollView {
                    id: pageScroll
                    // Pages fill the window and keep their own inner scrolling. When the window
                    // is shorter than a page's minimumPageHeight, the whole page scrolls instead
                    // of squeezing or clipping its controls.
                    readonly property bool overflowing: pageStack.minimumPageHeight > availableHeight
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 0
                    contentWidth: availableWidth; contentHeight: pageStack.height; clip: true
                    rightPadding: overflowing ? ScrollBar.vertical.width + 6 : 0
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical.policy: overflowing ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                    Item {
                        id: pageStack
                        readonly property real minimumPageHeight: root.page === "overview" ? overviewPage.minimumPageHeight
                            : root.page === "appearance" ? ((appearanceLoader.item as SettingsAppearance)?.minimumPageHeight ?? 0)
                            : root.page === "widgets" ? ((widgetsLoader.item as SettingsWidgets)?.minimumPageHeight ?? 0)
                            : root.page === "input" ? ((shortcutsLoader.item as SettingsShortcuts)?.minimumPageHeight ?? 0)
                            : root.page === "wallpaper" ? themePage.minimumPageHeight : 0
                        width: pageScroll.availableWidth
                        height: Math.max(pageScroll.availableHeight, minimumPageHeight)
                        SettingsOverview { id: overviewPage; anchors.fill: parent; visible: root.page === "overview"; monitors: root.monitors; wallpaper: root.wallpaperUrl; onNavigate: page => root.navigate(page) }
                        Loader { id: appearanceLoader; anchors.fill: parent; visible: root.page === "appearance"; active: visible; sourceComponent: SettingsAppearance { wallpaper: root.wallpaperUrl } }
                        Loader { id: widgetsLoader; anchors.fill: parent; visible: root.page === "widgets"; active: visible; sourceComponent: SettingsWidgets { wallpaper: root.wallpaperUrl } }
                        Loader { id: shortcutsLoader; anchors.fill: parent; visible: root.page === "input"; active: visible; sourceComponent: SettingsShortcuts {} }
                        ThemePage { id: themePage; anchors.fill: parent; visible: root.page === "wallpaper"; onImportRequested: wallpaperDialog.open() }
                        SettingsDetails {
                            anchors.fill: parent
                            visible: !["overview", "appearance", "wallpaper", "widgets", "input"].includes(root.page)
                            page: root.page; monitors: root.monitors; wallpaper: root.wallpaperUrl
                            onNavigate: page => root.navigate(page)
                            onChooseWallpaper: wallpaperDialog.open()
                            onRestoreWallpaper: root.setWallpaper("--reset")
                        }
                    }
                }
                Text { Layout.fillWidth: true; visible: !!(root.statusMessage || Desktop.error || Session.error); text: root.statusMessage || Desktop.error || Session.error; color: PolyTheme.Theme.color("#e8c3aa"); font.family: Session.fontFamily; font.pixelSize: 11; wrapMode: Text.Wrap }
            }
        }
        Rectangle {
            anchors.fill: parent; color: PolyTheme.Theme.color("#b810181e"); visible: root.confirmClose
            MouseArea { anchors.fill: parent }
            SettingsCard {
                anchors.centerIn: parent; width: 430; height: 190
                Text { text: "Close without saving?"; color: PolyTheme.Theme.color("#f0f2f5"); font.family: Session.fontFamily; font.pixelSize: 19 }
                Text { Layout.fillWidth: true; text: "Your settings changes haven't been applied yet."; color: PolyTheme.Theme.color("#c2c9d1"); font.family: Session.fontFamily; font.pixelSize: 13; wrapMode: Text.Wrap }
                RowLayout {
                    Layout.fillWidth: true
                    AppearanceButton { Layout.fillWidth: true; text: "Stay"; symbol: "chevron-left"; primary: true; onClicked: root.confirmClose = false }
                    AppearanceButton { Layout.fillWidth: true; text: "Close"; symbol: "close"; onClicked: Qt.quit() }
                }
            }
        }
    }
}
