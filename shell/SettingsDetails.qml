pragma ComponentBehavior: Bound
import QtQuick
import "StatusLogic.js" as StatusLogic
import "theme" as PolyTheme
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking

ScrollView {
    id: root
    property string page: "wifi"
    property var monitors: []
    property url wallpaper: ""
    property var selectedNetwork: null
    property string localError: ""
    signal navigate(string page)
    signal chooseWallpaper()
    signal restoreWallpaper()
    clip: true; contentWidth: availableWidth
    function terminal(args: var): void { Session.launchCommand("", (Session.settings.apps.terminal || ["kitty"]).concat(["-e"]).concat(args), "", ""); }
    onPageChanged: { selectedNetwork = null; password.clear(); localError = ""; }
    Binding {
        target: Session.wifiDevice; property: "scannerEnabled"
        value: root.visible && root.page === "wifi" && Session.wifiEnabled
        when: !!Session.wifiDevice; restoreMode: Binding.RestoreBindingOrValue
    }
    ColumnLayout {
        width: root.availableWidth; spacing: 14
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "wifi" || root.page === "bluetooth"
            RowLayout {
                Layout.fillWidth: true
                SettingsBadge { symbol: root.page === "wifi" ? "wifi" : "bluetooth"; tint: root.page === "wifi" ? PolyTheme.Theme.color("#b8ce9f") : PolyTheme.Theme.color("#9cc8df") }
                ColumnLayout {
                    Layout.fillWidth: true
                    Text { text: root.page === "wifi" ? "Wireless Network" : "Bluetooth"; color: PolyTheme.Theme.color("#f0f1f5"); font.family: Session.fontFamily; font.pixelSize: 17 }
                    Text { text: root.page === "wifi" ? (Session.wifiDevice ? "Available networks and connection" : "Wi-Fi adapter not found") : (Session.bluetoothAdapter ? "Paired devices" : "Bluetooth adapter not found"); color: PolyTheme.Theme.color("#bec6ce"); font.family: Session.fontFamily; font.pixelSize: 12 }
                }
                SettingsToggle {
                    checked: root.page === "wifi" ? Session.wifiEnabled : Session.bluetoothEnabled
                    enabled: root.page === "wifi" ? !!Session.wifiDevice : !!Session.bluetoothAdapter && !Desktop.changingSettings
                    Accessible.name: root.page === "wifi" ? "Turn on Wi-Fi" : "Turn on Bluetooth"
                    onToggled: root.page === "wifi" ? Session.toggleWifi() : Session.toggleBluetooth()
                }
            }
        }
        Repeater {
            model: root.page === "wifi" && Session.wifiEnabled && Session.wifiDevice ? Session.wifiDevice.networks.values : []
            SettingsRow {
                id: networkRow
                required property var modelData
                Layout.fillWidth: true
                symbol: "wifi"; text: modelData.name || "Hidden network"; selected: modelData.connected
                statusKind: modelData.stateChanging ? "wifi-connecting" : "wifi"
                statusLevel: StatusLogic.wifiLevel(modelData.signalStrength)
                statusBusy: modelData.stateChanging
                statusWarning: modelData.connected && Session.wifiStatus.warning
                statusLabel: "Signal strength: " + statusLevel + " of 3"
                subtitle: modelData.stateChanging ? "Connecting…" : modelData.connected ? "Connected" : ""
                enabled: !modelData.stateChanging
                onClicked: {
                    if (modelData.connected) return;
                    root.localError = "";
                    if (modelData.known || [WifiSecurityType.Open, WifiSecurityType.Owe].includes(modelData.security)) modelData.connect();
                    else if ([WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk, WifiSecurityType.Sae].includes(modelData.security)) { root.selectedNetwork = modelData; password.clear(); password.forceActiveFocus(); }
                    else root.terminal(["nmtui"]);
                }
                Connections {
                    target: networkRow.modelData
                    function onConnectionFailed(reason): void {
                        const net = networkRow.modelData;
                        // Foster 2026-11-05: forget a rejected password and ask again (same fix as QuickSettings.qml).
                        if (reason === ConnectionFailReason.NoSecrets && [WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk, WifiSecurityType.Sae].includes(net.security)) {
                            net.forget();
                            root.selectedNetwork = net; password.clear(); password.forceActiveFocus();
                            root.localError = "Wrong password for " + (net.name || "this network") + ". Try again.";
                            return;
                        }
                        root.localError = "Wi-Fi: " + ConnectionFailReason.toString(reason);
                    }
                }
            }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "wifi" && !!root.selectedNetwork
            Text { text: "Password: " + (root.selectedNetwork ? root.selectedNetwork.name : ""); color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 14 }
            TextField {
                id: password
                Layout.fillWidth: true; placeholderText: "Wi-Fi password"; echoMode: TextInput.Password
                color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 14; padding: 12
                background: Rectangle { radius: 9; color: PolyTheme.Theme.color("#252c33"); border.color: password.activeFocus ? PolyTheme.Theme.color("#b5c99d") : PolyTheme.Theme.color("#596166") }
                onAccepted: if (connectButton.enabled) connectButton.clicked()
            }
            AppearanceButton {
                id: connectButton
                text: "Connect"; symbol: "wifi"; primary: true
                enabled: password.text.length >= 8 && password.text.length <= 63
                onClicked: { if (!root.selectedNetwork) return; root.selectedNetwork.connectWithPsk(password.text); password.clear(); root.selectedNetwork = null; }
            }
        }
        Text { Layout.fillWidth: true; visible: root.page === "wifi" && Session.wifiEnabled && Session.wifiDevice && !Session.wifiDevice.networks.values.length; text: "Searching for available networks…"; color: Session.muted; font.family: Session.fontFamily; font.pixelSize: 13 }
        AppearanceButton { visible: root.page === "wifi"; text: "Advanced network settings"; symbol: "settings"; onClicked: root.terminal(["nmtui"]) }
        Repeater {
            model: root.page === "bluetooth" && Session.bluetoothAdapter ? Session.bluetoothAdapter.devices.values.filter(d => d.paired) : []
            SettingsRow {
                required property var modelData
                Layout.fillWidth: true; symbol: "bluetooth"; text: modelData.name; selected: modelData.connected
                subtitle: modelData.connected ? "Connected · click to disconnect" : "Paired · click to connect"
                enabled: Session.bluetoothEnabled
                onClicked: modelData.connected = !modelData.connected
            }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "bluetooth"
            Text { Layout.fillWidth: true; text: Session.bluemanInstalled ? "New devices are paired in Blueman, which opens in its own window. Built-in pairing will come in a later stage." : "New devices are connected through Bluetoothctl with PIN confirmation for now. Built-in pairing will come in a later stage."; wrapMode: Text.Wrap; color: PolyTheme.Theme.color("#c2c9d1"); font.family: Session.fontFamily; font.pixelSize: 13 }
            AppearanceButton { text: "Connect a new device"; symbol: "plus"; enabled: Session.bluetoothEnabled; onClicked: Session.pairBluetooth() }
        }
        Repeater {
            model: root.page === "monitors" ? root.monitors : []
            SettingsCard {
                id: monitorCard
                required property var modelData
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    SettingsBadge { symbol: "monitor" }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Text { text: monitorCard.modelData.name; color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 17 }
                        Text { Layout.fillWidth: true; text: monitorCard.modelData.description; color: PolyTheme.Theme.color("#bec7ce"); font.family: Session.fontFamily; font.pixelSize: 12; wrapMode: Text.Wrap }
                    }
                }
                Text { text: monitorCard.modelData.width + " × " + monitorCard.modelData.height + " · " + Math.round(monitorCard.modelData.refreshRate) + " Hz · scale " + monitorCard.modelData.scale; color: PolyTheme.Theme.color("#d3d9db"); font.family: Session.fontFamily; font.pixelSize: 13 }
                Text { text: "Position: " + monitorCard.modelData.x + ", " + monitorCard.modelData.y; color: PolyTheme.Theme.color("#bec7ce"); font.family: Session.fontFamily; font.pixelSize: 12 }
            }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "monitors"
            Text { Layout.fillWidth: true; text: "This shows the current Hyprland data. Changing screen resolution, scale and position will be added separately, with confirmation and automatic revert."; wrapMode: Text.Wrap; color: PolyTheme.Theme.color("#c2c9d1"); font.family: Session.fontFamily; font.pixelSize: 13 }
            ControlSlider { Layout.fillWidth: true; wheelEnabled: false; visible: Desktop.data.brightnessAvailable; from: 5; to: 100; stepSize: 1; value: Desktop.data.brightness; Accessible.name: "Screen brightness"; onPressedChanged: if (!pressed) Desktop.request("brightness", String(Math.round(value))) }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "wallpaper"
            SettingsImage { Layout.fillWidth: true; Layout.preferredHeight: 285; source: root.wallpaper; sourceSize: Qt.size(1100, 570) }
            Text { text: "Desktop Wallpaper"; color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 19 }
            Text { Layout.fillWidth: true; text: "Pick your own image or bring back the Alpine dawn. The wallpaper is kept for your next login."; wrapMode: Text.Wrap; color: PolyTheme.Theme.color("#c2c9d1"); font.family: Session.fontFamily; font.pixelSize: 13 }
            RowLayout {
                AppearanceButton { text: "Change wallpaper"; symbol: "wallpaper"; primary: true; onClicked: root.chooseWallpaper() }
                AppearanceButton { text: "Restore Alpine"; symbol: "refresh"; onClicked: root.restoreWallpaper() }
            }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "sound"
            Text { text: "Sound Output"; color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 17 }
            RowLayout {
                Layout.fillWidth: true
                IconButton { symbol: Session.audio && Session.audio.muted ? "muted" : "volume"; hint: "Mute / unmute"; enabled: !!Session.audio; onClicked: Session.audio.muted = !Session.audio.muted }
                ControlSlider { Layout.fillWidth: true; wheelEnabled: false; enabled: !!Session.audio; value: Session.audio ? Session.audio.volume : 0; Accessible.name: "Volume"; onMoved: if (Session.audio) Session.audio.volume = value }
            }
            Repeater {
                model: Session.outputs
                SettingsRow { required property var modelData; Layout.fillWidth: true; text: modelData.nickname || modelData.description || modelData.name; symbol: "volume"; selected: modelData === Session.sink; enabled: modelData.ready; onClicked: Session.selectOutput(modelData) }
            }
            Text { text: "Microphone"; color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 17 }
            RowLayout {
                Layout.fillWidth: true
                IconButton { symbol: Session.microphone && Session.microphone.muted ? "microphone-muted" : "microphone"; hint: "Mute / unmute microphone"; enabled: !!Session.microphone; onClicked: Session.microphone.muted = !Session.microphone.muted }
                ControlSlider { Layout.fillWidth: true; wheelEnabled: false; enabled: !!Session.microphone; value: Session.microphone ? Session.microphone.volume : 0; Accessible.name: "Microphone volume"; onMoved: if (Session.microphone) Session.microphone.volume = value }
            }
            Repeater {
                model: Session.inputs
                SettingsRow { required property var modelData; Layout.fillWidth: true; text: modelData.nickname || modelData.description || modelData.name; symbol: "microphone"; selected: modelData === Session.source; enabled: modelData.ready; onClicked: Session.selectInput(modelData) }
            }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "power"
            Text { text: Session.batteryDescription; color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 17 }
            Repeater {
                model: [{key: "power-saver", label: "Power saver", icon: "leaf"}, {key: "balanced", label: "Balanced", icon: "balance"}, {key: "performance", label: "Performance", icon: "performance"}]
                SettingsRow {
                    required property var modelData
                    Layout.fillWidth: true; text: modelData.label; symbol: modelData.icon
                    selected: Desktop.data.powerProfile === modelData.key
                    enabled: Desktop.data.powerProfilesAvailable && (Desktop.data.powerProfiles || []).includes(modelData.key) && !Desktop.changingSettings
                    onClicked: Desktop.request("power-profile", modelData.key)
                }
            }
            Text { Layout.fillWidth: true; visible: !Desktop.data.powerProfilesAvailable; text: "Power profiles service is unavailable."; color: Session.muted; font.family: Session.fontFamily; font.pixelSize: 12 }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "notifications"
            RowLayout {
                Layout.fillWidth: true
                SettingsBadge { symbol: "bell"; tint: PolyTheme.Theme.color("#edb493") }
                Text { Layout.fillWidth: true; text: "Do Not Disturb"; color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 17 }
                SettingsToggle { checked: !!Desktop.data.dnd; enabled: Desktop.data.dndAvailable && !Desktop.changingSettings; Accessible.name: "Do not disturb"; onToggled: Desktop.request("dnd", "") }
            }
            Text { Layout.fillWidth: true; text: "Pauses pop-up notifications. History stays available in the bar."; color: PolyTheme.Theme.color("#c2c9d1"); wrapMode: Text.Wrap; font.family: Session.fontFamily; font.pixelSize: 13 }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: root.page === "modes"
            Text { text: "Operating mode"; color: PolyTheme.Theme.color("#eff1f4"); font.family: Session.fontFamily; font.pixelSize: 17 }
            Text { Layout.fillWidth: true; text: "Work and Vibe switch profiles independently of the Alpine theme."; color: PolyTheme.Theme.color("#c2c9d1"); wrapMode: Text.Wrap; font.family: Session.fontFamily; font.pixelSize: 13 }
            RowLayout {
                AppearanceButton { text: "Work"; symbol: "monitor"; selected: Session.mode === "work"; enabled: !Session.switching; onClicked: Session.setMode("work") }
                AppearanceButton { text: "Vibe"; symbol: "moon"; selected: Session.mode === "vibe"; enabled: !Session.switching; onClicked: Session.setMode("vibe") }
            }
        }
        SettingsCard {
            Layout.fillWidth: true; visible: ["panel", "input", "devices"].includes(root.page)
            Text { Layout.fillWidth: true; text: root.page === "panel" ? "Bar and menu geometry settings are available in the “Appearance” section." : root.page === "input" ? "Separate keyboard layout, key and pointer settings will appear here in a later stage." : "Audio devices and Bluetooth are already available in their own sections. Other peripherals will be managed here later."; color: PolyTheme.Theme.color("#c2c9d1"); font.family: Session.fontFamily; font.pixelSize: 14; wrapMode: Text.Wrap }
            AppearanceButton { text: root.page === "panel" ? "Appearance" : "Bluetooth"; symbol: root.page === "panel" ? "palette" : "bluetooth"; onClicked: root.navigate(root.page === "panel" ? "appearance" : "bluetooth") }
        }
        Text { Layout.fillWidth: true; visible: !!root.localError; text: root.localError; color: PolyTheme.Theme.color("#f0b297"); font.family: Session.fontFamily; font.pixelSize: 13; wrapMode: Text.Wrap }
    }
}
