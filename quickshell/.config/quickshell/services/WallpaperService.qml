import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import "../core"

// WallpaperService — aplica el fondo y genera el tema (pywal + matugen + awww).
// Guarda los parámetros (esquema/modo/contraste/transición) en wallpaper.json.
Item {
    id: service
    visible: false

    signal applied(string path)
    signal failed(string path, int exitCode)

    property string wallpaperPath: ""
    property string lastError: ""

    // ── Parámetros (matugen / awww) ──
    property string scheme: "scheme-tonal-spot"
    property string mode: "dark"
    property string style: "glass"          // glass | material
    property real contrast: 0
    property int sourceIndex: 0
    property string transition: "wave"

    property bool _loaded: false

    readonly property string storePath: AppPaths.homeDir + "/.config/quickshell/wallpaper.json"

    onStyleChanged: Theme.glassMode = style !== "material"

    readonly property string applyScript: {
        const url = Qt.resolvedUrl("../scripts/apply_wallpaper.sh").toString()
        return url.startsWith("file://") ? url.slice(7) : url
    }

    FileView {
        id: store
        preload: true
        atomicWrites: true
        printErrors: true
        onLoaded: {
            const txt = store.text().trim()
            if (txt !== "") {
                try {
                    const p = JSON.parse(txt)
                    if (typeof p.scheme === "string" && p.scheme !== "") service.scheme = p.scheme
                    if (typeof p.mode === "string" && p.mode !== "") service.mode = p.mode
                    if (typeof p.style === "string" && p.style !== "") service.style = p.style
                    if (typeof p.wallpaper === "string" && p.wallpaper !== "") service.wallpaperPath = p.wallpaper
                    if (typeof p.contrast === "number") service.contrast = p.contrast
                    if (typeof p.sourceIndex === "number") service.sourceIndex = p.sourceIndex
                    if (typeof p.transition === "string" && p.transition !== "") service.transition = p.transition
                } catch (e) {
                    console.warn("wallpaper: failed to parse wallpaper.json", e)
                }
            }
            Theme.glassMode = service.style !== "material"
            service._loaded = true
        }
        onLoadFailed: if (AppPaths.homeDir !== "") {
            Theme.glassMode = service.style !== "material"
            service._loaded = true
        }
    }

    Connections {
        target: AppPaths
        function onHomeDirChanged() { service.load() }
    }

    Timer {
        interval: 450
        running: true
        repeat: false
        onTriggered: service.load()
    }

    function load() {
        if (AppPaths.homeDir === "") return
        store.path = service.storePath
    }

    function save() {
        if (!service._loaded) return
        store.setText(JSON.stringify({
            scheme: service.scheme,
            mode: service.mode,
            style: service.style,
            wallpaper: service.wallpaperPath,
            contrast: service.contrast,
            sourceIndex: service.sourceIndex,
            transition: service.transition
        }, null, 2))
    }

    Process {
        id: applyProc
        property string path: ""
        command: ["bash", service.applyScript, path,
            "--scheme", service.scheme,
            "--mode", service.mode,
            "--contrast", String(service.contrast),
            "--source-index", String(service.sourceIndex),
            "--transition", service.transition,
            "--fit", SettingsService.wallpaperFit]

        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const text = this.text.trim()
                if (text !== "")
                    service.lastError = text
            }
        }

        onExited: (code) => {
            if (code !== 0) {
                console.warn(`[WallpaperService] apply_wallpaper.sh failed (${code}): ${service.lastError}`)
                service.failed(service.wallpaperPath, code)
            } else {
                service.lastError = ""
                service.applied(service.wallpaperPath)
            }
        }
    }

    function apply(path) {
        wallpaperPath = path
        service.save()
        applyProc.path = path
        applyProc.running = false
        applyProc.running = true
    }

    Process {
        id: currentWallpaperProc
        command: ["bash", "-c", "/usr/bin/awww query 2>/dev/null | sed -n 's/.*image: //p' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = this.text.trim()
                if (p !== "" && service.wallpaperPath === "")
                    service.wallpaperPath = p
            }
        }
    }

    Timer {
        interval: 900; running: true; repeat: false
        onTriggered: if (service.wallpaperPath === "") currentWallpaperProc.running = true
    }

    // ── Rotation ──
    FolderListModel {
        id: rotationModel
        folder: AppPaths.wallpapersPath !== "" ? "file://" + AppPaths.wallpapersPath : ""
        showDirs: false
        showFiles: true
        showDotAndDotDot: false
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.bmp"]
    }

    function rotate() {
        const n = rotationModel.count
        if (n === 0)
            return
        let idx = Math.floor(Math.random() * n)
        if (n > 1) {
            let tries = 0
            while (rotationModel.get(idx, "filePath") === service.wallpaperPath && tries < 6) {
                idx = Math.floor(Math.random() * n)
                tries++
            }
        }
        const p = rotationModel.get(idx, "filePath")
        if (p && p !== "")
            service.apply(p)
    }

    Timer {
        interval: SettingsService.wallpaperRotationMin * 60000
        running: SettingsService.wallpaperRotationMin > 0
        repeat: true
        onTriggered: service.rotate()
    }
}
