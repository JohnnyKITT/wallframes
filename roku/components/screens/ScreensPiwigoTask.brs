' Screens core, Roku (ScreensPiwigoTask.xml). Reads a Piwigo gallery straight from its API, as a guest, so the Roku needs nothing but the gallery's address: no
' WallFrames PHP in between. What it does is WallFrames' albums.php and feed.php, ported:
'   albums    pwg.categories.getList, recursive: [{id, label: "Parent / Child", n}] for albums with pictures
'   pictures  pwg.categories.getImages, recursive (every picture when album is ""), 500 a page, at most 5000:
'             [{u, w, h}], the xlarge derivative where there is one (what WallFrames' 'xxl' first choice really
'             got, since Piwigo has no derivative by that name), with its size, so a frame is sized before it loads.
' The result is { failed: true, from } when nothing answers in fifteen seconds or Piwigo says no; `from` is always
' the address it asked. Piwigo writes the picture addresses from the host it was asked on, so they load from wherever
' this address does. (Claude Sonnet 5.5, 2026-12-03)

sub init()
    m.top.functionName = "work"
end sub

sub work()
    base = cleanBase(m.top.base)
    if m.top.mode = "albums"
        got = albums(base)
    else
        got = pictures(base, m.top.album)
    end if
    got.from = base
    m.top.result = got
end sub

' "pics.example.com", "http://host/", "http://host/ws.php" all become "http://host"
function cleanBase(s as string) as string
    s = s.Trim()
    if s = "" then return ""
    low = LCase(s)
    if Left(low, 7) <> "http://" and Left(low, 8) <> "https://" then s = "http://" + s
    if LCase(Right(s, 7)) = "/ws.php" then s = Left(s, s.Len() - 7)
    while Right(s, 1) = "/"
        s = Left(s, s.Len() - 1)
    end while
    return s
end function

function ask(base as string, query as string) as dynamic
    if base = "" then return invalid
    x = CreateObject("roUrlTransfer")
    if LCase(Left(base, 8)) = "https://"
        x.SetCertificatesFile("common:/certs/ca-bundle.crt")
        x.InitClientCertificates()
    end if
    port = CreateObject("roMessagePort")
    x.SetMessagePort(port)
    x.SetUrl(base + "/ws.php?format=json&" + query)
    x.EnableEncodings(true)
    if not x.AsyncGetToString() then return invalid
    msg = wait(15000, port)
    if type(msg) <> "roUrlEvent"
        x.AsyncCancel()
        return invalid
    end if
    if msg.GetResponseCode() <> 200 then return invalid
    got = ParseJson(msg.GetString())
    if type(got) <> "roAssociativeArray" then return invalid
    if got.stat <> "ok" or type(got.result) <> "roAssociativeArray" then return invalid
    return got.result
end function

' Piwigo sends some numbers as strings (total_count, sizes): a comparison of a string with a number stops the app
function num(v as dynamic) as integer
    t = type(v)
    if t = "String" or t = "roString" then return v.ToInt()
    if t = "Integer" or t = "roInt" or t = "roInteger" or t = "LongInteger" or t = "Float" or t = "roFloat" or t = "Double" or t = "roDouble" then return Int(v)
    return 0
end function

function idText(v as dynamic) as string
    t = type(v)
    if t = "String" or t = "roString" then return v
    return num(v).toStr()
end function

function albums(base as string) as object
    res = ask(base, "method=pwg.categories.getList&recursive=true")
    if res = invalid or type(res.categories) <> "roArray" then return { failed: true }
    names = {}
    for each c in res.categories
        names[idText(c.id)] = c.name
    end for
    list = []
    for each c in res.categories
        n = num(c.total_nb_images)
        if n = 0 then n = num(c.nb_images)
        if n > 0
            label = ""
            if type(c.uppercats) = "String" or type(c.uppercats) = "roString"
                for each up in c.uppercats.Split(",")
                    if names.DoesExist(up)
                        if label <> "" then label = label + " / "
                        label = label + names[up]
                    end if
                end for
            end if
            if label = "" then label = c.name
            list.push({ id: idText(c.id), label: label, n: n })
        end if
    end for
    list.SortBy("label", "i")
    return { albums: list }
end function

function pictures(base as string, album as string) as object
    list = []
    perPage = 500
    page = 0
    while page < 10
        q = "method=pwg.categories.getImages&recursive=true&per_page=" + perPage.toStr() + "&page=" + page.toStr()
        if album <> "" then q = q + "&cat_id=" + album
        res = ask(base, q)
        if res = invalid
            if page = 0 then return { failed: true }
            exit while          ' keep the pages already read
        end if
        if type(res.images) <> "roArray" then exit while
        for each img in res.images
            p = pick(img)
            if p <> invalid then list.push(p)
        end for
        total = 0
        if type(res.paging) = "roAssociativeArray" then total = num(res.paging.total_count)
        if res.images.count() < perPage or (page + 1) * perPage >= total then exit while
        page = page + 1
    end while
    return { pictures: list }
end function

function pick(img as object) as dynamic
    d = img.derivatives
    if type(d) = "roAssociativeArray"
        for each k in ["xlarge", "large", "xxlarge", "medium"]
            v = d[k]
            if type(v) = "roAssociativeArray" and v.url <> invalid
                return { u: v.url, w: num(v.width), h: num(v.height) }
            end if
        end for
    end if
    if img.element_url <> invalid then return { u: img.element_url, w: num(img.width), h: num(img.height) }
    return invalid
end function
