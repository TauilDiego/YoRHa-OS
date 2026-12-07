import QtQuick
import QtMultimedia

// One interface sound (spec 013, contracts/sounds.md): `copies` SoundEffect instances taken in turn
// (3 for the sounds that repeat, so a new play never has to wait for the last one's tail), the
// 40 ms debounce, and the choice between the user's file and ours. Owned by the Sounds singleton.
//   custom   the user's file for this event ("" for none): played while it opens; if it doesn't
//            (corrupt, wrong format) failed(name, file) is emitted once and ours plays instead
//   fallback our file in system/sounds/
//   lengthMs the audible length of our file; the file goes on with `padMs` of silence after it
//
// Our voices never reach the end of their file (fix-enchente-som, U139). In Qt Multimedia 6.12.0 a
// SoundEffect voice that ends by itself can lose its last reference on PipeWire's real-time thread
// (QRtAudioEngine::audioCallback keeps a copy after handing the voice back to the app). The voice owns
// a QSocketNotifier (QAutoResetEvent), so it dies on the wrong thread and the main loop polls its closed
// fd forever: the "QSocketNotifier: Invalid socket … disabling" flood that the log guard of bin/yorha
// kills. A voice stopped by stop() is handed back without that copy. So each of our files carries
// silence at the end, and a timer stops the instance once the audible part has played: what is heard is
// the same, and the voice ends through stop(). Fixed upstream on the 6.12 branch after 6.12.1
// (QTBUG-152329, QTBUG-151895: b0498c1, 3bbbce7, 2b790dd). The user's own files (no padding, length
// unknown) still play to their end.
Item {
    id: root

    property string name
    property url fallback
    property url custom
    property real volume: 0.4
    property int copies: 1
    // Repeated sounds cut the one before (a new tick ends the last one) instead of piling up.
    property bool cutting: false
    property real debounceMs: 40
    property int lengthMs: 0
    property int padMs: 1000
    // The stop comes this long after the audible part (the voice starts one PipeWire period after play()).
    readonly property int stopMarginMs: 150

    readonly property bool useCustom: custom.toString() !== "" && !customFailed
    readonly property url source: useCustom ? custom : fallback
    // Our file, with its silence: stopped by the timer. A user's file plays to its end, as before.
    readonly property bool stopsEarly: !useCustom && lengthMs > 0
    property bool customFailed: false
    property real lastAt: 0
    property int turn: 0
    property real pendingAt: 0

    readonly property var effects: copies >= 3 ? [e0, e1, e2] : [e0]
    readonly property var stoppers: copies >= 3 ? [s0, s1, s2] : [s0]
    // Per instance: when its last play started, and since when it has been playing without a stop.
    property var startedAt: [0, 0, 0]
    property var busySince: [0, 0, 0]
    // Sounding now (the rule of 4 at once): an instance whose audible part is still playing. With the
    // early stop, `playing` stays true for the margin after the sound, so it is not used for this.
    function playingCount(): int {
        const now = Date.now();
        let n = 0;
        for (let i = 0; i < effects.length; i++)
            if (effects[i].playing && (!stopsEarly || now - startedAt[i] < lengthMs + 30))
                n++;
        return n;
    }
    // The state of the first instance (every one has the same source).
    readonly property int status: e0.status

    signal failed(string name, string file)

    onCustomChanged: customFailed = false

    // Start the sound: false when the debounce swallows it. Before the file has loaded (the first
    // play after a start or a change of source) it plays as soon as it is ready, if that is soon.
    function trigger(): bool {
        const now = Date.now();
        if (now - lastAt < debounceMs)
            return false;
        lastAt = now;
        const i = turn % effects.length;
        if (effects[i].status === SoundEffect.Ready) {
            if (cutting && effects.length > 1)
                effects[(turn + effects.length - 1) % effects.length].stop();
            start(i);
            turn++;
        } else {
            pendingAt = now;
        }
        return true;
    }

    // play() on instance i, with its stop timer. stop() ends every voice of an instance, so the timer
    // runs from the newest play; an older voice of the same instance still in its silence would reach
    // the end of the file if plays kept coming for longer than the padding, so then the instance is
    // stopped first (it only cuts the silence and, at most, a tail under the same sound starting again).
    function start(i: int): void {
        const e = effects[i];
        const now = Date.now();
        if (stopsEarly) {
            if (e.playing && now - busySince[i] > padMs - stopMarginMs - 250)
                e.stop();
            if (!e.playing)
                busySince[i] = now;
            startedAt[i] = now;
            e.play();
            stoppers[i].restart();
        } else {
            startedAt[i] = now;
            e.play();
        }
    }

    function onState(e: var): void {
        if (e.status === SoundEffect.Error && useCustom) {
            customFailed = true;
            failed(name, custom.toString().replace("file://", ""));
        } else if (e.status === SoundEffect.Ready && pendingAt > 0) {
            const i = turn % effects.length;
            if (Date.now() - pendingAt < 600 && e === effects[i])
                start(i);
            pendingAt = 0;
            turn++;
        }
    }

    SoundEffect {
        id: e0
        source: root.source
        volume: root.volume
        onStatusChanged: root.onState(e0)
    }
    SoundEffect {
        id: e1
        source: root.copies >= 3 ? root.source : ""
        volume: root.volume
        onStatusChanged: root.onState(e1)
    }
    SoundEffect {
        id: e2
        source: root.copies >= 3 ? root.source : ""
        volume: root.volume
        onStatusChanged: root.onState(e2)
    }
    Timer {
        id: s0
        interval: root.lengthMs + root.stopMarginMs
        onTriggered: e0.stop()
    }
    Timer {
        id: s1
        interval: root.lengthMs + root.stopMarginMs
        onTriggered: e1.stop()
    }
    Timer {
        id: s2
        interval: root.lengthMs + root.stopMarginMs
        onTriggered: e2.stop()
    }
}
