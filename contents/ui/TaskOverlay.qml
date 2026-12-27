// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-FileCopyrightText: 2012-2013 Eike Hein <hein@kde.org>
// SPDX-License-Identifier: GPL-2.0-or-later
//
// Sits on top of one taskbar icon and shows its tag: the colored shape on the
// entry and the text next to it. For the text, the entry in the taskbar is
// allowed to grow. How much of that it gets is up to the taskbar, entries
// without a text keep their size. Where the text does not fit, its end fades
// out, and where not even three letters fit, they are put on the icon instead.
//
// Instead of an own text, the title of the window can be shown. It then looks
// like in KDE's taskbar with titles: at most as wide, same shortening, and only
// the icon is left when there is no room.

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import "shapes.js" as Shapes

Item {
    id: root

    required property Item task
    property var entry // see "marks" in main.qml, undefined without a tag

    readonly property bool titled: entry?.title === true
    readonly property string text: titled ? String(task?.model?.display ?? "") : entry?.text ?? ""
    // An own text can have two lines. Where they do not fit, they become one.
    readonly property var lines: titled ? [text]
        : height >= 2 * metrics.height ? text.split("\n") : [text.replace("\n", " ")]
    readonly property string shortText: titled ? "" : Array.from(lines[0]).slice(0, 3).join("").trim()

    anchors.fill: parent
    z: 1000

    // --- Room for the text -----------------------------------------------------

    // PLASMA 6 SPECIAL CASE: relies on "Task.qml" limiting its width with
    // Layout.maximumWidth and centering the item that holds the icon, which is
    // recognized by its function "adjustMargin".
    readonly property Item iconBox: task.children.find(child => child.adjustMargin !== undefined) ?? null
    readonly property Item taskbar: task?.tasksRoot ?? null
    readonly property bool horizontal: taskbar?.vertical === false
    readonly property bool widen: text !== "" && !released && horizontal && iconBox !== null
        && taskbar?.iconsOnly === true && taskbar.taskList?.rows === 1

    // The width an icon normally has is the height of the taskbar plus a margin.
    property real iconMargin: 0
    readonly property real iconWidth: (taskbar?.height ?? 0) + iconMargin

    readonly property int gap: Kirigami.Units.smallSpacing
    readonly property real audioWidth: task.audioStreamIcon?.visible ? task.audioStreamIcon.width + gap : 0
    readonly property real room: widen ? Math.floor(width - iconWidth - gap - audioWidth) : 0
    readonly property int textWidth: Math.ceil(Math.max(...lines.map(line => metrics.advanceWidth(line)))) + 1
    readonly property bool textFits: room >= textWidth
    readonly property bool textShown: widen && room >= (titled ? minimumTitleRoom : Math.min(textWidth, Math.ceil(metrics.advanceWidth(shortText))))

    // SPECIAL CASE FOR PLASMA 6: the numbers of "LayoutMetrics.js" in KDE's
    // taskbar (preferredMaxWidth and spaceRequiredToShowText, by Eike Hein),
    // which the taskbar with icons only does not use itself.
    readonly property int minimumTitleRoom: Math.round(Kirigami.Units.gridUnit * 1.5)
    readonly property real titledWidth: {
        const spacing = Kirigami.Settings.tabletMode ? 3 : iconSpacing || 1;
        const height = taskbar?.height ?? 0;
        const verticalMargins = iconBox ? Math.max(0, root.height - iconBox.height) : 0;
        const launcherWidth = Math.min(height, Kirigami.Units.iconSizes.small * 3) + iconMargin / spacing - verticalMargins;
        const minimum = launcherWidth + Kirigami.Units.smallSpacing * 2 + Kirigami.Units.gridUnit * 8;
        const factor = [1.2, 1.6, 2][taskbar?.plasmoid?.configuration?.taskMaxWidth ?? 1] ?? 1;
        return Math.floor(minimum * Math.max(1, factor - Math.max(0, (Math.min(50, height) - 20) * 0.01)));
    }

    property bool measuring: false
    property bool released: false

    // Reads the normal width from the taskbar, with the own change taken back.
    function measure(): void {
        if (!taskbar) {
            return; // the entry is just being removed
        }
        measuring = true;
        iconMargin = task.Layout.maximumWidth - taskbar.height;
        measuring = false;
    }

    // Gives the entry back to the taskbar as it was.
    function release(): void {
        released = true;
    }

    readonly property var iconSpacing: taskbar?.plasmoid?.configuration?.iconSpacing
    onIconSpacingChanged: Qt.callLater(measure)
    Component.onCompleted: measure()

    Connections {
        target: root.taskbar
        function onHeightChanged(): void {
            Qt.callLater(root.measure);
        }
    }

    Binding {
        target: root.task.Layout
        property: "maximumWidth"
        value: {
            const needed = Math.ceil(root.iconWidth + root.textWidth + 2 * root.gap + root.audioWidth);
            return root.titled ? Math.min(needed, Math.max(root.iconWidth, root.titledWidth)) : needed;
        }
        when: root.widen && !root.measuring
        restoreMode: Binding.RestoreBindingOrValue
    }

    // The icon is centered, so it has to move to the left of the wider entry.
    Binding {
        target: root.iconBox?.anchors ?? null
        property: "horizontalCenterOffset"
        value: -(root.width - root.iconWidth) / 2
        when: root.textShown
        restoreMode: Binding.RestoreBindingOrValue
    }

    FontMetrics {
        id: metrics
        font: Kirigami.Theme.defaultFont
    }

    // --- Shape -------------------------------------------------------------------

    readonly property real iconCenter: iconBox ? iconBox.x + iconBox.width / 2 : width / 2

    MarkShape {
        // KDE's sign for sound is in the same corner.
        readonly property Item sound: root.task.audioStreamIcon?.visible ? root.task.audioStreamIcon : null
        readonly property rect area: Shapes.area(definition, root.width, root.height, root.iconCenter,
            sound ? sound.mapToItem(root, 0, 0).x : root.width)

        visible: root.entry?.color !== undefined
        mark: root.entry?.color ?? "transparent"
        shape: root.entry?.shape ?? ""
        fillOpacity: (root.entry?.opacity ?? 30) / 100
        x: area.x
        y: area.y
        width: area.width
        height: area.height
    }

    // --- Text --------------------------------------------------------------------

    Item {
        id: textArea

        readonly property int stripWidth: 4
        readonly property int strips: root.textFits ? 0 : Math.floor(Math.min(24, width / 2) / stripWidth)

        visible: root.textShown && !root.titled
        x: Math.round(root.iconWidth)
        width: Math.min(root.room, root.textWidth)
        height: root.height

        // The first part shows the text, the others are narrow strips that get
        // more and more transparent. Unlike a shader this works without a
        // graphics card, too.
        Repeater {
            model: textArea.visible ? textArea.strips + 1 : 0

            delegate: Item {
                id: part

                required property int index
                readonly property int solidWidth: textArea.width - textArea.strips * textArea.stripWidth

                clip: textArea.strips > 0
                x: index === 0 ? 0 : solidWidth + (index - 1) * textArea.stripWidth
                width: index === 0 ? solidWidth : textArea.stripWidth
                height: textArea.height
                opacity: 1 - index / (textArea.strips + 1)

                PlasmaComponents.Label {
                    x: -part.x
                    width: root.textWidth
                    height: part.height
                    verticalAlignment: Text.AlignVCenter
                    text: root.lines.join("\n")
                    font: Kirigami.Theme.defaultFont
                    textFormat: Text.PlainText
                    wrapMode: Text.NoWrap
                    elide: Text.ElideNone
                }
            }
        }
    }

    PlasmaComponents.Label {
        readonly property int lines: root.taskbar?.plasmoid?.configuration?.maxTextLines ?? 0

        visible: root.textShown && root.titled
        x: Math.round(root.iconWidth)
        y: root.iconBox?.y ?? 0
        width: root.room
        height: root.iconBox?.height ?? root.height
        verticalAlignment: Text.AlignVCenter
        text: visible ? root.text : ""
        font: Kirigami.Theme.defaultFont
        textFormat: Text.PlainText
        wrapMode: lines === 1 ? Text.NoWrap : Text.Wrap
        maximumLineCount: lines || undefined
        elide: Text.ElideRight
    }

    Rectangle {
        visible: root.shortText !== "" && root.horizontal && !root.textShown
        x: Math.round(root.iconCenter - width / 2)
        y: Math.round((root.iconBox ? root.iconBox.y + root.iconBox.height : root.height) - height + 1)
        width: Math.min(root.width, Math.ceil(shortLabel.implicitWidth) + 6)
        height: Math.ceil(shortLabel.implicitHeight)
        radius: 3
        color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.9)

        PlasmaComponents.Label {
            id: shortLabel
            anchors.centerIn: parent
            text: root.shortText
            font.family: Kirigami.Theme.smallFont.family
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            font.bold: true
            textFormat: Text.PlainText
            wrapMode: Text.NoWrap
        }
    }
}
