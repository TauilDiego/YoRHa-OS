pragma Singleton

import QtQuick
import Quickshell

// spec 017 (contracts/servicos.md, data-model.md): idle time. Four limits (the warning, lock, screen off,
// suspend), each an IdleMonitor made again on every change (research B6: changing one while it runs
// breaks it). Front B makes them and acts; front 0 is the skeleton: the limits from SYSTEM › Power, the
// "idle" fixture ({ warnLeft, held, heldBy, tool }), and nothing counted.
// YORHA_IDLE_SCALE (environment only, never in the catalog, FR-072) divides every limit, for the lab.
Singleton {
    id: root

    readonly property bool fixed: Fixtures.has("idle")
    readonly property var fixture: fixed ? (Fixtures.get("idle") ?? {}) : null

    readonly property real scale: {
        const v = Number(Quickshell.env("YORHA_IDLE_SCALE") || 1);
        return isFinite(v) && v >= 1 ? v : 1;
    }
    // "5m" → 300 s; "never" → null
    function secondsOf(id: string): var {
        const m = /^([0-9]+)m$/.exec(String(id));
        return m ? Number(m[1]) * 60 / scale : null;
    }
    // { warn, lock, off, suspend } in seconds (null = never). The warning comes 10 s before the lock
    // (FR-033), scaled too.
    readonly property var limits: {
        const lock = secondsOf(Settings.powerLockAfter);
        return {
            warn: lock === null ? null : Math.max(0, lock - 10 / scale),
            lock: lock,
            off: secondsOf(Settings.powerScreenOff),
            suspend: secondsOf(Settings.powerSuspendAfter)
        };
    }

    // "hypridle", "swayidle" or "": another tool already counts idle time (FR-054). Front B looks for it.
    readonly property string toolRunning: fixed ? (["hypridle", "swayidle"].includes(fixture.tool) ? fixture.tool : "") : liveTool
    property string liveTool: ""
    // Someone asks the screen to stay on: logind's idle inhibitors, the Wayland ones, or the other tool.
    readonly property var heldBy: fixed ? (Array.isArray(fixture.heldBy) ? fixture.heldBy : []) : liveHeldBy
    property var liveHeldBy: []
    readonly property bool held: fixed ? (fixture.held === true || toolRunning !== "") : (liveHeldBy.length > 0 || toolRunning !== "")
    // The warning before the lock (FR-033) and the seconds left on it.
    readonly property int warnLeft: fixed ? Number(fixture.warnLeft ?? 0) : 0
    readonly property bool warning: warnLeft > 0
    // The screens the shell turned off (it turns them on when it starts, FR-035).
    property var screenOffByUs: []
    // Goes up each time the monitors are made again (B6).
    property int generation: 0

    // Every change asks for this (a row, an inhibitor, the lock). Front B makes the monitors again here.
    function rebuild(): void {
        generation++;
    }
    onLimitsChanged: rebuild()

    function dump(): var {
        return {
            limits: limits,
            scale: scale,
            held: held,
            heldBy: heldBy,
            warning: warning,
            warnLeft: warnLeft,
            screenOffByUs: screenOffByUs,
            toolRunning: toolRunning,
            generation: generation,
            fixture: fixed
        };
    }
}
