pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../config"

// Claude Code → NullRoot (scripts/claude_hook.py, a hook you add to your Claude
// settings once; Settings → Accounts → Claude Code). It keeps what each Claude
// session is doing for the notch (modules/island/Notch.qml, its Claude tab and Bit):
// working, asking, done. Permission requests open the notch with Allow /
// Always / Deny, and the answer goes back to Claude; unanswered ones, or any
// when the bar isn't the notch or island, are asked in the terminal.
Singleton {
    id: root
    readonly property string hook: Quickshell.shellDir + "/scripts/claude-hook.sh"
    readonly property string answers: Quickshell.env("HOME") + "/.cache/nullroot/claude-answers"
    // the lines for Claude Code's settings.json
    readonly property string snippet: {
        const h = [{ hooks: [{ type: "command", command: hook }] }]
        return JSON.stringify({ hooks: {
            SessionStart: h, UserPromptSubmit: h, Notification: h, Stop: h, SessionEnd: h,
            PreToolUse: h, PostToolUse: h, PostToolUseFailure: h,
            PermissionRequest: [{ hooks: [{ type: "command", command: hook, timeout: 600 }] }]
        } }, null, 2)
    }
    property bool hooked: false              // found in a Claude settings file
    property bool asksHooked: false          // and the PermissionRequest one too
    property bool toolsHooked: false         // and the tool ones (Bit shows what Claude is doing)
    readonly property bool upToDate: asksHooked && toolsHooked

    // id → { id, project, cwd, state: idle|working|asking|done|denied|waiting, since, pids, prompt,
    //        act: think|bash|edit|read|web|agent|other (while working), actAt, actEnd }
    property var sessionMap: ({})
    // Claude processes seen running, hook or not: [{ pid, cwd, started, pids }]
    property var procs: []
    // sessions from the hook, plus running Claudes the hook hasn't told us about
    // (no hook lines yet, or started before them): those only say "Running"
    readonly property var sessions: {
        const hooked = Object.values(sessionMap)
        const extra = procs.filter(p => !hooked.some(s => s.pids.includes(String(p.pid))))
                           .map(p => ({ id: "pid:" + p.pid, cwd: p.cwd, project: project(p.cwd), state: "running",
                                        since: p.started, pids: p.pids, prompt: "", fromProcess: true }))
        return hooked.concat(extra).sort((a, b) => b.since - a.since)
    }
    Timer { interval: 8000; running: true; repeat: true; triggeredOnStart: true; onTriggered: if (!scan.running) scan.running = true }
    Process {
        id: scan
        // every interactive "claude" process: its folder, when it started, and its parents (the terminal)
        command: ["python3", "-Ic", "import os,json,time\n" +
            "tick=os.sysconf('SC_CLK_TCK'); boot=time.time()-float(open('/proc/uptime').read().split()[0]); out=[]\n" +
            "def stat(p):\n  s=open(f'/proc/{p}/stat').read(); a=s.rsplit(')',1)[1].split(); return s[s.index('(')+1:s.rindex(')')], int(a[1]), int(a[4]), int(a[19])\n" +
            "for p in os.listdir('/proc'):\n" +
            "  if not p.isdigit(): continue\n" +
            "  try:\n" +
            "    comm,pp,tty,st=stat(p)\n" +
            "    if comm!='claude' or tty==0 or os.stat(f'/proc/{p}').st_uid!=os.getuid(): continue\n" +
            "    if stat(pp)[0]=='claude': continue\n" +
            "    chain=[p]; q=pp\n" +
            "    while q>1 and len(chain)<10: chain.append(str(q)); q=stat(q)[1]\n" +
            "    out.append({'pid':int(p),'cwd':os.readlink(f'/proc/{p}/cwd'),'started':int((boot+st/tick)*1000),'pids':chain})\n" +
            "  except Exception: pass\n" +
            "print(json.dumps(out))"]
        stdout: StdioCollector { onStreamFinished: { try { root.procs = JSON.parse(text) } catch (e) {} } }
    }
    // permission requests waiting in the dock
    property var asks: []
    property var recent: []                  // for Settings: the last few things that happened
    signal alert(string icon, string title, string sub)          // the dynamic island (with a bar)
    signal peek(string kind, string project, string message)     // the notch, for a few seconds
    // how all of them feel together, for Bit
    // (one that needs you always wins over one that's busy)
    readonly property string mood: {
        const st = sessions.map(s => s.state)
        if (asks.length || st.includes("asking") || st.includes("waiting")) return "asking"
        if (st.includes("working")) return oops ? "error" : tool !== "" ? "working" : "thinking"
        if (st.includes("done")) return "happy"
        if (st.includes("denied")) return "sad"
        return quiet ? "sleeping" : "idle"
    }
    // what the busiest session is using right now ("" = thinking)
    readonly property string tool: {
        const w = sessions.filter(s => s.state === "working" && s.act && s.act !== "think").sort((a, b) => b.actAt - a.actAt)
        return w.length ? w[0].act : ""
    }
    function kind(tool) {
        if (!tool) return "other"
        if (["Bash", "BashOutput", "KillShell", "Monitor"].includes(tool)) return "bash"
        if (["Edit", "MultiEdit", "Write", "NotebookEdit"].includes(tool)) return "edit"
        if (["Read", "Grep", "Glob", "LS"].includes(tool)) return "read"
        if (["WebFetch", "WebSearch"].includes(tool)) return "web"
        if (["Task", "Agent"].includes(tool)) return "agent"
        return "other"
    }
    function doing(s) {
        if (s.state !== "working") return words(s.state)
        return ({ think: "Thinking", bash: "Running a command", edit: "Editing", read: "Reading",
                  web: "On the web", agent: "Running a helper", other: "Working" })[s.act] ?? "Working"
    }
    // something it ran failed: Bit is upset for a moment
    property bool oops: false
    Timer { id: oopsT; interval: 2500; onTriggered: root.oops = false }
    // nothing from Claude for a minute: Bit dozes off
    property bool quiet: false
    Timer { id: quietT; interval: 60000; running: true; onTriggered: root.quiet = true }
    function stir() { quiet = false; quietT.restart() }
    // a tool finished: back to thinking, but not before it was shown for a moment
    // (fast tools would only make the laptop flicker)
    Timer {
        id: unTool; interval: 1300
        onTriggered: {
            const m = Object.assign({}, root.sessionMap)
            let changed = false
            for (const k in m) if (m[k].actEnd > m[k].actAt && Date.now() - m[k].actEnd >= 1000) { m[k] = Object.assign({}, m[k], { act: "think", actEnd: 0 }); changed = true }
            if (changed) root.sessionMap = m
        }
    }
    readonly property bool busy: sessions.some(s => s.state === "working")

    // ── from the hook ──
    // the hook's base64 (UTF-8 JSON) back to an object. Our own decoder: Qt.atob is
    // deprecated and warns on every call, and with tool events that's every few seconds
    readonly property string b64abc: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    function unbase64(t) {
        t = String(t).replace(/[^A-Za-z0-9+/]/g, "")
        let out = "", bits = 0, val = 0
        for (let i = 0; i < t.length; i++) {
            val = ((val << 6) | b64abc.indexOf(t[i])) & 0xffffff; bits += 6
            if (bits >= 8) { bits -= 8; out += "%" + ((val >> bits) & 255).toString(16).padStart(2, "0") }
        }
        return decodeURIComponent(out)
    }
    function decode(b64) { try { return JSON.parse(unbase64(b64)) } catch (x) { return null } }
    function project(cwd) { return !cwd ? "Claude" : cwd === Quickshell.env("HOME") ? "Home" : (cwd.split("/").filter(x => x).pop() || "Claude") }
    function setSession(e, pids, state, more) {
        const id = e.session_id || "?"
        const m = Object.assign({}, sessionMap)
        const old = m[id] ?? {}
        m[id] = Object.assign({}, old, {
            id: id, cwd: e.cwd || old.cwd || "", project: project(e.cwd || old.cwd),
            state: state, since: old.state === state ? old.since : Date.now(),
            pids: pids ? String(pids).split(",").filter(x => x) : (old.pids ?? []),
            prompt: e.prompt ?? old.prompt ?? ""
        }, more ?? {})
        sessionMap = m
    }
    function dropSession(id) { const m = Object.assign({}, sessionMap); delete m[id]; sessionMap = m }
    function remember(kind, proj, message) {
        recent = [{ kind: kind, project: proj, message: message, time: Date.now() }].concat(recent).slice(0, 8)
    }

    function event(b64, pids) {
        const e = decode(b64)
        if (!e) return
        const name = e.hook_event_name
        stir()
        if (name === "SessionEnd") { dropSession(e.session_id); return }
        if (name === "SessionStart") { setSession(e, pids, "idle", { act: "" }); return }
        if (name === "UserPromptSubmit") { setSession(e, pids, "working", { act: "think", actAt: Date.now(), actEnd: 0 }); return }
        if (name === "PreToolUse") {
            // a question or a permission card shows instead; otherwise it's busy
            const cur = sessionMap[e.session_id]?.state
            if (cur === "asking" && asks.some(a => a.session === e.session_id)) return
            setSession(e, pids, "working", { act: kind(e.tool_name), actAt: Date.now(), actEnd: 0 })
            return
        }
        if (name === "PostToolUse" || name === "PostToolUseFailure") {
            // these can come in late (after Stop or a "no"): only touch a session that is still busy
            const old = sessionMap[e.session_id]
            if (!old || old.state !== "working") return
            setSession(e, pids, "working", { actEnd: Date.now() })
            unTool.restart()
            if (name === "PostToolUseFailure" && !e.is_interrupt) { oops = true; oopsT.restart() }
            return
        }
        if (name === "Stop") {
            setSession(e, pids, "done", { act: "" })
            remember("done", project(e.cwd), "Finished")
            settle.restart()
            if (Config.o.claudeNotifyDone) maybeTell("done", project(e.cwd), "Finished", pids)
            return
        }
        if (name === "Notification") {
            const asking = e.notification_type === "permission_prompt" || /permission/i.test(e.message || "")
            setSession(e, pids, asking ? "asking" : "waiting")
            remember("ask", project(e.cwd), e.message || "Needs you")
            if (Config.o.claudeNotifyAsk) maybeTell("ask", project(e.cwd), e.message || "Needs you", pids)
        }
    }
    // a finished session goes back to resting after a while
    Timer {
        id: settle; interval: 8000
        onTriggered: {
            const m = Object.assign({}, root.sessionMap)
            let changed = false
            for (const k in m) if ((m[k].state === "done" || m[k].state === "denied") && Date.now() - m[k].since > 7000) { m[k] = Object.assign({}, m[k], { state: "idle", since: Date.now() }); changed = true }
            if (changed) root.sessionMap = m
        }
    }
    // forget sessions whose Claude has gone (no SessionEnd after a crash)
    Timer {
        interval: 30000; running: root.sessions.length > 0; repeat: true
        onRunningChanged: if (running && root.sessions.some(s => !s.pids.length)) cleanup.start()
        onTriggered: { alive.command = ["sh", "-c", "for p in " + root.sessions.map(s => s.pids[0] || "0").join(" ") + "; do [ -d /proc/$p ] && echo $p; done"]; alive.running = true }
    }
    Timer { id: cleanup; interval: 65000; onTriggered: { const m = Object.assign({}, root.sessionMap); for (const k in m) if (!m[k].pids.length && !root.asks.some(a => a.session === k)) delete m[k]; root.sessionMap = m } }
    Process {
        id: alive
        stdout: StdioCollector {
            onStreamFinished: {
                const live = text.split("\n").filter(x => x)
                const m = Object.assign({}, root.sessionMap)
                for (const k in m) if (m[k].pids.length && !live.includes(m[k].pids[0])) delete m[k]
                root.sessionMap = m
            }
        }
    }

    // ── permission requests ──
    function ask(b64, pids, rid) {
        const e = decode(b64)
        if (!e) return
        stir()
        setSession(e, pids, "asking")
        if (!Theme.barless) {
            // only the notch / island can hold the question: ask in the terminal, and say so
            writeAnswer(rid, "terminal")
            if (Config.o.claudeNotifyAsk) maybeTell("ask", project(e.cwd), "Wants to " + verb(e.tool_name), pids)
            return
        }
        asks = asks.concat([{
            rid: rid, session: e.session_id, project: project(e.cwd), cwd: e.cwd || "",
            tool: e.tool_name || "", input: e.tool_input ?? {}, rules: e.rules ?? [], suggestions: e.suggestions ?? 0,
            time: Date.now(), pids: String(pids || "").split(",").filter(x => x)
        }])
        remember("ask", project(e.cwd), "Wants to " + verb(e.tool_name))
    }
    // how: allow | always | deny | stop | terminal
    function answer(rid, how) {
        const a = asks.find(x => x.rid === rid)
        asks = asks.filter(x => x.rid !== rid)
        stir()
        writeAnswer(rid, how)
        if (!a) return
        const m = Object.assign({}, sessionMap)
        if (m[a.session]) {
            m[a.session] = Object.assign({}, m[a.session], { state: how === "deny" || how === "stop" ? "denied" : how === "terminal" ? "asking" : "working", since: Date.now() })
            sessionMap = m
        }
        if (how === "deny" || how === "stop") settle.restart()
        if (how === "terminal") focusTerminal(a.pids)
    }
    function writeAnswer(rid, how) {
        const w = writerComp.createObject(root, { command: ["python3", "-Ic", "import json,os,sys; d=sys.argv[1]; os.makedirs(d, 0o700, exist_ok=True); p=os.path.join(d, sys.argv[2]+'.json'); t=p+'.tmp'; open(t,'w').write(json.dumps({'answer': sys.argv[3]})); os.replace(t,p)",
                                                            answers, rid, how] })
        w.running = true
    }
    Component { id: writerComp; Process { id: wr; onExited: wr.destroy() } }
    function expired(b64, pids, rid) { asks = asks.filter(x => x.rid !== rid) }
    // the hook stops waiting after claudeAskWait; drop cards it no longer waits for
    Timer {
        interval: 2000; running: root.asks.length > 0; repeat: true
        onTriggered: {
            const limit = (Config.o.claudeAskWait + 3) * 1000
            const left = root.asks.filter(a => Date.now() - a.time < limit)
            if (left.length !== root.asks.length) root.asks = left
            // sessions we can't check (no process) and long quiet ones
            const m = Object.assign({}, root.sessionMap)
            for (const k in m) if (!m[k].pids.length && Date.now() - m[k].since > 60000 && !root.asks.some(a => a.session === k)) delete m[k]
            root.sessionMap = m
        }
    }
    // how long the hook waits for you before the terminal asks instead
    onWaitChanged: waitWriter.running = true
    readonly property int wait: Config.o.claudeAskWait
    Process {
        id: waitWriter
        command: ["sh", "-c", "mkdir -p \"$1\" && chmod 700 \"$1\" && echo \"$2\" > \"$1/wait\"", "sh", root.answers, String(root.wait)]
    }
    Component.onCompleted: { waitWriter.running = true; check() }

    // what Claude wants to do, as a few lines
    function detail(a) {
        const i = a.input ?? {}
        const home = Quickshell.env("HOME")
        if (a.tool === "Bash") return (i.description ? "# " + i.description + "\n" : "") + "$ " + (i.command ?? "")
        if (i.file_path || i.notebook_path) {
            const f = String(i.file_path || i.notebook_path).replace(home, "~")
            if (i.new_string !== undefined) return f + "\n− " + String(i.old_string ?? "").split("\n")[0].slice(0, 80) + "\n+ " + String(i.new_string).split("\n")[0].slice(0, 80)
            if (i.content !== undefined) return f + "  (" + (i.content_lines ?? 1) + " lines)"
            return f
        }
        if (i.url) return i.url
        if (i.query) return i.query
        if (i.pattern) return i.pattern + (i.path ? "  in " + i.path : "")
        if (i.prompt) return i.prompt
        const keys = Object.keys(i)
        return keys.length ? keys.map(k => k + ": " + String(i[k]).slice(0, 80)).join("\n") : ""
    }
    function words(state) {
        return ({ working: "Working", asking: "Needs you", waiting: "Waiting for you", done: "Done", denied: "Stopped", idle: "Resting", running: "Running" })[state] ?? state
    }
    function since(ms, now) {
        const s = Math.max(0, Math.round(((now ?? Date.now()) - ms) / 1000))
        return s < 60 ? s + "s" : s < 3600 ? Math.floor(s / 60) + " min" : Math.floor(s / 3600) + " h"
    }

    // words for what a tool does
    function verb(tool) {
        if (!tool) return "do something"
        if (tool.startsWith("mcp__")) { const p = tool.split("__"); return "use " + p[1] + ": " + (p[2] || "").replace(/_/g, " ") }
        return ({ Bash: "run a command", Edit: "edit a file", MultiEdit: "edit a file", Write: "write a file", Read: "read a file",
                  NotebookEdit: "edit a notebook", WebFetch: "open a web page", WebSearch: "search the web", Glob: "look for files",
                  Grep: "search in files", Task: "start a helper", Agent: "start a helper", Skill: "use a skill", KillShell: "stop a shell",
                  BashOutput: "read a shell's output" })[tool] ?? "use " + tool
    }
    function icon(tool) {
        if (!tool) return "help"
        if (tool.startsWith("mcp__")) return "extension"
        return ({ Bash: "terminal", Edit: "edit_document", MultiEdit: "edit_document", Write: "note_add", Read: "description",
                  NotebookEdit: "edit_note", WebFetch: "language", WebSearch: "travel_explore", Glob: "folder_open", Grep: "search",
                  Task: "smart_toy", Agent: "smart_toy", Skill: "auto_awesome" })[tool] ?? "build"
    }

    // ── telling you ──
    function maybeTell(kind, proj, message, pids) {
        focusCheck.ev = { kind: kind, project: proj, message: message, pids: String(pids || "").split(",").filter(x => x) }
        focusCheck.running = true
    }
    Process {
        id: focusCheck
        property var ev: null
        command: ["hyprctl", "activewindow", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const ev = focusCheck.ev
                let active = ""
                try { active = String(JSON.parse(text).pid) } catch (x) {}
                if (Config.o.claudeQuietFocused && active && ev.pids.includes(active)) return
                root.tell(ev)
            }
        }
    }
    function tell(ev) {
        const title = ev.kind === "done" ? "Claude finished" : "Claude needs you"
        if (Theme.barless) peek(ev.kind, ev.project, ev.message)
        else alert(ev.kind === "done" ? "task_alt" : "front_hand", title, ev.project + (ev.kind === "ask" ? " · " + ev.message : ""))
        const n = notifier.createObject(root, { pids: ev.pids, title: title + " · " + ev.project, body: ev.kind === "ask" ? ev.message : "Your turn" })
        n.running = true
    }
    Component {
        id: notifier
        Process {
            id: np
            property var pids: []
            property string title
            property string body
            command: ["notify-send", "-a", "Claude Code", "-i", "utilities-terminal", "-A", "open=Show me", title, body]
            stdout: StdioCollector {
                onStreamFinished: {
                    if (text.trim() === "open") root.focusTerminal(np.pids)
                    np.destroy()
                }
            }
        }
    }
    function focusTerminal(pids) {
        const p = windows.createObject(root, { pids: pids })
        p.running = true
    }
    Component {
        id: windows
        Process {
            id: wp
            property var pids: []
            command: ["hyprctl", "clients", "-j"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const w = JSON.parse(text).find(c => wp.pids.includes(String(c.pid)))
                        if (w) Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"pid:" + w.pid + "\" })"])
                    } catch (x) {}
                    wp.destroy()
                }
            }
        }
    }

    // is the hook in a Claude settings file? (read only: we never change them)
    function check() { checker.running = true }
    Process {
        id: checker
        command: ["sh", "-c", "cat \"$HOME/.claude/settings.json\" \"$HOME\"/.config/nullroot/claude/*/settings.json 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.hooked = text.includes("claude-hook.sh")
                try {
                    // the PermissionRequest entry, with our hook in it
                    root.asksHooked = /"PermissionRequest"[\s\S]{0,400}claude-hook\.sh/.test(text)
                    root.toolsHooked = /"PreToolUse"[\s\S]{0,400}claude-hook\.sh/.test(text) && /"PostToolUse"[\s\S]{0,400}claude-hook\.sh/.test(text)
                } catch (x) { root.asksHooked = false; root.toolsHooked = false }
            }
        }
    }

    function copySnippet() { Quickshell.execDetached(["wl-copy", snippet]) }
    // a pretend session, to see the dock
    function test() {
        const id = "nullroot-test"
        event(Qt.btoa(JSON.stringify({ hook_event_name: "UserPromptSubmit", session_id: id, cwd: Quickshell.env("HOME") + "/NullRoot-Shell", prompt: "a test" })), "")
        ask(Qt.btoa(JSON.stringify({ hook_event_name: "PermissionRequest", session_id: id, cwd: Quickshell.env("HOME") + "/NullRoot-Shell",
                                     tool_name: "Bash", tool_input: { command: "npm run build", description: "Build the project (a test: nothing runs)" },
                                     suggestions: 1, rules: ["Bash(npm run build:*)"] })), "", "test-" + Date.now())
    }
}
