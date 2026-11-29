pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// Foster 2026-11-05: GNOME-style screenshot picker, one window per screen.
// Keys: 1 Screen, 2 Window, 3 Selection; arrows + Enter; Esc cancels. A click outside the card cancels too.
// Screen with several monitors: every monitor shows its number (left to right); the chosen one stays clear
// with an accent frame, the others are greyed out. A number key captures that monitor; clicking a monitor
// chooses it and Enter captures it; Backspace goes back to the modes.
// qmllint disable uncreatable-type
PanelWindow {
    // qmllint enable uncreatable-type
    id: picker
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore; exclusiveZone: 0
    color: "transparent"
    readonly property bool home: ScreenshotState.screenName === modelData.name
    readonly property bool choosing: ScreenshotState.opened && ScreenshotState.choosingScreen
    readonly property bool target: ScreenshotState.targetScreen === modelData.name
    readonly property int number: ScreenshotState.screenNumber(modelData.name)
    readonly property bool opened: ScreenshotState.opened && (home || choosing)
    readonly property var tiles: choosing
        ? ScreenshotState.orderedScreens.map((name, i) => ({id: name, title: "Monitor " + (i + 1), hint: name, symbol: "monitor"}))
        : ScreenshotState.modes
    property real reveal: opened ? 1 : 0
    property int selected: 0
    visible: opened || reveal > 0.001
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "poly-shell-screenshot"
    // Only the card's monitor takes the keyboard, so clicking another monitor never steals it.
    WlrLayershell.keyboardFocus: opened && home ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // Take input only while open, so the fade-out never blocks clicks.
    mask: Region { item: picker.opened ? backdrop : null }
    Behavior on reveal { NumberAnimation { duration: Motion.reduced ? 0 : picker.opened ? 180 : 120; easing.type: Easing.OutCubic } }
    onOpenedChanged: {
        if (!opened || !home) return;
        selected = 0;
        Qt.callLater(() => keyboard.forceActiveFocus());
    }
    onChoosingChanged: if (home) selected = choosing ? Math.max(0, ScreenshotState.screenNumber(ScreenshotState.targetScreen) - 1) : 0
    function pick(index: int): void {
        const tile = tiles[index];
        if (!tile) return;
        if (choosing) ScreenshotState.captureScreen(tile.id);
        else ScreenshotState.capture(tile.id);
    }
    function step(delta: int): void {
        selected = (selected + delta + tiles.length) % tiles.length;
        if (choosing) ScreenshotState.chooseScreen(tiles[selected].id);
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        // Choosing a monitor: the chosen one stays clear, the others are greyed out.
        color: Qt.rgba(0, 0, 0, (picker.choosing ? (picker.target ? 0 : 0.62) : 0.28) * picker.reveal)
        Behavior on color { ColorAnimation { duration: Motion.responseMs } }
        MouseArea {
            anchors.fill: parent
            enabled: picker.opened
            acceptedButtons: Qt.AllButtons
            onClicked: {
                if (!picker.choosing) {
                    ScreenshotState.close();
                    return;
                }
                ScreenshotState.chooseScreen(picker.modelData.name);
                if (picker.home) picker.selected = picker.number - 1;
            }
        }
    }

    // Choosing a monitor: accent frame on the chosen one, and every monitor's number in the middle.
    Rectangle {
        anchors.fill: parent; anchors.margins: 6
        visible: picker.choosing && picker.target
        color: "transparent"; radius: 14
        border.width: 3; border.color: Session.accent
        opacity: picker.reveal
    }
    Column {
        anchors.centerIn: parent
        visible: picker.choosing
        opacity: picker.reveal
        spacing: 10
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 132; height: 132; radius: 66
            color: Glass.tint(Session.background, picker.target ? 0.92 : 0.75)
            border.width: picker.target ? 3 : 1.5
            border.color: picker.target ? Session.accent : Glass.tint(Session.foreground, 0.35)
            Text { anchors.centerIn: parent; text: picker.number; color: Session.foreground; font.family: Session.fontFamily; font.pixelSize: 64; font.weight: Font.DemiBold }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: picker.modelData.name + (picker.target ? " · Enter or " + picker.number + " to capture" : " · press " + picker.number + " or click")
            color: Session.foreground; font.family: Session.fontFamily; font.pixelSize: 15
        }
    }

    FocusScope {
        id: keyboard
        anchors.fill: parent
        focus: picker.home
        Keys.onEscapePressed: ScreenshotState.close()
        Keys.onLeftPressed: picker.step(-1)
        Keys.onRightPressed: picker.step(1)
        Keys.onReturnPressed: picker.pick(picker.selected)
        Keys.onEnterPressed: picker.pick(picker.selected)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Backspace && picker.choosing) {
                ScreenshotState.back();
                event.accepted = true;
                return;
            }
            const digit = "123456789".indexOf(event.text) + 1;
            if (digit < 1) return;
            event.accepted = true;
            if (picker.choosing) ScreenshotState.captureNumber(digit);
            else if (digit <= ScreenshotState.modes.length) ScreenshotState.capture(ScreenshotState.modes[digit - 1].id);
        }

        Item {
            id: card
            readonly property int tileWidth: 128
            visible: picker.home
            anchors.horizontalCenter: parent.horizontalCenter
            // At least wide enough for the title and the key hints side by side (two monitor tiles alone are not).
            width: Math.max(440, tileWidth * picker.tiles.length + 12 * (picker.tiles.length - 1) + 20 * 2)
            height: 196
            y: picker.height - height - 96 + 16 * (1 - picker.reveal)
            opacity: picker.reveal
            Behavior on width { NumberAnimation { duration: Motion.reduced ? 0 : 160; easing.type: Easing.OutCubic } }
            SoftShadow { anchors.fill: parent; cornerRadius: 22; spread: 9 }
            Rectangle {
                anchors.fill: parent; radius: 22
                color: Glass.tint(Session.background, 0.97)
                border.width: 1; border.color: Glass.tint(Session.accent, 0.45)
                // Clicks on the card itself must not reach the backdrop.
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 20; spacing: 14
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: picker.choosing ? "Which monitor?" : "Screenshot"; color: Session.foreground; font.family: Session.fontFamily; font.pixelSize: 14; font.weight: Font.DemiBold; Layout.fillWidth: true }
                        Text { text: picker.choosing ? "Number · Enter · Backspace back · Esc" : "1 · 2 · 3   Esc to cancel"; color: Session.muted; font.family: Session.fontFamily; font.pixelSize: 11 }
                    }
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter; spacing: 12
                        Repeater {
                            model: picker.tiles
                            Rectangle {
                                id: tile
                                required property var modelData
                                required property int index
                                readonly property bool current: picker.selected === index
                                Layout.preferredWidth: card.tileWidth; Layout.preferredHeight: 116
                                radius: 16
                                color: current ? Glass.tint(Session.accent, 0.2) : Glass.tint(Session.surface, 0.45)
                                border.width: current ? 1.5 : 1
                                border.color: Glass.tint(Session.accent, current ? 0.9 : 0.18)
                                Behavior on color { ColorAnimation { duration: Motion.responseMs } }
                                Accessible.role: Accessible.Button
                                Accessible.name: modelData.title
                                HoverHandler {
                                    onHoveredChanged: {
                                        if (!hovered) return;
                                        picker.selected = tile.index;
                                        if (picker.choosing) ScreenshotState.chooseScreen(tile.modelData.id);
                                    }
                                }
                                TapHandler { onTapped: picker.pick(tile.index) }
                                ColumnLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Icon { name: tile.modelData.symbol; Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 34; Layout.preferredHeight: 34 }
                                    Text { text: tile.modelData.title; color: Session.foreground; font.family: Session.fontFamily; font.pixelSize: 13; Layout.alignment: Qt.AlignHCenter }
                                    Text { text: (tile.index + 1) + " · " + tile.modelData.hint; color: Session.muted; font.family: Session.fontFamily; font.pixelSize: 10; Layout.alignment: Qt.AlignHCenter }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
