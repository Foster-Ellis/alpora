"""New Bluetooth devices are paired through one Session helper: Blueman when installed, else bluetoothctl."""
from pathlib import Path
import re
import unittest

SHELL = Path(__file__).resolve().parents[1] / "shell"


class BluetoothPairingTests(unittest.TestCase):
    def test_helper_prefers_blueman_then_falls_back_to_bluetoothctl(self):
        session = (SHELL / "Session.qml").read_text()
        body = session[session.index("function pairBluetooth()"):]
        body = body[:body.index("\n    }\n")]
        self.assertLess(body.index('DesktopEntries.byId("blueman-manager")'), body.index('"bluetoothctl"'))
        self.assertIn("launchEntry(blueman)", body)

    def test_both_pair_buttons_use_the_helper(self):
        for name, label in (("QuickSettings.qml", "Pair a new device"), ("SettingsDetails.qml", "Connect a new device")):
            with self.subTest(name=name):
                line = next(l for l in (SHELL / name).read_text().splitlines() if f'text: "{label}"' in l)
                self.assertIn("Session.pairBluetooth()", line)
                self.assertNotRegex(line, re.compile(r'\["bluetoothctl"\]'))


if __name__ == "__main__":
    unittest.main()
