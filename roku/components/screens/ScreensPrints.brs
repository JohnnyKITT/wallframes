' Screens core, Roku: the table of prints (ScreensPrints.xml). WallFrames' app.js on a Roku, moved here from
' WallFrames' WallScene so another app can lay the same wall. WallFrames' numbers are kept: a print is 50 to 70% of
' the screen wide, its middle within 30% of the screen across and 25% up and down, tilted up to 18 degrees, drifting
' 22 s each way; the first prints come up one by one. Pictures go in the given order or from a shuffled deck, each
' once before any repeats; one that won't load is skipped until a new list comes; no picture is on the wall twice,
' and with fewer pictures than prints a print takes its own picture again somewhere new (as core/engine-prints.js).
' (Claude Sonnet 5.5, 2026-12-03)

sub init()
    m.table = m.top.findNode("table")
    m.tick = m.top.findNode("tick")
    m.tick.observeField("fire", "onTick")
    m.prints = []
    m.expire = []           ' per print: ms (on m.clock) when it may be swapped; -1 while it holds nothing
    m.on = []               ' per print: the picture it shows
    m.pics = []
    m.bad = {}
    m.deck = []
    m.at = 0
    m.clock = CreateObject("roTimespan")
end sub

' ---- the prints themselves, made when the wall starts (so `frames` can be set first) ----------

sub makePrints()
    n = m.top.frames
    if n < 1 then n = 1
    while m.prints.count() < n
        k = m.prints.count()
        p = m.table.createChild("ScreensPrint")
        p.id = "print" + k.toStr()
        p.observeField("failed", "onFailed")
        p.observeField("risen", "onRisen")
        m.prints.push(p)
        m.expire.push(-1)
        m.on.push("")
    end while
end sub

sub onRunning()
    if m.top.running
        makePrints()
        m.tick.duration = m.top.interval
        start()
        m.tick.control = "start"
    else
        m.tick.control = "stop"
        for k = 0 to m.prints.count() - 1
            m.prints[k].hide = true
            m.expire[k] = -1
            m.on[k] = ""
        end for
    end if
end sub

sub onPictures()
    got = m.top.pictures
    if got = invalid then return
    m.pics = got
    m.bad = {}
    m.deck = []
    m.top.allBad = false
    if m.at >= m.pics.count() then m.at = 0
    if m.top.running then start()       ' lays any print that holds nothing
end sub

' The first lay, and after a new list: every print that holds nothing gets a picture, one after another.
sub start()
    used = 0
    for k = 0 to m.prints.count() - 1
        if m.expire[k] >= 0 then used = used + 1
    end for
    for k = 0 to m.prints.count() - 1
        if used >= m.pics.count() then return
        if m.expire[k] < 0
            lay(k, 0.2 + Rnd(0) * 0.8)
            used = used + 1
        end if
    end for
end sub

' ---- which picture next ------------------------------------------------------------------------

' First a picture no other print shows; else the one print k already had (fewer pictures than prints); else, if
' nothing else is left, one another print shows. Invalid when none loads.
function nextPic(k as integer) as dynamic
    n = m.pics.count()
    if n = 0 then return invalid
    mine = invalid
    shared = invalid
    for tries = 1 to n
        p = draw()
        if not m.bad.DoesExist(p.u)
            if shownElsewhere(p.u, k)
                if shared = invalid then shared = p
            else if p.u = m.on[k]
                mine = p
            else
                return p
            end if
        end if
    end for
    if mine <> invalid then return mine
    return shared
end function

function draw() as object
    n = m.pics.count()
    if m.top.order = "random"
        if m.deck.count() = 0
            for each p in m.pics
                m.deck.push(p)
            end for
            for i = m.deck.count() - 1 to 1 step -1
                j = Rnd(i + 1) - 1
                t = m.deck[i]
                m.deck[i] = m.deck[j]
                m.deck[j] = t
            end for
        end if
        return m.deck.pop()
    end if
    if m.at >= n then m.at = 0
    p = m.pics[m.at]
    m.at = (m.at + 1) mod n
    return p
end function

function shownElsewhere(u as string, k as integer) as boolean
    for i = 0 to m.on.count() - 1
        if i <> k and m.on[i] = u then return true
    end for
    return false
end function

sub lay(k as integer, delay as float)
    p = nextPic(k)
    if p = invalid then return
    m.on[k] = p.u
    m.prints[k].show = {
        u: p.u, w: p.w, h: p.h,
        x: 960 + (Rnd(0) * 2 - 1) * 0.30 * 1920,
        y: 540 + (Rnd(0) * 2 - 1) * 0.25 * 1080,
        width: 1920 * (0.5 + Rnd(0) * 0.2),
        tilt: (Rnd(0) * 2 - 1) * 18,
        pan: [(Rnd(0) * 2 - 1) * 5, (Rnd(0) * 2 - 1) * 5, (Rnd(0) * 2 - 1) * 5, (Rnd(0) * 2 - 1) * 5],
        dur: 22,
        delay: delay
    }
    m.expire[k] = m.clock.TotalMilliseconds() + delay * 1000 + m.top.lifetime * 1000 * (1 + (Rnd(0) * 2 - 1) * 0.4)
end sub

' ---- turning -----------------------------------------------------------------------------------

sub onTick()
    if m.top.paused then return
    now = m.clock.TotalMilliseconds()
    used = 0
    idle = -1
    due = []
    for k = 0 to m.prints.count() - 1
        if m.expire[k] < 0
            if idle < 0 then idle = k
        else
            used = used + 1
            if m.expire[k] <= now then due.push(k)
        end if
    end for
    ' more pictures than prints in use (a longer list came, or a picture failed): bring an idle print in
    if idle >= 0 and used < m.pics.count()
        lay(idle, 0)
        return
    end if
    if due.count() = 0 then return
    lay(due[Rnd(due.count()) - 1], 0)
end sub

sub onRisen(ev as object)
    p = m.table.findNode(ev.getNode())     ' getNode() is the print's id; roSGNodeEvent has no getRoleNode() here
    if p = invalid then return
    m.table.removeChild(p)
    m.table.appendChild(p)                 ' the newest print is on top
end sub

sub onFailed(ev as object)
    u = ev.getData()
    if u = invalid or u = "" then return
    m.bad[u] = true
    for k = 0 to m.prints.count() - 1
        if m.on[k] = u
            m.on[k] = ""
            m.expire[k] = 0                ' swapped at the next tick
        end if
    end for
    if m.bad.count() >= m.pics.count() then m.top.allBad = true
end sub
