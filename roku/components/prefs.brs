' The screensaver's settings, kept in the Roku's registry (section "wallframes") so the settings screen and the wall
' read the same ones. With nothing saved, the Piwigo address is the manifest's piwigo_url and the album is every
' picture Piwigo shows to guests. Included by WallScene and SettingsScene. (Claude Sonnet 5.5, 2026-12-03)

function prefs() as object
    r = CreateObject("roRegistrySection", "wallframes")
    url = r.Read("url")
    if url = "" then url = CreateObject("roAppInfo").GetValue("piwigo_url")
    order = r.Read("order")
    if order <> "random" then order = "sequential"
    return { url: url, album: r.Read("album"), albumName: r.Read("albumName"), order: order }
end function

sub savePrefs(changes as object)
    r = CreateObject("roRegistrySection", "wallframes")
    for each k in changes
        r.Write(k, changes[k])
    end for
    r.Flush()
end sub
