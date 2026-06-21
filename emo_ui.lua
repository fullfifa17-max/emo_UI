--[[
    EMO UI Framework v2.1
    Created by EMO
    Custom themeable UI engine for dx9ware (Lua 5.1.4)
    Limitless styling - 2D shapes, patterns, shadows, custom draw hooks
    Uses rising edge click detection for reliable input
    
    local UI = loadstring(dx9.Get("RAW_URL"))()
    local T = UI.Theme({accent={200,50,50}, title="MY UI"})
    local W = UI.Window({Theme=T})
    local C = W:Cat("Tab Group")
    local Tab = C:Tab("My Tab")
    local Card = Tab:Card("Settings","left")
    Card:Toggle("Enable","key",true)
    W:Draw()
    W:Val("key")
]]

if not _G.EMO_ST then _G.EMO_ST = {} end
if not _G.EMO_NF then _G.EMO_NF = {} end
if not _G.EMO_INPUT then _G.EMO_INPUT = {wasHeld=false} end

local floor = math.floor
local ceil = math.ceil
local min = math.min
local max = math.max
local abs = math.abs
local sin = math.sin
local cos = math.cos
local pi = math.pi

local function cl(v,lo,hi) return min(max(v,lo),hi) end
local function ht(mx,my,x,y,w,h) return mx>=x and mx<=x+w and my>=y and my<=y+h end
local function dc(c,f) return {floor(c[1]*f),floor(c[2]*f),floor(c[3]*f)} end
local function mc(a,b,t) return {floor(a[1]+(b[1]-a[1])*t),floor(a[2]+(b[2]-a[2])*t),floor(a[3]+(b[3]-a[3])*t)} end
local function cc(c) return {c[1],c[2],c[3]} end

local D = {}

function D.box(x1,y1,x2,y2,c)
    dx9.DrawFilledBox({x1,y1},{x2,y2},c)
end
function D.outline(x1,y1,x2,y2,c)
    dx9.DrawBox({x1,y1},{x2,y2},c)
end
function D.line(x1,y1,x2,y2,c)
    dx9.DrawLine({x1,y1},{x2,y2},c)
end
function D.text(x,y,c,s)
    dx9.DrawString({x,y},c,s)
end
function D.textW(s)
    return dx9.CalcTextWidth(s)
end
function D.circ(x,y,c,r)
    dx9.DrawCircle({x,y},c,r)
end

function D.thickBox(x1,y1,x2,y2,c,t)
    for i=0,t-1 do
        D.outline(x1+i,y1+i,x2-i,y2-i,c)
    end
end

function D.shadow(x1,y1,x2,y2,off,c)
    D.box(x1+off,y1+off,x2+off,y2+off,c or {0,0,0})
end

function D.dualBorder(x1,y1,x2,y2,outer,inner)
    D.outline(x1,y1,x2,y2,outer)
    D.outline(x1+1,y1+1,x2-1,y2-1,inner)
end

function D.hatch(x1,y1,x2,y2,c,sp)
    sp = sp or 6
    local w = x2 - x1
    local h = y2 - y1
    for i = -h, w, sp do
        local lx1 = max(x1, x1+i)
        local ly1 = max(y1, y1-i)
        local lx2 = min(x2, x1+i+h)
        local ly2 = min(y2, y1-i+w)
        if lx1 < x2 and lx2 > x1 then
            D.line(lx1,max(y1,y2-(lx1-x1-i)),min(x2,lx1+(y2-max(y1,y2-(lx1-x1-i)))),y2,c)
        end
    end
end

function D.diagLines(x1,y1,x2,y2,c,sp,dir)
    sp = sp or 8
    dir = dir or 1
    local w = x2 - x1
    local h = y2 - y1
    for i = 0, w + h, sp do
        if dir == 1 then
            local sx = x1 + i
            local sy = y1
            local ex = x1 + i - h
            local ey = y2
            sx = max(x1, min(x2, sx))
            ex = max(x1, min(x2, ex))
            if i < h then sy = y1 + (h - i) end
            if i > w then ey = y1 + (i - w) end
            sy = max(y1, min(y2, sy))
            ey = max(y1, min(y2, ey))
            D.line(sx,sy,ex,ey,c)
        else
            local sx = x2 - i
            local sy = y1
            local ex = x2 - i + h
            local ey = y2
            sx = max(x1, min(x2, sx))
            ex = max(x1, min(x2, ex))
            if i < h then sy = y1 + (h - i) end
            if i > w then ey = y1 + (i - w) end
            sy = max(y1, min(y2, sy))
            ey = max(y1, min(y2, ey))
            D.line(sx,sy,ex,ey,c)
        end
    end
end

function D.dots(x1,y1,x2,y2,c,sp)
    sp = sp or 8
    for x = x1, x2, sp do
        for y = y1, y2, sp do
            D.box(x,y,x+1,y+1,c)
        end
    end
end

function D.crosshatch(x1,y1,x2,y2,c,sp)
    sp = sp or 8
    for x = x1, x2, sp do D.line(x,y1,x,y2,c) end
    for y = y1, y2, sp do D.line(x1,y,x2,y,c) end
end

function D.diamond(x,y,r,c)
    D.line(x,y-r,x+r,y,c)
    D.line(x+r,y,x,y+r,c)
    D.line(x,y+r,x-r,y,c)
    D.line(x-r,y,x,y-r,c)
end

function D.filledDiamond(x,y,r,c)
    for i=0,r do
        D.line(x-i,y-r+i,x-i,y+r-i,c)
        D.line(x+i,y-r+i,x+i,y+r-i,c)
    end
end

function D.star(x,y,r,pts,c)
    pts = pts or 5
    local verts = {}
    for i=0,pts-1 do
        local oa = (i*360/pts - 90) * pi/180
        local ia = ((i*360/pts) + 180/pts - 90) * pi/180
        verts[#verts+1] = {x+cos(oa)*r, y+sin(oa)*r}
        verts[#verts+1] = {x+cos(ia)*(r*0.4), y+sin(ia)*(r*0.4)}
    end
    for i=1,#verts do
        local j = (i % #verts) + 1
        D.line(verts[i][1],verts[i][2],verts[j][1],verts[j][2],c)
    end
end

function D.cross(x,y,r,c)
    D.line(x-r,y-r,x+r,y+r,c)
    D.line(x+r,y-r,x-r,y+r,c)
end

function D.tri(x,y,r,c,dir)
    dir = dir or "up"
    if dir == "up" then
        D.line(x,y-r,x+r,y+r,c)
        D.line(x+r,y+r,x-r,y+r,c)
        D.line(x-r,y+r,x,y-r,c)
    elseif dir == "down" then
        D.line(x-r,y-r,x+r,y-r,c)
        D.line(x+r,y-r,x,y+r,c)
        D.line(x,y+r,x-r,y-r,c)
    elseif dir == "right" then
        D.line(x-r,y-r,x+r,y,c)
        D.line(x+r,y,x-r,y+r,c)
        D.line(x-r,y+r,x-r,y-r,c)
    elseif dir == "left" then
        D.line(x+r,y-r,x-r,y,c)
        D.line(x-r,y,x+r,y+r,c)
        D.line(x+r,y+r,x+r,y-r,c)
    end
end

function D.polygon(x,y,r,sides,c)
    local pts = {}
    for i=0,sides-1 do
        local a = (i*360/sides - 90) * pi/180
        pts[#pts+1] = {x+cos(a)*r, y+sin(a)*r}
    end
    for i=1,#pts do
        local j = (i % #pts) + 1
        D.line(pts[i][1],pts[i][2],pts[j][1],pts[j][2],c)
    end
end

function D.bracket(x1,y1,x2,y2,c,len)
    len = len or 6
    D.line(x1,y1,x1+len,y1,c) D.line(x1,y1,x1,y1+len,c)
    D.line(x2,y1,x2-len,y1,c) D.line(x2,y1,x2,y1+len,c)
    D.line(x1,y2,x1+len,y2,c) D.line(x1,y2,x1,y2-len,c)
    D.line(x2,y2,x2-len,y2,c) D.line(x2,y2,x2,y2-len,c)
end

function D.notchBox(x1,y1,x2,y2,c,n)
    n = n or 6
    D.line(x1+n,y1,x2-n,y1,c)
    D.line(x1,y1+n,x1,y2-n,c)
    D.line(x2,y1+n,x2,y2-n,c)
    D.line(x1+n,y2,x2-n,y2,c)
    D.line(x1,y1+n,x1+n,y1,c)
    D.line(x2,y1+n,x2-n,y1,c)
    D.line(x1,y2-n,x1+n,y2,c)
    D.line(x2,y2-n,x2-n,y2,c)
end

function D.progressBar(x,y,w,h,pct,bg,fill,border)
    D.box(x,y,x+w,y+h,bg)
    D.box(x,y,x+floor(w*cl(pct,0,1)),y+h,fill)
    if border then D.outline(x,y,x+w,y+h,border) end
end

function D.badge(x,y,text,bg,fg)
    local tw = D.textW(text) + 6
    D.box(x,y,x+tw,y+14,bg)
    D.text(x+3,y+1,fg,text)
end

function D.tag(x,y,text,c)
    local tw = D.textW(text) + 8
    D.outline(x,y,x+tw,y+14,c)
    D.text(x+4,y+1,c,text)
end

function D.gradientV(x1,y1,x2,y2,top,bot,steps)
    steps = steps or 8
    local h = y2 - y1
    local sh = ceil(h / steps)
    for i=0,steps-1 do
        local t = i / (steps-1)
        local c = mc(top, bot, t)
        local sy = y1 + i * sh
        local ey = min(y2, sy + sh)
        D.box(x1, sy, x2, ey, c)
    end
end

function D.gradientH(x1,y1,x2,y2,left,right,steps)
    steps = steps or 8
    local w = x2 - x1
    local sw = ceil(w / steps)
    for i=0,steps-1 do
        local t = i / (steps-1)
        local c = mc(left, right, t)
        local sx = x1 + i * sw
        local ex = min(x2, sx + sw)
        D.box(sx, y1, ex, y2, c)
    end
end

function D.shadowText(x,y,c,s,sc,off)
    off = off or 1
    sc = sc or {0,0,0}
    D.text(x+off,y+off,sc,s)
    D.text(x,y,c,s)
end

function D.glowBox(x1,y1,x2,y2,c,layers)
    layers = layers or 3
    for i=layers,1,-1 do
        local f = 0.15 * (layers - i + 1) / layers
        D.outline(x1-i,y1-i,x2+i,y2+i,{floor(c[1]*f),floor(c[2]*f),floor(c[3]*f)})
    end
end

local UI = {}
UI.D = D

function UI.Theme(o)
    o = o or {}
    local a = o.accent or {200,50,50}
    return {
        bg        = o.bg or {16,16,20},
        sidebar   = o.sidebar or {13,13,17},
        card      = o.card or {22,22,28},
        cardHead  = o.cardHead or {28,28,35},
        border    = o.border or {42,42,52},
        accent    = a,
        accentDim = o.accentDim or dc(a,0.5),
        text      = o.text or {215,215,225},
        textDim   = o.textDim or {110,110,120},
        textMuted = o.textMuted or {70,70,80},
        hover     = o.hover or {32,32,40},
        sliderBg  = o.sliderBg or {36,36,42},
        sliderFill= o.sliderFill or a,
        sliderThumb=o.sliderThumb or {240,240,240},
        togOn     = o.togOn or a,
        togOff    = o.togOff or {45,45,52},
        togKnob   = o.togKnob or {215,215,215},
        chkOn     = o.chkOn or a,
        chkOff    = o.chkOff or {45,45,55},
        chkBorder = o.chkBorder or {72,72,82},
        dropBg    = o.dropBg or {26,26,34},
        dropBorder= o.dropBorder or {55,55,65},
        catText   = o.catText or {140,110,70},
        tabInd    = o.tabInd or a,
        footerCol = o.footerCol or {65,65,75},
        notifBg   = o.notifBg or {20,20,26},
        notifBrd  = o.notifBrd or a,
        colorBg   = o.colorBg or {18,18,24},
        title     = o.title or "EMO UI",
        footerTxt = o.footerTxt or "EMO UI Framework | by EMO",
        shadowOff = o.shadowOff or 0,
        shadowCol = o.shadowCol or {0,0,0},
        borderW   = o.borderW or 1,
        cardBorderW = o.cardBorderW or 1,
        headAccent= o.headAccent or false,
        headAccentH = o.headAccentH or 2,
        elemH     = o.elemH or 22,
        sldH      = o.sldH or 34,
        togW      = o.togW or 34,
        togH      = o.togH or 14,
        chkS      = o.chkS or 14,
        dropW     = o.dropW or 90,
        pad       = o.pad or 8,
        cardPad   = o.cardPad or 6,
        headH     = o.headH or 24,
        sideW     = o.sideW or 155,
        tabH      = o.tabH or 21,
        tabGap    = o.tabGap or 23,
        catGap    = o.catGap or 5,
        columns   = o.columns or 2,
        drawLogo  = o.drawLogo or nil,
        drawDecor = o.drawDecor or nil,
        drawCardBg = o.drawCardBg or nil,
        drawCardHead = o.drawCardHead or nil,
        drawToggle = o.drawToggle or nil,
        drawSlider = o.drawSlider or nil,
        drawCheck  = o.drawCheck or nil,
        drawBorder = o.drawBorder or nil,
        drawSidebar = o.drawSidebar or nil,
        drawHeader = o.drawHeader or nil,
        drawFooter = o.drawFooter or nil,
    }
end

function UI.Notify(text, dur)
    _G.EMO_NF[#_G.EMO_NF+1] = {t=text, b=os.clock(), d=dur or 3}
end

function UI.Window(opts)
    opts = opts or {}
    local id = opts.Index or "EMO"
    local T = opts.Theme or UI.Theme()
    local tkey = opts.ToggleKey or "[INSERT]"
    local ww = opts.Width or 620
    local wh = opts.Height or 480
    local minW = opts.MinWidth or 400
    local minH = opts.MinHeight or 300
    local maxW = opts.MaxWidth or 1200
    local maxH = opts.MaxHeight or 900

    if not _G.EMO_ST[id] then
        local s = dx9.size()
        _G.EMO_ST[id] = {
            x=floor(s.width/2-ww/2), y=floor(s.height/2-wh/2),
            w=ww, h=wh,
            vis=true, dr=false, dox=0, doy=0,
            rsz=false, rox=0, roy=0,
            tab=nil, drop=nil, cpick=nil, kbind=nil,
            vals={}, kw=false,
        }
    end

    local st = _G.EMO_ST[id]
    local cats = {}
    local tabs = {}
    local ti = 0

    local W = {id=id, T=T, st=st}

    function W:Cat(name, color)
        local c = {name=name, tabs={}, color=color}
        cats[#cats+1] = c
        local O = {}
        function O:Tab(tname)
            ti = ti + 1
            local t = {name=tname, cards={}, idx=ti}
            c.tabs[#c.tabs+1] = t
            tabs[ti] = t
            if not st.tab then st.tab = ti end
            local TB = {}
            function TB:Card(cname, side)
                local card = {name=cname, side=side or "left", elems={}, collapsed=false}
                t.cards[#t.cards+1] = card
                local CD = {}
                function CD:Toggle(text,key,def)
                    if st.vals[key]==nil then st.vals[key]=def or false end
                    card.elems[#card.elems+1]={t="tog",text=text,key=key}
                end
                function CD:Slider(text,key,def,lo,hi,rnd)
                    if st.vals[key]==nil then st.vals[key]=def or lo end
                    card.elems[#card.elems+1]={t="sld",text=text,key=key,lo=lo,hi=hi,rnd=rnd or 0}
                end
                function CD:Dropdown(text,key,values,def)
                    if st.vals[key]==nil then st.vals[key]=def or 1 end
                    card.elems[#card.elems+1]={t="drp",text=text,key=key,vals=values}
                end
                function CD:Checkbox(text,key,def)
                    if st.vals[key]==nil then st.vals[key]=def or false end
                    card.elems[#card.elems+1]={t="chk",text=text,key=key}
                end
                function CD:ColorPick(text,key,def)
                    if st.vals[key]==nil then st.vals[key]=def or {255,255,255} end
                    card.elems[#card.elems+1]={t="col",text=text,key=key}
                end
                function CD:Keybind(text,key,def)
                    if st.vals[key]==nil then st.vals[key]=def or "[NONE]" end
                    card.elems[#card.elems+1]={t="kb",text=text,key=key}
                end
                function CD:Label(text)
                    card.elems[#card.elems+1]={t="lbl",text=text}
                end
                function CD:Sep()
                    card.elems[#card.elems+1]={t="sep"}
                end
                function CD:Badge(text,bg,fg)
                    card.elems[#card.elems+1]={t="bdg",text=text,bg=bg,fg=fg}
                end
                function CD:Progress(text,key,def)
                    if st.vals[key]==nil then st.vals[key]=def or 0 end
                    card.elems[#card.elems+1]={t="prg",text=text,key=key}
                end
                function CD:Custom(drawFn, height)
                    card.elems[#card.elems+1]={t="cst",fn=drawFn,h=height or 20}
                end
                return CD
            end
            return TB
        end
        return O
    end

    function W:Val(key) return st.vals[key] end
    function W:Set(key,val) st.vals[key]=val end
    function W:Vis() return st.vis end

    function W:Draw()
        local keys = dx9.GetKeys()
        local activeKey = (opts.ToggleKeyBind and st.vals[opts.ToggleKeyBind]) or tkey
        if activeKey == "[NONE]" then activeKey = tkey end
        local kf = false
        for _,k in ipairs(keys) do if k==activeKey then kf=true; break end end
        if kf and not st.kw then st.vis = not st.vis end
        st.kw = kf

        self:_notifs()
        if not st.vis then return end

        local mx = dx9.GetMouse()
        local hd = dx9.isLeftClickHeld()
        if not st.hld then st.hld = {} end
        if not st.w then st.w = ww end
        if not st.h then st.h = wh end
        local ww2 = st.w
        local wh2 = st.h
        local wx,wy = st.x, st.y
        local sw = T.sideW
        local pad = T.pad
        local rzS = 12

        if ht(mx.x,mx.y,wx+ww2-rzS,wy+wh2-rzS,rzS,rzS) and not st.dr and not st.drop and not st.cpick and not st.kbind then
            if hd then
                if not st.rsz then st.rsz=true; st.rox=mx.x-(wx+ww2); st.roy=mx.y-(wy+wh2) end
            else
                st.rsz=false
            end
        elseif not hd then
            st.rsz=false
        end

        if st.rsz then
            local nw = mx.x - wx - st.rox
            local nh = mx.y - wy - st.roy
            st.w = cl(nw, minW, maxW)
            st.h = cl(nh, minH, maxH)
            ww2 = st.w; wh2 = st.h
        end

        if ht(mx.x,mx.y,wx,wy,ww2,24) and not st.rsz and not st.drop and not st.cpick and not st.kbind then
            if hd then
                st.hld._drag = true
                if not st.dr then st.dr=true; st.dox=mx.x-wx; st.doy=mx.y-wy end
            else
                st.hld._drag = false
            end
        else
            st.hld._drag = false
        end
        if not hd then st.dr=false end
        if st.dr then st.x=mx.x-st.dox; st.y=mx.y-st.doy; wx=st.x; wy=st.y end

        if T.shadowOff > 0 then
            D.shadow(wx,wy,wx+ww2,wy+wh2,T.shadowOff,T.shadowCol)
        end

        D.box(wx,wy,wx+ww2,wy+wh2,T.bg)

        if T.drawSidebar then
            T.drawSidebar(D,wx,wy,sw,wh2,T)
        else
            D.box(wx,wy,wx+sw,wy+wh2,T.sidebar)
        end
        D.line(wx+sw,wy,wx+sw,wy+wh2,T.border)

        if T.drawBorder then
            T.drawBorder(D,wx,wy,ww2,wh2,T)
        else
            if T.borderW > 1 then
                D.thickBox(wx,wy,wx+ww2,wy+wh2,T.border,T.borderW)
            else
                D.outline(wx,wy,wx+ww2,wy+wh2,T.border)
            end
        end

        if T.drawLogo then
            T.drawLogo(D,wx+4,wy+4,sw-8,30,T)
        else
            if T.drawHeader then
                T.drawHeader(D,wx,wy,sw,T)
            else
                D.text(wx+12,wy+7,T.accent,T.title)
            end
        end

        local sy = wy + 32
        for ci=1,#cats do
            local cat = cats[ci]
            local catCol = cat.color or T.catText
            D.text(wx+10,sy,catCol,cat.name)
            sy = sy + 17
            for _,tab in ipairs(cat.tabs) do
                local isA = st.tab == tab.idx
                local isH = ht(mx.x,mx.y,wx,sy,sw,T.tabH)
                if isH and not isA then D.box(wx,sy,wx+sw,sy+T.tabH,T.hover) end
                if isA then D.box(wx,sy,wx+3,sy+T.tabH,cat.color or T.tabInd) end
                D.text(wx+16,sy+4,isA and T.text or T.textDim,tab.name)
                if isH and not st.drop and not st.cpick and not st.kbind then
                    if hd then st.hld["_tab_"..tab.idx] = true
                    elseif st.hld["_tab_"..tab.idx] then st.tab=tab.idx; st.drop=nil; st.hld["_tab_"..tab.idx]=false end
                else st.hld["_tab_"..tab.idx]=false end
                sy = sy + T.tabGap
            end
            sy = sy + T.catGap
        end

        if T.drawFooter then
            T.drawFooter(D,wx,wy,ww2,wh2,T)
        else
            D.text(wx+8,wy+wh2-15,T.footerCol,T.footerTxt)
        end

        if T.drawDecor then T.drawDecor(D,wx,wy,ww2,wh2,T) end

        local rx2 = wx+ww2
        local ry2 = wy+wh2
        D.line(rx2-3, ry2-10, rx2-3, ry2-3, T.border)
        D.line(rx2-10, ry2-3, rx2-3, ry2-3, T.border)
        D.line(rx2-6, ry2-10, rx2-6, ry2-6, T.accentDim)
        D.line(rx2-10, ry2-6, rx2-6, ry2-6, T.accentDim)

        local atab = tabs[st.tab]
        if not atab then return end

        local activeCatCol = T.accent
        for _,cat in ipairs(cats) do
            for _,tab in ipairs(cat.tabs) do
                if tab.idx == st.tab then activeCatCol = cat.color or T.accent end
            end
        end

        local cx = wx+sw+pad
        local cy = wy+pad
        local cw = ww2-sw-pad*2
        local cols = T.columns
        local colW = floor(cw/cols) - floor(pad*(cols-1)/cols)

        local tw2 = D.textW(atab.name)
        D.text(cx+floor(cw/2)-floor(tw2/2),cy,T.textDim,atab.name)
        cy = cy + 22

        local colY = {}
        for i=1,cols do colY[i] = cy end

        for _,card in ipairs(atab.cards) do
            local colIdx = 1
            if card.side == "right" then colIdx = 2
            elseif card.side == "col3" then colIdx = 3
            end
            colIdx = min(colIdx, cols)

            local cardX = cx + (colIdx-1) * (colW + pad)
            local cardY = colY[colIdx]

            local eh = T.cardPad
            for _,e in ipairs(card.elems) do
                if e.t=="tog" or e.t=="chk" or e.t=="col" or e.t=="kb" or e.t=="bdg" then eh=eh+T.elemH
                elseif e.t=="sld" then eh=eh+T.sldH
                elseif e.t=="drp" then eh=eh+T.elemH+4
                elseif e.t=="lbl" then eh=eh+16
                elseif e.t=="sep" then eh=eh+7
                elseif e.t=="prg" then eh=eh+T.elemH
                elseif e.t=="cst" then eh=eh+e.h
                end
            end

            local hH = T.headH
            local tH = hH + eh

            if T.shadowOff > 0 then
                D.shadow(cardX,cardY,cardX+colW,cardY+tH,floor(T.shadowOff*0.6),T.shadowCol)
            end

            if T.drawCardBg then
                T.drawCardBg(D,cardX,cardY,colW,tH,T)
            else
                D.box(cardX,cardY,cardX+colW,cardY+tH,T.card)
            end

            if T.cardBorderW > 1 then
                D.thickBox(cardX,cardY,cardX+colW,cardY+tH,T.border,T.cardBorderW)
            else
                D.outline(cardX,cardY,cardX+colW,cardY+tH,T.border)
            end

            if T.drawCardHead then
                T.drawCardHead(D,cardX,cardY,colW,hH,card.name,T,activeCatCol)
            else
                D.box(cardX,cardY,cardX+colW,cardY+hH,T.cardHead)
                D.line(cardX,cardY+hH,cardX+colW,cardY+hH,T.border)
                if T.headAccent then
                    D.box(cardX+1,cardY+hH-T.headAccentH,cardX+colW-1,cardY+hH,activeCatCol)
                end
                D.text(cardX+pad,cardY+5,T.text,card.name)
            end

            local ey = cardY + hH + floor(T.cardPad/2)

            for _,e in ipairs(card.elems) do
                if e.t=="tog" then
                    D.text(cardX+pad,ey+3,T.text,e.text)
                    local pw,ph = T.togW,T.togH
                    local px = cardX+colW-pw-pad
                    local py = ey+3
                    local v = st.vals[e.key]
                    if T.drawToggle then
                        T.drawToggle(D,px,py,pw,ph,v,T)
                    else
                        D.box(px,py,px+pw,py+ph,v and T.togOn or T.togOff)
                        local kx = v and (px+pw-ph) or px
                        D.box(kx+2,py+2,kx+ph-2,py+ph-2,T.togKnob)
                    end
                    if ht(mx.x,mx.y,px,py,pw,ph) and not st.drop and not st.cpick and not st.kbind then
                        if hd then st.hld[e.key] = true
                        elseif st.hld[e.key] then st.vals[e.key]=not v; st.hld[e.key]=false end
                    else st.hld[e.key]=false end
                    ey=ey+T.elemH

                elseif e.t=="chk" then
                    D.text(cardX+pad,ey+3,T.text,e.text)
                    local bs=T.chkS
                    local bx=cardX+colW-bs-pad
                    local by=ey+3
                    local v=st.vals[e.key]
                    if T.drawCheck then
                        T.drawCheck(D,bx,by,bs,v,T)
                    else
                        D.outline(bx,by,bx+bs,by+bs,T.chkBorder)
                        if v then D.box(bx+3,by+3,bx+bs-3,by+bs-3,T.chkOn) end
                    end
                    if ht(mx.x,mx.y,bx,by,bs,bs) and not st.drop and not st.cpick and not st.kbind then
                        if hd then st.hld[e.key] = true
                        elseif st.hld[e.key] then st.vals[e.key]=not v; st.hld[e.key]=false end
                    else st.hld[e.key]=false end
                    ey=ey+T.elemH

                elseif e.t=="sld" then
                    local v=st.vals[e.key]
                    local dv=e.rnd==0 and tostring(floor(v)) or tostring(floor(v*10^e.rnd+0.5)/10^e.rnd)
                    D.text(cardX+pad,ey+1,T.text,e.text)
                    D.text(cardX+colW-D.textW(dv)-pad,ey+1,T.textDim,dv)
                    ey=ey+15
                    local sx=cardX+pad
                    local sW=colW-pad*2
                    local sY=ey
                    local sH=5
                    local pct=(v-e.lo)/(e.hi-e.lo)
                    pct=cl(pct,0,1)
                    if T.drawSlider then
                        T.drawSlider(D,sx,sY,sW,sH,pct,T)
                    else
                        D.box(sx,sY,sx+sW,sY+sH,T.sliderBg)
                        D.box(sx,sY,sx+floor(sW*pct),sY+sH,T.sliderFill)
                        local tx=sx+floor(sW*pct)-3
                        D.box(tx,sY-2,tx+6,sY+sH+2,T.sliderThumb)
                    end
                    if hd and ht(mx.x,mx.y,sx-4,sY-6,sW+8,sH+12) and not st.drop and not st.cpick and not st.kbind then
                        local np=cl((mx.x-sx)/sW,0,1)
                        local nv=e.lo+np*(e.hi-e.lo)
                        if e.rnd==0 then nv=floor(nv+0.5)
                        else nv=floor(nv*10^e.rnd+0.5)/10^e.rnd end
                        st.vals[e.key]=nv
                    end
                    ey=ey+19

                elseif e.t=="drp" then
                    D.text(cardX+pad,ey+3,T.text,e.text)
                    local dw2=T.dropW
                    local ddx=cardX+colW-dw2-pad
                    local ddy=ey+1
                    local ddh=18
                    local v=st.vals[e.key]
                    local vt=e.vals[v] or "???"
                    D.box(ddx,ddy,ddx+dw2,ddy+ddh,T.dropBg)
                    D.outline(ddx,ddy,ddx+dw2,ddy+ddh,T.dropBorder)
                    local vtw=D.textW(vt)
                    D.text(ddx+floor((dw2-vtw)/2),ddy+3,T.textDim,vt)
                    local arr = st.drop==e.key and "^" or "v"
                    D.text(ddx+dw2-12,ddy+3,T.textMuted,arr)
                    if ht(mx.x,mx.y,ddx,ddy,dw2,ddh) and not st.cpick and not st.kbind then
                        if hd then st.hld["_drp_"..e.key] = true
                        elseif st.hld["_drp_"..e.key] then
                            if st.drop==e.key then st.drop=nil
                            else st.drop=e.key; st._drX=ddx; st._drY=ddy+ddh; st._drW=dw2; st._drE=e end
                            st.hld["_drp_"..e.key]=false
                        end
                    else st.hld["_drp_"..e.key]=false end
                    ey=ey+T.elemH+4

                elseif e.t=="col" then
                    D.text(cardX+pad,ey+3,T.text,e.text)
                    local v=st.vals[e.key]
                    local cs=T.chkS
                    local cpx=cardX+colW-cs-pad
                    local cpy=ey+3
                    D.box(cpx,cpy,cpx+cs,cpy+cs,v)
                    D.outline(cpx,cpy,cpx+cs,cpy+cs,T.chkBorder)
                    if ht(mx.x,mx.y,cpx,cpy,cs,cs) and not st.drop and not st.kbind then
                        if hd then st.hld["_cp_"..e.key] = true
                        elseif st.hld["_cp_"..e.key] then
                            if st.cpick==e.key then st.cpick=nil
                            else st.cpick=e.key; st._cpX=cpx-140; st._cpY=cpy+cs+2; st._cpK=e.key end
                            st.hld["_cp_"..e.key]=false
                        end
                    else st.hld["_cp_"..e.key]=false end
                    ey=ey+T.elemH

                elseif e.t=="kb" then
                    D.text(cardX+pad,ey+3,T.text,e.text)
                    local v=st.vals[e.key]
                    local disp=v or "[NONE]"
                    local isB=st.kbind==e.key
                    if isB then disp="..." end
                    local kbw=D.textW(disp)+10
                    local kbx=cardX+colW-kbw-pad
                    local kby=ey+2
                    local kbh=16
                    D.box(kbx,kby,kbx+kbw,kby+kbh,isB and T.accent or T.dropBg)
                    D.outline(kbx,kby,kbx+kbw,kby+kbh,T.dropBorder)
                    D.text(kbx+5,kby+2,isB and T.togKnob or T.textDim,disp)
                    if ht(mx.x,mx.y,kbx,kby,kbw,kbh) and not st.drop and not st.cpick then
                        if hd then st.hld["_kb_"..e.key] = true
                        elseif st.hld["_kb_"..e.key] then
                            if isB then st.kbind=nil
                            else st.kbind=e.key; st._kbWait=2 end
                            st.hld["_kb_"..e.key]=false
                        end
                    else st.hld["_kb_"..e.key]=false end
                    if isB then
                        if st._kbWait and st._kbWait > 0 then
                            st._kbWait = st._kbWait - 1
                        else
                            local ignore = {["[MENU]"]=1,["[LMENU]"]=1,["[RMENU]"]=1,["[CONTROL]"]=1,["[LCONTROL]"]=1,["[RCONTROL]"]=1,["[SHIFT]"]=1,["[LSHIFT]"]=1,["[RSHIFT]"]=1,["[LBUTTON]"]=1,["[RBUTTON]"]=1,["[MBUTTON]"]=1}
                            for _,k in ipairs(keys) do
                                if not ignore[k] then
                                    if k=="[ESCAPE]" then st.vals[e.key]="[NONE]"
                                    else st.vals[e.key]=k end
                                    st.kbind=nil; break
                                end
                            end
                        end
                    end
                    ey=ey+T.elemH

                elseif e.t=="lbl" then
                    D.text(cardX+pad,ey+1,T.textMuted,e.text)
                    ey=ey+16

                elseif e.t=="sep" then
                    D.line(cardX+pad,ey+3,cardX+colW-pad,ey+3,T.border)
                    ey=ey+7

                elseif e.t=="bdg" then
                    D.badge(cardX+pad,ey+3,e.text,e.bg or T.accent,e.fg or T.text)
                    ey=ey+T.elemH

                elseif e.t=="prg" then
                    D.text(cardX+pad,ey+1,T.text,e.text)
                    ey=ey+13
                    local v=cl(st.vals[e.key],0,1)
                    D.progressBar(cardX+pad,ey,colW-pad*2,5,v,T.sliderBg,T.sliderFill,T.border)
                    ey=ey+T.elemH-13

                elseif e.t=="cst" then
                    e.fn(D,cardX+pad,ey,colW-pad*2,e.h,T,st,mx)
                    ey=ey+e.h
                end
            end

            colY[colIdx] = colY[colIdx] + tH + T.cardPad
        end

        if st.drop and st._drE then
            local de=st._drE
            local ddx2=st._drX; local ddy2=st._drY; local ddw2=st._drW
            local itemH=20
            local ddh2=#de.vals*itemH+4
            D.box(ddx2,ddy2,ddx2+ddw2,ddy2+ddh2,T.dropBg)
            D.outline(ddx2,ddy2,ddx2+ddw2,ddy2+ddh2,T.dropBorder)
            for vi=1,#de.vals do
                local vy=ddy2+2+(vi-1)*itemH
                local isH=ht(mx.x,mx.y,ddx2,vy,ddw2,itemH)
                if isH then D.box(ddx2+1,vy,ddx2+ddw2-1,vy+itemH,T.hover) end
                local isSel=st.vals[de.key]==vi
                D.text(ddx2+6,vy+3,isSel and T.accent or T.text,de.vals[vi])
                if isH then
                    if hd then st.hld["_dri_"..vi] = true
                    elseif st.hld["_dri_"..vi] then st.vals[de.key]=vi; st.drop=nil; st.hld["_dri_"..vi]=false end
                else st.hld["_dri_"..vi]=false end
            end
            if not ht(mx.x,mx.y,ddx2,ddy2,ddw2,ddh2) then
                if hd then st.hld._dropdismiss = true
                elseif st.hld._dropdismiss then st.drop=nil; st.hld._dropdismiss=false end
            else st.hld._dropdismiss=false end
        end

        if st.cpick and st._cpK then
            local cpx2=st._cpX; local cpy2=st._cpY
            local cpw=150; local cph=78
            local v=st.vals[st._cpK]
            D.box(cpx2,cpy2,cpx2+cpw,cpy2+cph,T.colorBg)
            D.outline(cpx2,cpy2,cpx2+cpw,cpy2+cph,T.dropBorder)
            local lbls={"R","G","B"}
            for ci=1,3 do
                local sy2=cpy2+6+(ci-1)*24
                local sx2=cpx2+18; local sW2=cpw-30; local sH2=5
                local chC={0,0,0}; chC[ci]=200
                D.text(cpx2+4,sy2-1,chC,lbls[ci])
                local p2=v[ci]/255
                D.box(sx2,sy2+4,sx2+sW2,sy2+4+sH2,T.sliderBg)
                D.box(sx2,sy2+4,sx2+floor(sW2*p2),sy2+4+sH2,chC)
                local tx2=sx2+floor(sW2*p2)-3
                D.box(tx2,sy2+2,tx2+6,sy2+4+sH2+2,T.sliderThumb)
                if hd and ht(mx.x,mx.y,sx2-4,sy2,sW2+8,16) then
                    v[ci]=floor(cl((mx.x-sx2)/sW2,0,1)*255+0.5)
                    st.vals[st._cpK]=v
                end
            end
            local prev=cpy2+cph-18
            D.box(cpx2+4,prev,cpx2+cpw-4,prev+14,v)
            D.outline(cpx2+4,prev,cpx2+cpw-4,prev+14,T.chkBorder)
            if not ht(mx.x,mx.y,cpx2,cpy2,cpw,cph) then
                if hd then st.hld._cpdismiss = true
                elseif st.hld._cpdismiss then st.cpick=nil; st.hld._cpdismiss=false end
            else st.hld._cpdismiss=false end
        end
    end

    function W:_notifs()
        local s=dx9.size()
        local now=os.clock()
        local alive={}
        for _,n in ipairs(_G.EMO_NF) do
            if now-n.b < n.d then alive[#alive+1]=n end
        end
        _G.EMO_NF=alive
        local ny=40
        for i=#alive,1,-1 do
            local n=alive[i]
            local age=now-n.b
            local a=1
            if age > n.d-0.5 then a=(n.d-age)/0.5 end
            if age < 0.3 then a=age/0.3 end
            local tw2=D.textW(n.t)+20
            local nx=s.width-tw2-20
            local nh=24
            local bgC={floor(T.notifBg[1]*a),floor(T.notifBg[2]*a),floor(T.notifBg[3]*a)}
            local brC={floor(T.notifBrd[1]*a),floor(T.notifBrd[2]*a),floor(T.notifBrd[3]*a)}
            local txC={floor(T.text[1]*a),floor(T.text[2]*a),floor(T.text[3]*a)}
            D.box(nx,ny,nx+tw2,ny+nh,bgC)
            D.outline(nx,ny,nx+tw2,ny+nh,brC)
            D.box(nx,ny,nx+3,ny+nh,brC)
            D.text(nx+10,ny+5,txC,n.t)
            ny=ny+nh+4
        end
    end

    return W
end

return UI
