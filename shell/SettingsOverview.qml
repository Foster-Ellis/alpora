pragma ComponentBehavior: Bound
import QtQuick
import "theme" as PolyTheme
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: root
    signal navigate(string page)
    property var monitors: []
    property url wallpaper: "file://" + Quickshell.env("POLY_SHELL_ASSETS") + "/wallpapers/alpine-dawn.png"
    readonly property string powerLabel: ({"power-saver": "Power saver", balanced: "Balanced mode", performance: "Performance"})[Desktop.data.powerProfile] || "Profiles unavailable"
    // Narrow windows (a tiled half-screen) stack the cards in one column; the
    // settings window scrolls the page when it is shorter than this height.
    readonly property bool compact: width < 620
    readonly property real minimumPageHeight: implicitHeight
    spacing: 12
    GridLayout {
        Layout.fillWidth: true; columns: root.compact ? 1 : 2; columnSpacing: 12; rowSpacing: 12
        SettingsTile { Layout.fillWidth: true; Layout.preferredHeight: 65; padding: 12; title: Session.mode === "vibe" ? "Vibe" : "Work"; subtitle: "Current mode"; symbol: "monitor"; tint: PolyTheme.Theme.color("#edb493"); onClicked: root.navigate("modes") }
        SettingsTile { Layout.fillWidth: true; Layout.preferredHeight: 65; padding: 12; title: PolyTheme.Theme.label; subtitle: "Theme"; symbol: "gem"; onClicked: root.navigate("appearance") }
    }
    GridLayout {
        Layout.fillWidth: true; columns: root.compact ? 1 : 2; columnSpacing: 12; rowSpacing: 12
        SettingsTile {
            Layout.fillWidth: true; Layout.preferredHeight: 99
            title: "Wi-Fi"; symbol: "wifi"
            subtitle: Session.wifiNetwork ? Session.wifiNetwork.name : Session.wifiEnabled ? "Not connected" : "Off"
            detail: Session.wifiNetwork ? "●  Connected" : ""
            showToggle: true; toggled: Session.wifiEnabled; toggleAvailable: !!Session.wifiDevice
            onClicked: root.navigate("wifi"); onToggleRequested: Session.toggleWifi()
        }
        SettingsTile {
            Layout.fillWidth: true; Layout.preferredHeight: 99
            title: "Bluetooth"; symbol: "bluetooth"; tint: PolyTheme.Theme.color("#9cc8df")
            subtitle: Session.bluetoothEnabled ? "On" : "Off"
            detail: Session.bluetoothAdapter ? "Connected: " + Session.bluetoothAdapter.devices.values.filter(d => d.connected).length : "Adapter not found"
            showToggle: true; toggled: Session.bluetoothEnabled; toggleAvailable: !!Session.bluetoothAdapter && !Desktop.changingSettings
            onClicked: root.navigate("bluetooth"); onToggleRequested: Session.toggleBluetooth()
        }
    }
    GridLayout {
        Layout.fillWidth: true; columns: root.compact ? 1 : 2; columnSpacing: 12; rowSpacing: 12
        SettingsCard {
            Layout.fillWidth: true; Layout.preferredHeight: 146
            TapHandler { onTapped: root.navigate("monitors") }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 15
                SettingsBadge { symbol: "monitor"; Layout.alignment: Qt.AlignTop }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 5
                    Text { text: "Monitors"; color: PolyTheme.Theme.color("#eff1f5"); font.family: Session.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                    Row {
                        Layout.fillWidth: true; clip: true; spacing: 7
                        Repeater {
                            model: root.monitors
                            Rectangle {
                                required property var modelData
                                width: 88; height: 46; radius: 5; color: PolyTheme.Theme.color("#4e575d"); border.color: PolyTheme.Theme.color("#909b9a"); border.width: 1
                                Image { anchors.fill: parent; anchors.margins: 3; source: root.wallpaper; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(176, 92) }
                            }
                        }
                    }
                    Text { Layout.fillWidth: true; text: root.monitors.length ? root.monitors[0].description : "No screens connected"; color: PolyTheme.Theme.color("#ccd0d5"); font.family: Session.fontFamily; font.pixelSize: 11; elide: Text.ElideRight }
                    Text { text: root.monitors.length ? root.monitors[0].width + " × " + root.monitors[0].height + " · " + Math.round(root.monitors[0].refreshRate) + " Hz" : ""; color: PolyTheme.Theme.color("#b9c0cb"); font.family: Session.fontFamily; font.pixelSize: 11 }
                }
                Icon { name: "chevron-right"; Layout.preferredWidth: 17; Layout.preferredHeight: 17 }
            }
        }
        SettingsCard {
            Layout.fillWidth: true; Layout.preferredHeight: 146
            RowLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; spacing: 15
                SettingsBadge { symbol: "volume"; tint: PolyTheme.Theme.color("#edb493"); Layout.alignment: Qt.AlignTop }
                ColumnLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        Text { Layout.fillWidth: true; text: "Sound"; color: PolyTheme.Theme.color("#eff1f5"); font.family: Session.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        ToolButton { Accessible.name: "Open sound settings"; implicitWidth: 24; implicitHeight: 24; background: Item {} contentItem: Icon { name: "chevron-right" } onClicked: root.navigate("sound") }
                    }
                    Text { Layout.fillWidth: true; text: Session.sink ? (Session.sink.nickname || Session.sink.description || "Speakers") : "No output device"; color: PolyTheme.Theme.color("#c3c8d0"); font.family: Session.fontFamily; font.pixelSize: 11; elide: Text.ElideRight }
                    Item { Layout.fillHeight: true }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 15
                        ControlSlider { Layout.fillWidth: true; accent: PolyTheme.Theme.color("#bcd5a7"); value: Session.audio ? Session.audio.volume : 0; enabled: !!Session.audio; Accessible.name: "Speaker volume"; onMoved: if (Session.audio) Session.audio.volume = value }
                        Text { text: Session.audio ? Math.round(Session.audio.volume * 100) + "%" : "—"; color: PolyTheme.Theme.color("#edf1f4"); font.family: Session.fontFamily; font.pixelSize: 13 }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
    SettingsCard {
        Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: Math.max(168, implicitHeight)
        RowLayout {
            Layout.fillWidth: true; spacing: 12
            Icon { name: "wallpaper"; Layout.preferredWidth: 22; Layout.preferredHeight: 22 }
            Text { Layout.fillWidth: true; text: "Desktop"; color: PolyTheme.Theme.color("#eff1f5"); font.family: Session.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
            ToolButton { Accessible.name: "Open wallpaper"; implicitWidth: 22; implicitHeight: 22; background: Item {} contentItem: Icon { name: "chevron-right" } onClicked: root.navigate("wallpaper") }
        }
        GridLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; columns: root.compact ? 1 : 2; columnSpacing: 20; rowSpacing: 14
            Rectangle {
                Layout.preferredWidth: root.compact ? -1 : 290; Layout.fillWidth: root.compact
                Layout.fillHeight: true; Layout.minimumHeight: root.compact ? 120 : 91
                radius: 11; color: PolyTheme.Theme.color("#3b4145"); clip: true
                SettingsImage { anchors.fill: parent; source: root.wallpaper; sourceSize: Qt.size(580, 240) }
                TapHandler { onTapped: root.navigate("wallpaper") }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 8
                Text { text: PolyTheme.Theme.label; color: PolyTheme.Theme.color("#eff1f5"); font.family: Session.fontFamily; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { text: "Wallpaper, colors and appearance"; color: PolyTheme.Theme.color("#c0c5ce"); font.family: Session.fontFamily; font.pixelSize: 12 }
                Item { Layout.fillHeight: true }
                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    AppearanceButton { Layout.fillWidth: true; text: "Change wallpaper"; symbol: "wallpaper"; onClicked: root.navigate("wallpaper") }
                    AppearanceButton { Layout.fillWidth: true; text: "Appearance"; symbol: "palette"; onClicked: root.navigate("appearance") }
                }
            }
        }
    }
    GridLayout {
        Layout.fillWidth: true; columns: root.compact ? 1 : 3; columnSpacing: 12; rowSpacing: 12
        SettingsTile { Layout.fillWidth: true; Layout.preferredHeight: 78; padding: 12; title: "Power"; subtitle: root.powerLabel; symbol: "battery"; onClicked: root.navigate("power") }
        SettingsTile { Layout.fillWidth: true; Layout.preferredHeight: 78; padding: 12; title: "Notifications"; subtitle: Desktop.data.dnd ? "Do not disturb" : "Apps and behavior"; symbol: "bell"; tint: PolyTheme.Theme.color("#edb493"); onClicked: root.navigate("notifications") }
        SettingsTile { Layout.fillWidth: true; Layout.preferredHeight: 78; padding: 12; title: "Devices"; subtitle: "Connections and peripherals"; symbol: "devices"; tint: PolyTheme.Theme.color("#9cc8df"); onClicked: root.navigate("devices") }
    }
}
