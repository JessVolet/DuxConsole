pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import qs.DCommon.Widgets as DCommon
import "../../core/interaction"
import "../primitives/surfaces"

Item {
    id: wc

    property var windowManager: null
    property var windowIconProvider: null
    property var iconsPadManager: null
    property var layerManager: null
    property var navigationManager: null
    property var styleTokens: null
    property var motionTokens: null
    property var i18n: null
    property bool iconOnly: false
    property bool screenActive: true
    property bool defaultFocus: false
    property bool focusable: true
    property int leftCount: -1
    property int rightCount: -1
    property bool alignLeft: false
    property string layerName: "dashboard"
    property string zoneId: "zone-windows"

    readonly property var windows: windowManager ? windowManager.windows : []
    readonly property int count: windows.length
    readonly property bool hasWindows: windows.length > 0
    readonly property alias focusZone: zone
    readonly property alias selectedCardItem: carousel.selectedItem
    property alias navUp: zone.navUp
    property alias navRight: zone.navRight
    property string selectedWindowId: ""

    readonly property var selectedWindow: {
        for (let i = 0; i < windows.length; i++) {
            if (String(windows[i].id ?? "") === selectedWindowId)
                return windows[i]
        }
        return windows.length > 0 ? windows[0] : null
    }

    function tr(key, fallback) {
        return i18n ? i18n.t(key, fallback) : fallback
    }

    signal activateWindowRequested(string windowId)
    signal windowOptionsRequested(string windowId)

    implicitHeight: iconOnly ? carousel.implicitHeight : Math.max(200, carousel.implicitHeight)

    ListModel {
        id: windowModel
    }

    function _toModelEntry(w) {
        return {
            id: String(w.id ?? ""),
            title: String(w.title ?? ""),
            appId: String(w.appId ?? ""),
            appName: String(w.appName ?? ""),
            workspaceIndex: Number(w.workspaceIndex ?? -1),
            output: String(w.output ?? ""),
            isFocused: Boolean(w.isFocused),
            isFullscreen: Boolean(w.isFullscreen)
        }
    }

    function _sameEntry(entry, next) {
        return entry.id === next.id
            && entry.title === next.title
            && entry.appId === next.appId
            && entry.appName === next.appName
            && entry.workspaceIndex === next.workspaceIndex
            && entry.output === next.output
            && entry.isFocused === next.isFocused
            && entry.isFullscreen === next.isFullscreen
    }

    function _syncModelInPlace() {
        // Compositor events fire for unrelated changes; skip model writes when
        // the visible content did not change.
        if (windowModel.count === windows.length) {
            let sameContent = true
            for (let i = 0; i < windows.length; i++) {
                if (!_sameEntry(windowModel.get(i), _toModelEntry(windows[i]))) {
                    sameContent = false
                    break
                }
            }
            if (sameContent)
                return
        }
        let sameOrder = windowModel.count === windows.length
        if (sameOrder) {
            for (let i = 0; i < windows.length; i++) {
                if (windowModel.get(i).id !== String(windows[i].id ?? "")) {
                    sameOrder = false
                    break
                }
            }
        }
        if (sameOrder) {
            for (let i = 0; i < windows.length; i++)
                windowModel.set(i, _toModelEntry(windows[i]))
            return
        }
        windowModel.clear()
        for (let i = 0; i < windows.length; i++)
            windowModel.append(_toModelEntry(windows[i]))
    }

    function _syncSelectionFromList() {
        _syncModelInPlace()
        if (windows.length === 0) {
            selectedWindowId = ""
            zone.currentSubIndex = 0
            return
        }
        const idx = windows.findIndex(w => String(w.id ?? "") === selectedWindowId)
        if (idx >= 0) {
            if (zone.currentSubIndex !== idx)
                zone.currentSubIndex = idx
        } else {
            const focusedIndex = windows.findIndex(w => w.isFocused)
            const clamped = selectedWindowId === "" && focusedIndex >= 0
                ? focusedIndex
                : Math.max(0, Math.min(windows.length - 1, zone.currentSubIndex))
            selectedWindowId = String(windows[clamped].id ?? "")
            zone.currentSubIndex = clamped
        }
    }

    function _syncToFocusedWindow() {
        if (windows.length === 0)
            return
        const focusedIndex = windows.findIndex(w => w.isFocused)
        if (focusedIndex >= 0) {
            selectedWindowId = String(windows[focusedIndex].id ?? "")
            zone.currentSubIndex = focusedIndex
        }
    }

    onWindowsChanged: {
        // Populate the model once while hidden so the first open does not pay
        // for the whole window list; ignore later events until reactivation.
        if (!wc.screenActive && windowModel.count > 0)
            return
        _syncSelectionFromList()
    }
    onSelectedWindowIdChanged: {
        if (windows.length === 0)
            return
        const index = windows.findIndex(w => String(w.id ?? "") === selectedWindowId)
        if (index >= 0 && zone.currentSubIndex !== index)
            zone.currentSubIndex = index
    }
    onVisibleChanged: {
        if (visible && wc.screenActive)
            _syncToFocusedWindow()
    }
    onScreenActiveChanged: {
        if (wc.screenActive)
            _syncSelectionFromList()
    }
    Component.onCompleted: _syncSelectionFromList()

    function cycle(delta) {
        if (windows.length === 0)
            return false
        const len = windows.length
        const next = ((zone.currentSubIndex + delta) % len + len) % len
        zone.currentSubIndex = next
        selectedWindowId = String(windows[next].id ?? "")
        return true
    }

    FocusZone {
        id: zone
        anchors.fill: parent
        enabled: wc.focusable
        zoneId: wc.zoneId
        layerName: wc.layerName
        layerManager: wc.layerManager
        navigationManager: wc.navigationManager
        defaultFocus: wc.defaultFocus
        showFocusRing: false
        subItemCount: wc.windows.length
        ringRadius: Theme.cornerRadius
        actionHints: wc.hasWindows ? [
            { action: "I.Accept", labelKey: "windows.hint_focus", fallback: "Focus window" },
            { action: "I.Options", labelKey: "windows.hint_options", fallback: "Window options" },
            { action: "I.ActionOption.L", labelKey: "hints.cycle", fallback: "Cycle" },
            { action: "I.ActionOption.R", labelKey: "hints.cycle", fallback: "Cycle" }
        ] : []

        onCurrentSubIndexChanged: {
            if (wc.windows.length > 0 && currentSubIndex >= 0 && currentSubIndex < wc.windows.length)
                wc.selectedWindowId = String(wc.windows[currentSubIndex].id ?? "")
        }

        onActivated: {
            if (wc.selectedWindow)
                wc.activateWindowRequested(String(wc.selectedWindow.id ?? ""))
        }

        onOptionsTriggered: {
            if (wc.selectedWindow)
                wc.windowOptionsRequested(String(wc.selectedWindow.id ?? ""))
        }

        // Empty state or compositor unavailable
        SlantedSurface {
            anchors.fill: parent
            visible: !wc.hasWindows
            role: "card"
            styleTokens: wc.styleTokens
            motionTokens: wc.motionTokens
            focused: zone.active

            StyledText {
                anchors.centerIn: parent
                text: {
                    if (!wc.windowManager || !wc.windowManager.available)
                        return wc.i18n ? wc.i18n.t("windows.unavailable", "Compositor unavailable") : "Compositor unavailable"
                    return wc.i18n ? wc.i18n.t("windows.empty", "No open windows") : "No open windows"
                }
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: wc.styleTokens ? wc.styleTokens.onSurfaceColor("card") : (Theme.surfaceText ?? "#F2F4F8")
            }
        }

        CarouselView {
            id: carousel
            anchors.fill: parent
            visible: wc.hasWindows
            currentIndex: zone.currentSubIndex
            motionTokens: wc.motionTokens
            focused: zone.active || !wc.focusable
            leftCount: wc.leftCount
            rightCount: wc.rightCount
            alignLeft: wc.alignLeft
            maxVisibleItems: width < 720 ? 3 : (width < 980 ? 4 : 6)
            cardWidth: wc.iconOnly ? Math.min(132, width / maxVisibleItems) : Math.min(200, width / maxVisibleItems)
            cardHeight: cardWidth * (wc.iconOnly ? 0.9 : 0.68)
            selectedWidth: wc.iconOnly ? Math.min(210, width * 0.28) : Math.min(380, width * 0.48)
            selectedHeight: wc.iconOnly ? selectedWidth * 0.88 : Math.min(184, selectedWidth * 0.48)
            spacing: Math.min(wc.iconOnly ? 14 : 20, width * 0.018)
            model: windowModel
            delegate: SlantedSurface {
                id: winCard
                property int index: 0
                property var itemData: null

                readonly property var win: itemData && typeof itemData === "object" ? itemData : null
                readonly property var iconInfo: wc.windowIconProvider && win
                    ? wc.windowIconProvider.resolve(win)
                    : ({ source: "", fallbackLabel: "" })

                role: "card"
                surfaceOpacity: winCard.selected ? 0.82 : 1.0
                styleTokens: wc.styleTokens
                motionTokens: wc.motionTokens

                Image {
                    visible: wc.iconOnly
                    anchors.centerIn: parent
                    width: Math.min(
                        winCard.width * 0.72,
                        (winCard.selected ? 144 : 72) * carousel.layoutScale
                    )
                    height: width
                    source: winCard.iconInfo.source
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                }

                StyledText {
                    visible: wc.iconOnly && winCard.iconInfo.source === ""
                    anchors.centerIn: parent
                    text: (winCard.win?.appName || winCard.win?.title || wc.tr("windows.unknown_app", "Application"))
                          .slice(0, 2).toUpperCase()
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Bold
                    color: wc.styleTokens ? wc.styleTokens.onSurfaceColor("card") : (Theme.surfaceText ?? "#F2F4F8")
                }

                Column {
                    visible: !wc.iconOnly
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM * carousel.layoutScale
                    spacing: Theme.spacingS * carousel.layoutScale

                    // Área superior: miniatura / icono real de aplicación / fallback
                    Row {
                        width: parent.width
                        spacing: Theme.spacingM * carousel.layoutScale

                        SlantedImage {
                            width: Math.max(12, (winCard.selected ? 52 : 38) * carousel.layoutScale)
                            height: width
                            styleTokens: wc.styleTokens
                            motionTokens: wc.motionTokens
                            source: winCard.iconInfo.source
                            fillMode: Image.PreserveAspectFit
                            showGradientOverlay: false
                            fallbackText: winCard.iconInfo.fallbackLabel || wc.tr("windows.unknown_app", "Application")
                            focused: false
                        }

                        Column {
                            width: Math.max(0, parent.width - ((winCard.selected ? 52 : 38) * carousel.layoutScale) - Theme.spacingM * carousel.layoutScale)
                            spacing: 2
                            visible: winCard.selected

                            Row {
                                width: parent.width
                                spacing: Theme.spacingS

                                StyledText {
                                    width: Math.max(0, parent.width - (winCard.win?.isFullscreen ? Theme.fontSizeSmall + Theme.spacingS : 0))
                                    text: winCard.win && winCard.win.appName
                                          ? winCard.win.appName
                                          : wc.tr("windows.unknown_app", "Application")
                                    font.pixelSize: winCard.selected ? Theme.fontSizeLarge : Theme.fontSizeMedium
                                    font.weight: Font.Bold
                                    color: wc.styleTokens ? wc.styleTokens.onSurfaceColor("card") : (Theme.surfaceText ?? "#F2F4F8")
                                    elide: Text.ElideRight
                                }

                                DCommon.DIcon {
                                    visible: Boolean(winCard.win?.isFullscreen)
                                    name: wc.iconsPadManager && typeof wc.iconsPadManager.resolveUiName === "function" ? wc.iconsPadManager.resolveUiName("fullscreen") : "fullscreen"
                                    size: Theme.fontSizeSmall
                                    color: wc.styleTokens ? wc.styleTokens.accentColor : Theme.primary
                                }
                            }

                            StyledText {
                                width: parent.width
                                visible: winCard.selected
                                text: winCard.win
                                      ? (wc.tr("windows.workspace_prefix", "Workspace") + " " + winCard.win.workspaceIndex
                                         + (winCard.win.workspaceName ? " (" + winCard.win.workspaceName + ")" : "")
                                         + (winCard.win.output ? " · " + winCard.win.output : ""))
                                      : ""
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Medium
                                color: wc.styleTokens ? wc.styleTokens.accentColor : Theme.primary
                                elide: Text.ElideRight
                            }
                        }
                    }

                    // Título de ventana (más líneas visibles cuando está seleccionada)
                    StyledText {
                        width: parent.width
                        visible: winCard.selected
                        text: winCard.win ? winCard.win.title : ""
                        font.pixelSize: Math.max(Theme.fontSizeSmall * 0.75, Theme.fontSizeSmall * carousel.layoutScale)
                        color: wc.styleTokens
                               ? wc.styleTokens.onSurfaceColor("card")
                               : (Theme.surfaceVariantText ?? "#9CA3AF")
                        elide: Text.ElideRight
                        maximumLineCount: winCard.selected ? 2 : 1
                        wrapMode: Text.Wrap
                    }
                }
            }
        }
    }
}
