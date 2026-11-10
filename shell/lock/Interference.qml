pragma ComponentBehavior: Bound

import QtQuick
import "../ds"

// The boot's interference on a wrong password (spec 017 FR-016; the owner's choice of 03.11, over the
// login's tear): up to 8 dark bands (12% black) appear still across the card's screen, each for 1 to 8
// frames, 55 to 115 ms apart, the content inside each shifted 3.5 game px to the left (measured on the
// game's 4K boot). No bands with reduced motion or under a fixture (Tokens.instant, FR-013).
// `source` is the screen's content (paper and panels); run() starts one burst.
Item {
    id: root

    property Item source: null
    property real s: 1

    readonly property int bandsMax: 8
    property int spawned: 0
    property real nextAt: 0
    property int seed: 7

    function rand(): real {
        seed = (seed * 16807) % 2147483647;
        return seed / 2147483647;
    }
    function run(): void {
        if (Tokens.instant || !source)
            return;
        bands.clear();
        spawned = 0;
        nextAt = Date.now();
        tick.restart();
    }
    function step(): void {
        const now = Date.now();
        for (let i = bands.count - 1; i >= 0; i--)
            if (bands.get(i).until <= now)
                bands.remove(i);
        if (spawned < bandsMax && now >= nextAt) {
            const h = 50 + Math.round(rand() * 320);
            const y = Math.round(rand() * (1080 - h));
            bands.append({ by: y, bh: h, until: now + 17 * (1 + Math.round(rand() * 7)) });
            spawned++;
            nextAt = now + 55 + rand() * 60;
        }
        if (spawned >= bandsMax && bands.count === 0)
            tick.stop();
    }
    Timer {
        id: tick
        interval: 16
        repeat: true
        onTriggered: root.step()
    }
    ListModel {
        id: bands
    }

    Repeater {
        model: bands

        Item {
            id: band
            required property int by
            required property int bh
            y: Tokens.px(by, root.s)
            width: root.width
            height: Tokens.px(bh, root.s)
            clip: true

            ShaderEffectSource {
                x: -Tokens.px(3.5, root.s)
                width: band.width
                height: band.height
                sourceItem: root.source
                sourceRect: Qt.rect(0, band.y, band.width, band.height)
                live: false
            }
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.12)
            }
        }
    }
}
