' The wall: reads the Piwigo list (ScreensPiwigoTask) at the start and every half hour, and hands it to the core's
' table of prints (ScreensPrints, core/roku), which lays and turns the prints with WallFrames' numbers. Nothing to read:
' a note says where it asked, and it asks again every minute; once pictures are up, a failed read leaves them up.
' The wall logic lived here until 2026-12-03 and moved into core/roku so other apps can lay the same wall.
' (Claude Sonnet 5.5, 2026-12-03)

sub init()
    m.top.backgroundURI = ""
    m.top.backgroundColor = "0x000000FF"
    m.wall = m.top.findNode("wall")
    m.note = m.top.findNode("note")
    m.retry = m.top.findNode("retry")
    m.refresh = m.top.findNode("refresh")
    m.p = prefs()
    m.started = false
    m.task = invalid

    m.wall.order = m.p.order
    m.wall.observeField("allBad", "onAllBad")
    m.retry.observeField("fire", "readList")
    m.refresh.observeField("fire", "readList")
    readList()
    m.refresh.control = "start"
    m.top.setFocus(true)
end sub

sub readList()
    m.task = CreateObject("roSGNode", "ScreensPiwigoTask")
    m.task.base = m.p.url
    m.task.mode = "pictures"
    m.task.album = m.p.album
    m.task.observeField("result", "onList")
    m.task.control = "RUN"
end sub

sub onList()
    got = m.task.result
    if got = invalid then return
    if got.failed = true or got.pictures = invalid
        if not m.started
            m.note.text = "WallFrames can't reach the Piwigo gallery at " + got.from + ". It asks again every minute."
            m.retry.control = "start"
        end if
        return
    end if
    if got.pictures.count() = 0
        if not m.started
            where = "the Piwigo gallery at " + got.from
            if m.p.albumName <> "" then where = "the album " + m.p.albumName + " at " + got.from
            m.note.text = "There are no pictures in " + where + " that it shows to guests. WallFrames asks again every minute."
            m.retry.control = "start"
        end if
        return
    end if
    m.wall.pictures = got.pictures      ' a re-read keeps the wall and fills it up if it was short
    if not m.started
        m.started = true
        m.note.text = ""
        m.wall.running = true
    end if
end sub

sub onAllBad()
    if m.wall.allBad
        m.note.text = "None of the gallery's pictures would load. WallFrames reads the list again every half hour."
    else
        m.note.text = ""
    end if
end sub
