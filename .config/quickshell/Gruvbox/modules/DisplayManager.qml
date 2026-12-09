import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import "."

// DisplayManager.qml – lista os monitores do Hyprland e aplica ativar/desativar, duplicar, resolução, FPS e escala.
// Vive no shell.qml (e não no ControlCenter) para sobreviver quando a tela do painel some ou muda.
//
// Toda mudança pede confirmação: sem resposta em 15 s ela é desfeita, porque um modo sem sinal
// deixaria a tela preta. Ao confirmar, a escolha é salva em ~/.local/state/hypr/monitors.lua,
// que o hyprland.lua carrega depois das próprias regras. Apague esse arquivo para voltar às
// regras do hyprland.lua. Duplicar a tela é a exceção: vale só para a sessão e não é salvo, para o
// monitor voltar ao normal sozinho depois de uma apresentação (hyprctl reload também desfaz).
//
// Também responde por IPC: quickshell ipc call monitors <menu|closeMenu|setMode|setScale|setEnabled|setMirror|keep|revert>
Scope {
    id: mgr
    property string fontFamily: "JetBrainsMono Nerd Font"
    property color colText: Theme.fg
    property color colSub: Theme.sub
    property color colSurface0: Theme.surface0
    property color colSurface1: Theme.surface1
    property color colMauve: Theme.accent
    property color colBase: Theme.bg

    // [{ name, description, disabled, mirrorOf, width, height, currentRes, currentRate, modes: [{ res, rates }], raw }]
    // mirrorOf: nome do monitor duplicado, ou "" se a tela é própria
    property var monitors: []
    // um monitor que só duplica outro não conta: sem a tela de origem ele não mostra nada
    readonly property int activeCount: monitors.filter(m => !m.disabled && !m.mirrorOf).length
    property string errorText: ""
    property var pending: null       // { next, prev, summary }: mudança aguardando confirmação
    property int countdown: 0
    readonly property int confirmSeconds: 15

    signal menuRequested()
    signal menuCloseRequested()

    IpcHandler {
        target: "monitors"
        function menu(): void { mgr.menuRequested() }
        function closeMenu(): void { mgr.menuCloseRequested() }
        function setMode(name: string, res: string, rate: string): void { mgr.setMode(name, res, rate) }
        function setScale(name: string, scale: real): void {
            var m = mgr.find(name)
            if (m) mgr.setMode(name, m.currentRes, m.currentRate, scale)
        }
        function setEnabled(name: string, on: bool): void { mgr.setEnabled(name, on) }
        // source vazio volta a ser uma tela própria
        function setMirror(name: string, source: string): void { mgr.setMirror(name, source) }
        function keep(): void { mgr.keep() }
        function revert(): void { mgr.revert() }
    }

    // ── Leitura ────────────────────────────────────────────
    function refresh() { listProc.running = true }
    Process {
        id: listProc
        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var raw = JSON.parse(text)
                    mgr.monitors = raw.map(m => mgr.parseMonitor(m, raw))
                }
                catch (e) { mgr.errorText = "Não foi possível ler os monitores" }
            }
        }
    }
    Component.onCompleted: refresh()
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event && event.name && event.name.indexOf("monitor") === 0) refreshTimer.restart()
        }
    }
    Timer { id: refreshTimer; interval: 300; onTriggered: mgr.refresh() }

    function parseMonitor(m, all) {
        // availableModes: "2560x1440@59.95Hz"; agrupa as taxas por resolução, maiores primeiro
        var byRes = {}
        for (var mode of (m.availableModes || [])) {
            var parts = mode.replace("Hz", "").split("@")
            if (parts.length !== 2) continue
            if (!byRes[parts[0]]) byRes[parts[0]] = []
            if (byRes[parts[0]].indexOf(parts[1]) === -1) byRes[parts[0]].push(parts[1])
        }
        var area = r => { var d = r.split("x"); return d[0] * d[1] }
        var modes = Object.keys(byRes)
            .sort((a, b) => area(b) - area(a))
            .map(r => ({ res: r, rates: byRes[r].sort((a, b) => b - a) }))

        var currentRes = m.width + "x" + m.height
        var current = modes.find(x => x.res === currentRes)
        // refreshRate vem com mais casas (59.951) do que availableModes (59.95): pega a mais próxima
        var currentRate = m.refreshRate.toFixed(2)
        if (current) currentRate = current.rates.reduce((best, r) => Math.abs(r - m.refreshRate) < Math.abs(best - m.refreshRate) ? r : best)

        // mirrorOf vem como o id do monitor de origem em texto, ou "none"
        var source = m.disabled ? undefined : all.find(o => String(o.id) === String(m.mirrorOf))

        return { name: m.name, description: (m.make + " " + m.model).trim(), disabled: m.disabled,
                 mirrorOf: source ? source.name : "",
                 width: m.width, height: m.height, currentRes: currentRes, currentRate: currentRate,
                 modes: modes, raw: m }
    }
    function find(name) { return monitors.find(m => m.name === name) }

    // ── Regras do Hyprland ─────────────────────────────────
    // mesma escala por resolução usada no hyprland.lua: a área útil continua 1920x1080
    function scaleFor(height) { return height >= 2160 ? 2 : height >= 1440 ? 1.33 : 1 }

    function luaRule(spec) {
        if (spec.disabled) return "hl.monitor({ output = " + JSON.stringify(spec.output) + ", disabled = true })"
        // só o espelhamento: modo, posição e escala da regra em uso continuam valendo. Reenviar a posição
        // a deixaria fixa e empurraria os monitores que estão em "auto"
        if (spec.mirrorOnly) return "hl.monitor({ output = " + JSON.stringify(spec.output) + ", mirror = " + JSON.stringify(spec.mirror) + " })"
        // disabled = false é obrigatório: as regras se somam por saída, e um disabled = true anterior
        // (inclusive o do hyprland.lua) continuaria valendo
        return "hl.monitor({ output = " + JSON.stringify(spec.output) + ", disabled = false, mode = " + JSON.stringify(spec.mode)
            + ", position = " + JSON.stringify(spec.position) + ", scale = " + spec.scale
            + ", transform = " + spec.transform
            // sempre presente, pelo mesmo motivo do disabled: só mirror = "" desfaz um espelhamento anterior
            + ", mirror = " + JSON.stringify(spec.mirror || "") + " })"
    }
    function currentSpec(m) {
        if (m.disabled) return { output: m.name, disabled: true }
        // duplicando, a posição informada é sempre a da origem, não a do monitor
        return { output: m.name, mode: m.currentRes + "@" + m.currentRate, position: m.mirrorOf ? "auto" : m.raw.x + "x" + m.raw.y,
                 scale: m.raw.scale, transform: m.raw.transform, mirror: m.mirrorOf }
    }

    // ── Aplicar, confirmar, desfazer ───────────────────────
    // sem escala escolhida: mantém a atual na mesma resolução e sugere a de scaleFor nas outras
    // Escala limpa: múltiplo de 1/120 que dá uma área inteira na resolução. O Hyprland troca as outras
    // pela limpa mais próxima e mostra um aviso com o fator sugerido.
    readonly property var baseScales: [1, 1.25, 1.5, 1.75, 2, 2.5, 3]
    function cleanSteps(res) {
        var d = res.split("x")
        var gcd = (a, b) => b ? gcd(b, a % b) : a
        var g = gcd(d[0] * 120, d[1] * 120)
        var steps = []
        for (var k = 120; k <= 480; k++) if (g % k === 0) steps.push(k)
        return steps
    }
    function nearestCleanScale(res, scale) {
        var target = scale * 120
        return cleanSteps(res).reduce((best, k) => Math.abs(k - target) < Math.abs(best - target) ? k : best) / 120
    }
    // as escalas fixas mais as que o Hyprland sugere no lugar delas nesta resolução
    function scaleOptionsFor(res) {
        var options = baseScales.slice()
        for (var scale of baseScales) {
            var clean = nearestCleanScale(res, scale)
            if (!options.some(o => sameScale(o, clean))) options.push(clean)
        }
        return options.sort((a, b) => a - b)
    }
    readonly property string scaleNote: {
        if (!pending || pending.next.disabled || pending.next.mirrorOnly) return ""
        var m = find(pending.next.output)
        if (!m || m.disabled || sameScale(m.raw.scale, pending.next.scale)) return ""
        return "\nO Hyprland ajustou a escala para " + formatScale(m.raw.scale) + " nesta resolução"
    }
    function suggestedScale(m, res) { return res === m.currentRes ? m.raw.scale : scaleFor(parseInt(res.split("x")[1])) }
    function sameScale(a, b) { return Math.abs(a - b) < 0.01 }
    function formatScale(scale) { return String(Number(scale.toFixed(2))) }
    function setMode(name, res, rate, scale) {
        var m = find(name)
        if (!m || m.disabled) return
        if (m.mirrorOf) { errorText = "Pare de duplicar a tela antes de mudar a imagem"; return }
        if (scale === undefined) scale = suggestedScale(m, res)
        if (res === m.currentRes && rate === m.currentRate && sameScale(scale, m.raw.scale)) return
        apply(m, { output: name, mode: res + "@" + rate, position: m.raw.x + "x" + m.raw.y,
                   scale: scale, transform: m.raw.transform },
              name + ": " + res + " a " + rate + " Hz, escala " + formatScale(scale))
    }
    function setEnabled(name, on) {
        var m = find(name)
        if (!m || on === !m.disabled) return
        if (!on) {
            if (activeCount <= 1 && !m.mirrorOf) { errorText = "Não dá para desativar o único monitor ativo"; return }
            apply(m, { output: name, disabled: true }, name + " desativado")
            return
        }
        // volta no último modo conhecido, em uma posição livre (como faz o bind da tampa)
        apply(m, { output: name, mode: m.width > 0 ? m.currentRes + "@" + m.currentRate : "preferred", position: "auto",
                   scale: scaleFor(m.height), transform: m.raw.transform },
              name + " ativado")
    }
    // telas que `m` pode duplicar: ativas e próprias. Quem já é duplicado por outro não pode duplicar
    function mirrorSourcesFor(m) {
        if (m.disabled || monitors.some(o => o.mirrorOf === m.name)) return []
        return monitors.filter(o => o.name !== m.name && !o.disabled && !o.mirrorOf).map(o => o.name)
    }
    function setMirror(name, source) {
        var m = find(name)
        if (!m || m.disabled || source === m.mirrorOf) return
        if (source && mirrorSourcesFor(m).indexOf(source) === -1) { errorText = "Não dá para duplicar " + source + " em " + name; return }
        apply(m, { output: name, mirrorOnly: true, mirror: source },
              source ? name + " duplicando " + source : name + " com tela própria",
              { output: name, mirrorOnly: true, mirror: m.mirrorOf })
    }
    function apply(m, next, summary, prev) {
        if (pending) { errorText = "Confirme a mudança anterior primeiro"; return }
        errorText = ""
        pending = { next: next, prev: prev || currentSpec(m), summary: summary }
        applyProc.command = ["hyprctl", "eval", luaRule(next)]
        applyProc.running = true
    }
    Process {
        id: applyProc
        stdout: StdioCollector { id: applyOut }
        onExited: code => {
            if (code !== 0) {
                mgr.errorText = applyOut.text.trim() || "O Hyprland recusou a mudança"
                mgr.pending = null
                return
            }
            mgr.countdown = mgr.confirmSeconds
            countdownTimer.restart()
            refreshTimer.restart()
        }
    }
    Timer {
        id: countdownTimer
        interval: 1000
        repeat: true
        onTriggered: {
            mgr.countdown -= 1
            if (mgr.countdown <= 0) mgr.revert()
        }
    }
    function keep() {
        if (!pending) return
        countdownTimer.stop()
        if (!pending.next.mirrorOnly) persist(pending.next)
        pending = null
    }
    function revert() {
        if (!pending) return
        countdownTimer.stop()
        revertProc.command = ["hyprctl", "eval", luaRule(pending.prev)]
        revertProc.running = true
        pending = null
    }
    Process { id: revertProc; onExited: refreshTimer.restart() }

    // ── Persistência ───────────────────────────────────────
    readonly property string statePath: Quickshell.env("HOME") + "/.local/state/hypr/monitors.lua"
    property string savedText: ""
    FileView {
        path: mgr.statePath
        printErrors: false   // o arquivo só existe depois da primeira confirmação
        onLoaded: mgr.savedText = text()
    }
    function persist(spec) {
        // uma linha por monitor: troca só a do monitor alterado
        var marker = "output = " + JSON.stringify(spec.output) + ","
        var lines = savedText.split("\n").filter(l => l.indexOf("hl.monitor(") === 0 && l.indexOf(marker) === -1)
        lines.push(luaRule(spec))
        savedText = "-- Gerado pelo menu de monitores do quickshell (modules/DisplayManager.qml).\n" + lines.join("\n") + "\n"
        saveProc.command = ["sh", "-c", 'mkdir -p "$(dirname "$1")" && printf "%s" "$2" > "$1"', "sh", statePath, savedText]
        saveProc.running = true
    }
    Process {
        id: saveProc
        onExited: code => { if (code !== 0) mgr.errorText = "Não foi possível salvar a escolha em " + mgr.statePath }
    }

    // ── Confirmação (em todas as telas: a do painel pode ter acabado de sumir) ─
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: mgr.pending !== null && countdownTimer.running
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.exclusionMode: ExclusionMode.Ignore
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "quickshell-monitor-confirm"
            // sem âncoras: o compositor centraliza a janela na tela
            implicitWidth: 400
            implicitHeight: confirmCol.implicitHeight + 32
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                radius: 16
                color: Qt.alpha(Theme.bg, 0.95)
                border.color: mgr.colMauve
                border.width: 2

                ColumnLayout {
                    id: confirmCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 16
                    spacing: 12
                    Text {
                        text: "Manter esta configuração?"
                        color: mgr.colText
                        font.family: mgr.fontFamily; font.pixelSize: 15; font.bold: true
                    }
                    Text {
                        text: (mgr.pending ? mgr.pending.summary : "") + mgr.scaleNote + "\nDesfazendo em " + mgr.countdown + " s"
                        color: mgr.colSub
                        font.family: mgr.fontFamily; font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 32; radius: 8
                            color: revertMouse.containsMouse ? mgr.colSurface1 : mgr.colSurface0
                            Text { anchors.centerIn: parent; text: "Desfazer"; color: mgr.colText; font.family: mgr.fontFamily; font.pixelSize: 12 }
                            MouseArea { id: revertMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mgr.revert() }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 32; radius: 8
                            color: mgr.colMauve
                            Text { anchors.centerIn: parent; text: "Manter"; color: mgr.colBase; font.family: mgr.fontFamily; font.pixelSize: 12; font.bold: true }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mgr.keep() }
                        }
                    }
                }
            }
        }
    }
}
