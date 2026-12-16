#!/usr/bin/env python3
"""KURENAI fastfetch: builds the config variants and a drawn mockup page from ONE description, so the picture follows the config.
   python3 -I gen.py OUTDIR [mock LOGO.txt]      -> OUTDIR/look-<id>.jsonc  (+ OUTDIR/mock.html)
   python3 -I gen.py OUTDIR final ID             -> OUTDIR/config.jsonc     (the shipped look, with a header comment)"""
import json, os, re, sys, html

V=(240,68,54); D=(184,40,30); BONE=(244,232,190); IV=(216,207,179); MU=(168,163,147); DIM=(98,94,86); INK=(122,118,106)
TEAL=(112,166,160); ROSE=(201,141,181); AMB=(240,163,51); BG=(26,26,25)
def S(c): return "38;2;%d;%d;%d" % c          # foreground SGR
def B(c): return "48;2;%d;%d;%d" % c          # background SGR
def sp(code=""): return "{#%s}" % code        # fastfetch colour span; "{#}" resets (verified in src/common/impl/format.c)

# type, nerd-font codepoint, label, group, mock values (a real P53 run; rows fastfetch hides, like DE here, have none)
M=[("title",0xf015,"","a",["Morphious@archlinux"]),
("os",0xf17c,"OS","a",["Arch Linux x86_64"]),("kernel",0xf013,"Kernel","a",["Linux 7.3.8-arch1-1"]),
("packages",0xf03d6,"Packages","a",["1042 (pacman)"]),("shell",0xf489,"Shell","a",["zsh 5.9.2"]),
("uptime",0xe641,"Uptime","a",["32 mins"]),("datetime",0xeab0,"Date","a",["2026-12-14 20:42:26"]),
("wm",0xf488,"WM","b",["Hyprland 0.57.2 (Wayland)"]),("de",0xe23c,"DE","b",[]),("wmtheme",0xf04f8,"WM Theme","b",[]),
("theme",0xf027c,"Theme","b",["Fusion [Qt], adw-gtk3-dark [GTK2/3/4]"]),("icons",0xefa8,"Icons","b",["elementary [GTK2/3/4]"]),
("font",0xe659,"Fonts","b",["Sans Serif (9pt) [Qt], JetBrainsMonoNL Nerd Font (10pt) [GTK2/3/4]"]),
("cursor",0xf01bf,"Cursor","b",["Kurenai (24px)"]),("terminal",0xe795,"Terminal","b",["kitty 0.51.1"]),
("terminalfont",0xf031,"Term Font","b",["JetBrainsMonoNFM-Regular (11pt)"]),
("host",0xf0322,"Host","c",["20QQS1H90D (ThinkPad P53)"]),("cpu",0xf4bc,"CPU","c",["Intel(R) Core(TM) i7-9850H (12) @ 4.60 GHz"]),
("gpu",0xf0fb2,"GPU","c",["NVIDIA Quadro T2000 [Discrete]","Intel UHD Graphics 630 @ 1.15 GHz [Integrated]"]),
("memory",0xefc5,"Memory","c",["3.55 GiB / 15.22 GiB (23%)"]),("swap",0xf04e1,"Swap","c",["0 B / 10.00 GiB (0%)"]),
("display",0xf0379,"Display","c",['1920x1080 in 15", 60 Hz [Built-in]']),("battery",0xf242,"Battery","c",["97% [AC Connected, Charging]"]),
("poweradapter",0xf06a5,"Power","c",[]),("disk",0xf0a0,"Disk","c",["/  35.15 GiB / 100.00 GiB - btrfs","/home  190.86 GiB / 350.48 GiB - btrfs"]),
("localip",0xf0a5f,"Local IP","d",["192.168.1.10/24"])]
EXTRA={"packages":{"disabled":["apk"]},
       "disk":{"hideFolders":"/efi:/boot:/boot/*","format":"{mountpoint}  {size-used} / {size-total} - {filesystem}"}}
GROUPS={"a":"SYSTEM","b":"DESKTOP","c":"HARDWARE","d":"NETWORK"}
KANJI={"a":"環境","b":"画面","c":"機械","d":"回線"}
MAXLAB=9

def pad(s,n): return s+" "*(n-len(s))
def vis(s): return len(re.sub(r"\{#[^}]*\}","",s))

# ---------------------------------------------------------------------------------------------------------------------------
# a look = how a key is drawn + what is printed around the groups.  gc = colour per group.
def look_shoji():     # open frames with the section name in the top edge (shoji screens)
    gc={"a":V,"b":TEAL,"c":AMB,"d":ROSE}
    def key(g,ic,lab): return sp(S(gc[g]))+"│ "+chr(ic)+" "+sp("1;"+S(IV))+lab
    def head(g): return [sp(S(gc[g]))+"╭─ "+sp("1;"+S(gc[g]))+GROUPS[g]+" "+sp(S(DIM))+KANJI[g]+" "+sp(S(gc[g]))+"─"*18]
    def foot(g): return [sp(S(gc[g]))+"╰─"]
    return dict(name="Shoji",blurb="Open frames with the section name in the top edge, a coloured rule down the side, bone values.",
      gc=gc,key=key,head=head,foot=foot,gap=True,val=BONE,sep=MU,sepstr=" ",kw=MAXLAB+7,title=(V,MU,TEAL),bold=False,
      logo=(V,BONE,TEAL,D),colors="block",tail=None)
def look_pills():     # rounded pill tags per section, then plain rows with an arrow
    gc={"a":V,"b":TEAL,"c":AMB,"d":ROSE}
    def key(g,ic,lab): return "  "+sp(S(gc[g]))+chr(ic)+" "+sp("1;"+S(IV))+lab.upper()
    def head(g): return [sp(S(gc[g]))+chr(0xe0b6)+sp(B(gc[g])+";1;"+S(BG))+" "+GROUPS[g]+" "+sp()+sp(S(gc[g]))+chr(0xe0b4)]
    return dict(name="Pills",blurb="Rounded pill tag for every section, upper-case keys, an arrow into the value.",
      gc=gc,key=key,head=head,foot=lambda g:[],gap=True,val=BONE,sep=MU,sepstr=" ↳",kw=MAXLAB+9,title=(V,MU,AMB),bold=False,
      logo=(V,BONE,AMB,D),colors="circle",tail=None)
def look_ledger():    # one rounded box holds all the keys; values sit to its right (like a table of contents)
    gc={"a":V,"b":TEAL,"c":AMB,"d":ROSE}
    inner=MAXLAB+4
    def key(g,ic,lab): return sp(S(MU))+"│ "+sp(S(gc[g]))+chr(ic)+" "+sp("1;"+S(IV))+pad(lab,MAXLAB)+sp(S(MU))+" │"
    def head(g):
        if g=="a": return [sp(S(MU))+"╭"+"─"*inner+"╮"]
        return [sp(S(MU))+"├"+"─"*inner+"┤"]
    def foot(g): return [sp(S(MU))+"╰"+"─"*inner+"╯"] if g=="d" else []
    return dict(name="Ledger",blurb="One rounded box holds every key, group lines inside it, values to its right.",
      gc=gc,key=key,head=head,foot=foot,gap=False,val=BONE,sep=MU,sepstr=" ",kw=inner+5,title=(V,MU,BONE),bold=False,
      logo=(IV,BONE,V,MU),colors="block",tail=None)
def look_sumi():      # ink: one thin rule, quiet keys, a single vermilion accent
    gc={"a":MU,"b":MU,"c":MU,"d":MU}
    def key(g,ic,lab): return sp(S(V))+"▎"+sp(S(MU))+" "+chr(ic)+" "+sp(S(MU))+lab.lower()
    return dict(name="Sumi",blurb="Ink and paper: a single vermilion rule, quiet lower-case keys, bone values, round colour dots.",
      gc=gc,key=key,head=lambda g:[],foot=lambda g:[],gap=True,val=BONE,sep=MU,sepstr=" ",kw=MAXLAB+6,title=(V,DIM,BONE),bold=False,
      logo=(INK,BONE,V,DIM),colors="circle",tail=None)
def look_kasane():    # one box per section, coloured like the section, the section name as a rounded pill on its top edge
    import unicodedata
    gc={"a":V,"b":TEAL,"c":AMB,"d":ROSE}
    def w(t): return sum(2 if unicodedata.east_asian_width(ch) in "WF" else 1 for ch in t)
    pill={g:"%s %s"%(GROUPS[g],KANJI[g]) for g in GROUPS}      # no padding inside the pill, thin (not bold) text
    W=3+max(w(t) for t in pill.values())+2                   # "╭─" + cap + text + cap + "╮"
    inner=W-2
    def key(g,ic,lab): return sp(S(gc[g]))+"│ "+chr(ic)+" "+sp("1;"+S(IV))+pad(lab,inner-3)+sp(S(gc[g]))+"│"
    def head(g):
        c=gc[g]; body=pill[g]; n=w(body)+2
        return [sp(S(c))+"╭─"+sp(S(c))+chr(0xe0b6)+sp(B(c)+";"+S(BG))+body+sp()+sp(S(c))+chr(0xe0b4)+"─"*(W-3-n)+"╮"]
    def foot(g): return [sp(S(gc[g]))+"╰"+"─"*(W-2)+"╯"]
    return dict(name="Kasane",blurb="One box per section in its own colour, the section name (with its kanji) as a rounded pill set into the top edge.",
      gc=gc,key=key,head=head,foot=foot,gap=True,val=BONE,sep=MU,sepstr=" ",kw=W+2,title=(V,MU,TEAL),bold=False,
      logo=(V,BONE,TEAL,D),colors="circle",tail=None)
LOOKS={"E":look_kasane,"A":look_shoji,"B":look_pills,"C":look_ledger,"D":look_sumi}

# ---------------------------------------------------------------------------------------------------------------------------
def plan(L):
    """ordered list of items: ('custom',fmt) | ('break',) | ('mod',m,keystr) | ('colors',)  -- the single source for config and mockup"""
    items=[]; prev=None
    for i,m in enumerate(M):
        t,ic,lab,g,vals=m
        if t=="title": items.append(("mod",m,"")); items.append(("break",)); prev="a"; 
        if t=="title": 
            for h in L["head"]("a"): items.append(("custom",h))
            continue
        if g!=prev:
            for f in L["foot"](prev): items.append(("custom",f))
            if L["gap"] and prev is not None: items.append(("break",))
            for h in L["head"](g): items.append(("custom",h))
            prev=g
        items.append(("mod",m,L["key"](g,ic,lab)))
    for f in L["foot"](prev): items.append(("custom",f))
    items.append(("break",)); items.append(("colors",))
    return items

def display_block(L):
    return {"separator":L["sepstr"],"color":{"keys":S(MU),"title":"1;"+S(BONE),"output":S(L["val"]),"separator":S(L["sep"])},
      "brightColor":False,"duration":{"abbreviation":False,"spaceBeforeUnit":"default"},
      "size":{"maxPrefix":"YB","binaryPrefix":"iec","ndigits":2,"spaceBeforeUnit":"default"},
      "temp":{"unit":"D","ndigits":1,"color":{"green":S(TEAL),"yellow":S(AMB),"red":S(V)},"spaceBeforeUnit":"default"},
      "percent":{"type":["num","num-color"],"ndigits":0,"color":{"green":S(TEAL),"yellow":S(AMB),"red":S(V)},"spaceBeforeUnit":"default","width":0},
      "bar":{"char":{"elapsed":"■","total":"-"},"border":{"left":"[ ","right":" ]","leftElapsed":"","rightElapsed":""},
             "color":{"elapsed":"auto","total":S(DIM),"border":S(MU)},"width":10},
      "key":{"width":L["kw"],"type":"string","paddingLeft":0,"language":"en"}}

def config(k):
    L=LOOKS[k](); mods=[]
    for it in plan(L):
        if it[0]=="break": mods.append("break")
        elif it[0]=="custom": mods.append({"type":"custom","format":it[1]})
        elif it[0]=="colors": mods.append({"type":"colors","symbol":L["colors"],"paddingLeft":L["kw"]-1 if False else 0,"key":" "})
        else:
            _,m,ks=it; t=m[0]
            if t=="title": mods.append({"type":"title","color":{"user":S(L["title"][0]),"at":S(L["title"][1]),"host":S(L["title"][2])}}); continue
            d={"type":t,"key":ks}; d.update(EXTRA.get(t,{})); mods.append(d)
    return {"$schema":"https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
      "logo":{"type":"file","source":"~/.config/fastfetch/kurenai-logo.txt",
              "color":{str(i+1):S(c) for i,c in enumerate(L["logo"])},"padding":{"top":0,"right":3}},
      "display":display_block(L),"modules":mods}

# ---------------------------------------------------------------------------------------------------------------------------
def spans(fmt,default):
    """{#codes} format string -> [(text, css)]"""
    out=[]; cur=default
    for part in re.split(r"(\{#[^}]*\})",fmt):
        m=re.fullmatch(r"\{#([^}]*)\}",part)
        if m:
            cur=css(m.group(1)) if m.group(1) else default
        elif part: out.append((part,cur))
    return out
def css(codes):
    st=[]; p=codes.split(";"); i=0
    while i<len(p):
        if p[i]=="1": st.append("font-weight:700")
        elif p[i] in("38","48") and i+4<len(p) and p[i+1]=="2":
            st.append(("color" if p[i]=="38" else "background")+":rgb(%s,%s,%s)"%tuple(p[i+2:i+5])); i+=4
        i+=1
    return ";".join(st)
def rgb(t): return "rgb(%d,%d,%d)"%t
def span(t,c):
    e=html.escape(t)
    e=re.sub("([\u3000-\u9fff])",r'<span style="display:inline-block;width:2ch;text-align:center">\1</span>',e)   # CJK = 2 cells
    return '<span style="%s">%s</span>'%(c,e)

def mock(logo_lines,outpath,ids=None):
    cards=[]
    for k in (ids or LOOKS):
        L=LOOKS[k](); rows=[]
        defk="color:"+rgb(MU)
        for it in plan(L):
            if it[0]=="break": rows.append("")
            elif it[0]=="custom": rows.append("".join(span(t,c) for t,c in spans(it[1],defk)))
            elif it[0]=="colors":
                sym="●" if L["colors"]=="circle" else "███"
                cols=[(36,36,36),V,TEAL,AMB,(138,166,200),ROSE,TEAL,IV]; br=[DIM,(255,107,92),(159,208,200),(255,195,106),(168,196,230),(224,168,207),(159,208,200),BONE]
                for r in (cols,br):
                    rows.append("".join('<span style="color:%s">%s</span>'%(rgb(c),sym+(" " if L["colors"]=="circle" else "")) for c in r))
            else:
                _,m,ks=it; t,ic,lab,g,vals=m
                if t=="title":
                    u,a,h=L["title"]; rows.append(span("Morphious","color:"+rgb(u)+";font-weight:700")+span("@","color:"+rgb(a))+span("archlinux","color:"+rgb(h)+";font-weight:700")); continue
                for j,v in enumerate(vals):
                    ksp=spans(ks,defk) if j==0 else spans(re.sub(r"\{#[^}]*\}","",ks) and ks,defk)
                    ktxt=ks if True else ""
                    parts=spans(ktxt,defk); n=sum(len(x[0]) for x in parts)
                    # PUA icon cannot be drawn without a Nerd Font here: show a diamond
                    html_k="".join(span(tx,c) for tx,c in parts)
                    sepw=L["sepstr"]; padn=max(0,L["kw"]-1-n-len(sepw))
                    rows.append(html_k+span(sepw+" "*padn,"color:"+rgb(L["sep"]))+span(v,"color:"+rgb(L["val"])))
        pal={str(i+1):rgb(c) for i,c in enumerate(L["logo"])}
        cards.append('<div class=card><h2>Option %s · %s</h2><p>%s</p><div class=term><canvas id="cv%s" data-pal=\'%s\'></canvas><pre>%s</pre></div></div>'%(k,L["name"],L["blurb"],k,json.dumps(pal),"\n".join(rows)))
    js="const LOGO=%s;const BIT=[[1,8],[2,16],[4,32],[64,128]];"%json.dumps(logo_lines)+"""
document.querySelectorAll('canvas').forEach(cv=>{const P=JSON.parse(cv.dataset.pal),cw=10,ch=20;
const W=Math.max(...LOGO.map(l=>l.replace(/\\$\\d/g,'').length));cv.width=W*cw;cv.height=LOGO.length*ch;const x=cv.getContext('2d');
LOGO.forEach((l,r)=>{let col=0,cur=null;for(let i=0;i<l.length;i++){if(l[i]=='$'&&/\\d/.test(l[i+1]||'')){cur=P[l[i+1]];i++;continue}
const b=l.charCodeAt(i)-0x2800;if(b<0){col++;continue}x.fillStyle=cur||'#ccc';for(let dr=0;dr<4;dr++)for(let dc=0;dc<2;dc++)if(b&BIT[dr][dc]){x.beginPath();x.arc(col*cw+dc*cw/2+cw/4,r*ch+dr*ch/4+ch/8,1.7,0,7);x.fill()}col++}})});"""
    page="""<!doctype html><meta charset=utf8><style>body{background:#0d0d0c;margin:0;padding:20px;font-family:sans-serif;color:#ccc;width:1280px}
.card{margin-bottom:30px}h2{margin:0;color:#F4E8BE;font-size:20px}p{margin:2px 0 8px;color:#A8A393;font-size:14px}
.term{background:#1A1A19;border-radius:10px;padding:14px 18px;display:flex;gap:20px;align-items:flex-start}
@font-face{font-family:JBM;src:url(fonts/JetBrainsMonoNLNerdFontMono-Regular.ttf);font-weight:400}@font-face{font-family:JBM;src:url(fonts/JetBrainsMonoNLNerdFontMono-Bold.ttf);font-weight:700}\npre{margin:0;font:16.667px/20px JBM,'DejaVu Sans Mono',monospace;color:#D8CFB3;white-space:pre}canvas{display:block}</style>"""+"".join(cards)+"<script>"+js+"</script>"
    open(outpath,"w").write(page)

if __name__=="__main__":
    out=sys.argv[1]; os.makedirs(out,exist_ok=True)
    if len(sys.argv)>3 and sys.argv[2]=="final":
        k=sys.argv[3]; L=LOOKS[k]()
        hdr=("// KURENAI fastfetch config (look: %s). Install with fastfetch/kurenai-fastfetch (it saves your own config first).\n"
             "// Written by src/gen.py; plain JSON with comments, so editing it by hand is fine.\n"
             "// No public-IP row: that module makes a web request. To add it, append {\"type\": \"publicip\"} to \"modules\".\n")%L["name"]
        open(os.path.join(out,"config.jsonc"),"w").write(hdr+json.dumps(config(k),indent=2,ensure_ascii=False)+"\n"); sys.exit(0)
    for k in LOOKS: json.dump(config(k),open(os.path.join(out,"look-%s.jsonc"%k),"w"),indent=2,ensure_ascii=False)
    if len(sys.argv)>3 and sys.argv[2]=="mock":
        mock(open(sys.argv[3]).read().rstrip("\n").split("\n"),os.path.join(out,"mock.html"),list(sys.argv[4]) if len(sys.argv)>4 else None)
