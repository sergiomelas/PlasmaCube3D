//
//  Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
//
//  This file is part of PlasmaCube 3D.
//
//  PlasmaCube 3D is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 2 of the License, or
//  version 3 of the License.
//
//  PlasmaCube 3D is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program.  If not, see <https://www.gnu.org/licenses/>.
//

import QtQuick
import QtQuick3D
import org.kde.kwin as KWinComponents

Node {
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
    property real slabThickness: 8.0
    property bool blackBackFace: true
    property real rockTime: 0.0
    property real rockBeat: 0.0
    property real rockIntensity: 0.0

    readonly property var elevationEntry: window ? (elevationMap[String(window.internalId)] || null) : null

    signal layoutRelevantChanged()

    // Window frame & buffer geometry in logical face-local 2D coordinates (origin at top-left of targetScreen)
    readonly property real frameX: win ? (win.x - targetScreen.geometry.x) : 0
    readonly property real frameY: win ? (win.y - targetScreen.geometry.y) : 0
    readonly property real frameW: win ? Math.max(0, win.width) : 0
    readonly property real frameH: win ? Math.max(0, win.height) : 0

    // Include bufferGeometry on the front texture plane so CSD shadows and dock margins are never clipped
    readonly property bool hasBuf: win !== null && win.bufferGeometry !== undefined && win.bufferGeometry.width > 0 && win.bufferGeometry.height > 0
    readonly property real bufX: hasBuf ? (win.bufferGeometry.x - targetScreen.geometry.x) : frameX
    readonly property real bufY: hasBuf ? (win.bufferGeometry.y - targetScreen.geometry.y) : frameY
    readonly property real bufRight: hasBuf ? (bufX + win.bufferGeometry.width) : (frameX + frameW)
    readonly property real bufBottom: hasBuf ? (bufY + win.bufferGeometry.height) : (frameY + frameH)

    readonly property real rawX: Math.min(frameX, bufX)
    readonly property real rawY: Math.min(frameY, bufY)
    readonly property real rawRight: Math.max(frameX + frameW, bufRight)
    readonly property real rawBottom: Math.max(frameY + frameH, bufBottom)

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

    // Solid 3D slab uses frameGeometry only (inset by 1.5 px to keep rounded corners crisp; never wraps CSD shadows)
    readonly property real slabInset: 1.5
    readonly property real frameClipX: clipOverhanging ? Math.max(0, frameX) : frameX
    readonly property real frameClipY: clipOverhanging ? Math.max(0, frameY) : frameY
    readonly property real frameClipRight: clipOverhanging ? Math.min(faceSize.width, frameX + frameW) : (frameX + frameW)
    readonly property real frameClipBottom: clipOverhanging ? Math.min(faceSize.height, frameY + frameH) : (frameY + frameH)
    readonly property real slabX: frameClipX + slabInset
    readonly property real slabY: frameClipY + slabInset
    readonly property real slabW: Math.max(0, (frameClipRight - frameClipX) - slabInset * 2.0)
    readonly property real slabH: Math.max(0, (frameClipBottom - frameClipY) - slabInset * 2.0)

    readonly property bool isFloatingVisible: win !== null
        && !win.desktopWindow
        && !win.minimized
        && win.hidden !== true
        && clipW > 0
        && clipH > 0

    readonly property real targetElevation: elevationEntry ? elevationEntry.elevation : 0.0
    readonly property int stackRank: elevationEntry ? elevationEntry.rank : 0

    // Multi-band Z-axis rock equalizer wave during Rock Mode (phase-offset by window X + stackRank)
    readonly property real normCenterX: faceSize.width > 0 ? ((clipX + clipW * 0.5) / faceSize.width) : 0.5
    readonly property real bandPhase: normCenterX * 6.28318 + stackRank * 1.15
    readonly property real rockWaveZ: {
        if (rockIntensity <= 0.001 || !isFloatingVisible) {
            return 0.0;
        }
        const bassPulse = rockBeat * (28.0 + (stackRank % 3) * 14.0);
        const midWave = (0.5 + 0.5 * Math.sin(rockTime * 6.8 + bandPhase)) * 42.0;
        const hiRipple = (0.5 + 0.5 * Math.cos(rockTime * 13.6 - bandPhase * 1.7)) * 16.0;
        return (bassPulse + midWave + hiRipple) * rockIntensity * elevationProgress;
    }

    readonly property real currentZ: targetElevation * elevationProgress + rockWaveZ

    // Clamp extrusion depth so thick windows + optional rear face never clip into the desktop plane at z = 0
    readonly property real actualSlabDepth: Math.min(
        Math.max(1.0, slabThickness) * Math.max(0.0, elevationProgress),
        Math.max(0.0, currentZ - 1.5)
    )
    // Skip solid #Cube backing slab on docks/panels (e.g. WayPlank) that use transparent overlays;
    // instead extrude docks using alpha-masked multi-slice layers of the live windowTexture
    readonly property bool hasSlab: isFloatingVisible
        && !win.dock
        && slabW > 6.0
        && slabH > 6.0
        && actualSlabDepth > 0.25
    readonly property bool hasDockExtrusion: isFloatingVisible
        && win.dock
        && actualSlabDepth > 0.25
    readonly property int dockSliceCount: hasDockExtrusion
        ? Math.max(2, Math.min(8, Math.ceil(actualSlabDepth / 2.2)))
        : 0

    visible: isFloatingVisible

    // Shared live WindowThumbnail texture (reused by both frontPlane and extruded mirrored backPlane)
    Texture {
        id: windowTexture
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

    // Front textured plane: crisp unlit live WindowThumbnail at +Z
    Model {
        id: frontPlane
        readonly property QtObject desktop: floatingWindow.desktop

        visible: floatingWindow.isFloatingVisible
        pickable: floatingWindow.isFloatingVisible
        source: "#Rectangle"

        // Map 2D screen-local center (+Y down) -> QtQuick3D face-local center (+Y up, +Z outward)
        position: Qt.vector3d(
            (floatingWindow.clipX + floatingWindow.clipW * 0.5) - floatingWindow.faceSize.width * 0.5,
            floatingWindow.faceSize.height * 0.5 - (floatingWindow.clipY + floatingWindow.clipH * 0.5),
            floatingWindow.currentZ
        )

        // Built-in #Rectangle is 100x100 units centered at origin
        scale: Qt.vector3d(
            Math.max(1.0, floatingWindow.clipW) / 100.0,
            Math.max(1.0, floatingWindow.clipH) / 100.0,
            1.0
        )

        // Subtle negative depth bias keeps stacked transparent windows sorted front-to-back reliably
        depthBias: -floatingWindow.stackRank * 15

        materials: [
            PrincipledMaterial {
                lighting: PrincipledMaterial.NoLighting
                cullMode: (floatingWindow.hasSlab || floatingWindow.hasDockExtrusion)
                    ? Material.BackFaceCulling : Material.NoCulling
                alphaMode: PrincipledMaterial.Blend
                baseColorMap: windowTexture
            }
        ]
    }

    // Alpha-masked 3D extrusion slices for docks & floating panels (preserves transparent areas around icons)
    Repeater3D {
        model: floatingWindow.dockSliceCount

        delegate: Model {
            required property int index
            readonly property QtObject desktop: floatingWindow.desktop
            readonly property real frac: (index + 1) / (floatingWindow.dockSliceCount + 1)

            visible: floatingWindow.hasDockExtrusion
            pickable: false
            source: "#Rectangle"

            position: Qt.vector3d(
                (floatingWindow.clipX + floatingWindow.clipW * 0.5) - floatingWindow.faceSize.width * 0.5,
                floatingWindow.faceSize.height * 0.5 - (floatingWindow.clipY + floatingWindow.clipH * 0.5),
                floatingWindow.currentZ - 0.5 - floatingWindow.actualSlabDepth * frac
            )

            scale: Qt.vector3d(
                Math.max(1.0, floatingWindow.clipW) / 100.0,
                Math.max(1.0, floatingWindow.clipH) / 100.0,
                1.0
            )

            depthBias: -floatingWindow.stackRank * 15 + (index + 1)

            materials: [
                PrincipledMaterial {
                    baseColor: "#181e2a"
                    lighting: PrincipledMaterial.NoLighting
                    cullMode: Material.NoCulling
                    alphaMode: PrincipledMaterial.Blend
                    baseColorMap: windowTexture
                }
            ]
        }
    }

    // Rear face for alpha-extruded docks & panels (obsidian silhouette or horizontally-mirrored content)
    Model {
        id: dockBackPlane
        readonly property QtObject desktop: floatingWindow.desktop

        visible: floatingWindow.hasDockExtrusion
        pickable: visible
        source: "#Rectangle"

        position: Qt.vector3d(
            (floatingWindow.clipX + floatingWindow.clipW * 0.5) - floatingWindow.faceSize.width * 0.5,
            floatingWindow.faceSize.height * 0.5 - (floatingWindow.clipY + floatingWindow.clipH * 0.5),
            floatingWindow.currentZ - 0.5 - floatingWindow.actualSlabDepth
        )

        scale: Qt.vector3d(
            Math.max(1.0, floatingWindow.clipW) / 100.0,
            Math.max(1.0, floatingWindow.clipH) / 100.0,
            1.0
        )

        depthBias: -floatingWindow.stackRank * 15 + 10

        materials: [
            PrincipledMaterial {
                baseColor: floatingWindow.blackBackFace ? "#0e1117" : "#ffffff"
                lighting: PrincipledMaterial.NoLighting
                cullMode: Material.FrontFaceCulling
                alphaMode: PrincipledMaterial.Blend
                baseColorMap: windowTexture
            }
        ]
    }

    // Solid 3D window parallelepiped behind frontPlane: obsidian black rear face + subtly lit edges
    Model {
        id: windowSlab
        readonly property QtObject desktop: floatingWindow.desktop

        visible: floatingWindow.hasSlab
        pickable: floatingWindow.hasSlab
        source: "#Cube"

        position: Qt.vector3d(
            (floatingWindow.slabX + floatingWindow.slabW * 0.5) - floatingWindow.faceSize.width * 0.5,
            floatingWindow.faceSize.height * 0.5 - (floatingWindow.slabY + floatingWindow.slabH * 0.5),
            floatingWindow.currentZ - 0.5 - floatingWindow.actualSlabDepth * 0.5
        )

        scale: Qt.vector3d(
            Math.max(1.0, floatingWindow.slabW) / 100.0,
            Math.max(1.0, floatingWindow.slabH) / 100.0,
            Math.max(0.5, floatingWindow.actualSlabDepth) / 100.0
        )

        materials: [
            PrincipledMaterial {
                baseColor: "#0e1117"
                roughness: 0.35
                metalness: 0.25
                lighting: PrincipledMaterial.FragmentLighting
                cullMode: Material.BackFaceCulling
                alphaMode: PrincipledMaterial.Opaque
            }
        ]
    }

    // Extruded mirrored rear window face (when BlackBackFace is unchecked)
    // Uses FrontFaceCulling with 0 deg rotation so rear pixels align 1:1 along Z (horizontally mirrored from behind)
    Model {
        id: backPlane
        readonly property QtObject desktop: floatingWindow.desktop

        visible: floatingWindow.hasSlab && !floatingWindow.blackBackFace
        pickable: visible
        source: "#Rectangle"

        position: Qt.vector3d(
            (floatingWindow.clipX + floatingWindow.clipW * 0.5) - floatingWindow.faceSize.width * 0.5,
            floatingWindow.faceSize.height * 0.5 - (floatingWindow.clipY + floatingWindow.clipH * 0.5),
            floatingWindow.currentZ - 1.0 - floatingWindow.actualSlabDepth
        )

        scale: Qt.vector3d(
            Math.max(1.0, floatingWindow.clipW) / 100.0,
            Math.max(1.0, floatingWindow.clipH) / 100.0,
            1.0
        )

        depthBias: -floatingWindow.stackRank * 15

        materials: [
            PrincipledMaterial {
                lighting: PrincipledMaterial.NoLighting
                cullMode: Material.FrontFaceCulling
                alphaMode: PrincipledMaterial.Blend
                baseColorMap: windowTexture
            }
        ]
    }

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
