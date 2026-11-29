pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "AppearanceCatalog.js" as Catalog

ScrollView {
 id: root
 property string element: AppearanceState.element
 contentWidth: availableWidth; clip: true
 ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
 rightPadding: 6
 onElementChanged: { const view = contentItem as Flickable; if (view) view.contentY = 0; }
 Component.onCompleted: AppearanceState.begin()
 ColumnLayout {
  width: root.availableWidth; spacing: 12
  Repeater {
   model: Catalog.groups(root.element)
   AppearanceSection {
    id: group
    required property var modelData
    Layout.fillWidth: true
    title: modelData.title; symbol: modelData.icon
    description: modelData.title === "Material" ? "100% — solid background" : modelData.title === "Shadow" ? "0% — no shadow" : modelData.title === "Animations" ? "0 ms — instant transition" : root.element === "window" ? "Gap on each side: 5 px gives 10 px between windows. The outer gap is measured from the work area below the bar. Applies to windows in the layout." : root.element === "bar" && modelData.title === "Position" ? "Free space is reserved below for windows. Menus stay next to the bar." : ""
    Repeater {
     model: group.modelData.fields
     AppearanceSlider {
      required property var modelData
      Layout.fillWidth: true
      settingKey: modelData.key; label: modelData.label; minimum: modelData.min; maximum: modelData.max; suffix: modelData.suffix
     }
    }
   }
  }
  AppearanceSection {
   Layout.fillWidth: true; visible: root.element === "widget"
   title: "Widget motion"; description: "The toggle in the Widgets section also applies."; symbol: "music"
   RowLayout {
    Layout.fillWidth: true
    Text { Layout.fillWidth: true; text: "Decorative animations"; color: Session.foreground; font.family: Session.fontFamily; font.pixelSize: 12; wrapMode: Text.Wrap }
    SettingsToggle { checked: !!AppearanceState.draft.widgetAnimations; enabled: !AppearanceState.busy; Accessible.name: "Decorative widget animations"; onToggled: AppearanceState.edit("widgetAnimations", checked) }
   }
  }
  AppearanceSection {
   Layout.fillWidth: true; visible: root.element === "window" || root.element === "panel" || root.element === "bar" || root.element === "launcher"
   title: "Global blur"; description: "Blurs windows and content behind panels."; symbol: "blur"
   RowLayout {
    Layout.fillWidth: true
    Text { Layout.fillWidth: true; text: "Blur background"; color: Session.foreground; font.family: Session.fontFamily; font.pixelSize: 12 }
    SettingsToggle { checked: !!AppearanceState.draft.blurEnabled; enabled: !AppearanceState.busy; Accessible.name: "Global background blur"; onToggled: AppearanceState.edit("blurEnabled", checked) }
   }
   AppearanceSlider { Layout.fillWidth: true; settingKey: "blurSize"; label: "Blur strength"; minimum: 1; maximum: 8; suffix: ""; enabled: !!AppearanceState.draft.blurEnabled }
   AppearanceSlider { Layout.fillWidth: true; settingKey: "blurPasses"; label: "Passes"; minimum: 1; maximum: 2; suffix: ""; enabled: !!AppearanceState.draft.blurEnabled }
  }
 }
}
