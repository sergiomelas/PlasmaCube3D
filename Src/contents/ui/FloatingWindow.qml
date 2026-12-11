/*
    SPDX-FileCopyrightText: 2026 Sergio Melas <sergiomelas@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick
import QtQuick3D
import org.kde.kwin as KWinComponents

Model {
    id: floatingWindow

    // Automatically injected by Repeater3D from KWinComponents.WindowFilterModel's "window" role
    required property QtObject window
    readonly property QtObject win: window
    required property QtObject desktop
    required property QtObject targetScreen
    required property size faceSize
    required property real elevationProgress
    required property var elevationMap
    required property bool clipOverhanging

    readonly property var elevationEntry: window ? (elevationMap[String(window.internalId)] || null) : null

    signal layoutRelevantChanged()

    // Window frame & buffer geometry in logical face-local 2D coordinates (origin at top-left of targetScreen)
    readonly property real frameX: win ? (win.x - targetScreen.geometry.x) : 0
    readonly property real frameY: win ? (win.y - targetScreen.geometry.y) : 0
    readonly property real frameW: win ? Math.max(0, win.width) : 0
    readonly property real frameH: win ? Math.max(0, win.height) : 0

    // Include bufferGeometry so CSD shadows and floating dock (WayPlank) margins are never clipped
    readonly property bool hasBuf: win !== null && win.bufferGeometry !== undefined && win.bufferGeometry.width > 0 && win.bufferGeometry.height > 0
    readonly property real bufX: hasBuf ? (win.bufferGeometry.x - targetScreen.geometry.x) : frameX
    readonly property real bufY: hasBuf ? (win.bufferGeometry.y - targetScreen.geometry.y) : frameY
    readonly property real bufRight: hasBuf ? (bufX + win.bufferGeometry.width) : (frameX + frameW)
    readonly property real bufBottom: hasBuf ? (bufY + win.bufferGeometry.height) : (frameY + frameH)

    readonly property real rawX: Math.min(frameX, bufX)
    readonly property real rawY: Math.min(frameY, bufY)
    readonly property real rawRight: Math.max(frameX + frameW, bufRight)
    readonly property real rawBottom: Math.max(frameY + frameH, bufBottom)
    readonly property real rawW: Math.max(0, rawRight - rawX)
    readonly property real rawH: Math.max(0, rawBottom - rawY)

    // Optional clipping to face bounds so windows do not pierce adjacent cube faces
    readonly property real clipX: clipOverhanging ? Math.max(0, rawX) : rawX
    readonly property real clipY: clipOverhanging ? Math.max(0, rawY) : rawY
    readonly property real clipRight: clipOverhanging ? Math.min(faceSize.width, rawRight) : rawRight
    readonly property real clipBottom: clipOverhanging ? Math.min(faceSize.height, rawBottom) : rawBottom
    readonly property real clipW: Math.max(0, clipRight - clipX)
    readonly property real clipH: Math.max(0, clipBottom - clipY)

    // WindowThumbnail anchors its (0, 0) at frameGeometry.topLeft
    readonly property real thumbOffsetX: frameX - clipX
    readonly property real thumbOffsetY: frameY - clipY

    readonly property bool isFloatingVisible: win !== null
        && !win.desktopWindow
        && !win.minimized
        && win.hidden !== true
        && clipW > 0
        && clipH > 0

    readonly property real targetElevation: elevationEntry ? elevationEntry.elevation : 0.0
    readonly property int stackRank: elevationEntry ? elevationEntry.rank : 0
    readonly property real currentZ: targetElevation * elevationProgress

    visible: isFloatingVisible
    pickable: isFloatingVisible
    source: "#Rectangle"

    // Map 2D screen-local center (+Y down) -> QtQuick3D face-local center (+Y up, +Z outward)
    position: Qt.vector3d(
        (clipX + clipW * 0.5) - faceSize.width * 0.5,
        faceSize.height * 0.5 - (clipY + clipH * 0.5),
        currentZ
    )

    // Built-in #Rectangle is 100x100 units centered at origin
    scale: Qt.vector3d(
        Math.max(1.0, clipW) / 100.0,
        Math.max(1.0, clipH) / 100.0,
        1.0
    )

    // Subtle negative depth bias keeps stacked transparent windows sorted front-to-back reliably
    depthBias: -stackRank * 15

    materials: [
        PrincipledMaterial {
            lighting: PrincipledMaterial.NoLighting
            cullMode: Material.NoCulling
            alphaMode: PrincipledMaterial.Blend
            baseColorMap: Texture {
                sourceItem: Item {
                    width: Math.max(1, Math.round(floatingWindow.clipW))
                    height: Math.max(1, Math.round(floatingWindow.clipH))
                    clip: true
                    visible: floatingWindow.isFloatingVisible

                    Loader {
                        active: floatingWindow.isFloatingVisible
                        sourceComponent: Component {
                            KWinComponents.WindowThumbnail {
                                client: floatingWindow.win
                                x: floatingWindow.thumbOffsetX
                                y: floatingWindow.thumbOffsetY
                            }
                        }
                    }
                }
            }
        }
    ]

    Connections {
        target: floatingWindow.win
        ignoreUnknownSignals: true

        function onStackingOrderChanged() {
            floatingWindow.layoutRelevantChanged();
        }
        function onMinimizedChanged() {
            floatingWindow.layoutRelevantChanged();
        }
        function onHiddenChanged() {
            floatingWindow.layoutRelevantChanged();
        }
        function onDesktopWindowChanged() {
            floatingWindow.layoutRelevantChanged();
        }
        function onDockChanged() {
            floatingWindow.layoutRelevantChanged();
        }
    }
}
