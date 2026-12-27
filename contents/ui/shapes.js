// SPDX-FileCopyrightText: 2026 Algotrix
// SPDX-License-Identifier: GPL-2.0-or-later

// All shapes, in the order of the settings. To add one, add it here and in name():
//   id       saved with the tags and presets, so never change it
//   outline  "circle", "box", or an SVG path that touches the sides of a 100 x 100
//            square or is centered in it
//   place    icon    centered on the icon
//            corner  small in the upper right corner of the whole entry, always filled
//            task    surrounds the whole entry, icon and text
//   size     only for icon: share of the usual size
const star = "M50 2.4L65.5 33.7L100 38.8L75 63.1L80.9 97.6L50 81.3L19.1 97.6L25 63.1L0 38.8L34.5 33.7Z";
const list = [
    { id: "circle", outline: "circle", place: "icon", size: 1 },
    { id: "circle-small", outline: "circle", place: "icon", size: 2 / 3 },
    { id: "circle-corner", outline: "circle", place: "corner" },
    { id: "star", outline: star, place: "icon", size: 1 },
    { id: "star-small", outline: star, place: "icon", size: 2 / 3 },
    { id: "star-corner", outline: star, place: "corner" },
    { id: "box-small", outline: "box", place: "icon", size: 2 / 3 },
    { id: "box", outline: "box", place: "task" }
];

// A shape from a newer version is shown as a circle.
function find(id) {
    return list.find(shape => shape.id === id) ?? list[0];
}

function name(id) {
    switch (id) {
    case "circle": return i18n("Circle");
    case "circle-small": return i18n("Small circle");
    case "circle-corner": return i18n("Circle in the corner");
    case "star": return i18n("Star");
    case "star-small": return i18n("Small star");
    case "star-corner": return i18n("Star in the corner");
    case "box-small": return i18n("Small box");
    case "box": return i18n("Box around the whole entry");
    }
    return "";
}

// Where a shape goes in an entry of the taskbar. iconX is the center of the icon,
// right the edge that a shape in the corner keeps its distance from.
function area(shape, width, height, iconX, right) {
    const side = Math.min(width, height);
    let size = 0;
    switch (shape.place) {
    case "task":
        return Qt.rect(0, 0, width, height);
    case "corner":
        size = Math.round(side * 0.3);
        return Qt.rect(right - size - 3, 4, size, size);
    default:
        size = Math.max(0, side - 6) * shape.size; // keeps the line of the active window visible
        return Qt.rect(iconX - size / 2, (height - size) / 2, size, size);
    }
}
