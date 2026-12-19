import QtQuick

Canvas {
    id: sampler
    property string source: ""
    property string loadedSource: ""
    signal sampled(string source, var color)

    width: 72
    height: 72
    opacity: 0

    function loadPending() {
        if (loadedSource && (loadedSource !== source || !visible)) {
            unloadImage(loadedSource)
            loadedSource = ""
        }
        if (!available || !visible || !source || loadedSource === source)
            return
        loadedSource = source
        loadImage(loadedSource, Qt.size(width, height))
        checkImage()
    }

    function checkImage() {
        if (!loadedSource || loadedSource !== source) return
        if (isImageError(loadedSource))
            sampled(loadedSource, null)
        else if (isImageLoaded(loadedSource))
            requestPaint()
    }

    onAvailableChanged: loadPending()
    onVisibleChanged: loadPending()
    onSourceChanged: loadPending()
    onImageLoaded: checkImage()

    function accent(pixels) {
        // Accumulate nearby hues so isolated bright pixels do not dominate.
        const groups = Array.from({ length: 24 }, () => [0, 0, 0, 0])
        for (let i = 0; i < pixels.length; i += 4) {
            if (pixels[i + 3] < 128) continue
            const red = pixels[i], green = pixels[i + 1], blue = pixels[i + 2]
            const high = Math.max(red, green, blue)
            const spread = high - Math.min(red, green, blue)
            if (high < 46 || spread < high * 0.2) continue

            const hue = high === red ? (green - blue) / spread
                : high === green ? 2 + (blue - red) / spread
                : 4 + (red - green) / spread
            const group = groups[Math.floor(hue * 4 + 24) % 24]
            group[0] += spread
            group[1] += spread * red
            group[2] += spread * green
            group[3] += spread * blue
        }
        const best = groups.reduce((a, b) => b[0] > a[0] ? b : a)
        return best[0] ? "#" + best.slice(1).map(sum =>
            Math.round(sum / best[0]).toString(16).padStart(2, "0")).join("") : ""
    }

    onPaint: {
        const image = loadedSource
        if (!image || image !== source || !isImageLoaded(image)) return
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        ctx.drawImage(image, 0, 0, width, height)
        const color = accent(ctx.getImageData(0, 0, width, height).data)
        Qt.callLater(() => {
            if (image === loadedSource && image === source)
                sampled(image, color)
        })
    }
}
