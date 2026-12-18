import QtQuick
import Quickshell

// Brightness histogram: a small grab of the preview a few times a second.
Canvas {
    id: h
    property Item source
    property string shot
    property int n: 0
    width: 128; height: 56

    Timer {
        interval: 400; repeat: true; running: h.visible
        onTriggered: h.source.grabToImage(result => {
            const file = Quickshell.env("KCAM_STAGE") + "/hist.png";
            if (!result.saveToFile(file)) return;
            if (h.shot) h.unloadImage(h.shot);
            h.shot = "file://" + file + "?" + (++h.n);   // new URL each time, so it is not cached
            h.loadImage(h.shot);
        }, Qt.size(96, 54))
    }
    onImageLoaded: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        if (!shot || !isImageLoaded(shot)) return;
        ctx.clearRect(0, 0, width, height);
        ctx.drawImage(shot, 0, 0, 96, 54);
        const d = ctx.getImageData(0, 0, 96, 54).data, bins = new Array(32).fill(0);
        for (let i = 0; i < d.length; i += 4)
            if (d[i + 3]) bins[Math.min(31, (0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2]) >> 3)]++;
        const top = Math.max(1, ...bins);
        ctx.clearRect(0, 0, width, height);
        ctx.fillStyle = "rgba(20,20,20,0.75)";
        ctx.fillRect(0, 0, width, height);
        ctx.fillStyle = "#F4E8BE";
        bins.forEach((v, i) => ctx.fillRect(i * 4, height - v / top * 50, 3, v / top * 50));
    }
}
