' Screens core, Roku: one print's own work (ScreensPrint.xml). A frame's own work, WallFrames' app.js createFrameElement/recycleFrame/configureZoomForImage on a 1920 x 1080 screen.
' A `show` job is { u, w, h (the picture and its size, 0 if unknown), x, y (the middle, px), width (px, landscape),
' tilt (degrees, clockwise as in CSS), pan: [startX, startY, endX, endY] (percent of the frame), dur (seconds each
' way), delay (seconds before the first fade-in) }. A frame already showing fades out and waits 0.9 s, longer than
' the 0.8 s fade, before the new picture goes in: WallFrames' fix for a ghost of the old picture.
' Portrait pictures are 0.6 the width and zoom 0.78 to 0.88; landscape 1.04 to 1.10, as WallFrames does. Everything is
' laid about the middle, so the tilt and the zoom turn and grow about the middle. (Claude Sonnet 5.5, 2026-12-03)

sub init()
    m.mover = m.top.findNode("mover")
    m.shadow = m.top.findNode("shadow")
    m.frame = m.top.findNode("frame")
    m.under = m.top.findNode("under")
    m.pic = m.top.findNode("pic")
    m.fadeIn = m.top.findNode("fadeIn")
    m.fadeOut = m.top.findNode("fadeOut")
    m.fadeOutI = m.top.findNode("fadeOutI")
    m.burns = m.top.findNode("burns")
    m.burnScale = m.top.findNode("burnScale")
    m.burnMove = m.top.findNode("burnMove")
    m.wait = m.top.findNode("wait")
    m.job = invalid
    m.loading = false
    m.pic.observeField("loadStatus", "onLoad")
    m.wait.observeField("fire", "onWait")
    m.top.observeField("show", "onShow")
    m.top.observeField("hide", "onHide")
end sub

sub onShow()
    job = m.top.show
    if job = invalid then return
    m.job = job
    m.loading = false
    m.wait.control = "stop"
    m.fadeIn.control = "stop"
    if m.mover.opacity > 0.01
        fadeOutNow()
        m.wait.duration = 0.9
        m.wait.control = "start"
    else if job.delay <> invalid and job.delay > 0
        m.wait.duration = job.delay
        m.wait.control = "start"
    else
        load()
    end if
end sub

sub onHide()
    m.job = invalid
    m.loading = false
    m.wait.control = "stop"
    m.fadeIn.control = "stop"
    if m.mover.opacity > 0.01 then fadeOutNow()
end sub

sub fadeOutNow()
    m.fadeOut.control = "stop"
    m.fadeOutI.keyValue = [m.mover.opacity, 0.0]
    m.fadeOut.control = "start"
end sub

sub onWait()
    if m.job <> invalid then load()
end sub

sub load()
    job = m.job
    m.burns.control = "stop"
    m.fadeOut.control = "stop"
    m.mover.opacity = 0
    m.top.translation = [job.x, job.y]
    m.top.rotation = -job.tilt * 0.0174533        ' CSS turns clockwise, a Roku node the other way
    if job.w > 0 and job.h > 0 then size(job.w, job.h)
    m.loading = true
    if m.pic.uri = job.u and m.pic.loadStatus = "ready"
        up()
    else
        m.pic.uri = job.u
    end if
end sub

sub onLoad()
    if not m.loading or m.job = invalid then return
    if m.pic.loadStatus = "ready"
        up()
    else if m.pic.loadStatus = "failed"
        m.loading = false
        bad = m.job.u
        m.job = invalid
        m.top.failed = bad
    end if
end sub

sub up()
    m.loading = false
    job = m.job
    if job.w <= 0 or job.h <= 0
        if m.pic.bitmapWidth <= 0 or m.pic.bitmapHeight <= 0 then return
        size(m.pic.bitmapWidth, m.pic.bitmapHeight)
    end if
    m.top.risen = true
    m.burns.control = "start"
    m.fadeIn.control = "start"
end sub

' the frame's size from the picture's, and the Ken Burns movement to go with it
sub size(bw as float, bh as float)
    job = m.job
    r = bh / bw
    w = job.width
    zs = 1.04
    ze = 1.10
    if r > 1
        w = w * 0.6
        zs = 0.78
        ze = 0.88
    end if
    b = 12
    pw = w - 2 * b
    ph = pw * r
    if ph > 1000                ' a very tall picture is made narrower rather than run off the screen
        ph = 1000
        pw = ph / r
    end if
    fw = pw + 2 * b
    fh = ph + 2 * b
    m.pic.loadWidth = Int(pw)
    m.pic.loadHeight = Int(ph)
    m.pic.width = pw
    m.pic.height = ph
    m.pic.translation = [-pw / 2, -ph / 2]
    m.under.width = pw
    m.under.height = ph
    m.under.translation = [-pw / 2, -ph / 2]
    m.frame.width = fw
    m.frame.height = fh
    m.frame.translation = [-fw / 2, -fh / 2]
    m.shadow.width = fw + 24
    m.shadow.height = fh + 24
    m.shadow.translation = [-fw / 2 - 12, -fh / 2 + 6]
    ' there and back again (CSS: 22 s ease-in-out, infinite alternate), the easing laid into the keys
    sx = job.pan[0] * fw / 100
    sy = job.pan[1] * fh / 100
    ex = job.pan[2] * fw / 100
    ey = job.pan[3] * fh / 100
    keys = []
    scales = []
    moves = []
    steps = 8
    for i = 0 to 2 * steps
        t = i / steps
        if i > steps then t = (2 * steps - i) / steps
        f = t * t * (3 - 2 * t)
        keys.push(i / (2 * steps))
        z = zs + (ze - zs) * f
        scales.push([z, z])
        moves.push([sx + (ex - sx) * f, sy + (ey - sy) * f])
    end for
    m.burnScale.key = keys
    m.burnScale.keyValue = scales
    m.burnMove.key = keys
    m.burnMove.keyValue = moves
    m.burns.duration = 2 * job.dur
    m.mover.scale = [zs, zs]
    m.mover.translation = [sx, sy]
end sub
