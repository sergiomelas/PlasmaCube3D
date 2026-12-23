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
    // Supports both integer percentages (100..500) and legacy float multipliers (1.0..5.0)
    readonly property real cfgDistanceFactor: {
        if (effect.configuration.DistanceFactor === undefined) {
            return 1.75;
        }
        const raw = Number(effect.configuration.DistanceFactor);
        return raw <= 10.0 ? Math.max(1.0, raw) : Math.max(1.0, raw / 100.0);
    }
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
    readonly property real cfgSlabThickness: effect.configuration.SlabThickness !== undefined
        ? Math.max(1.0, Math.min(20.0, Number(effect.configuration.SlabThickness))) : 8.0
    readonly property bool cfgBlackBackFace: effect.configuration.BlackBackFace !== undefined
        ? Boolean(effect.configuration.BlackBackFace) : true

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
    // Supports both integer percentages (20..300) and legacy float exposure multipliers (0.2..3.0)
    readonly property real cfgSkySphereBrightness: {
        if (effect.configuration.SkySphereBrightness === undefined) {
            return 1.0;
        }
        const raw = Number(effect.configuration.SkySphereBrightness);
        const val = raw <= 10.0 ? raw : (raw / 100.0);
        return Math.max(0.1, Math.min(4.0, val));
    }

    readonly property url defaultSkySphereUrl: Qt.resolvedUrl("skydome_default.jpg")
    readonly property url requestedSkySphereUrl: resolveImageUrl(cfgSkySphereImage)
    readonly property url resolvedSkySphereUrl: (skyImageProbe.status === Image.Error)
        ? defaultSkySphereUrl
        : requestedSkySphereUrl

    // Asynchronous probe detects missing/unreadable custom sky images so SkyBox falls back cleanly
    Image {
        id: skyImageProbe
        visible: false
        asynchronous: true
        cache: false
        source: root.cfgBackground === Constants.Background.SkyBox ? root.requestedSkySphereUrl : ""
    }

    function encodeLocalPathToFileUrl(localPath) {
        return "file://" + localPath.split("/").map(seg => encodeURIComponent(seg)).join("/");
    }

    function resolveImageUrl(rawPath) {
        if (!rawPath) {
            return defaultSkySphereUrl;
        }
        let cleaned = String(rawPath).trim();
        if ((cleaned.startsWith("\"") && cleaned.endsWith("\"")) ||
            (cleaned.startsWith("'") && cleaned.endsWith("'"))) {
            cleaned = cleaned.slice(1, -1).trim();
        }
        if (cleaned.length === 0) {
            return defaultSkySphereUrl;
        }
        if (cleaned.startsWith("qrc:")) {
            return cleaned;
        }
        if (cleaned.startsWith("file://")) {
            const rawLocal = cleaned.slice("file://".length);
            let decodedLocal = rawLocal;
            try {
                decodedLocal = decodeURIComponent(rawLocal);
            } catch (e) {
                decodedLocal = rawLocal;
            }
            return encodeLocalPathToFileUrl(decodedLocal);
        }
        if (cleaned.startsWith("/")) {
            return encodeLocalPathToFileUrl(cleaned);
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

    // --- Hidden Easter Egg: Rock Mode (type "ROCK" while cube is open) ---
    property bool rockModeActive: false
    property real rockTime: 0.0
    property real rockIntensity: rockModeActive ? 1.0 : 0.0
    Behavior on rockIntensity {
        NumberAnimation {
            duration: 420
            easing.type: Easing.OutCubic
        }
    }
    readonly property real rockBeatPhase: (rockTime * (124.0 / 60.0)) % 1.0
    readonly property real rockBeat: rockModeActive ? Math.pow(1.0 - rockBeatPhase, 3.0) : 0.0

    property string secretKeyBuffer: ""
    property var rockPlayer: null
    property int rockStationIndex: 0
    property int rockMirrorIndex: 0
    property int rockFailCount: 0
    property bool rockMuted: false
    property string rockTrackTitle: ""
    property string rockStatusNote: ""

    readonly property var rockStations: [
        {
            name: "SomaFM — Metal Detector",
            urls: [
                "https://ice1.somafm.com/metal-128-mp3",
                "https://ice2.somafm.com/metal-128-mp3",
                "https://ice4.somafm.com/metal-128-mp3"
            ]
        },
        {
            name: "Radio Paradise — Rock Mix",
            urls: [
                "https://stream.radioparadise.com/rock-128",
                "https://stream.radioparadise.com/rock-192"
            ]
        }
    ]

    readonly property string rockStationName: rockStations[rockStationIndex].name
    readonly property string rockMarqueeText: {
        const track = rockTrackTitle.length > 0 ? (" — " + rockTrackTitle) : "";
        const muteTag = rockMuted ? " [MUTED]" : "";
        const noteTag = rockStatusNote.length > 0 ? ("  •  " + rockStatusNote) : "";
        return "ROCK MODE" + muteTag + "  •  " + rockStationName + track + noteTag
            + "  •  Developed by Sergio Melas © 2026 with love for KDE Plasma 6 (Linux & FreeBSD)"
            + "  •  Based on KDE Plasma 6's official Desktop Cube by Vlad Zahorodnii"
            + "  •  [N] Next Station  •  [M] Mute  •  Type ROCK or [Esc] to Exit    ★    ";
    }

    Timer {
        id: secretBufferResetTimer
        interval: 2500
        repeat: false
        onTriggered: root.secretKeyBuffer = ""
    }

    FrameAnimation {
        id: rockFrameAnim
        running: root.rockModeActive && effect.activated
        onTriggered: root.rockTime += frameTime
    }

    function toggleRockMode() {
        if (rockModeActive) {
            stopRockMode();
        } else {
            startRockMode();
        }
    }

    function startRockMode() {
        rockFailCount = 0;
        rockMirrorIndex = 0;
        rockTrackTitle = "";
        rockStatusNote = "";
        rockMuted = false;
        rockModeActive = true;
        startRockAudio();
    }

    function stopRockMode() {
        rockModeActive = false;
        secretKeyBuffer = "";
        secretBufferResetTimer.stop();
        rockTrackTitle = "";
        rockStatusNote = "";
        stopRockAudio();
    }

    function nextRockStation() {
        if (!rockModeActive) {
            return;
        }
        rockStationIndex = (rockStationIndex + 1) % rockStations.length;
        rockMirrorIndex = 0;
        rockFailCount = 0;
        rockTrackTitle = "";
        rockStatusNote = "";
        playCurrentRockUrl();
    }

    function toggleRockMute() {
        if (!rockModeActive) {
            return;
        }
        rockMuted = !rockMuted;
        if (rockPlayer) {
            rockPlayer.outMuted = rockMuted;
        }
    }

    function startRockAudio() {
        stopRockAudio();
        try {
            rockPlayer = Qt.createQmlObject(
                'import QtQuick; import QtMultimedia; ' +
                'MediaPlayer { ' +
                '  id: mp; ' +
                '  audioOutput: AudioOutput { id: ao; volume: 0.75; muted: false } ' +
                '  property alias outMuted: ao.muted; ' +
                '}',
                root,
                "RockAudioPlayer"
            );
            rockPlayer.errorOccurred.connect(function() {
                if (root) {
                    root.handleRockStreamError();
                }
            });
            rockPlayer.metaDataChanged.connect(function() {
                if (root) {
                    root.updateRockTrackTitle();
                }
            });
            playCurrentRockUrl();
        } catch (e) {
            rockPlayer = null;
            rockStatusNote = "Visual Rock Mode (install QtMultimedia QML module for stream audio)";
        }
    }

    function playCurrentRockUrl() {
        if (!rockPlayer) {
            return;
        }
        const station = rockStations[rockStationIndex];
        const url = station.urls[rockMirrorIndex % station.urls.length];
        rockPlayer.outMuted = rockMuted;
        rockPlayer.source = url;
        rockPlayer.play();
    }

    function handleRockStreamError() {
        if (!rockModeActive || !rockPlayer) {
            return;
        }
        rockFailCount += 1;
        if (rockFailCount > 6) {
            stopRockAudio();
            rockStatusNote = "Stream offline — Visual Rock Mode active";
            return;
        }
        const station = rockStations[rockStationIndex];
        if (rockMirrorIndex + 1 < station.urls.length) {
            rockMirrorIndex += 1;
        } else {
            rockStationIndex = (rockStationIndex + 1) % rockStations.length;
            rockMirrorIndex = 0;
        }
        playCurrentRockUrl();
    }

    function updateRockTrackTitle() {
        if (!rockPlayer || !rockPlayer.metaData) {
            return;
        }
        try {
            const title = rockPlayer.metaData.stringValue(0); // MediaMetaData.Title == 0
            if (title && title.trim().length > 0) {
                rockTrackTitle = title.trim();
            }
        } catch (e) {
            // Ignore metadata read errors across QtMultimedia backend variants
        }
    }

    function stopRockAudio() {
        if (rockPlayer) {
            try {
                rockPlayer.stop();
                rockPlayer.source = "";
                rockPlayer.destroy();
            } catch (e) {
            }
            rockPlayer = null;
        }
    }

    Component.onDestruction: stopRockMode()

    function switchTo(desktop) {
        if (desktop) {
            if (typeof KWinComponents.Workspace.setCurrentDesktopForScreen === "function") {
                KWinComponents.Workspace.setCurrentDesktopForScreen(desktop, root.targetScreen);
            } else {
                // Fallback for kwin-x11
                KWinComponents.Workspace.currentDesktop = desktop;
            }
        }

        effect.deactivate();
    }

    function switchToSelected() {
        const eulerRotation = cameraController.cameraRotation.toEulerAngles();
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

        // Subtle directional lights illuminate only the 3D slab side edges (live screen/window planes stay unlit)
        // During Rock Mode, edge lighting pulses like concert stage lights on the beat
        DirectionalLight {
            eulerRotation: Qt.vector3d(-35, 35, 0)
            brightness: 0.85 + 1.35 * root.rockBeat * root.rockIntensity
            color: {
                if (root.rockIntensity <= 0.01) {
                    return Qt.rgba(1.0, 1.0, 1.0, 1.0);
                }
                const phase = (root.rockTime * 0.9) % 3.0;
                let r = 0.13, g = 0.83, b = 0.93; // Electric cyan
                if (phase >= 1.0 && phase < 2.0) {
                    r = 0.96; g = 0.62; b = 0.04; // Rock gold
                } else if (phase >= 2.0) {
                    r = 0.93; g = 0.28; b = 0.60; // Stage magenta
                }
                const k = root.rockIntensity;
                return Qt.rgba(1.0 * (1.0 - k) + r * k, 1.0 * (1.0 - k) + g * k, 1.0 * (1.0 - k) + b * k, 1.0);
            }
            ambientColor: Qt.rgba(0.08, 0.09, 0.12, 1.0)
        }

        DirectionalLight {
            eulerRotation: Qt.vector3d(25, -145, 0)
            brightness: 0.40 + 0.75 * (1.0 - root.rockBeat) * root.rockIntensity
            color: root.rockIntensity > 0.01
                ? Qt.rgba(1.0 - 0.55 * root.rockIntensity, 1.0 - 0.20 * root.rockIntensity, 1.0, 1.0)
                : Qt.rgba(1.0, 1.0, 1.0, 1.0)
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
            slabThickness: root.cfgSlabThickness
            blackBackFace: root.cfgBlackBackFace
            rockTime: root.rockTime
            rockBeat: root.rockBeat
            rockIntensity: root.rockIntensity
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
                        cameraRotation: Quaternion.fromEulerAngles(0, cube.desktopAzimuth(currentDesktop), 0)
                    }
                },
                State {
                    name: "distant"
                    PropertyChanges {
                        target: cameraController
                        radius: Math.max(cube.faceDistance, cube.faceSize.width * 0.45) * root.cfgDistanceFactor + 0.5 * cube.faceSize.height / Math.tan(0.5 * camera.fieldOfView * Math.PI / 180)
                        cameraRotation: Quaternion.fromEulerAngles(0, cube.desktopAzimuth(currentDesktop), 0).times(Quaternion.fromEulerAngles(-20, 0, 0))
                    }
                }
            ]

            Behavior on cameraRotation {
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
                const eulerAngles = cameraRotation.toEulerAngles();
                let next = Math.floor(eulerAngles.y / cube.angleTick) * cube.angleTick;
                if (Math.abs(next - eulerAngles.y) < 0.05 * cube.angleTick) {
                    next -= cube.angleTick;
                }
                cameraRotation = Quaternion.fromEulerAngles(0, next - eulerAngles.y, 0).times(cameraRotation);
            }

            function rotateToRight() {
                if (rotationAnimation.running) {
                    return;
                }
                const eulerAngles = cameraRotation.toEulerAngles();
                let next = Math.ceil(eulerAngles.y / cube.angleTick) * cube.angleTick;
                if (Math.abs(next - eulerAngles.y) < 0.05 * cube.angleTick) {
                    next += cube.angleTick;
                }
                cameraRotation = Quaternion.fromEulerAngles(0, next - eulerAngles.y, 0).times(cameraRotation);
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

    // Smooth right-to-left scrolling marquee HUD while Rock Mode is active
    Rectangle {
        id: rockMarqueeBar
        visible: root.rockIntensity > 0.01
        opacity: root.rockIntensity
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 28
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width * 0.78, 960)
        height: 40
        radius: 20
        clip: true
        color: Qt.rgba(0.06, 0.08, 0.13, 0.82)
        border.width: 1
        border.color: Qt.rgba(0.20 + 0.70 * root.rockBeat, 0.75, 0.98, 0.75)

        readonly property real scrollCycle: Math.max(1, marqueeTextA.implicitWidth)
        readonly property real scrollOffset: (root.rockTime * 95.0) % scrollCycle

        Text {
            id: marqueeTextA
            text: root.rockMarqueeText
            color: "#f1f5f9"
            font.pixelSize: 14
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
            x: -rockMarqueeBar.scrollOffset
        }

        Text {
            id: marqueeTextB
            text: root.rockMarqueeText
            color: "#f1f5f9"
            font.pixelSize: 14
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
            x: marqueeTextA.x + rockMarqueeBar.scrollCycle
        }
    }

    Keys.onPressed: event => {
        if (event.text && event.text.length === 1) {
            const ch = event.text.toUpperCase();
            if (ch >= "A" && ch <= "Z") {
                root.secretKeyBuffer = (root.secretKeyBuffer + ch).slice(-4);
                secretBufferResetTimer.restart();
                if (root.secretKeyBuffer === "ROCK") {
                    root.secretKeyBuffer = "";
                    secretBufferResetTimer.stop();
                    root.toggleRockMode();
                    event.accepted = true;
                    return;
                }
            }
        }
        if (root.rockModeActive) {
            if (event.key === Qt.Key_N) {
                root.nextRockStation();
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_M) {
                root.toggleRockMute();
                event.accepted = true;
                return;
            }
        }
    }

    Keys.onEscapePressed: {
        root.stopRockMode();
        effect.deactivate();
    }
    Keys.onLeftPressed: cameraController.rotateToLeft();
    Keys.onRightPressed: cameraController.rotateToRight();
    Keys.onEnterPressed: root.switchToSelected();
    Keys.onReturnPressed: root.switchToSelected();
    Keys.onSpacePressed: root.switchToSelected();

    Connections {
        target: effect
        function onActivatedChanged() {
            if (!effect.activated) {
                root.stopRockMode();
            }
        }
    }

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
