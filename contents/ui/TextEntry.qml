// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later
// A text field with one or two lines. Enter goes on to the second line, and is
// reported as accepted in the last one.

import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

PlasmaComponents.ScrollView {
    id: root

    property alias text: area.text
    property alias placeholderText: area.placeholderText
    property int lines: 2
    readonly property int fittingHeight: Math.ceil(lines * metrics.lineSpacing) + area.topPadding + area.bottomPadding

    signal accepted()

    function focusAll(): void {
        area.forceActiveFocus();
        area.selectAll();
    }

    PlasmaComponents.ScrollBar.horizontal.policy: PlasmaComponents.ScrollBar.AlwaysOff
    PlasmaComponents.ScrollBar.vertical.policy: PlasmaComponents.ScrollBar.AlwaysOff

    FontMetrics {
        id: metrics
        font: area.font
    }

    PlasmaComponents.TextArea {
        id: area

        wrapMode: TextEdit.NoWrap
        textFormat: TextEdit.PlainText

        // More lines can still be pasted.
        onTextChanged: {
            const parts = text.split("\n");
            if (parts.length > root.lines) {
                const position = cursorPosition;
                text = [...parts.slice(0, root.lines - 1), parts.slice(root.lines - 1).join(" ")].join("\n");
                cursorPosition = Math.min(position, length);
            }
        }

        Keys.onTabPressed: nextItemInFocusChain().forceActiveFocus(Qt.TabFocusReason)
        Keys.onBacktabPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
        Keys.onReturnPressed: enter()
        Keys.onEnterPressed: enter()

        function enter(): void {
            const lineEnd = text.indexOf("\n");
            if (root.lines === 1 || (lineEnd >= 0 && cursorPosition > lineEnd)) {
                root.accepted();
            } else if (lineEnd >= 0) {
                cursorPosition = length;
            } else {
                insert(cursorPosition, "\n");
            }
        }
    }
}
