pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    spacing: 12
    // The list keeps its minimum slice and the edit form its full height; the
    // settings window scrolls the page when it is shorter than this.
    readonly property real minimumPageHeight: implicitHeight
    property var editing: null
    property string formError: ""
    onEditingChanged: ShortcutsState.editingForm=!!editing
    Component.onDestruction: ShortcutsState.editingForm=false
    readonly property string action: ShortcutsState.actions[actionSelect.currentIndex]?.id || "command"
    readonly property var shown: ShortcutsState.draft.filter(r=>(showDisabled.checked || r.enabled)
        && (!search.text.trim() || [r.title,r.key,r.argument].join(" ").toLowerCase().includes(search.text.trim().toLowerCase())))
    Component.onCompleted: ShortcutsState.refresh()
    function open(item: var): void {
        editing=ShortcutsState.copy(item);formError="";
        titleField.text=item.title;keyField.text=item.key;argumentField.text=item.argument;
        actionSelect.currentIndex=Math.max(0,ShortcutsState.actions.findIndex(a=>a.id===item.action));
        globalSelect.currentIndex=Math.max(0,ShortcutsState.globals.findIndex(a=>a.id===item.argument));
        activeCheck.checked=item.enabled;repeatCheck.checked=item.repeat;lockedCheck.checked=item.locked;
    }
    function saveForm(): void {
        const argument=action==="global"?(ShortcutsState.globals[globalSelect.currentIndex]?.id || ""):argumentField.text;
        if(!titleField.text.trim() || !keyField.text.trim() || (["command","workspace","move-workspace"].includes(action) && !argument.trim())) {
            formError="Fill in the name, shortcut and action";return;
        }
        const duplicate=ShortcutsState.draft.some(r=>r.id!==editing.id && r.enabled && activeCheck.checked
            && r.key.replace(/\s/g,"").toUpperCase()===keyField.text.replace(/\s/g,"").toUpperCase());
        if(duplicate){formError="This shortcut is already taken. Change or disable the other entry first.";return;}
        ShortcutsState.edit(Object.assign({},editing,{title:titleField.text.trim(),key:keyField.text.trim(),action:action,
            argument:argument,enabled:activeCheck.checked,repeat:repeatCheck.checked,locked:lockedCheck.checked}));
        editing=null;
    }
    Text {Layout.fillWidth:true;text:"Keyboard Shortcuts";color:Session.foreground;font.family:Session.fontFamily;font.pixelSize:18;font.weight:Font.Medium}
    Text {Layout.fillWidth:true;text:"Add your own shortcuts and change existing ones. Changes take effect after “Apply” and are kept after you log in again.";color:Session.muted;font.family:Session.fontFamily;font.pixelSize:12;wrapMode:Text.Wrap}
    RowLayout {
        Layout.fillWidth:true;spacing:8
        TextField {id:search;palette.base:Session.surface;palette.button:Session.surface;palette.text:Session.foreground;palette.buttonText:Session.foreground;palette.highlight:Session.accent;palette.highlightedText:Session.background;Layout.fillWidth:true;placeholderText:"Search by name, key or command";color:Session.foreground;Accessible.name:"Search shortcuts"}
        AppearanceButton {text:"Add";symbol:"plus";enabled:ShortcutsState.loaded && !ShortcutsState.busy && !root.editing;onClicked:root.open({id:"custom-"+Date.now()+"-"+Math.floor(Math.random()*100000),source:"",key:"",title:"",action:"command",argument:"",enabled:true,locked:false,repeat:false})}
        AppearanceButton {text:"Refresh";symbol:"refresh";enabled:!ShortcutsState.busy && !ShortcutsState.dirty && !root.editing;onClicked:ShortcutsState.refresh()}
    }
    SettingsCard {
        Layout.fillWidth:true;visible:!!root.editing
        GridLayout {
            Layout.fillWidth:true;columns:root.width<520?1:2;columnSpacing:12;rowSpacing:8
            TextField {id:titleField;palette.base:Session.surface;palette.button:Session.surface;palette.text:Session.foreground;palette.buttonText:Session.foreground;palette.highlight:Session.accent;palette.highlightedText:Session.background;Layout.fillWidth:true;placeholderText:"Action name";maximumLength:160;color:Session.foreground;Accessible.name:"Shortcut name"}
            TextField {id:keyField;palette.base:Session.surface;palette.button:Session.surface;palette.text:Session.foreground;palette.buttonText:Session.foreground;palette.highlight:Session.accent;palette.highlightedText:Session.background;Layout.fillWidth:true;placeholderText:"SUPER + SHIFT + E";maximumLength:100;color:Session.foreground;Accessible.name:"Key combination"}
            ComboBox {id:actionSelect;palette.base:Session.surface;palette.button:Session.surface;palette.text:Session.foreground;palette.buttonText:Session.foreground;palette.highlight:Session.accent;palette.highlightedText:Session.background;Layout.fillWidth:true;model:ShortcutsState.actions;textRole:"title";Accessible.name:"Shortcut action"}
            TextField {id:argumentField;palette.base:Session.surface;palette.button:Session.surface;palette.text:Session.foreground;palette.buttonText:Session.foreground;palette.highlight:Session.accent;palette.highlightedText:Session.background;Layout.fillWidth:true;visible:root.action!=="global";enabled:["command","workspace","move-workspace"].includes(root.action);placeholderText:root.action==="command"?"Command, e.g. nautilus --new-window":"Workspace number";maximumLength:4096;color:Session.foreground;Accessible.name:"Command or workspace number"}
            ComboBox {id:globalSelect;palette.base:Session.surface;palette.button:Session.surface;palette.text:Session.foreground;palette.buttonText:Session.foreground;palette.highlight:Session.accent;palette.highlightedText:Session.background;Layout.fillWidth:true;visible:root.action==="global";model:ShortcutsState.globals;textRole:"title";Accessible.name:"Shell section"}
        }
        Text {Layout.fillWidth:true;text:"SUPER is the Windows key. Type the shortcut as text: SUPER + E, CTRL + ALT + F1, Print. Write key names in Latin letters.";color:Session.muted;font.family:Session.fontFamily;font.pixelSize:11;wrapMode:Text.Wrap}
        Flow {
            Layout.fillWidth:true
            CheckBox {id:activeCheck;text:"Enabled";palette.windowText:Session.foreground}
            CheckBox {id:repeatCheck;text:"Repeat while held";palette.windowText:Session.foreground}
            CheckBox {id:lockedCheck;text:"On the lock screen";palette.windowText:Session.foreground}
        }
        Text {Layout.fillWidth:true;visible:!!root.formError;text:root.formError;color:Session.foreground;font.family:Session.fontFamily;font.pixelSize:12;wrapMode:Text.Wrap}
        RowLayout {
            Layout.fillWidth:true
            Item {Layout.fillWidth:true}
            AppearanceButton {text:"Cancel editing";symbol:"close";onClicked:root.editing=null}
            AppearanceButton {text:"Done";symbol:"check";primary:true;enabled:!ShortcutsState.busy;onClicked:root.saveForm()}
        }
    }
    CheckBox {id:showDisabled;visible:!root.editing;text:"Show disabled shortcuts";palette.windowText:Session.foreground}
    ListView {
        id:list
        visible:!root.editing
        Layout.fillWidth:true;Layout.fillHeight:true;Layout.minimumHeight:100
        clip:true;spacing:6;model:root.shown
        ScrollBar.vertical:ScrollBar {}
        delegate:Rectangle {
            id:shortcutRow
            required property var modelData
            width:list.width;height:70;radius:10;color:Session.surface
            opacity:modelData.enabled?1:.6
            RowLayout {
                anchors.fill:parent;anchors.margins:10;spacing:12
                ColumnLayout {
                    Layout.fillWidth:true;spacing:3
                    Text {Layout.fillWidth:true;text:shortcutRow.modelData.title;elide:Text.ElideRight;color:Session.foreground;font.family:Session.fontFamily;font.pixelSize:13}
                    Text {Layout.fillWidth:true;text:shortcutRow.modelData.key+" · "+(shortcutRow.modelData.action==="command"?shortcutRow.modelData.argument:(ShortcutsState.actions.find(a=>a.id===shortcutRow.modelData.action)?.title || ""));elide:Text.ElideRight;color:Session.muted;font.family:Session.fontFamily;font.pixelSize:11}
                }
                AppearanceButton {text:"Edit";symbol:"settings";enabled:!ShortcutsState.busy && !root.editing;onClicked:root.open(shortcutRow.modelData)}
                AppearanceButton {text:shortcutRow.modelData.enabled?"Delete":"Restore";symbol:shortcutRow.modelData.enabled?"close":"plus";enabled:!ShortcutsState.busy && !root.editing;onClicked:shortcutRow.modelData.enabled?ShortcutsState.remove(shortcutRow.modelData.id):ShortcutsState.edit(Object.assign({},shortcutRow.modelData,{enabled:true}))}
            }
        }
        Text {anchors.centerIn:parent;visible:!list.count;text:ShortcutsState.loaded?"No shortcuts match this search":"Loading…";color:Session.muted;font.family:Session.fontFamily;font.pixelSize:13}
    }
    Text {Layout.fillWidth:true;visible:ShortcutsState.external.length>0 && !root.editing;text:"External shortcuts and mouse gestures: "+ShortcutsState.external.length+". They are kept in the Hyprland configuration; the editor does not overwrite unknown actions or submaps.";color:Session.muted;font.family:Session.fontFamily;font.pixelSize:11;wrapMode:Text.Wrap}
    RowLayout {
        id:footer
        Layout.fillWidth:true
        Text {Layout.fillWidth:true;text:root.editing?"Finish editing the entry":ShortcutsState.error || ShortcutsState.message || (ShortcutsState.dirty?"Unsaved changes":"All saved");color:Session.foreground;font.family:Session.fontFamily;font.pixelSize:12;wrapMode:Text.Wrap}
        AppearanceButton {text:"Cancel";symbol:"close";enabled:ShortcutsState.dirty && !ShortcutsState.busy && !root.editing;onClicked:ShortcutsState.cancel()}
        AppearanceButton {text:ShortcutsState.busy?"Checking…":"Apply";symbol:"check";primary:true;enabled:ShortcutsState.dirty && !ShortcutsState.busy && !root.editing;onClicked:ShortcutsState.apply()}
    }
}
