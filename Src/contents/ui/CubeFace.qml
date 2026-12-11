/*
    SPDX-FileCopyrightText: 2022 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-FileCopyrightText: 2026 Sergio Melas <sergiomelas@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick
import QtQuick3D
import org.kde.kwin as KWinComponents

Node {
    id: face

    required property QtObject desktop
    required property int index
    required property QtObject targetScreen
    required property size faceSize

    property real elevationProgress: 1.0
    property real windowElevationStep: 35.0
    property real maxTotalElevation: 280.0
    property real dockElevation: 18.0
    property bool floatDocksAboveWindows: true
    property real faceOpacity: 0.90
    property bool showWindowShadows: true
    property real shadowOpacity: 0.45
    property bool clipOverhangingWindows: true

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

    // Base cube face plane (z = 0): desktop wallpaper + projected shadows
    Model {
        id: basePlane
        readonly property QtObject desktop: face.desktop

        pickable: true
        source: "#Rectangle"
        position: Qt.vector3d(0, 0, 0)
        scale: Qt.vector3d(face.faceSize.width / 100.0, face.faceSize.height / 100.0, 1)

        materials: [
            PrincipledMaterial {
                cullMode: Material.NoCulling
                lighting: PrincipledMaterial.NoLighting
                opacity: face.faceOpacity
                alphaMode: face.faceOpacity < 0.999 ? PrincipledMaterial.Blend : PrincipledMaterial.Opaque
                baseColorMap: Texture {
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
            onLayoutRelevantChanged: face.scheduleRecompute()
        }
    }

    Component.onCompleted: scheduleRecompute()
}
