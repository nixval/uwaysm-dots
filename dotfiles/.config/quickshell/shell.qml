import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io

ShellRoot {
    // --- SETUP VARIABLES ---
    
    // 1. Dapatkan Username dengan aman
    Process {
        id: envProc
        command: ["whoami"]
        running: true
        stdout: SplitParser {
            onRead: (data) => {
                if (data.trim() !== "") userEnv.username = data.trim()
            }
        }
    }
    QtObject { id: userEnv; property string username: "" }

    // 2. Path Script (Otomatis menyesuaikan user)
    property string scriptDir: "/home/" + (userEnv.username || "nixval") + "/.config/hypr/scripts/extra"
    property string toggleFile: "/tmp/hyprbase_dashboard_toggle"

    // --- HELPER FUNCTION ---
    function exec(cmd) {
        var proc = process.create(cmd.split(" ")[0], cmd.split(" ").slice(1))
    }
    Process { id: process }

    // --- TOGGLE LOGIC (REPLACEMENT FOR IPCSOCKET) ---
    // Kita buat file kosong, lalu 'tail -f' file tersebut.
    // Jika ada update di file, kita toggle window.
    
    // Init File
    Process {
        command: ["touch", toggleFile]
        running: true
    }

    // Listener
    Process {
        id: toggleListener
        // tail -f --retry mengikuti file selamanya
        command: ["tail", "-f", "--retry", toggleFile]
        running: true
        stdout: SplitParser {
            onRead: (data) => {
                // Trigger toggle setiap ada baris baru "toggle"
                if (data.includes("toggle")) {
                    dashboard.visible = !dashboard.visible
                }
            }
        }
    }

    // --- DASHBOARD WINDOW ---
    Scope {
        anchors.fill: parent
        
        Window {
            id: dashboard
            anchor: Window.Top | Window.Right
            margins.top: 10
            margins.right: 10
            width: 320
            height: 240
            visible: false // Hidden by default
            
            color: "transparent"

            // --- CONTENT UI ---
            Rectangle {
                anchors.fill: parent
                radius: 16
                color: "#1e1e2e" // Catppuccin Base
                border.color: "#cba6f7" // Mauve
                border.width: 2

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 15

                    Text {
                        text: "Hyprbase Control"
                        color: "#cdd6f4"
                        font.pixelSize: 18
                        font.bold: true
                        Layout.alignment: Qt.AlignHCenter
                    }

                    // --- 1. GAPS SLIDER ---
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5
                        RowLayout {
                            Text { text: "Gaps"; color: "#bac2de"; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: Math.floor(gapsSlider.value).toString(); color: "#bac2de" }
                        }
                        Slider {
                            id: gapsSlider
                            Layout.fillWidth: true
                            from: 0; to: 50
                            value: 20
                            onMoved: exec(scriptDir + "/ui-gaps.sh --set " + Math.floor(value))
                            
                            // Styling
                            background: Rectangle {
                                x: gapsSlider.leftPadding
                                y: gapsSlider.topPadding + gapsSlider.availableHeight / 2 - height / 2
                                width: gapsSlider.availableWidth
                                height: 6; radius: 3; color: "#313244"
                                Rectangle { width: gapsSlider.visualPosition * parent.width; height: parent.height; color: "#89b4fa"; radius: 3 }
                            }
                            handle: Rectangle {
                                x: gapsSlider.leftPadding + gapsSlider.visualPosition * (gapsSlider.availableWidth - width)
                                y: gapsSlider.topPadding + gapsSlider.availableHeight / 2 - height / 2
                                width: 16; height: 16; radius: 8; color: "#f5e0dc"
                            }
                        }
                    }

                    // --- 2. OPACITY SLIDER ---
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5
                        RowLayout {
                            Text { text: "Opacity"; color: "#bac2de"; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: Math.floor(opacitySlider.value).toString() + "%"; color: "#bac2de" }
                        }
                        Slider {
                            id: opacitySlider
                            Layout.fillWidth: true
                            from: 10; to: 100
                            value: 100
                            onMoved: exec(scriptDir + "/ui-opacity.sh --set " + Math.floor(value))

                            background: Rectangle {
                                x: opacitySlider.leftPadding
                                y: opacitySlider.topPadding + opacitySlider.availableHeight / 2 - height / 2
                                width: opacitySlider.availableWidth
                                height: 6; radius: 3; color: "#313244"
                                Rectangle { width: opacitySlider.visualPosition * parent.width; height: parent.height; color: "#fab387"; radius: 3 }
                            }
                            handle: Rectangle {
                                x: opacitySlider.leftPadding + opacitySlider.visualPosition * (opacitySlider.availableWidth - width)
                                y: opacitySlider.topPadding + opacitySlider.availableHeight / 2 - height / 2
                                width: 16; height: 16; radius: 8; color: "#f5e0dc"
                            }
                        }
                    }

                    // --- 3. BLUR SLIDER ---
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5
                        RowLayout {
                            Text { text: "Blur Size"; color: "#bac2de"; font.bold: true }
                            Item { Layout.fillWidth: true }
                            Text { text: Math.floor(blurSlider.value).toString(); color: "#bac2de" }
                        }
                        Slider {
                            id: blurSlider
                            Layout.fillWidth: true
                            from: 0; to: 20
                            value: 8
                            // Menggunakan --fast untuk performa tinggi
                            onMoved: exec(scriptDir + "/ui-blur.sh --size --fast --set " + Math.floor(value))

                            background: Rectangle {
                                x: blurSlider.leftPadding
                                y: blurSlider.topPadding + blurSlider.availableHeight / 2 - height / 2
                                width: blurSlider.availableWidth
                                height: 6; radius: 3; color: "#313244"
                                Rectangle { width: blurSlider.visualPosition * parent.width; height: parent.height; color: "#94e2d5"; radius: 3 }
                            }
                            handle: Rectangle {
                                x: blurSlider.leftPadding + blurSlider.visualPosition * (blurSlider.availableWidth - width)
                                y: blurSlider.topPadding + blurSlider.availableHeight / 2 - height / 2
                                width: 16; height: 16; radius: 8; color: "#f5e0dc"
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
