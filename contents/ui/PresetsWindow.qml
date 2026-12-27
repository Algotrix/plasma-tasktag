// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
// Changes the presets. They only change when they are saved, and the window does
// not close before it is clear what should happen with the changes.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

Window {
    id: window

    required property var presets
    required property var defaultPresets

    signal saved(presets: var)

    property var drafts: presets
    property int currentIndex: 0
    property bool asking: false // about unsaved changes, because it should be closed
    readonly property bool unsaved: JSON.stringify(drafts) !== JSON.stringify(presets)

    function open(): void {
        drafts = presets;
        asking = false;
        visible = true;
        requestActivate();
    }

    function edit(look: var): void {
        drafts = drafts.map((preset, index) => index === currentIndex ? Object.assign({}, preset, look) : preset);
    }

    title: i18n("Presets")
    modality: Qt.WindowModal
    color: content.Kirigami.Theme.backgroundColor

    readonly property int fittingWidth: content.implicitWidth + 2 * content.anchors.margins
    readonly property int fittingHeight: content.implicitHeight + 2 * content.anchors.margins
    width: fittingWidth
    height: fittingHeight
    minimumWidth: fittingWidth
    maximumWidth: fittingWidth
    minimumHeight: fittingHeight
    maximumHeight: fittingHeight

    onClosing: close => {
        if (unsaved) {
            close.accepted = false;
            asking = true;
        }
    }

    Shortcut {
        // Would also react to keys in a window below or on top of this one.
        enabled: window.visible && !lookEditor.choosingColor
        sequences: [StandardKey.Cancel, StandardKey.Close]
        onActivated: window.close()
    }

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        spacing: Kirigami.Units.largeSpacing

        PlasmaComponents.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            text: i18n("The presets are the colors in the context menu. Windows that are already tagged keep their look.")
            wrapMode: Text.Wrap
        }

        RowLayout {
            PresetRow {
                presets: window.drafts
                currentIndex: window.currentIndex
                onPicked: index => window.currentIndex = index
            }

            Item { Layout.fillWidth: true }

            PlasmaComponents.ToolButton {
                icon.name: "edit-undo"
                text: i18n("Default")
                PlasmaComponents.ToolTip.text: i18n("Reset this preset to its default")
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: window.edit(window.defaultPresets[window.currentIndex])
            }
        }

        LookEditor {
            id: lookEditor

            look: window.drafts[window.currentIndex]
            onEdited: changes => window.edit(changes)
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.Label {
                Layout.fillWidth: true
                text: window.asking && window.unsaved ? i18n("Save the changes?") : ""
                font.bold: true
            }

            PlasmaComponents.Button {
                text: window.unsaved ? i18n("Discard") : i18n("Close")
                onClicked: window.visible = false
            }

            PlasmaComponents.Button {
                enabled: window.unsaved
                icon.name: "document-save"
                text: i18n("Save")
                onClicked: {
                    window.saved(window.drafts);
                    window.visible = false;
                }
            }
        }
    }
}
