//
//  Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
//  Copyright (C) 2022 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
//
//  This file is part of PlasmaCube 3D.
//  Derived from KDE Plasma 6 KWin Desktop Cube (GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL).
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
    id: face

    required property QtObject desktop
    required property int index
    required property QtObject targetScreen
    required property size faceSize
    required property int faceCount

    readonly property bool singleFaceMode: faceCount === 1
    readonly property bool flatSlabMode: faceCount <= 2
    // Force 100% opaque faces for 1-desktop (solid black back) and 2-desktop (back-to-back slab)
    readonly property real effectiveFaceOpacity: flatSlabMode ? 1.0 : faceOpacity

    property real elevationProgress: 1.0
    property real windowElevationStep: 35.0
    property real maxTotalElevation: 280.0
    property real dockElevation: 18.0
    property bool floatDocksAboveWindows: true
    property real faceOpacity: 0.90
    property bool showWindowShadows: true
    property real shadowOpacity: 0.45
    property bool clipOverhangingWindows: true
    property real slabThickness: 8.0
    property bool blackBackFace: true
    property real rockTime: 0.0
    property real rockBeat: 0.0
    property real rockIntensity: 0.0

    readonly property real targetScreenDepth: faceCount === 2
        ? Math.max(1.0, slabThickness * 0.5)
        : Math.max(1.0, slabThickness)
    readonly property real currentScreenDepth: targetScreenDepth * Math.max(0.0, elevationProgress)

    // Per-face normalized Z-elevation map: { internalId: { elevation, rank, isDock } }
    property var elevationMap: ({})

    onWindowElevationStepChanged: scheduleRecompute()
    onMaxTotalElevationChanged: scheduleRecompute()
    onDockElevationChanged: scheduleRecompute()
    onFloatDocksAboveWindowsChanged: scheduleRecompute()

    KWinComponents.WindowFilterModel {
        id: faceWindowModel
        activity: KWinComponents.Workspace.currentActivity
        desktop: face.desktop
        screenName: face.targetScreen.name
        windowModel: KWinComponents.WindowModel {}
    }

    // Coalesces bursts of window additions or stackingOrder changes into one O(N log N) pass
    Timer {
        id: recomputeTimer
        interval: 0
        repeat: false
        onTriggered: face.recomputeElevations()
    }

    function scheduleRecompute() {
        if (!recomputeTimer.running) {
            recomputeTimer.start();
        }
    }

    function recomputeElevations() {
        const normals = [];
        const docks = [];
        const count = windowRepeater.count;

        for (let i = 0; i < count; ++i) {
            const item = windowRepeater.objectAt(i);
            if (!item || !item.win) {
                continue;
            }
            const w = item.win;
            if (w.desktopWindow || w.minimized || w.hidden === true) {
                continue;
            }
            if (w.width <= 0 || w.height <= 0) {
                continue;
            }
            const entry = {
                id: String(w.internalId),
                order: w.stackingOrder
            };
            if (w.dock) {
                docks.push(entry);
            } else {
                normals.push(entry);
            }
        }

        normals.sort((a, b) => a.order - b.order);
        docks.sort((a, b) => a.order - b.order);

        const step = Math.max(0.0, face.windowElevationStep);
        const maxElev = Math.max(step, face.maxTotalElevation);
        const effectiveStep = (normals.length > 0 && normals.length * step > maxElev)
            ? (maxElev / normals.length)
            : step;

        const map = {};
        let topNormalZ = 0.0;
        let rank = 1;

        for (let i = 0; i < normals.length; ++i) {
            const z = (i + 1) * effectiveStep;
            topNormalZ = z;
            map[normals[i].id] = {
                elevation: z,
                rank: rank++,
                isDock: false
            };
        }

        const dockBase = face.floatDocksAboveWindows ? topNormalZ : 0.0;
        const dockStep = Math.min(8.0, Math.max(2.0, effectiveStep * 0.25));
        for (let i = 0; i < docks.length; ++i) {
            const z = dockBase + Math.max(0.0, face.dockElevation) + i * dockStep;
            map[docks[i].id] = {
                elevation: z,
                rank: rank++,
                isDock: true
            };
        }

        face.elevationMap = map;
    }

    // Shared live desktop base texture (reused by both front and extruded mirrored rear face)
    Texture {
        id: desktopBaseTexture
        sourceItem: DesktopBaseView {
            windowModel: faceWindowModel
            targetScreen: face.targetScreen
            width: Math.max(1, Math.round(face.faceSize.width))
            height: Math.max(1, Math.round(face.faceSize.height))
            elevationMap: face.elevationMap
            elevationProgress: face.elevationProgress
            showWindowShadows: face.showWindowShadows
            shadowOpacity: face.shadowOpacity
        }
    }

    // Base cube face plane (z = 0): desktop wallpaper + projected shadows facing +Z
    Model {
        id: basePlane
        readonly property QtObject desktop: face.desktop

        pickable: true
        source: "#Rectangle"
        position: Qt.vector3d(0, 0, 0)
        scale: Qt.vector3d(face.faceSize.width / 100.0, face.faceSize.height / 100.0, 1)

        materials: [
            PrincipledMaterial {
                cullMode: (face.effectiveFaceOpacity < 0.999 && face.currentScreenDepth <= 0.25)
                    ? Material.NoCulling : Material.BackFaceCulling
                lighting: PrincipledMaterial.NoLighting
                opacity: face.effectiveFaceOpacity
                alphaMode: face.effectiveFaceOpacity < 0.999 ? PrincipledMaterial.Blend : PrincipledMaterial.Opaque
                baseColorMap: desktopBaseTexture
            }
        ]
    }

    // Solid 3D screen slab behind basePlane: obsidian black rear face + subtly lit extruded side edges
    Model {
        id: screenSlab
        readonly property QtObject desktop: face.desktop

        visible: face.currentScreenDepth > 0.25
        pickable: visible
        source: "#Cube"
        position: Qt.vector3d(0, 0, -0.5 - face.currentScreenDepth * 0.5)
        scale: Qt.vector3d(
            face.faceSize.width / 100.0,
            face.faceSize.height / 100.0,
            Math.max(0.5, face.currentScreenDepth) / 100.0
        )

        materials: [
            PrincipledMaterial {
                baseColor: "#0e1117"
                roughness: 0.35
                metalness: 0.25
                cullMode: Material.BackFaceCulling
                lighting: PrincipledMaterial.FragmentLighting
                opacity: face.effectiveFaceOpacity < 0.999 ? Math.max(0.30, face.effectiveFaceOpacity) : 1.0
                alphaMode: face.effectiveFaceOpacity < 0.999 ? PrincipledMaterial.Blend : PrincipledMaterial.Opaque
            }
        ]
    }

    // Extruded mirrored rear desktop face (when BlackBackFace is unchecked; applies to 1-desktop and 3+ desktops)
    // Uses FrontFaceCulling with 0 deg rotation so every rear pixel aligns 1:1 along Z (horizontally mirrored from behind)
    Model {
        id: rearBasePlane
        readonly property QtObject desktop: face.desktop

        visible: !face.blackBackFace && face.faceCount !== 2 && face.currentScreenDepth > 0.25
        pickable: visible
        source: "#Rectangle"
        position: Qt.vector3d(0, 0, -1.0 - face.currentScreenDepth)
        scale: Qt.vector3d(face.faceSize.width / 100.0, face.faceSize.height / 100.0, 1)

        materials: [
            PrincipledMaterial {
                cullMode: Material.FrontFaceCulling
                lighting: PrincipledMaterial.NoLighting
                opacity: face.effectiveFaceOpacity
                alphaMode: face.effectiveFaceOpacity < 0.999 ? PrincipledMaterial.Blend : PrincipledMaterial.Opaque
                baseColorMap: desktopBaseTexture
            }
        ]
    }

    // Floating 3D windows and docks elevated along +Z
    Repeater3D {
        id: windowRepeater
        model: faceWindowModel

        onObjectAdded: face.scheduleRecompute()
        onObjectRemoved: face.scheduleRecompute()
        onCountChanged: face.scheduleRecompute()

        delegate: FloatingWindow {
            desktop: face.desktop
            targetScreen: face.targetScreen
            faceSize: face.faceSize
            elevationProgress: face.elevationProgress
            elevationMap: face.elevationMap
            clipOverhanging: face.clipOverhangingWindows
            slabThickness: face.slabThickness
            blackBackFace: face.blackBackFace
            rockTime: face.rockTime
            rockBeat: face.rockBeat
            rockIntensity: face.rockIntensity
            onLayoutRelevantChanged: face.scheduleRecompute()
        }
    }

    Component.onCompleted: scheduleRecompute()
}
