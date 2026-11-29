"""Capability-oriented runtime inventory; optional tools do not block the shell."""
import importlib.util
import shutil

# Name, Arch package, binaries, purpose, required for the shell foundation.
PROGRAMS = (
    ('Quickshell','quickshell',('quickshell',),'Bar, settings, widgets',True),
    ('Hyprland','hyprland',('hyprctl',),'Windows, workspaces, hotkeys',True),
    ('Python','python',('python3',),'Settings and system adapters',True),
    ('systemd','systemd',('systemctl','systemd-run'),'Starting the shell and settings',True),
    ('D-Bus tools','glib2',('gdbus',),'Notification and sleep events',True),
    ('Foot','foot',('foot',),'Default terminal, if installed',False),
    ('Kitty','kitty',('kitty',),'Additional terminal; the full session uses Foot',False),
    ('Nautilus','nautilus',('nautilus',),'File manager, currently Super+E',False),
    ('XDG utilities','xdg-utils',('xdg-open','xdg-mime'),'System folder handler',False),
    ('XDG user directories','xdg-user-dirs',('xdg-user-dir',),'Pictures folder for screenshots',False),
    ('Fuzzel','fuzzel',('fuzzel',),'External fallback launcher; the main one is built into the shell',False),
    ('UPower','upower',('upower',),'Battery and charging status',False),
    ('WirePlumber','wireplumber',('wpctl',),'Volume, microphone and media keys',False),
    ('NetworkManager','networkmanager',('nmcli','nmtui'),'Wi-Fi and advanced connections',False),
    ('Network editor','nm-connection-editor',('nm-connection-editor',),'Currently Super+N',False),
    ('BlueZ tools','bluez-utils',('bluetoothctl',),'Bluetooth and pairing',False),
    ('rfkill','util-linux',('rfkill',),'Airplane mode and radio blocking',False),
    ('Brightnessctl','brightnessctl',('brightnessctl',),'Screen brightness',False),
    ('Hyprsunset','hyprsunset',('hyprsunset',),'Night light',False),
    ('Mako','mako',('mako','makoctl'),'Notifications, history, do-not-disturb mode',False),
    ('Pavucontrol','pavucontrol',('pavucontrol',),'Advanced sound settings',False),
    ('Power profiles','power-profiles-daemon',('powerprofilesctl',),'Power profiles',False),
    ('Swaybg','swaybg',('swaybg',),'Static wallpaper',False),
    ('Hyprlock','hyprlock',('hyprlock',),'Lock screen',False),
    ('Hypridle','hypridle',('hypridle',),'Idle, screen blanking and locking',False),
    ('Hyprshutdown','hyprshutdown',('hyprshutdown',),'Currently Super+Shift+E',False),
    ('wl-clipboard','wl-clipboard',('wl-copy','wl-paste'),'Clipboard and its history',False),
    ('Playerctl','playerctl',('playerctl',),'Media keys; widgets use MPRIS directly',False),
    ('Grim','grim',('grim',),'Screenshots',False),
    ('Slurp','slurp',('slurp',),'Screenshot area selection',False),
    ('Libnotify','libnotify',('notify-send',),'Saved-screenshot notification',False),
    ('GSettings','glib2',('gsettings',),'GTK theme and icon sync',False),
)


def inventory():
    result=[]
    for name,package,commands,purpose,required in PROGRAMS:
        tools={command:shutil.which(command) for command in commands}
        result.append(dict(name=name,package=package,tools=tools,purpose=purpose,required=required,
                           available=all(tools.values())))
    pillow=importlib.util.find_spec('PIL') is not None
    result.append(dict(name='Pillow',package='python-pillow',tools={'PIL':pillow},
                       purpose='Wallpaper import, palette extraction and Timeline preparation',required=False,available=pillow))
    return result
