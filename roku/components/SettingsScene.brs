' The settings: three rows. Piwigo address opens the keyboard; Album lists the gallery's albums (read as a guest, with
' "All pictures" first); Order turns between Piwigo's order and shuffled. Every change is saved at once (prefs.brs).
' Each time the address is set, the gallery is asked for its albums, and the line at the bottom says whether it answered,
' so a wrong address shows here rather than as a blank screensaver. Back leaves the album list, then the settings.
' (Claude Sonnet 5.5, 2026-12-03)

sub init()
    m.menu = m.top.findNode("menu")
    m.albums = m.top.findNode("albums")
    m.status = m.top.findNode("status")
    m.p = prefs()
    m.albumList = invalid
    m.wantList = false
    m.task = invalid
    m.menu.observeField("itemSelected", "onMenu")
    m.albums.observeField("itemSelected", "onAlbum")
    fillMenu()
    m.menu.setFocus(true)
    check()
end sub

sub fillMenu()
    album = "All pictures"
    if m.p.album <> "" then album = m.p.albumName
    order = "In Piwigo's order"
    if m.p.order = "random" then order = "Shuffled"
    rows = CreateObject("roSGNode", "ContentNode")
    for each t in ["Piwigo address:   " + m.p.url, "Album:   " + album, "Order:   " + order]
        row = rows.createChild("ContentNode")
        row.title = t
    end for
    m.menu.content = rows
end sub

sub onMenu()
    i = m.menu.itemSelected
    if i = 0
        askAddress()
    else if i = 1
        listAlbums()
    else if i = 2
        if m.p.order = "random" then m.p.order = "sequential" else m.p.order = "random"
        savePrefs({ order: m.p.order })
        fillMenu()
        m.menu.jumpToItem = 2
    end if
end sub

' ---- the address ----------------------------------------------------------------------------------

sub askAddress()
    d = CreateObject("roSGNode", "StandardKeyboardDialog")
    d.title = "Piwigo address"
    d.message = ["The gallery's address, as a browser opens it: http://photos.local or https://pics.example.com"]
    d.text = m.p.url
    d.buttons = ["OK", "Cancel"]
    d.observeField("buttonSelected", "onAddress")
    m.top.dialog = d
end sub

sub onAddress()
    d = m.top.dialog
    if d = invalid then return
    if d.buttonSelected = 0
        url = d.text.Trim()
        if url <> "" and url <> m.p.url
            m.p.url = url
            m.p.album = ""
            m.p.albumName = ""
            savePrefs({ url: url, album: "", albumName: "" })
            m.albumList = invalid
            check()
        end if
    end if
    d.close = true
    fillMenu()
    m.menu.setFocus(true)
end sub

' ---- asking the gallery -----------------------------------------------------------------------------

sub check()
    m.status.text = "Asking " + m.p.url + " for its albums…"
    m.task = CreateObject("roSGNode", "ScreensPiwigoTask")   ' core/roku (Claude Sonnet 5.5, 2026-12-03)
    m.task.base = m.p.url
    m.task.mode = "albums"
    m.task.observeField("result", "onChecked")
    m.task.control = "RUN"
end sub

sub onChecked()
    got = m.task.result
    if got = invalid then return
    if got.failed = true or got.albums = invalid
        m.albumList = invalid
        m.status.text = "No answer from " + got.from + ". Check the address: this Roku has to be able to reach it."
        m.wantList = false
        return
    end if
    m.albumList = got.albums
    total = 0
    for each a in got.albums
        if a.label.Instr(" / ") < 0 then total = total + a.n     ' top-level albums hold the rest
    end for
    m.status.text = "The gallery answers: " + got.albums.count().toStr() + " albums, " + total.toStr() + " pictures its guests can see."
    if m.wantList
        m.wantList = false
        listAlbums()
    end if
end sub

' ---- the album list ---------------------------------------------------------------------------------

sub listAlbums()
    if m.albumList = invalid
        m.wantList = true
        check()
        return
    end if
    rows = CreateObject("roSGNode", "ContentNode")
    row = rows.createChild("ContentNode")
    row.title = "All pictures"
    at = 0
    k = 0
    for each a in m.albumList
        k = k + 1
        row = rows.createChild("ContentNode")
        row.title = a.label + "   (" + a.n.toStr() + ")"
        if a.id = m.p.album then at = k
    end for
    m.albums.content = rows
    m.albums.jumpToItem = at
    m.menu.visible = false
    m.albums.visible = true
    m.albums.setFocus(true)
end sub

sub onAlbum()
    i = m.albums.itemSelected
    if i = 0
        m.p.album = ""
        m.p.albumName = ""
    else
        a = m.albumList[i - 1]
        m.p.album = a.id
        m.p.albumName = a.label
    end if
    savePrefs({ album: m.p.album, albumName: m.p.albumName })
    backToMenu()
end sub

sub backToMenu()
    m.albums.visible = false
    fillMenu()
    m.menu.visible = true
    m.menu.jumpToItem = 1
    m.menu.setFocus(true)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if press and key = "back" and m.albums.visible
        backToMenu()
        return true
    end if
    return false
end function
