import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

ShellRoot {
    id: root

    // --- Live Auto-Matugen Palette ---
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
    readonly property color cOnSurface:        pal.on_surface         ?? "#E4E2E3"
    readonly property color cOnSurfaceVar:     pal.on_surface_variant ?? "#C8C6C7"
    readonly property color cOutlineVar:       pal.outline_variant    ?? "#474648"
    readonly property color cPrimary:          pal.primary            ?? "#C0C7D5"
    readonly property color cOnPrimary:        pal.on_primary         ?? "#2A313C"
    readonly property color cSecondary:        pal.secondary          ?? "#C3C6CF"
    readonly property color cOnSecondary:      pal.on_secondary       ?? "#2D3138"
    readonly property color cTertiary:         pal.tertiary           ?? "#BCC7DB"
    readonly property color cOnTertiary:       pal.on_tertiary        ?? "#263141"
    readonly property color cError:            pal.error              ?? "#FFB4AB"

    // --- State ---
    property var allTasks: []
    property var visibleTasks: []
    property string todayStr: ""
    property int overdueCount: 0
    property int dueTodayCount: 0
    property int openTotalCount: 0

    // Calendar state (JS Date month: 0..11)
    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth()
    property string selectedDate: ""       // "" = all dates, or "YYYY-MM-DD"
    property string filterTab: "open"      // open | today | upcoming | done | all
    property string draftDue: ""           // "YYYY-MM-DD" or ""

    readonly property var monthNames: [
        "Januari", "Februari", "Maret", "April", "Mei", "Juni",
        "Juli", "Agustus", "September", "Oktober", "November", "Desember"
    ]
    readonly property var dayHeaders: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    readonly property var filterTabs: [
        { id: "open",     label: "Active" },
        { id: "today",    label: "Today" },
        { id: "upcoming", label: "Upcoming" },
        { id: "done",     label: "Done" }
    ]

    function pad2(n) {
        return (n < 10 ? "0" : "") + n;
    }

    function isoOffset(daysOffset) {
        const d = new Date();
        d.setDate(d.getDate() + daysOffset);
        return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate());
    }

    function dateSummaryFor(iso) {
        let openCnt = 0;
        let hasOverdue = false;
        for (let i = 0; i < allTasks.length; i++) {
            const t = allTasks[i];
            if (!t.done && t.due === iso) {
                openCnt++;
                if (t.status === "overdue") hasOverdue = true;
            }
        }
        return { count: openCnt, overdue: hasOverdue };
    }

    readonly property var calendarCells: {
        // Trigger reactivity when tasks or month changes
        const _tasksDep = allTasks.length;
        const firstDay = new Date(viewYear, viewMonth, 1);
        const startOffset = (firstDay.getDay() + 6) % 7; // Monday = 0
        const daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate();
        const prevMonthDays = new Date(viewYear, viewMonth, 0).getDate();

        const cells = [];
        for (let i = 0; i < 42; i++) {
            let y = viewYear;
            let m = viewMonth;
            let dayNum = 0;
            let inMonth = true;

            if (i < startOffset) {
                inMonth = false;
                dayNum = prevMonthDays - startOffset + i + 1;
                m = viewMonth - 1;
                if (m < 0) { m = 11; y -= 1; }
            } else if (i >= startOffset + daysInMonth) {
                inMonth = false;
                dayNum = i - (startOffset + daysInMonth) + 1;
                m = viewMonth + 1;
                if (m > 11) { m = 0; y += 1; }
            } else {
                dayNum = i - startOffset + 1;
            }

            const iso = y + "-" + pad2(m + 1) + "-" + pad2(dayNum);
            const info = dateSummaryFor(iso);
            cells.push({
                day: dayNum,
                iso: iso,
                inMonth: inMonth,
                isToday: iso === todayStr,
                taskCount: info.count,
                hasOverdue: info.overdue
            });
        }
        return cells;
    }

    function rebuildVisible() {
        const out = [];
        for (let i = 0; i < allTasks.length; i++) {
            const t = allTasks[i];
            if (selectedDate.length > 0) {
                if (t.due !== selectedDate) continue;
            } else {
                if (filterTab === "open" && t.done) continue;
                if (filterTab === "today" && (t.done || (t.status !== "today" && t.status !== "overdue"))) continue;
                if (filterTab === "upcoming" && (t.done || (t.status !== "soon" && t.status !== "upcoming"))) continue;
                if (filterTab === "done" && !t.done) continue;
            }
            out.push(t);
        }
        visibleTasks = out;
    }

    function runCli(args) {
        if (cliProc.running) return;
        cliProc.command = ["python3", "/home/jean/.config/quickshell/todo-hub/scripts/todo_cli.py"].concat(args);
        cliProc.running = true;
    }

    function addCurrentDraft() {
        const title = taskInput.text.trim();
        if (title.length === 0) return;
        const due = draftDue.trim();
        taskInput.text = "";
        runCli(["add", title, due]);
    }

    function stepMonth(delta) {
        let m = viewMonth + delta;
        let y = viewYear;
        if (m < 0) { m = 11; y -= 1; }
        if (m > 11) { m = 0; y += 1; }
        viewMonth = m;
        viewYear = y;
    }

    function jumpToday() {
        const now = new Date();
        viewYear = now.getFullYear();
        viewMonth = now.getMonth();
        selectedDate = "";
        filterTab = "open";
        draftDue = todayStr;
        rebuildVisible();
    }

    Component.onCompleted: {
        todayStr = isoOffset(0);
        draftDue = todayStr;
        runCli(["list"]);
    }

    Process {
        id: cliProc
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(this.text);
                    if (data.today) root.todayStr = data.today;
                    root.overdueCount = data.overdue ?? 0;
                    root.dueTodayCount = data.dueToday ?? 0;
                    root.openTotalCount = data.openTotal ?? 0;
                    root.allTasks = data.tasks ?? [];
                    root.rebuildVisible();
                } catch (e) {}
            }
        }
    }

    // --- Overlay Drawer anchored cleanly near top-center below Waybar ---
    PanelWindow {
        id: todoWin
        screen: Quickshell.screens[0]
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.namespace: "quickshell-todohub"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Qt.quit()

            MouseArea {
                anchors.fill: parent
                onClicked: Qt.quit()
            }

            Rectangle {
                id: card
                width: Math.min(parent.width - 60, 880)
                height: Math.min(parent.height - 96, 520)
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 52
                radius: 20
                color: root.cSurfaceGlass
                border.width: 1
                border.color: root.cOutlineVar

                Behavior on color { ColorAnimation { duration: 220 } }
                Behavior on border.color { ColorAnimation { duration: 220 } }

                opacity: 0
                scale: 0.96
                Component.onCompleted: {
                    opacity = 1;
                    scale = 1.0;
                }
                Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                MouseArea {
                    anchors.fill: parent
                    onClicked: mouse => mouse.accepted = true
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 16

                    // =========================================================
                    // LEFT PANEL: MINI CALENDAR WITH DEADLINE DOTS
                    // =========================================================
                    Rectangle {
                        Layout.preferredWidth: 300
                        Layout.fillHeight: true
                        radius: 14
                        color: root.cSurfaceCard
                        border.width: 1
                        border.color: root.cOutlineVar

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10

                            // Month Header
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    width: 28; height: 28; radius: 8
                                    color: prevMa.containsMouse ? root.cSurfaceCardHover : "transparent"
                                    border.width: 1; border.color: root.cOutlineVar
                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅁"
                                        color: root.cOnSurface
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 14
                                    }
                                    MouseArea {
                                        id: prevMa; anchors.fill: parent; hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.stepMonth(-1)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: root.monthNames[root.viewMonth] + " " + root.viewYear
                                    color: root.cOnSurface
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                    font.bold: true
                                }

                                Rectangle {
                                    width: 28; height: 28; radius: 8
                                    color: nextMa.containsMouse ? root.cSurfaceCardHover : "transparent"
                                    border.width: 1; border.color: root.cOutlineVar
                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅂"
                                        color: root.cOnSurface
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 14
                                    }
                                    MouseArea {
                                        id: nextMa; anchors.fill: parent; hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.stepMonth(1)
                                    }
                                }
                            }

                            // Weekday Headers
                            GridLayout {
                                Layout.fillWidth: true
                                columns: 7
                                rowSpacing: 2
                                columnSpacing: 2
                                Repeater {
                                    model: root.dayHeaders
                                    delegate: Text {
                                        required property string modelData
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: modelData
                                        color: root.cOnSurfaceVar
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                }
                            }

                            // 42 Day Cells (6x7)
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                columns: 7
                                rowSpacing: 4
                                columnSpacing: 4

                                Repeater {
                                    model: root.calendarCells
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property bool isSel: root.selectedDate === modelData.iso
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: 9
                                        color: isSel
                                               ? root.cPrimary
                                               : (dayMa.containsMouse
                                                  ? root.cSurfaceCardHover
                                                  : (modelData.isToday ? "#33ffffff" : "transparent"))
                                        border.width: modelData.isToday && !isSel ? 1 : 0
                                        border.color: root.cPrimary

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 2

                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: modelData.day
                                                color: isSel
                                                       ? root.cOnPrimary
                                                       : (modelData.inMonth ? root.cOnSurface : root.cOnSurfaceVar)
                                                opacity: modelData.inMonth || isSel ? 1.0 : 0.35
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 12
                                                font.bold: modelData.isToday || isSel || modelData.taskCount > 0
                                            }

                                            // Deadline Indicator Dot
                                            Rectangle {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: 5; height: 5; radius: 999
                                                visible: modelData.taskCount > 0
                                                color: isSel
                                                       ? root.cOnPrimary
                                                       : (modelData.hasOverdue ? root.cError : root.cPrimary)
                                            }
                                        }

                                        MouseArea {
                                            id: dayMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                if (root.selectedDate === modelData.iso) {
                                                    root.selectedDate = "";
                                                } else {
                                                    root.selectedDate = modelData.iso;
                                                    root.draftDue = modelData.iso;
                                                }
                                                root.rebuildVisible();
                                            }
                                        }
                                    }
                                }
                            }

                            // Calendar Footer Summary + Today Button
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text {
                                    Layout.fillWidth: true
                                    text: root.overdueCount > 0
                                          ? ("󰀦 " + root.overdueCount + " telat · " + root.dueTodayCount + " hari ini")
                                          : ("󰄲 " + root.dueTodayCount + " hari ini · " + root.openTotalCount + " aktif")
                                    color: root.overdueCount > 0 ? root.cError : root.cOnSurfaceVar
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                }

                                Rectangle {
                                    radius: 999
                                    implicitHeight: 24
                                    implicitWidth: tdTxt.implicitWidth + 16
                                    color: tdMa.containsMouse ? root.cPrimary : root.cSurfaceCardHover
                                    border.width: 1; border.color: root.cOutlineVar
                                    Text {
                                        id: tdTxt
                                        anchors.centerIn: parent
                                        text: "Today"
                                        color: tdMa.containsMouse ? root.cOnPrimary : root.cOnSurface
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                    MouseArea {
                                        id: tdMa; anchors.fill: parent; hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.jumpToday()
                                    }
                                }
                            }
                        }
                    }

                    // =========================================================
                    // RIGHT PANEL: TASKS LIST + QUICK ADD WITH DATE PRESETS
                    // =========================================================
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12

                        // Top Header + Filter Tabs + Close
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: root.selectedDate.length > 0
                                      ? ("󰃭  " + root.selectedDate)
                                      : "󰄲  Tasks & Deadlines"
                                color: root.cOnSurface
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 15
                                font.bold: true
                            }

                            Rectangle {
                                visible: root.selectedDate.length > 0
                                radius: 999
                                implicitHeight: 24
                                implicitWidth: clrDateTxt.implicitWidth + 14
                                color: clrDateMa.containsMouse ? root.cSurfaceCardHover : root.cSurfaceCard
                                border.width: 1; border.color: root.cOutlineVar
                                Text {
                                    id: clrDateTxt
                                    anchors.centerIn: parent
                                    text: "Show all 󰅖"
                                    color: root.cOnSurfaceVar
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 10
                                }
                                MouseArea {
                                    id: clrDateMa; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        root.selectedDate = "";
                                        root.rebuildVisible();
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Repeater {
                                model: root.filterTabs
                                delegate: Rectangle {
                                    required property var modelData
                                    readonly property bool active: root.selectedDate.length === 0 && root.filterTab === modelData.id
                                    radius: 999
                                    implicitHeight: 28
                                    implicitWidth: ftTxt.implicitWidth + 16
                                    color: active ? root.cPrimary : (ftMa.containsMouse ? root.cSurfaceCardHover : root.cSurfaceCard)
                                    border.width: 1
                                    border.color: active ? root.cPrimary : root.cOutlineVar

                                    Text {
                                        id: ftTxt
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: active ? root.cOnPrimary : root.cOnSurface
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: active
                                    }
                                    MouseArea {
                                        id: ftMa; anchors.fill: parent; hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.selectedDate = "";
                                            root.filterTab = modelData.id;
                                            root.rebuildVisible();
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: 28; height: 28; radius: 8
                                color: closeMa.containsMouse ? root.cSurfaceCardHover : root.cSurfaceCard
                                border.width: 1; border.color: root.cOutlineVar
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰅖"
                                    color: root.cOnSurface
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                }
                                MouseArea {
                                    id: closeMa; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Qt.quit()
                                }
                            }
                        }

                        // Tasks ListView
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: taskList
                                anchors.fill: parent
                                clip: true
                                spacing: 6
                                model: root.visibleTasks
                                boundsBehavior: Flickable.StopAtBounds

                                delegate: Rectangle {
                                    required property var modelData
                                    width: taskList.width
                                    implicitHeight: 46
                                    radius: 12
                                    color: rowMa.containsMouse ? root.cSurfaceCardHover : root.cSurfaceCard
                                    border.width: 1
                                    border.color: modelData.status === "overdue" && !modelData.done
                                                  ? root.cError
                                                  : (modelData.status === "today" && !modelData.done ? root.cPrimary : root.cOutlineVar)

                                    MouseArea {
                                        id: rowMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: root.runCli(["toggle", modelData.id])
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 10
                                        spacing: 10

                                        // Checkbox
                                        Text {
                                            text: modelData.done ? "󰄲" : "󰄱"
                                            color: modelData.done
                                                   ? root.cPrimary
                                                   : (modelData.status === "overdue" ? root.cError : root.cOnSurfaceVar)
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 17
                                        }

                                        // Task Title
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.title
                                            elide: Text.ElideRight
                                            color: modelData.done ? root.cOnSurfaceVar : root.cOnSurface
                                            opacity: modelData.done ? 0.55 : 1.0
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 12
                                            font.strikeout: modelData.done
                                        }

                                        // Date / Countdown Pill
                                        Rectangle {
                                            radius: 999
                                            implicitHeight: 22
                                            implicitWidth: bdgTxt.implicitWidth + 14
                                            color: modelData.done
                                                   ? "transparent"
                                                   : (modelData.status === "overdue"
                                                      ? root.cError
                                                      : (modelData.status === "today"
                                                         ? root.cPrimary
                                                         : (modelData.status === "soon" ? root.cTertiary : root.cSurfaceGlass)))
                                            border.width: modelData.done ? 1 : 0
                                            border.color: root.cOutlineVar

                                            Text {
                                                id: bdgTxt
                                                anchors.centerIn: parent
                                                text: modelData.badge
                                                color: modelData.done
                                                       ? root.cOnSurfaceVar
                                                       : (modelData.status === "overdue"
                                                          ? "#1c0505"
                                                          : (modelData.status === "today"
                                                             ? root.cOnPrimary
                                                             : (modelData.status === "soon" ? root.cOnTertiary : root.cOnSurfaceVar)))
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 10
                                                font.bold: !modelData.done
                                            }
                                        }

                                        // Delete Button
                                        Rectangle {
                                            width: 26; height: 26; radius: 8
                                            color: delMa.containsMouse ? root.cError : "transparent"
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰆴"
                                                color: delMa.containsMouse ? "#1c0505" : root.cOnSurfaceVar
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 13
                                            }
                                            MouseArea {
                                                id: delMa; anchors.fill: parent; hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.runCli(["delete", modelData.id])
                                            }
                                        }
                                    }
                                }
                            }

                            // Empty State
                            Column {
                                anchors.centerIn: parent
                                spacing: 6
                                visible: root.visibleTasks.length === 0

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: root.selectedDate.length > 0
                                          ? ("󰄳  Tidak ada tugas di " + root.selectedDate)
                                          : "󰄳  Bersih! Belum ada tugas di daftar ini"
                                    color: root.cOnSurfaceVar
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "Ketik di bawah & pilih tanggal (atau klik tanggal di kalender kiri) lalu Enter"
                                    color: root.cOnSurfaceVar
                                    opacity: 0.7
                                    font.family: "JetBrainsMono Nerd Font"
                                    font.pixelSize: 11
                                }
                            }
                        }

                        // Quick Add Bar + Date Quick Picks
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 84
                            radius: 14
                            color: root.cSurfaceCard
                            border.width: 1
                            border.color: taskInput.activeFocus ? root.cPrimary : root.cOutlineVar

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                // Input Row
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: "󰐕"
                                        color: root.cPrimary
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 14
                                    }

                                    TextInput {
                                        id: taskInput
                                        Layout.fillWidth: true
                                        color: root.cOnSurface
                                        selectionColor: root.cPrimary
                                        selectedTextColor: root.cOnPrimary
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 12
                                        clip: true
                                        Keys.onEscapePressed: Qt.quit()
                                        Keys.onReturnPressed: root.addCurrentDraft()

                                        Text {
                                            visible: taskInput.text.length === 0
                                            text: "Tambah tugas baru lalu tekan Enter..."
                                            color: root.cOnSurfaceVar
                                            opacity: 0.65
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 12
                                        }
                                    }

                                    Rectangle {
                                        radius: 8
                                        implicitHeight: 26
                                        implicitWidth: addTxt.implicitWidth + 18
                                        color: addMa.containsMouse ? root.cPrimary : root.cSurfaceCardHover
                                        border.width: 1; border.color: root.cPrimary
                                        Text {
                                            id: addTxt
                                            anchors.centerIn: parent
                                            text: "Add"
                                            color: addMa.containsMouse ? root.cOnPrimary : root.cPrimary
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 11
                                            font.bold: true
                                        }
                                        MouseArea {
                                            id: addMa; anchors.fill: parent; hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.addCurrentDraft()
                                        }
                                    }
                                }

                                // Date Quick-Pick Row
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        text: "󰃭 " + (root.draftDue.length > 0 ? root.draftDue : "No date")
                                        color: root.cPrimary
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: 11
                                        font.bold: true
                                        Layout.rightMargin: 4
                                    }

                                    Repeater {
                                        model: [
                                            { label: "Today",    val: root.isoOffset(0) },
                                            { label: "Tomorrow", val: root.isoOffset(1) },
                                            { label: "+3d",      val: root.isoOffset(3) },
                                            { label: "+7d",      val: root.isoOffset(7) },
                                            { label: "None",     val: "" }
                                        ]
                                        delegate: Rectangle {
                                            required property var modelData
                                            readonly property bool active: root.draftDue === modelData.val
                                            radius: 999
                                            implicitHeight: 22
                                            implicitWidth: qpTxt.implicitWidth + 14
                                            color: active ? root.cSecondary : (qpMa.containsMouse ? root.cSurfaceCardHover : "transparent")
                                            border.width: 1
                                            border.color: active ? root.cSecondary : root.cOutlineVar
                                            Text {
                                                id: qpTxt
                                                anchors.centerIn: parent
                                                text: modelData.label
                                                color: active ? root.cOnSecondary : root.cOnSurfaceVar
                                                font.family: "JetBrainsMono Nerd Font"
                                                font.pixelSize: 10
                                                font.bold: active
                                            }
                                            MouseArea {
                                                id: qpMa; anchors.fill: parent; hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.draftDue = modelData.val
                                            }
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    Rectangle {
                                        visible: root.filterTab === "done"
                                        radius: 999
                                        implicitHeight: 22
                                        implicitWidth: cdTxt.implicitWidth + 14
                                        color: cdMa.containsMouse ? root.cError : "transparent"
                                        border.width: 1; border.color: root.cOutlineVar
                                        Text {
                                            id: cdTxt
                                            anchors.centerIn: parent
                                            text: "Clear done"
                                            color: cdMa.containsMouse ? "#1c0505" : root.cOnSurfaceVar
                                            font.family: "JetBrainsMono Nerd Font"
                                            font.pixelSize: 10
                                        }
                                        MouseArea {
                                            id: cdMa; anchors.fill: parent; hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runCli(["clear-done"])
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
