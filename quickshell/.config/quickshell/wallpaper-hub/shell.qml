import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
    id: root

    // --- Live Auto-Matugen Palette (auto-reloads on change!) ---
    FileView {
        id: colorsFile
        path: "/home/jean/.cache/matugen/colors.json"
        watchChanges: true
        onFileChanged: colorsFile.reload()
    }

    readonly property var pal: {
        try {
            const raw = colorsFile.text();
            if (raw && raw.trim().length > 0) return JSON.parse(raw);
        } catch (e) {}
        return {};
    }

    readonly property color cSurfaceGlass:     pal.surface_glass      ?? "#D60E0E0F"
    readonly property color cSurfaceCard:      pal.surface_card       ?? "#CC1F1F21"
    readonly property color cSurfaceCardHover: pal.surface_card_hover ?? "#EB2A2A2B"
    readonly property color cSurfaceLowest:    pal.surface_lowest     ?? "#0E0E0F"
    readonly property color cOnSurface:        pal.on_surface         ?? "#E4E2E3"
    readonly property color cOnSurfaceVar:     pal.on_surface_variant ?? "#C8C6C7"
    readonly property color cOutlineVar:       pal.outline_variant    ?? "#474648"
    readonly property color cPrimary:          pal.primary            ?? "#C0C7D5"
    readonly property color cOnPrimary:        pal.on_primary         ?? "#2A313C"
    readonly property color cSecondary:        pal.secondary          ?? "#C3C6CF"
    readonly property color cOnSecondary:      pal.on_secondary       ?? "#2D3138"
    readonly property color cTertiary:         pal.tertiary           ?? "#BCC7DB"
    readonly property color cOnTertiary:       pal.on_tertiary        ?? "#263141"

    // --- Hub State ---
    property var allItems: []
    property var filteredItems: []
    property string activePath: ""
    property string selectedFilter: "all"        // all | static | gif | video
    property string searchQuery: ""
    property string selectedScheme: "scheme-tonal-spot"
    property string selectedMode: "dark"
    property string selectedTransition: "wipe"
    property bool isLoading: true
    property bool isApplying: false
    property string statusText: "Loading gallery..."

    readonly property var filterDefs: [
        { id: "all",    label: "All" },
        { id: "static", label: "Static" },
        { id: "gif",    label: "GIF" },
        { id: "video",  label: "Video" }
    ]

    readonly property var schemeDefs: [
        { id: "scheme-tonal-spot", label: "Tonal" },
        { id: "scheme-vibrant",    label: "Vibrant" },
        { id: "scheme-expressive", label: "Expressive" },
        { id: "scheme-fidelity",   label: "Fidelity" },
        { id: "scheme-neutral",    label: "Artist Neutral" }
    ]

    readonly property var transitionDefs: [
        { id: "wipe", label: "Wipe" },
        { id: "grow", label: "Grow" },
        { id: "wave", label: "Wave" },
        { id: "fade", label: "Fade" }
    ]

    function rebuildFilter() {
        const q = searchQuery.trim().toLowerCase();
        const out = [];
        for (let i = 0; i < allItems.length; i++) {
            const it = allItems[i];
            if (selectedFilter !== "all" && it.kind !== selectedFilter) continue;
            if (q.length > 0) {
                const hay = (it.name + " " + it.rel).toLowerCase();
                if (hay.indexOf(q) === -1) continue;
            }
            out.push(it);
        }
        filteredItems = out;
    }

    function applyTarget(targetPath, schemeOverride, closeAfter) {
        if (applyProc.running) return;
        const sch = schemeOverride ?? selectedScheme;
        isApplying = true;
        statusText = "Applying theme...";
        applyProc.closeOnFinish = !!closeAfter;
        applyProc.command = [
            "/home/jean/.config/quickshell/wallpaper-hub/scripts/apply_wallpaper.sh",
            targetPath,
            sch,
            selectedMode,
            selectedTransition
        ];
        if (targetPath !== "CURRENT" && targetPath !== "NEUTRAL") {
            activePath = targetPath;
        }
        selectedScheme = sch;
        applyProc.running = true;
    }

    function pickRandom() {
        if (filteredItems.length === 0) return;
        const idx = Math.floor(Math.random() * filteredItems.length);
        const item = filteredItems[idx];
        const nextScheme = (selectedScheme === "scheme-neutral") ? "scheme-tonal-spot" : selectedScheme;
        applyTarget(item.path, nextScheme, false);
    }

    function refreshIndex() {
        if (indexProc.running) return;
        isLoading = true;
        statusText = "Indexing wallpapers & videos...";
        indexProc.running = true;
    }

    // --- Indexer Process ---
    Process {
        id: indexProc
        running: true
        command: ["python3", "/home/jean/.config/quickshell/wallpaper-hub/scripts/index_wallpapers.py"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.isLoading = false;
                try {
                    const data = JSON.parse(this.text);
                    root.allItems = data.items || [];
                    if (data.state) {
                        root.activePath = data.state.activePath || "";
                        root.selectedScheme = data.state.scheme || "scheme-tonal-spot";
                        root.selectedMode = data.state.mode || "dark";
                        root.selectedTransition = data.state.transition || "wipe";
                    }
                    root.rebuildFilter();
                    root.statusText = root.allItems.length + " items ready";
                } catch (e) {
                    root.statusText = "Failed to index wallpapers";
                }
            }
        }
    }

    // --- Apply Process ---
    Process {
        id: applyProc
        running: false
        property bool closeOnFinish: false
        onExited: (code, status) => {
            root.isApplying = false;
            root.statusText = (code === 0) ? "Applied" : "Error (" + code + ")";
            if (closeOnFinish) Qt.quit();
        }
    }

    // --- Full-Screen Click-Outside Backdrop + Centered Glass Card ---
    PanelWindow {
        id: hubWin
        screen: Quickshell.screens[0]
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.namespace: "quickshell-wallhub"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore

        Item {
            id: keyScope
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Qt.quit()

            // Klik di luar kartu untuk menutup
            MouseArea {
                anchors.fill: parent
                onClicked: Qt.quit()
            }

            // --- Main Tinted Frosted Glass Card ---
            Rectangle {
                id: card
                width: Math.min(parent.width - 80, 1140)
                height: Math.min(parent.height - 96, 670)
                anchors.centerIn: parent
                radius: 20
                color: root.cSurfaceGlass
                border.width: 1
                border.color: root.cOutlineVar

                Behavior on color { ColorAnimation { duration: 240 } }
                Behavior on border.color { ColorAnimation { duration: 240 } }

                // Animasi pop-in halus 144Hz
                opacity: 0
                scale: 0.96
                Component.onCompleted: {
                    opacity = 1;
                    scale = 1.0;
                }
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

                // Cegah klik di dalam kartu menutup window
                MouseArea {
                    anchors.fill: parent
                    onClicked: mouse => mouse.accepted = true
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    // =========================================================
                    // 1. HEADER BAR (Title + Search + Filter Tabs + Refresh/Close)
                    // =========================================================
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: "󰸉  Wallpaper & Theme Hub"
                            color: root.cOnSurface
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 15
                            font.bold: true
                        }

                        Rectangle {
                            radius: 999
                            color: root.cSurfaceCard
                            border.width: 1
                            border.color: root.cOutlineVar
                            implicitHeight: 24
                            implicitWidth: countLbl.implicitWidth + 16
                            Text {
                                id: countLbl
                                anchors.centerIn: parent
                                text: root.filteredItems.length + " / " + root.allItems.length
                                color: root.cOnSurfaceVar
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 11
                            }
                        }

                        // Search Box
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.maximumWidth: 280
                            Layout.leftMargin: 6
                            height: 32
                            radius: 10
                            color: root.cSurfaceCard
                            border.width: 1
                            border.color: searchInput.activeFocus ? root.cPrimary : root.cOutlineVar

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 8

                                Text {
                                    text: ""
                                    color: root.cPrimary
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                }

                                TextInput {
                                    id: searchInput
                                    Layout.fillWidth: true
                                    color: root.cOnSurface
                                    selectionColor: root.cPrimary
                                    selectedTextColor: root.cOnPrimary
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    clip: true
                                    onTextChanged: {
                                        root.searchQuery = text;
                                        root.rebuildFilter();
                                    }
                                    Keys.onEscapePressed: Qt.quit()
                                    Keys.onReturnPressed: {
                                        if (root.filteredItems.length > 0) {
                                            const nextSch = (root.selectedScheme === "scheme-neutral") ? "scheme-tonal-spot" : root.selectedScheme;
                                            root.applyTarget(root.filteredItems[0].path, nextSch, false);
                                        }
                                    }

                                    Text {
                                        visible: searchInput.text.length === 0
                                        text: "Search wallpaper or video..."
                                        color: root.cOnSurfaceVar
                                        opacity: 0.65
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 12
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Type Filter Pills
                        RowLayout {
                            spacing: 6
                            Repeater {
                                model: root.filterDefs
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool active: root.selectedFilter === modelData.id
                                    radius: 999
                                    implicitHeight: 30
                                    implicitWidth: fTxt.implicitWidth + 20
                                    color: active ? root.cPrimary : (fMa.containsMouse ? root.cSurfaceCardHover : root.cSurfaceCard)
                                    border.width: 1
                                    border.color: active ? root.cPrimary : root.cOutlineVar

                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    Text {
                                        id: fTxt
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: active ? root.cOnPrimary : root.cOnSurface
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 12
                                        font.bold: active
                                    }
                                    MouseArea {
                                        id: fMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.selectedFilter = modelData.id;
                                            root.rebuildFilter();
                                        }
                                    }
                                }
                            }
                        }

                        // Refresh Button
                        Rectangle {
                            width: 32; height: 32; radius: 10
                            color: refMa.containsMouse ? root.cSurfaceCardHover : root.cSurfaceCard
                            border.width: 1; border.color: root.cOutlineVar
                            Text {
                                anchors.centerIn: parent
                                text: "󰑐"
                                color: root.cOnSurface
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 14
                            }
                            MouseArea {
                                id: refMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.refreshIndex()
                            }
                        }

                        // Close Button
                        Rectangle {
                            width: 32; height: 32; radius: 10
                            color: clsMa.containsMouse ? root.cSurfaceCardHover : root.cSurfaceCard
                            border.width: 1; border.color: root.cOutlineVar
                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                color: root.cOnSurface
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 14
                            }
                            MouseArea {
                                id: clsMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Qt.quit()
                            }
                        }
                    }

                    // =========================================================
                    // 2. GALLERY GRID (4 Columns · 16:9 Cached Thumbnails)
                    // =========================================================
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        GridView {
                            id: grid
                            anchors.fill: parent
                            clip: true
                            model: root.filteredItems
                            cellWidth: Math.max(200, Math.floor(width / 4))
                            cellHeight: Math.max(145, Math.floor((cellWidth - 12) * 9 / 16) + 38)
                            boundsBehavior: Flickable.StopAtBounds
                            cacheBuffer: 600

                            delegate: Item {
                                required property var modelData
                                width: grid.cellWidth
                                height: grid.cellHeight

                                readonly property bool isActive: root.activePath === modelData.path

                                Rectangle {
                                    id: tile
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    radius: 14
                                    color: tileMa.containsMouse ? root.cSurfaceCardHover : root.cSurfaceCard
                                    border.width: isActive ? 2 : 1
                                    border.color: isActive ? root.cPrimary : (tileMa.containsMouse ? root.cOutlineVar : "#33ffffff")
                                    scale: tileMa.containsMouse ? 1.02 : 1.0

                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                                    Behavior on border.color { ColorAnimation { duration: 150 } }

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 6
                                        spacing: 6

                                        // Rounded Thumbnail Box
                                        Item {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true

                                            Rectangle {
                                                id: thumbMask
                                                anchors.fill: parent
                                                radius: 10
                                                visible: false
                                                layer.enabled: true
                                            }

                                            Image {
                                                id: thumbImg
                                                anchors.fill: parent
                                                source: modelData.thumb
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: true
                                                visible: false
                                                sourceSize.width: 384
                                                sourceSize.height: 216
                                            }

                                            MultiEffect {
                                                anchors.fill: thumbImg
                                                source: thumbImg
                                                maskEnabled: true
                                                maskSource: thumbMask
                                                maskThresholdMin: 0.5
                                                maskSpreadAtMin: 1.0
                                            }

                                            // Type Badge (VIDEO / GIF / IMG)
                                            Rectangle {
                                                anchors.top: parent.top
                                                anchors.right: parent.right
                                                anchors.margins: 7
                                                radius: 999
                                                implicitHeight: 20
                                                implicitWidth: badgeTxt.implicitWidth + 14
                                                color: modelData.kind === "video"
                                                       ? root.cTertiary
                                                       : (modelData.kind === "gif" ? root.cSecondary : "#B80E0E0F")

                                                Text {
                                                    id: badgeTxt
                                                    anchors.centerIn: parent
                                                    text: modelData.kind === "video"
                                                          ? "󰕧 VIDEO"
                                                          : (modelData.kind === "gif" ? "󰵸 GIF" : "IMG")
                                                    color: modelData.kind === "video"
                                                           ? root.cOnTertiary
                                                           : (modelData.kind === "gif" ? root.cOnSecondary : root.cOnSurface)
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 10
                                                    font.bold: true
                                                }
                                            }

                                            // Active Badge
                                            Rectangle {
                                                visible: isActive
                                                anchors.top: parent.top
                                                anchors.left: parent.left
                                                anchors.margins: 7
                                                width: 22; height: 22; radius: 999
                                                color: root.cPrimary
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "󰄬"
                                                    color: root.cOnPrimary
                                                    font.family: "JetBrainsMono Nerd Font"
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                }
                                            }
                                        }

                                        // Filename Caption
                                        Text {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 4
                                            Layout.rightMargin: 4
                                            text: modelData.name
                                            elide: Text.ElideRight
                                            color: isActive ? root.cPrimary : root.cOnSurface
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 11
                                            font.bold: isActive
                                        }
                                    }

                                    MouseArea {
                                        id: tileMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            const nextSch = (root.selectedScheme === "scheme-neutral") ? "scheme-tonal-spot" : root.selectedScheme;
                                            root.applyTarget(modelData.path, nextSch, false);
                                        }
                                        onDoubleClicked: {
                                            const nextSch = (root.selectedScheme === "scheme-neutral") ? "scheme-tonal-spot" : root.selectedScheme;
                                            root.applyTarget(modelData.path, nextSch, true);
                                        }
                                    }
                                }
                            }
                        }

                        // Empty / Loading State
                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            visible: root.isLoading || root.filteredItems.length === 0

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: root.isLoading
                                      ? "󰔟  Generating thumbnails..."
                                      : (root.selectedFilter === "video"
                                         ? "󰕧  Belum ada video wallpaper"
                                         : "󰸉  Tidak ada wallpaper yang cocok")
                                color: root.cOnSurface
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 14
                                font.bold: true
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                visible: !root.isLoading && root.filteredItems.length === 0
                                text: root.selectedFilter === "video"
                                      ? "Taruh file .mp4 / .webm / .mkv ke ~/Pictures/Wallpapers atau ~/Videos/Wallpapers lalu klik 󰑐"
                                      : "Taruh gambar/GIF/video wallpaper ke ~/Pictures/Wallpapers lalu klik 󰑐"
                                color: root.cOnSurfaceVar
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 12
                            }
                        }
                    }

                    // =========================================================
                    // 3. BOTTOM THEME & OPTIONS CONTROL STRIP
                    // =========================================================
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 92
                        radius: 14
                        color: root.cSurfaceCard
                        border.width: 1
                        border.color: root.cOutlineVar

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            // Row 1: Matugen Scheme + Active Palette Swatches
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    text: "󰏘 Scheme"
                                    color: root.cOnSurfaceVar
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    Layout.rightMargin: 4
                                }

                                Repeater {
                                    model: root.schemeDefs
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool active: root.selectedScheme === modelData.id
                                        radius: 999
                                        implicitHeight: 28
                                        implicitWidth: sTxt.implicitWidth + 18
                                        color: active ? root.cPrimary : (sMa.containsMouse ? root.cSurfaceCardHover : "transparent")
                                        border.width: 1
                                        border.color: active ? root.cPrimary : root.cOutlineVar

                                        Text {
                                            id: sTxt
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            color: active ? root.cOnPrimary : root.cOnSurface
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 11
                                            font.bold: active
                                        }
                                        MouseArea {
                                            id: sMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const tgt = (modelData.id === "scheme-neutral") ? "NEUTRAL" : "CURRENT";
                                                root.applyTarget(tgt, modelData.id, false);
                                            }
                                        }
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                // Live Matugen Palette Swatches
                                Row {
                                    spacing: 6
                                    Repeater {
                                        model: [root.cPrimary, root.cSecondary, root.cTertiary, root.cOutlineVar, root.cSurfaceLowest]
                                        delegate: Rectangle {
                                            required property color modelData
                                            width: 16; height: 16; radius: 999
                                            color: modelData
                                            border.width: 1
                                            border.color: root.cOutlineVar
                                            Behavior on color { ColorAnimation { duration: 240 } }
                                        }
                                    }
                                }
                            }

                            // Row 2: Transition + Dark/Light Mode + Random + Status
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    text: "󰿣 Transition"
                                    color: root.cOnSurfaceVar
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 12
                                    Layout.rightMargin: 4
                                }

                                Repeater {
                                    model: root.transitionDefs
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool active: root.selectedTransition === modelData.id
                                        radius: 999
                                        implicitHeight: 26
                                        implicitWidth: tTxt.implicitWidth + 16
                                        color: active ? root.cSecondary : (tMa.containsMouse ? root.cSurfaceCardHover : "transparent")
                                        border.width: 1
                                        border.color: active ? root.cSecondary : root.cOutlineVar

                                        Text {
                                            id: tTxt
                                            anchors.centerIn: parent
                                            text: modelData.label
                                            color: active ? root.cOnSecondary : root.cOnSurface
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 11
                                            font.bold: active
                                        }
                                        MouseArea {
                                            id: tMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.selectedTransition = modelData.id
                                        }
                                    }
                                }

                                // Mode Toggle (Dark / Light)
                                Rectangle {
                                    Layout.leftMargin: 10
                                    radius: 999
                                    implicitHeight: 26
                                    implicitWidth: mTxt.implicitWidth + 18
                                    color: mMa.containsMouse ? root.cSurfaceCardHover : "transparent"
                                    border.width: 1
                                    border.color: root.cOutlineVar

                                    Text {
                                        id: mTxt
                                        anchors.centerIn: parent
                                        text: root.selectedMode === "dark" ? "󰖔 Dark" : "󰖨 Light"
                                        color: root.cOnSurface
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                    }
                                    MouseArea {
                                        id: mMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.selectedMode = (root.selectedMode === "dark") ? "light" : "dark";
                                            const tgt = (root.selectedScheme === "scheme-neutral") ? "NEUTRAL" : "CURRENT";
                                            root.applyTarget(tgt, root.selectedScheme, false);
                                        }
                                    }
                                }

                                // Random Button
                                Rectangle {
                                    Layout.leftMargin: 6
                                    radius: 999
                                    implicitHeight: 26
                                    implicitWidth: rTxt.implicitWidth + 18
                                    color: rMa.containsMouse ? root.cPrimary : root.cSurfaceCardHover
                                    border.width: 1
                                    border.color: root.cPrimary

                                    Text {
                                        id: rTxt
                                        anchors.centerIn: parent
                                        text: " Random"
                                        color: rMa.containsMouse ? root.cOnPrimary : root.cPrimary
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                    MouseArea {
                                        id: rMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.pickRandom()
                                    }
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: root.isApplying ? "󰔟 " + root.statusText : root.statusText + "  ·  Click: Apply  ·  Dbl-Click/Esc: Close"
                                    color: root.cOnSurfaceVar
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
