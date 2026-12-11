/*
    SPDX-FileCopyrightText: 2022 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-FileCopyrightText: 2026 Sergio Melas <sergiomelas@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

import QtQuick
import QtQuick.Window
import QtQuick3D
import org.kde.kwin as KWinComponents

import "constants.js" as Constants

Item {
    id: root
    focus: true

    readonly property QtObject targetScreen: KWinComponents.SceneView.screen
    property QtObject currentDesktop: {
        if (typeof KWinComponents.Workspace.currentDesktopForScreen === "function") {
            return KWinComponents.Workspace.currentDesktopForScreen(root.targetScreen);
        } else {
            // Fallback for kwin-x11
            return KWinComponents.Workspace.currentDesktop;
        }
    }

    // Defensive config readers (falls back cleanly if kwinrc has no explicit override yet)
    readonly property real cfgFaceDisplacement: effect.configuration.CubeFaceDisplacement !== undefined
        ? Number(effect.configuration.CubeFaceDisplacement) : 100.0
    readonly property real cfgDistanceFactor: effect.configuration.DistanceFactor !== undefined
        ? Number(effect.configuration.DistanceFactor) : 1.75
    readonly property real cfgWindowElevationStep: effect.configuration.WindowElevationStep !== undefined
        ? Number(effect.configuration.WindowElevationStep) : 35.0
    readonly property real cfgMaxTotalElevation: effect.configuration.MaxTotalElevation !== undefined
        ? Number(effect.configuration.MaxTotalElevation) : 280.0
    readonly property real cfgDockElevation: effect.configuration.DockElevation !== undefined
        ? Number(effect.configuration.DockElevation) : 18.0
    readonly property bool cfgFloatDocksAboveWindows: effect.configuration.FloatDocksAboveWindows !== undefined
        ? Boolean(effect.configuration.FloatDocksAboveWindows) : true
    readonly property real cfgFaceOpacity: effect.configuration.FaceOpacity !== undefined
        ? Math.max(0.1, Math.min(1.0, Number(effect.configuration.FaceOpacity) / 100.0)) : 0.90
    readonly property bool cfgShowWindowShadows: effect.configuration.ShowWindowShadows !== undefined
        ? Boolean(effect.configuration.ShowWindowShadows) : true
    readonly property real cfgShadowOpacity: effect.configuration.ShadowOpacity !== undefined
        ? Math.max(0.0, Math.min(1.0, Number(effect.configuration.ShadowOpacity) / 100.0)) : 0.45
    readonly property bool cfgAnimateElevation: effect.configuration.AnimateElevation !== undefined
        ? Boolean(effect.configuration.AnimateElevation) : true
    readonly property bool cfgClipOverhangingWindows: effect.configuration.ClipOverhangingWindows !== undefined
        ? Boolean(effect.configuration.ClipOverhangingWindows) : true

    // Infinite sky sphere (skydome bitmap) configuration
    readonly property int cfgBackground: effect.configuration.Background !== undefined
        ? Number(effect.configuration.Background) : Constants.Background.SkyBox
    readonly property string cfgSkySphereImage: {
        const primary = effect.configuration.SkySphereImage !== undefined
            ? String(effect.configuration.SkySphereImage).trim() : "";
        if (primary.length > 0) {
            return primary;
        }
        return effect.configuration.SkyBox !== undefined
            ? String(effect.configuration.SkyBox).trim() : "";
    }
    readonly property real cfgSkySphereBlur: effect.configuration.SkySphereBlur !== undefined
        ? Math.max(0.0, Math.min(1.0, Number(effect.configuration.SkySphereBlur) / 100.0)) : 0.0
    readonly property real cfgSkySphereRotation: effect.configuration.SkySphereRotation !== undefined
        ? Number(effect.configuration.SkySphereRotation) : 0.0
    readonly property real cfgSkySphereBrightness: effect.configuration.SkySphereBrightness !== undefined
        ? Math.max(0.1, Math.min(4.0, Number(effect.configuration.SkySphereBrightness))) : 1.0

    readonly property url resolvedSkySphereUrl: resolveImageUrl(cfgSkySphereImage)

    function resolveImageUrl(rawPath) {
        if (!rawPath) {
            return Qt.resolvedUrl("skydome_default.jpg");
        }
        let cleaned = String(rawPath).trim();
        if ((cleaned.startsWith("\"") && cleaned.endsWith("\"")) ||
            (cleaned.startsWith("'") && cleaned.endsWith("'"))) {
            cleaned = cleaned.slice(1, -1).trim();
        }
        if (cleaned.length === 0) {
            return Qt.resolvedUrl("skydome_default.jpg");
        }
        if (cleaned.startsWith("file://") || cleaned.startsWith("qrc:")) {
            return cleaned;
        }
        if (cleaned.startsWith("/")) {
            return "file://" + cleaned.split("/").map(seg => encodeURIComponent(seg)).join("/");
        }
        return Qt.resolvedUrl(cleaned);
    }

    // Smoothly lifts floating windows off the cube face on open and lands them flush on close
    property real elevationProgress: effect.activated ? 1.0 : 0.0
    Behavior on elevationProgress {
        enabled: root.cfgAnimateElevation
        NumberAnimation {
            duration: effect.animationDuration
            easing.type: Easing.OutCubic
        }
    }

    function switchTo(desktop) {
        if (typeof KWinComponents.Workspace.setCurrentDesktopForScreen === "function") {
            KWinComponents.Workspace.setCurrentDesktopForScreen(desktop, root.targetScreen);
        } else {
            // Fallback for kwin-x11
            KWinComponents.Workspace.currentDesktop = desktop;
        }

        effect.deactivate();
    }

    function switchToSelected() {
        const eulerRotation = cameraController.rotation.toEulerAngles();
        switchTo(cube.desktopAt(eulerRotation.y));
    }

    View3D {
        id: view
        anchors.fill: parent
        // Keep Offscreen mode until QtQuick3D accounts for QQuickRenderTarget::mirrorVertically()
        renderMode: View3D.Offscreen

        Loader {
            id: transparentSceneEnvironment
            active: root.cfgBackground == Constants.Background.Color
            sourceComponent: SceneEnvironment {
                backgroundMode: SceneEnvironment.Transparent

                Binding {
                    target: root.Window.window
                    property: "color"
                    value: effect.configuration.BackgroundColor
                }
            }
        }

        Loader {
            id: skyboxSceneEnvironment
            active: root.cfgBackground == Constants.Background.SkyBox
            sourceComponent: SceneEnvironment {
                backgroundMode: SceneEnvironment.SkyBox
                tonemapMode: SceneEnvironment.TonemapModeNone
                probeExposure: root.cfgSkySphereBrightness
                probeOrientation: Qt.vector3d(0, root.cfgSkySphereRotation, 0)
                skyboxBlurAmount: root.cfgSkySphereBlur
                lightProbe: Texture {
                    source: root.resolvedSkySphereUrl
                }
            }
        }

        environment: {
            if (skyboxSceneEnvironment.active) {
                return skyboxSceneEnvironment.item;
            } else {
                return transparentSceneEnvironment.item;
            }
        }

        PerspectiveCamera {
            id: camera
            clipNear: 10.0
            clipFar: 100000.0
        }

        Cube {
            id: cube
            targetScreen: root.targetScreen
            faceDisplacement: root.cfgFaceDisplacement
            faceSize: Qt.size(root.width, root.height)
            elevationProgress: root.elevationProgress
            windowElevationStep: root.cfgWindowElevationStep
            maxTotalElevation: root.cfgMaxTotalElevation
            dockElevation: root.cfgDockElevation
            floatDocksAboveWindows: root.cfgFloatDocksAboveWindows
            faceOpacity: root.cfgFaceOpacity
            showWindowShadows: root.cfgShowWindowShadows
            shadowOpacity: root.cfgShadowOpacity
            clipOverhangingWindows: root.cfgClipOverhangingWindows
        }

        CubeCameraController {
            id: cameraController
            anchors.fill: parent
            state: effect.activated ? "distant" : "close"
            camera: camera
            xInvert: effect.configuration.MouseInvertedX
            yInvert: effect.configuration.MouseInvertedY

            states: [
                State {
                    name: "close"
                    PropertyChanges {
                        target: cameraController
                        radius: cube.faceDistance + 0.5 * cube.faceSize.height / Math.tan(0.5 * camera.fieldOfView * Math.PI / 180)
                        rotation: Quaternion.fromEulerAngles(0, cube.desktopAzimuth(currentDesktop), 0)
                    }
                },
                State {
                    name: "distant"
                    PropertyChanges {
                        target: cameraController
                        radius: cube.faceDistance * root.cfgDistanceFactor + 0.5 * cube.faceSize.height / Math.tan(0.5 * camera.fieldOfView * Math.PI / 180)
                        rotation: Quaternion.fromEulerAngles(0, cube.desktopAzimuth(currentDesktop), 0).times(Quaternion.fromEulerAngles(-20, 0, 0))
                    }
                }
            ]

            Behavior on rotation {
                enabled: !cameraController.busy
                QuaternionAnimation {
                    id: rotationAnimation
                    duration: effect.animationDuration
                    easing.type: Easing.OutCubic
                }
            }
            Behavior on radius {
                NumberAnimation {
                    duration: effect.animationDuration
                    easing.type: Easing.OutCubic
                }
            }

            function rotateToLeft() {
                if (rotationAnimation.running) {
                    return;
                }
                const eulerAngles = rotation.toEulerAngles();
                let next = Math.floor(eulerAngles.y / cube.angleTick) * cube.angleTick;
                if (Math.abs(next - eulerAngles.y) < 0.05 * cube.angleTick) {
                    next -= cube.angleTick;
                }
                rotation = Quaternion.fromEulerAngles(0, next - eulerAngles.y, 0).times(rotation);
            }

            function rotateToRight() {
                if (rotationAnimation.running) {
                    return;
                }
                const eulerAngles = rotation.toEulerAngles();
                let next = Math.ceil(eulerAngles.y / cube.angleTick) * cube.angleTick;
                if (Math.abs(next - eulerAngles.y) < 0.05 * cube.angleTick) {
                    next += cube.angleTick;
                }
                rotation = Quaternion.fromEulerAngles(0, next - eulerAngles.y, 0).times(rotation);
            }
        }
    }

    MouseArea {
        anchors.fill: view
        onClicked: mouse => {
            const hitResult = view.pick(mouse.x, mouse.y);
            if (hitResult.objectHit && hitResult.objectHit.desktop) {
                root.switchTo(hitResult.objectHit.desktop);
            } else {
                root.switchToSelected();
            }
        }
    }

    Keys.onEscapePressed: effect.deactivate();
    Keys.onLeftPressed: cameraController.rotateToLeft();
    Keys.onRightPressed: cameraController.rotateToRight();
    Keys.onEnterPressed: root.switchToSelected();
    Keys.onReturnPressed: root.switchToSelected();
    Keys.onSpacePressed: root.switchToSelected();

    Connections {
        target: KWinComponents.Workspace
        function onCurrentDesktopChanged(previous, current, screen) {
            // Fallback for kwin-x11
            if (current === undefined && screen === undefined) {
                root.currentDesktop = KWinComponents.Workspace.currentDesktop;
                return;
            }

            if (screen !== root.targetScreen) {
                return;
            }

            root.currentDesktop = current;
        }
    }
}
