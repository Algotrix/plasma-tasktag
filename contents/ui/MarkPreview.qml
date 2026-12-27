// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
// A shape as a small symbol, for the menu and the settings. Small shapes are
// smaller here, too. A thin frame stands for the entry if the shape is in its corner.

import QtQuick
import org.kde.kirigami as Kirigami
import "shapes.js" as Shapes

Item {
    id: root

    property alias mark: drawing.mark
    property alias shape: drawing.shape
    property alias fillOpacity: drawing.fillOpacity
    property color frameColor: Kirigami.Theme.textColor

    readonly property var definition: Shapes.find(shape)
    readonly property bool corner: definition.place === "corner"

    Rectangle {
        anchors.fill: parent
        visible: root.corner
        radius: 3
        color: "transparent"
        border.color: Qt.alpha(root.frameColor, 0.45)
    }

    MarkShape {
        id: drawing

        readonly property real size: Math.round(root.width * (root.corner ? 0.5 : root.definition.size ?? 1))

        x: root.corner ? root.width - size - 2 : (root.width - size) / 2
        y: root.corner ? 2 : (root.height - size) / 2
        width: size
        height: size
    }
}
