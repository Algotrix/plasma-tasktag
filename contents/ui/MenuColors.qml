// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
//
// Adds a row to the context menu of the taskbar icons: the presets on the left,
// then the text, "T" for the title of the window, "…" for the settings and the
// cross that removes the whole tag.
//
// A menu entry can only hold an icon and a text, so the entry itself stays
// empty and the cells are drawn on top of it. Clicks still go to the menu:
// it reports that the empty entry was clicked, and the cell that the mouse is
// on tells what was meant.

import QtQml
import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras

Item {
    id: root

    required property var presets // see main.qml
    required property int location
    property var entry // the tag of the window, see "marks" in main.qml
    property bool titleAvailable: true

    readonly property bool titled: entry?.title === true

    // The window whose menu is open.
    property string windowId

    signal picked(windowId: string, preset: var)
    signal textEntered(windowId: string, text: string)
    signal titleToggled(windowId: string)
    signal settingsRequested(windowId: string)
    signal removed(windowId: string)

    // The presets, then the text and the buttons at the right edge.
    readonly property var cells: [
        ...presets.map(preset => ({ action: "preset", preset: preset })),
        { action: "text" },
        { action: "title" },
        { action: "settings" },
        { action: "remove" }
    ]
    readonly property int textIndex: presets.length

    readonly property int cellWidth: 24
    readonly property int cellHeight: metrics.rowHeight // the whole row, so no click lands beside a cell
    readonly property int startGap: 9 // lines the presets up with the icons of the other entries
    readonly property int groupGap: 8
    readonly property int minimumTextWidth: 72
    readonly property int fixedWidth: startGap + (cells.length - 1) * cellWidth + 2 * groupGap // all but the text
    readonly property int minimumRowWidth: fixedWidth + minimumTextWidth

    property QtObject menu: null
    property Item task: null
    property int hoveredIndex: -1 // in cells
    property point origin
    property int rowWidth: minimumRowWidth
    property bool shown: false

    // SPECIAL CASE FOR THE BREEZE STYLE: a menu does not tell where its entries
    // are, so their size is calculated the way Breeze does it (breezestyle.cpp,
    // menuItemSizeFromContents). Other styles may need other numbers.
    QtObject {
        id: metrics

        readonly property int menuMargin: 4
        readonly property int entryMargin: 4
        readonly property int iconSize: 20
        readonly property int arrowSize: 20
        readonly property int spacing: 2
        readonly property int separatorHeight: 5
        readonly property int textHeight: Math.round(menuFont.ascent) + Math.round(menuFont.descent)
        readonly property int rowHeight: Math.max(textHeight, iconSize) + 1 + 2 * entryMargin

        function entryWidth(entry: var): real {
            if (!entry.visible || entry.separator) {
                return 0;
            }
            const text = String(entry.text).replace(/&(.)/g, "$1");
            return menuFont.advanceWidth(text) + iconSize + arrowSize + 2 * spacing + 2 * entryMargin;
        }

        function menuWidth(menu: var): real {
            let widest = 0;
            for (let i = 0; i < menu.content.length; ++i) {
                widest = Math.max(widest, entryWidth(menu.content[i]));
            }
            return Math.max(menu.minimumWidth, Math.ceil(widest) + 2 * menuMargin);
        }
    }

    // The font for menus can be set separately, but widgets only see the general one.
    FontMetrics {
        id: menuFont
        font: Kirigami.Theme.defaultFont
    }

    Component {
        id: entryComponent
        PlasmaExtras.MenuItem { text: " " }
    }

    Component {
        id: separatorComponent
        PlasmaExtras.MenuItem { separator: true }
    }

    // Called when the menu of an icon was created, right before it opens.
    function extend(task: Item, menu: QtObject, windowId: string): void {
        const atTop = location === PlasmaCore.Types.TopEdge;
        if (!atTop && location !== PlasmaCore.Types.BottomEdge) {
            return; // vertical panels: the position of the entry is unknown
        }

        // "Close" is the last entry and stays right next to the panel. Has to be
        // looked up first: new entries add themselves to the end of the menu.
        const neighbor = atTop ? menu.content[0] : menu.content[menu.content.length - 1];
        const entry = entryComponent.createObject(menu);
        menu.addMenuItem(entry, neighbor);
        menu.addMenuItem(separatorComponent.createObject(menu), neighbor);
        menu.minimumWidth = Math.max(menu.minimumWidth, minimumRowWidth + 2 * (metrics.menuMargin + metrics.entryMargin));

        inlineEditor.finish(true); // clicks on the panel do not take the focus from it
        root.windowId = windowId;
        root.task = task;
        root.menu = menu;
        hoveredIndex = -1;
        entry.clicked.connect(cellClicked);
    }

    function cellClicked(): void {
        const cell = cells[hoveredIndex];
        hoveredIndex = -1;
        switch (cell?.action) {
        case "preset":
            picked(windowId, cell.preset);
            break;
        case "text":
            inlineEditor.open(windowId,
                Qt.rect(origin.x + cellX(textIndex), origin.y, rowWidth - cellX(textIndex), cellHeight),
                titled ? "" : entry?.text ?? "", textPlaceholder);
            break;
        case "title":
            titleToggled(windowId);
            break;
        case "settings":
            settingsRequested(windowId);
            break;
        case "remove":
            removed(windowId);
            break;
        }
    }

    function cellX(index: int): int {
        if (index < textIndex) {
            return startGap + index * cellWidth;
        }
        return index === textIndex
            ? startGap + textIndex * cellWidth + groupGap
            : rowWidth - (cells.length - index) * cellWidth;
    }

    readonly property string textPlaceholder: titled ? String(task?.model?.display ?? "") : i18nc("placeholder in a narrow text field", "Text")

    InlineEditor {
        id: inlineEditor
        onTextEntered: (windowId, text) => root.textEntered(windowId, text)
    }

    function updateOrigin(): void {
        const icon = task.mapToGlobal(0, 0);
        const width = metrics.menuWidth(menu);

        // The menu starts at the left edge of the icon. Where that does not fit
        // on the screen, it ends at the right edge of the icon instead.
        let x = icon.x;
        if (x + width > Screen.virtualX + Screen.width) {
            x += task.width - width;
        }

        const y = location === PlasmaCore.Types.TopEdge
            ? icon.y + task.height + metrics.menuMargin
            : icon.y - metrics.menuMargin - 2 * metrics.rowHeight - metrics.separatorHeight;
        rowWidth = width - 2 * (metrics.menuMargin + metrics.entryMargin);
        origin = Qt.point(Math.round(x) + metrics.menuMargin + metrics.entryMargin, Math.round(y));
    }

    Connections {
        target: root.menu

        function onStatusChanged(): void {
            if (root.menu.status === PlasmaExtras.Menu.Open) {
                root.updateOrigin();
                root.shown = true;
            } else {
                root.shown = false;
            }
        }
    }

    // The menu belongs to the application style, not to the Plasma theme.
    SystemPalette {
        id: menuPalette
    }

    // One tiny window per cell: while a menu is open, Qt only reports that the
    // mouse entered a window, not how it moves inside of it.
    Instantiator {
        model: root.cells

        delegate: PlasmaCore.Dialog {
            id: cell

            required property var modelData
            required property int index

            type: PlasmaCore.Dialog.Tooltip
            flags: Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
            backgroundHints: PlasmaCore.Dialog.NoBackground
            visible: root.shown && (modelData.action !== "remove" || root.entry !== undefined)
                && (modelData.action !== "title" || root.titleAvailable)
            x: root.origin.x + root.cellX(index)
            y: root.origin.y

            mainItem: Item {
                width: cell.index === root.textIndex ? root.rowWidth - root.fixedWidth : root.cellWidth
                height: root.cellHeight

                MarkPreview {
                    anchors.centerIn: parent
                    width: mouse.containsMouse ? 22 : 18
                    height: width
                    visible: cell.modelData.action === "preset"
                    mark: cell.modelData.preset?.color ?? "transparent"
                    shape: cell.modelData.preset?.shape ?? ""
                    fillOpacity: (cell.modelData.preset?.opacity ?? 0) / 100
                    frameColor: menuPalette.windowText
                }

                // Only looks like a text field, see InlineEditor.qml.
                Rectangle {
                    readonly property string content: root.titled ? "" : (root.entry?.text ?? "").replace("\n", " / ")

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: parent.height - 4
                    radius: 4
                    visible: cell.modelData.action === "text"
                    color: menuPalette.base
                    border.width: 1
                    border.color: mouse.containsMouse ? menuPalette.highlight : Qt.alpha(menuPalette.windowText, 0.4)

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        verticalAlignment: Text.AlignVCenter
                        text: parent.content || root.textPlaceholder
                        textFormat: Text.PlainText
                        font: menuFont.font
                        elide: Text.ElideRight
                        color: Qt.alpha(menuPalette.text, parent.content ? 1 : 0.5)
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: mouse.containsMouse ? 22 : 18
                    height: width
                    radius: 4
                    visible: cell.modelData.action === "title"
                    color: root.titled ? menuPalette.highlight : "transparent"
                    border.width: root.titled ? 0 : 1
                    border.color: Qt.alpha(menuPalette.windowText, 0.5)

                    Text {
                        anchors.centerIn: parent
                        text: "T"
                        font.pixelSize: mouse.containsMouse ? 15 : 13
                        font.bold: true
                        color: root.titled ? menuPalette.highlightedText : menuPalette.windowText
                    }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 3
                    visible: cell.modelData.action === "settings"

                    Repeater {
                        model: 3

                        delegate: Rectangle {
                            width: mouse.containsMouse ? 5 : 4
                            height: width
                            radius: width / 2
                            antialiasing: true
                            color: menuPalette.windowText
                        }
                    }
                }

                Repeater {
                    model: cell.modelData.action === "remove" ? [45, -45] : []

                    delegate: Rectangle {
                        required property int modelData

                        anchors.centerIn: parent
                        width: mouse.containsMouse ? 22 : 18
                        height: 3
                        radius: 1.5
                        rotation: modelData
                        antialiasing: true
                        color: "#e53935"
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onContainsMouseChanged: {
                        if (containsMouse) {
                            root.hoveredIndex = cell.index;
                        } else if (root.shown && root.hoveredIndex === cell.index) {
                            // Not when the menu closes: the click arrives after that.
                            root.hoveredIndex = -1;
                        }
                    }
                }
            }
        }
    }
}
