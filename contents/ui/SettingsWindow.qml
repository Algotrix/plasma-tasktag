// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
// The settings of one window. Changes take effect right away.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

Window {
    id: window

    required property var presets
    required property var defaultPresets

    // The window that is being tagged.
    property string windowId
    property Item task // its icon in the taskbar, if it is there at the moment
    property var entry // its tag, see "marks" in main.qml
    property bool windowOpen: false
    property bool titleAvailable: true

    signal lookEdited(windowId: string, changes: var)
    signal colorRemoved(windowId: string)
    signal textEdited(windowId: string, text: string)
    signal titleToggled(windowId: string)
    signal presetsSaved(presets: var)

    readonly property bool titled: entry?.title === true
    readonly property string ownText: entry?.text ?? ""

    // Kept while the icon is missing for a moment.
    property string windowTitle
    property var windowIcon
    readonly property string taskTitle: String(task?.model?.display ?? "")
    onTaskTitleChanged: rememberTask()
    onTaskChanged: rememberTask()

    function rememberTask(): void {
        if (task) {
            windowTitle = taskTitle;
            windowIcon = task.model.decoration;
        }
    }

    // Shape and opacity can be chosen before the color. They wait here for it.
    property var pendingLook: ({})
    readonly property bool colored: entry?.color !== undefined
    readonly property var look: colored ? entry : pendingLook

    // The colors of the presets in the shape and opacity that are chosen for the
    // window, so a click only changes its color. As long as nothing is chosen,
    // the presets themselves.
    readonly property string chosenShape: look.shape ?? ""
    readonly property int chosenOpacity: look.opacity ?? defaultPresets[0].opacity
    readonly property var rowLooks: chosenShape
        ? presets.map(preset => ({ color: preset.color, shape: chosenShape, opacity: chosenOpacity }))
        : presets

    function editLook(changes: var): void {
        if (colored || changes.color) {
            lookEdited(windowId, Object.assign({}, pendingLook, changes));
            pendingLook = {};
        } else {
            pendingLook = Object.assign({ shape: defaultPresets[0].shape }, pendingLook, changes);
        }
    }

    function removeColor(): void {
        pendingLook = { shape: entry.shape, opacity: entry.opacity };
        colorRemoved(windowId);
    }

    function open(): void {
        pendingLook = {};
        textEntry.fill();
        visible = true;
        raise();
        requestActivate();
        textEntry.focusAll();
    }

    title: "TaskTag"
    transientParent: null
    color: content.Kirigami.Theme.backgroundColor

    readonly property int fittingWidth: content.implicitWidth + 2 * content.anchors.margins
    readonly property int fittingHeight: content.implicitHeight + 2 * content.anchors.margins
    width: fittingWidth
    height: fittingHeight
    minimumWidth: fittingWidth
    maximumWidth: fittingWidth
    minimumHeight: fittingHeight
    maximumHeight: fittingHeight

    Shortcut {
        // Would also react to keys in a window on top of this one.
        enabled: !presetsWindow.visible && !lookEditor.choosingColor
        sequences: [StandardKey.Cancel, StandardKey.Close]
        onActivated: window.close()
    }

    PresetsWindow {
        id: presetsWindow

        transientParent: window
        presets: window.presets
        defaultPresets: window.defaultPresets
        onSaved: presets => window.presetsSaved(presets)
    }

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        enabled: window.windowOpen
        spacing: Kirigami.Units.largeSpacing

        PlasmaComponents.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: 1 // a long title must not widen the window
            text: window.windowOpen ? window.windowTitle : i18n("This window has been closed.")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            font.bold: true
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing

            TextEntry {
                id: textEntry

                property bool filling: false // the text is being filled in, not typed
                property bool typing: false

                function fill(): void {
                    filling = true;
                    text = window.titled ? "" : window.ownText;
                    filling = false;
                }

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.preferredHeight: fittingHeight
                placeholderText: window.titled ? window.windowTitle : i18n("Text next to the icon, up to two lines")
                onTextChanged: {
                    if (!filling) {
                        typing = true;
                        window.textEdited(window.windowId, text);
                        typing = false;
                    }
                }

                // Also changes from the context menu.
                Connections {
                    target: window
                    function onEntryChanged(): void {
                        if (!textEntry.typing) {
                            textEntry.fill();
                        }
                    }
                }
            }

            PlasmaComponents.ToolButton {
                enabled: textEntry.text !== ""
                icon.name: "edit-clear"
                display: PlasmaComponents.AbstractButton.IconOnly
                text: i18n("Clear text")
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: {
                    textEntry.text = "";
                    textEntry.focusAll();
                }
            }

            PlasmaComponents.Button {
                visible: window.titleAvailable
                checked: window.titled
                text: i18n("Window title")
                PlasmaComponents.ToolTip.text: i18n("Show the window title instead of your own text")
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: {
                    window.titleToggled(window.windowId);
                    textEntry.focusAll();
                }
            }
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing

            PresetRow {
                presets: window.rowLooks
                currentIndex: window.colored
                    ? window.presets.findIndex(preset => Qt.colorEqual(preset.color, window.entry.color)) : -1
                onPicked: index => window.editLook(window.rowLooks[index])
            }

            PlasmaComponents.Button {
                text: i18n("Presets…")
                PlasmaComponents.ToolTip.text: i18n("Change the colors in the context menu")
                PlasmaComponents.ToolTip.visible: hovered
                onClicked: presetsWindow.open()
            }

            Item { Layout.fillWidth: true }

            PlasmaComponents.ToolButton {
                enabled: window.colored
                icon.name: "window-close"
                text: i18n("Remove color")
                onClicked: window.removeColor()
            }
        }

        LookEditor {
            id: lookEditor

            look: window.look
            iconSource: window.windowIcon
            onEdited: changes => window.editLook(changes)
        }
    }
}
