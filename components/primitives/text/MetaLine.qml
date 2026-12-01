import QtQuick
import qs.Common
import qs.Widgets

// One-line metadata. Segments are joined so the text elides as a whole instead
// of breaking the row layout.
StyledText {
    id: line

    property var styleTokens: null
    property var items: []
    property string separator: " · "
    property real textSize: Theme.fontSizeSmall
    property bool muted: true

    readonly property string joined: {
        const parts = []
        for (let i = 0; i < items.length; i++) {
            const value = String(items[i] ?? "")
            if (value !== "")
                parts.push(value)
        }
        return parts.join(separator)
    }

    text: joined
    visible: joined !== ""
    font.pixelSize: line.textSize
    font.weight: Font.Medium
    color: {
        if (!line.muted)
            return line.styleTokens ? line.styleTokens.m3OnSurface : Theme.onSurface
        return line.styleTokens ? line.styleTokens.m3OnSurfaceVariant : Theme.onSurfaceVariant
    }
    elide: Text.ElideRight
    maximumLineCount: 1
    wrapMode: Text.NoWrap
}
