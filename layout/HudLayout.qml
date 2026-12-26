import QtQuick

// The container belongs to this desktop, so geometry is in per-screen logical pixels.
Timer {
    id: watcher
    required property Item owner
    readonly property var grid: {
        for (let p=owner.parent; p; p=p.parent)
            if (typeof p.positionItem === "function" && typeof p.releaseSpace === "function")
                return p
        return null
    }
    // Folder View and the applet containers are siblings. Keep the native
    // icon grid above the HUD, but leave empty cells over widgets to Plasma.
    readonly property var icons: grid?.eventManagerToFilter ?? null
    readonly property var folder: {
        for (let p=icons; p; p=p.parent)
            if (p.parent === grid) return p
        return null
    }
    readonly property var container: {
        for (let p=owner; p; p=p.parent)
            if (p.parent === grid) return p
        return null
    }
    readonly property bool layering: !!folder && !!container && !grid.editMode
        && typeof icons.itemAt === "function" && !!icons.contentItem
    readonly property bool primary: layering && Array.from(grid.children).find(
        c => c.applet?.hudSlot !== undefined) === container
    property Binding behind: Binding {
        target: watcher.container
        property: "z"
        when: watcher.layering
        value: (watcher.folder?.z ?? 0) - 1
    }
    property QtObject hitTest: QtObject {
        function contains(pos: point): bool {
            const layer = watcher.folder
            if (!layer || !watcher.layering) return true
            for (const c of watcher.grid.children) {
                if (!c.visible || c.applet?.hudSlot === undefined) continue
                if (!c.contains(c.mapFromItem(layer, pos))) continue
                const view = watcher.icons
                const pt = view.contentItem.mapFromItem(layer, pos)
                const tile = view.itemAt(pt.x, pt.y)
                return !!tile && !tile.blank && tile.contains(tile.mapFromItem(layer, pos))
            }
            return true
        }
    }
    // Clip makes Qt test the mask before dispatching to child mouse areas.
    property Binding clipLayer: Binding {
        target: watcher.folder
        property: "clip"
        when: watcher.primary
        value: true
    }
    property Binding routeIcons: Binding {
        target: watcher.folder
        property: "containmentMask"
        when: watcher.primary
        value: watcher.hitTest
    }
    readonly property int availableWidth: grid ? grid.width : 0
    readonly property int availableHeight: grid ? grid.height : 0
    onAvailableWidthChanged: restart()
    onAvailableHeightChanged: restart()
    Component.onCompleted: restart()
    interval: 650
    property Timer settle: Timer {
        property var pending: []
        interval: 450
        onTriggered: {
            for (const item of pending) if (item && watcher.grid) watcher.grid.positionItem(item)
            pending = []
        }
    }
    onTriggered: {
        if (!grid || !availableWidth || !availableHeight) return
        if (grid.relayoutLock || grid.editMode) { restart(); return }
        let items = []
        for (const child of grid.children) {
            if (child.applet && child.applet.hudSlot !== undefined)
                items.push(child)
        }
        items.sort((a,b) => a.applet.hudSlot-b.applet.hudSlot)
        if (!items.length || items[0].applet !== owner) return
        const cell = grid.cellWidth
        if (cell <= 0 || grid.cellHeight <= 0) return
        const w = Math.floor(availableWidth/cell)*cell
        const h = Math.floor(availableHeight/grid.cellHeight)*grid.cellHeight
        const tall = w < h*1.23
        const s = tall ? Math.min(w/1080,h/1150) : Math.min(w/1760,h/990)
        function dim(n,min) { return Math.ceil(Math.max(min,n*s)/cell)*cell }
        const m = w<720 || h<650 ? 0 : dim(22,cell)
        const clock = dim(260,160), sys = dim(260,160), sh = dim(300,200)
        const info = dim(300,240), ih = dim(170,140)
        const agenda = dim(320,260), ah = dim(260,180)
        const net = dim(310,240), nh = dim(165,120)
        const narrow = w < clock+sys+info+4*m
        // At low heights use the spare space above the network readout.
        const shortScreen = !tall && clock+ih+ah+2*m+cell>h
        const boxes = [
            [m,m,clock,clock], [w-m-sys,m,sys,sh],
            shortScreen ? [w-info,sh,info,ih] :
                tall && !narrow ? [(w-info)/2,m,info,ih] : [m,m+clock,info,ih],
            [m,tall ? h-m-ah : Math.min(h-m-ah,m+clock+ih+cell),agenda,ah],
            [w-m-net,h-m-nh,net,nh]
        ]
        for (const item of items) grid.releaseSpace(item)
        for (const item of items) {
            const b=boxes[item.applet.hudSlot]
            item.width=b[2]; item.height=b[3]
            item.x=Math.round(b[0]/cell)*cell; item.y=b[1]
        }
        settle.pending = items
        settle.restart()
    }
}
