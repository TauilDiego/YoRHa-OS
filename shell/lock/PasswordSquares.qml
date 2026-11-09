pragma ComponentBehavior: Bound

import QtQuick
import "../ds"

// The password's squares (spec 017 FR-011; the login's, spec 011): one square per character. They pop
// in and shrink out; past the field's width the oldest slide off to the left (the field draws the
// ellipsis over them, `over`), and the caret stays visible. A clear (Esc, a wrong password) folds them
// all away. Only `count` comes in: the text itself never leaves Lock.qml (FR-015).
Row {
    id: row

    property real s: 1
    property int count: 0
    property color color
    property real window: 0
    property bool caretOn: false

    readonly property int sq: Tokens.px(18.24, s)
    readonly property int lineH: Tokens.px(26.88, s)     // the caret's height; squares center on it
    readonly property int gapW: Tokens.px(8.64, s)
    readonly property int slot: sq + gapW
    // the live squares (not the ones on their way out)
    property int live: 0
    readonly property real used: live * slot + caretItem.width
    readonly property real shift: Math.max(0, used - window)
    readonly property bool over: shift > 0
    property int nextKey: 0

    x: -shift
    Behavior on x {
        enabled: !Tokens.instant
        NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
    }

    Component.onCompleted: sync(false)
    onCountChanged: sync(true)
    function sync(animated: bool): void {
        if (count === 0 && live > 1) {
            clearAll(animated);
            return;
        }
        let k = 0;
        while (live < count) {
            model.append({ key: nextKey++, delay: Math.min(k, 12) * 18, out: false, gone: false, pop: animated });
            live++;
            k++;
        }
        while (live > count) {
            for (let i = model.count - 1; i >= 0; i--) {
                const e = model.get(i);
                if (!e.out && !e.gone) {
                    model.setProperty(i, "out", true);
                    break;
                }
            }
            live--;
        }
    }
    function clearAll(animated: bool): void {
        live = 0;
        if (!animated || Tokens.instant) {
            model.clear();
            return;
        }
        for (let i = 0; i < model.count; i++)
            model.setProperty(i, "gone", true);
        sweepGone.restart();
    }
    function removeGone(): void {
        for (let i = model.count - 1; i >= 0; i--)
            if (model.get(i).gone)
                model.remove(i);
    }
    function removeKey(key: int): void {
        for (let i = 0; i < model.count; i++)
            if (model.get(i).key === key) {
                model.remove(i);
                return;
            }
    }

    property ListModel model: ListModel {}
    property Timer sweepGone: Timer {
        interval: 150
        onTriggered: row.removeGone()
    }

    Repeater {
        model: row.model

        Item {
            id: cell
            required property int key
            required property int delay
            required property bool out
            required property bool gone
            required property bool pop
            property real fold: 1
            width: row.slot * fold
            height: row.lineH

            Rectangle {
                id: box
                y: Math.round((row.lineH - row.sq) / 2)
                width: row.sq
                height: row.sq
                color: row.color
                transform: Scale {
                    id: scale
                    origin.x: box.width / 2
                    origin.y: box.height / 2
                }
            }

            // pop in: 0 → 1.35 → 1 in 160 ms, ease-out (a paste ripples in, 18 ms apart)
            SequentialAnimation {
                id: popIn
                PauseAnimation { duration: cell.delay }
                NumberAnimation { target: scale; properties: "xScale,yScale"; from: 0; to: 1.35; duration: 88; easing.type: Easing.OutQuad }
                NumberAnimation { target: scale; properties: "xScale,yScale"; to: 1; duration: 72; easing.type: Easing.OutQuad }
            }
            // Backspace: shrink and fold the slot in 90 ms, ease-in, then go
            SequentialAnimation {
                id: shrink
                ParallelAnimation {
                    NumberAnimation { target: scale; properties: "xScale,yScale"; to: 0; duration: 90; easing.type: Easing.InQuad }
                    NumberAnimation { target: cell; property: "fold"; to: 0; duration: 90; easing.type: Easing.InQuad }
                }
                ScriptAction { script: row.removeKey(cell.key) }
            }
            // a clear: fold away vertically and fade in 140 ms
            ParallelAnimation {
                id: fade
                NumberAnimation { target: scale; property: "yScale"; to: 0; duration: 140; easing.type: Easing.InQuad }
                NumberAnimation { target: box; property: "opacity"; to: 0; duration: 140; easing.type: Easing.InQuad }
            }

            Component.onCompleted: {
                if (Tokens.instant || !cell.pop)
                    return;
                scale.xScale = 0;
                scale.yScale = 0;
                popIn.start();
            }
            onOutChanged: {
                if (!out)
                    return;
                popIn.stop();
                if (Tokens.instant)
                    row.removeKey(key);
                else
                    shrink.start();
            }
            onGoneChanged: {
                if (!gone)
                    return;
                popIn.stop();
                shrink.stop();
                fade.start();
            }
        }
    }

    // the text caret: 2.3 × 26.88, blinking once a second while the field takes keys
    Rectangle {
        id: caretItem
        property bool lit: true
        width: Math.max(1, Tokens.px(2.3, row.s))
        height: row.lineH
        color: row.color
        opacity: row.caretOn && lit ? 1 : 0
        onVisibleChanged: lit = true
        Timer {
            interval: 500
            repeat: true
            running: row.caretOn && !Tokens.instant
            onTriggered: caretItem.lit = !caretItem.lit
            onRunningChanged: caretItem.lit = true
        }
    }
}
