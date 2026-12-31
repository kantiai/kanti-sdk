// SPDX-License-Identifier: Apache-2.0
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    property bool reading: false
    property string note: ""
    readonly property string voice: Qt.resolvedUrl("../bin/listen.sh").toString().replace("file://", "")

    function quote(s) { return "'" + s.replace(/'/g, "'\\''") + "'" }
    function run(args) { shell.connectSource("sh " + quote(voice) + " " + args) }
    function toggle() {
        if (reading) { run("stop"); return }
        note = ""; reading = true
        run("selection")
    }

    Plasma5Support.DataSource {
        id: shell
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            if (source.endsWith(" stop")) return
            root.reading = false
            root.note = data["exit code"] === 3 ? i18n("Select some text first.") : data["exit code"] ? data.stderr.trim() : ""
        }
    }

    Plasmoid.icon: reading ? "media-playback-stop-symbolic" : "audio-speakers-symbolic"
    toolTipMainText: reading ? i18n("Stop") : i18n("Listen")
    toolTipSubText: note || i18n("Select text in any program, then click here.")
    preferredRepresentation: compactRepresentation

    // One click reads or stops. A long press, or the menu, opens the box to type in.
    compactRepresentation: MouseArea {
        onClicked: root.toggle()
        onPressAndHold: root.expanded = !root.expanded
        Kirigami.Icon { anchors.fill: parent; source: Plasmoid.icon; active: parent.containsMouse }
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText
        Accessible.onPressAction: root.toggle()
    }

    fullRepresentation: ColumnLayout {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 20
        Layout.minimumHeight: Kirigami.Units.gridUnit * 12
        PlasmaComponents.ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            PlasmaComponents.TextArea { id: box; placeholderText: i18n("Write or paste a text"); wrapMode: TextEdit.Wrap }
        }
        RowLayout {
            PlasmaComponents.Button {
                text: root.reading ? i18n("Stop") : i18n("Read")
                icon.name: root.reading ? "media-playback-stop" : "media-playback-start"
                enabled: root.reading || box.text.trim().length > 0
                onClicked: {
                    if (root.reading) { root.run("stop"); return }
                    root.note = ""; root.reading = true
                    root.run("text " + root.quote(box.text))
                }
            }
            PlasmaComponents.Label { Layout.fillWidth: true; text: root.note; elide: Text.ElideRight }
        }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Type a text")
            icon.name: "document-edit"
            onTriggered: root.expanded = true
        }
    ]
}
