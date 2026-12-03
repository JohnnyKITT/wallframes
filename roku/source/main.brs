' WallFrames on a Roku: Piwigo's pictures in white frames, tilted, slowly zooming and drifting, one swapped every few
' seconds (the home WallFrames' look, now apps/wall/ and core/engine-prints.js). Three entry points:
'   RunScreenSaver()          the wall, as a screensaver (Settings > Theme > Screensavers > WallFrames)
'   RunScreenSaverSettings()  its settings: the Piwigo address, the album, the order ("Custom settings" there)
'   Main()                    the wall as an app on Home. roku/install --saver takes Main() out at build time: with it
'                             in, Roku OS 16 left Skippy's Calendar out of the screensaver list (mission-control
'                             docs/ROKU-APPS.md). The test build keeps it, because a sideloaded app starts at install.
' (Claude Sonnet 5.5, 2026-12-03)

sub Main(args as dynamic)
    showScene("WallScene")
end sub

sub RunScreenSaver()
    showScene("WallScene")
end sub

sub RunScreenSaverSettings()
    showScene("SettingsScene")
end sub

sub showScene(name as string)
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.setMessagePort(port)
    screen.CreateScene(name)
    screen.show()
    while true
        msg = wait(0, port)
        if type(msg) = "roSGScreenEvent"
            if msg.isScreenClosed() then return
        end if
    end while
end sub
