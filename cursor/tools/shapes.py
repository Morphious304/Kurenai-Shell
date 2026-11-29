"""KURENAI "Sumi" cursor: every shape, drawn on a 32x32 grid as SVG. This file is the source of truth; make_cursor.py builds from it.

Style: charcoal ink, a thin bone edge so it reads on dark and light, vermilion only where it means something (a small hanko
seal on the pointer family, the spinner, the badges' plus / slash). Hotspots are in grid units (0..32).
"""
import math

V, C, B = "#F04436", "#242424", "#F4E8BE"       # vermilion, charcoal, bone
VT = "#FF6B5C"                                  # lighter vermilion for thin strokes (reads on charcoal); = accentText in the shell
# In the shell these four become the theme tokens accent / bg / text / accentText, so the cursor follows the wallpaper colours.
HALO = 2.8                                      # extra stroke width of the bone edge (1.4 px each side)

def svg(inner):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32">{inner}</svg>\n'

# ---- tiny drawing helpers: each element is drawn twice, first as the bone edge, then as the charcoal body ------------------
def path(d, mode, rot=""):
    t = f' transform="{rot}"' if rot else ""
    if mode == "halo": return f'<path{t} d="{d}" fill="{B}" stroke="{B}" stroke-width="{HALO}" stroke-linejoin="round"/>'
    return f'<path{t} d="{d}" fill="{C}"/>'

def line(x1, y1, x2, y2, w, mode, cap="round"):
    col, ww = (B, w + HALO) if mode == "halo" else (C, w)
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{col}" stroke-width="{ww}" stroke-linecap="{cap}"/>'

def circle(cx, cy, r, mode, w=None):
    if w is None:      # filled disc
        return f'<circle cx="{cx}" cy="{cy}" r="{r + (HALO / 2 if mode == "halo" else 0)}" fill="{B if mode == "halo" else C}"/>'
    col, ww = (B, w + HALO) if mode == "halo" else (C, w)
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{col}" stroke-width="{ww}"/>'

def rrect(x, y, w, h, r, mode):
    if mode == "halo":
        return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{B}" stroke="{B}" stroke-width="{HALO}" stroke-linejoin="round"/>'
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{C}"/>'

def arrow_family(inner):
    """The arrow + badge shapes are drawn a touch smaller about the hotspot (5, 2.6), so tail and badge stay inside the 32 grid."""
    return svg(f'<g transform="translate(5 2.6) scale(0.93) translate(-5 -2.6)">{inner}</g>')

def ink(fn):
    """fn(mode) -> svg elements; returns edge layer + body layer."""
    return fn("halo") + fn("body")

def seal(x, y, s=5.4):
    return f'<rect x="{x}" y="{y}" width="{s}" height="{s}" rx="1.1" fill="{V}" stroke="{C}" stroke-width="0.9"/>'

def arc_d(cx, cy, r, a0, span):
    a1 = a0 + span
    x0, y0 = cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0))
    x1, y1 = cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1))
    return f"M{x0:.2f} {y0:.2f} A{r} {r} 0 {1 if span > 180 else 0} 1 {x1:.2f} {y1:.2f}"

# ---- geometry -------------------------------------------------------------------------------------------------------------
ARROW = ("M5 2.6 C4.3 9 4 18 5 27.8 C7.4 25.8 9.4 24 10.8 22.4 C12.2 25.4 13.6 27.9 15.2 30.4 L18.6 28.9 "
         "C17.5 26.2 16.2 23.4 14.9 20.6 C18 20.5 20.2 20.5 22.4 20.6 Z")
HAND = ("M13.2 3.2 C11.9 3.2 11 4.2 11 5.5 V15.4 L9.3 13.9 C8.2 13 6.6 13.2 5.9 14.4 C5.3 15.4 5.6 16.5 6.4 17.3 "
        "L11.4 23.2 C12.5 24.7 14 26.2 16.2 26.2 H19.6 C23 26.2 25.4 23.8 25.4 20.4 V15.8 C25.4 14.6 24.5 13.8 23.4 13.8 "
        "C22.9 13.8 22.5 13.9 22.2 14.1 C21.9 13.2 21.1 12.6 20.2 12.6 C19.6 12.6 19.1 12.8 18.7 13.2 "
        "C18.4 12.3 17.6 11.7 16.7 11.7 C16.3 11.7 16 11.8 15.5 12 V5.5 C15.5 4.2 14.5 3.2 13.2 3.2 Z")
IBEAM = "M10.4 3 H21.6 V5.6 H17.3 V26.4 H21.6 V29 H10.4 V26.4 H14.7 V5.6 H10.4 Z"
DOUBLE = "M2.6 16 L10 9 V13.4 H22 V9 L29.4 16 L22 23 V18.6 H10 V23 Z"          # two-headed arrow, horizontal
DOUBLE_LONG = "M1.8 16 L9.6 8.4 V13.2 H22.4 V8.4 L30.2 16 L22.4 23.6 V18.8 H9.6 V23.6 Z"
FOUR = ("M16 2.2 L21.2 8 H18 V14 H24 V10.8 L29.8 16 L24 21.2 V18 H18 V24 H21.2 L16 29.8 L10.8 24 H14 V18 H8 V21.2 L2.2 16 "
        "L8 10.8 V14 H14 V8 H10.8 Z")

def badge(cx, cy, glyph, r=5.7):
    """small round badge for the arrow family: charcoal disc, bone edge, glyph on top"""
    return circle(cx, cy, r, "halo") + circle(cx, cy, r, "body") + glyph

def plus(cx, cy, s=2.7, w=1.7, col=VT):
    return f'<path d="M{cx - s} {cy} H{cx + s} M{cx} {cy - s} V{cy + s}" stroke="{col}" stroke-width="{w}" stroke-linecap="round" fill="none"/>'

# ---- shapes ---------------------------------------------------------------------------------------------------------------
def s_default():   return arrow_family(ink(lambda m: path(ARROW, m)) + seal(19.2, 24.2))
def s_help():      return arrow_family(ink(lambda m: path(ARROW, m)) + badge(24.6, 24.4,
                       f'<path d="M22.6 22.1 C22.6 20.1 26.7 20.1 26.7 22.5 C26.7 23.9 24.6 24.1 24.6 25.6" stroke="{B}" stroke-width="1.5" stroke-linecap="round" fill="none"/>'
                       f'<circle cx="24.6" cy="27.9" r="0.95" fill="{B}"/>', 6.3))
def s_pointer():   return svg(ink(lambda m: path(HAND, m)) + seal(19.6, 26.5, 4.6))
def s_copy():      return arrow_family(ink(lambda m: path(ARROW, m)) + badge(24.6, 24.6, plus(24.6, 24.6)))
def s_alias():     return arrow_family(ink(lambda m: path(ARROW, m)) + badge(24.6, 24.6,
                       f'<path d="M22.2 26.6 L26.8 22.4 M23.6 22.2 H27 V25.6" stroke="{VT}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" fill="none"/>'))
def s_nodrop():    return arrow_family(ink(lambda m: path(ARROW, m)) + badge(24.6, 24.6,
                       f'<circle cx="24.6" cy="24.6" r="3.3" fill="none" stroke="{VT}" stroke-width="1.5"/><path d="M22.3 26.9 L26.9 22.3" stroke="{VT}" stroke-width="1.5" stroke-linecap="round"/>'))
def s_text():      return svg(ink(lambda m: path(IBEAM, m)))
def s_vtext():     return svg(ink(lambda m: path(IBEAM, m, 'rotate(90 16 16)')))
def s_crosshair(): return svg(ink(lambda m: line(16, 3.4, 16, 12, 2.1, m, "butt") + line(16, 20, 16, 28.6, 2.1, m, "butt")
                                   + line(3.4, 16, 12, 16, 2.1, m, "butt") + line(20, 16, 28.6, 16, 2.1, m, "butt")) +
                              f'<circle cx="16" cy="16" r="1.7" fill="{V}"/>')
def s_move():      return svg(ink(lambda m: path(FOUR, m)))
def s_ew():        return svg(ink(lambda m: path(DOUBLE, m)))
def s_ns():        return svg(ink(lambda m: path(DOUBLE, m, 'rotate(90 16 16)')))
def s_nesw():      return svg(ink(lambda m: path(DOUBLE_LONG, m, 'rotate(-45 16 16)')))
def s_nwse():      return svg(ink(lambda m: path(DOUBLE_LONG, m, 'rotate(45 16 16)')))
def s_notallowed():return svg(circle(16, 16, 10, "halo", 3.4) + circle(16, 16, 10, "body", 3.4) +
                              f'<circle cx="16" cy="16" r="10" fill="none" stroke="{VT}" stroke-width="1.6"/>'
                              f'<path d="M9 23 L23 9" stroke="{VT}" stroke-width="1.8" stroke-linecap="round"/>')
def s_zoom(sign):
    glyph = f'<path d="M9.6 12.6 H15.6' + (' M12.6 9.6 V15.6' if sign == "+" else '') + f'" stroke="{VT}" stroke-width="1.7" stroke-linecap="round" fill="none"/>'
    return svg(ink(lambda m: circle(12.6, 12.6, 7.4, m, 3.0) + line(18.4, 18.4, 27, 27, 4.2, m)) + glyph)

def s_grab():
    def el(m):
        return "".join(line(x, y0, x, 15, 3.4, m) for x, y0 in ((11.4, 7.2), (15.2, 5), (19, 5.4), (22.8, 7.6))) + \
               rrect(8.6, 12.6, 17.2, 13.2, 4.8, m) + line(9.4, 20.5, 6, 15.6, 3.4, m)
    return svg(ink(el) + seal(19.6, 26.5, 4.6))
def s_grabbing():
    def el(m):
        return rrect(7.8, 11.4, 18, 14.6, 5.2, m) + "".join(circle(x, 12.6, 2.9, m) for x in (11.2, 15.4, 19.6, 23.4)) + line(9.6, 21.4, 14.8, 24.2, 3.2, m)
    return svg(ink(el) + seal(19.6, 26.5, 4.6))

# animated: the arc turns
N_FRAMES, DELAY = 10, 70
def s_wait(i):
    a = -90 + i * 360 / N_FRAMES
    return svg(circle(16, 16, 9.2, "halo", 3.6) + circle(16, 16, 9.2, "body", 3.6) +
               f'<path d="{arc_d(16, 16, 9.2, a, 250)}" fill="none" stroke="{V}" stroke-width="3.2" stroke-linecap="round"/>')
def s_progress(i):
    a = -90 + i * 360 / N_FRAMES
    return arrow_family(ink(lambda m: path(ARROW, m)) + badge(24.8, 24.8,
               f'<path d="{arc_d(24.8, 24.8, 3.3, a, 250)}" fill="none" stroke="{VT}" stroke-width="1.9" stroke-linecap="round"/>', 6.0))

# ---- the table: canonical (CSS / hyprcursor) name -> everything the builders need ----------------------------------------------
# xname    the real Xcursor file; xalias = other Xcursor names that point at it; hnames = more names the hyprcursor shape answers to.
# (Names come from Hyprland's own shape list and its legacy-name table, src/helpers/CursorShapes.hpp and managers/XCursorManager.cpp.)
SHAPES = {
 "default":     dict(svg=s_default,    hot=(5, 2.6),     xname="left_ptr",          xalias=["default", "arrow", "top_left_arrow", "context-menu"], hnames=["context-menu", "left_ptr", "arrow"]),
 "help":        dict(svg=s_help,       hot=(5, 2.6),     xname="question_arrow",    xalias=["help", "whats_this", "dnd-ask"],                      hnames=["dnd-ask", "question_arrow"]),
 "pointer":     dict(svg=s_pointer,    hot=(13.2, 3.2),  xname="hand2",             xalias=["pointer", "hand", "pointing_hand"],                   hnames=["hand2", "hand"]),
 "progress":    dict(svg=s_progress,   hot=(5, 2.6),     xname="left_ptr_watch",    xalias=["progress", "half-busy"],                              hnames=["left_ptr_watch"], frames=N_FRAMES),
 "wait":        dict(svg=s_wait,       hot=(16, 16),     xname="watch",             xalias=["wait", "clock"],                                      hnames=["watch"], frames=N_FRAMES),
 "text":        dict(svg=s_text,       hot=(16, 16),     xname="xterm",             xalias=["text", "ibeam"],                                      hnames=["xterm"]),
 "vertical-text":dict(svg=s_vtext,     hot=(16, 16),     xname="vertical-text",     xalias=[],                                                     hnames=[]),
 "crosshair":   dict(svg=s_crosshair,  hot=(16, 16),     xname="crosshair",         xalias=["cross", "tcross", "cell", "plus"],                    hnames=["cell", "cross", "plus"]),
 "copy":        dict(svg=s_copy,       hot=(5, 2.6),     xname="dnd-copy",          xalias=["copy"],                                               hnames=["dnd-copy"]),
 "alias":       dict(svg=s_alias,      hot=(5, 2.6),     xname="dnd-link",          xalias=["alias", "link"],                                      hnames=["dnd-link", "link"]),
 "move":        dict(svg=s_move,       hot=(16, 16),     xname="fleur",             xalias=["move", "all-scroll", "all-resize", "size_all", "dnd-move"], hnames=["all-scroll", "all-resize", "fleur", "dnd-move"]),
 "no-drop":     dict(svg=s_nodrop,     hot=(5, 2.6),     xname="dnd-none",          xalias=["no-drop"],                                            hnames=["dnd-none"]),
 "not-allowed": dict(svg=s_notallowed, hot=(16, 16),     xname="crossed_circle",    xalias=["not-allowed", "forbidden", "circle"],                 hnames=["crossed_circle", "forbidden"]),
 "grab":        dict(svg=s_grab,       hot=(16, 16),     xname="grab",              xalias=["hand1", "openhand"],                                  hnames=["hand1", "openhand"]),
 "grabbing":    dict(svg=s_grabbing,   hot=(16, 16),     xname="grabbing",          xalias=["closedhand", "fist"],                                 hnames=["closedhand"]),
 "ew-resize":   dict(svg=s_ew,         hot=(16, 16),     xname="sb_h_double_arrow", xalias=["ew-resize", "h_double_arrow", "size_hor", "col-resize", "split_h", "e-resize", "w-resize", "right_side", "left_side"],
                     hnames=["e-resize", "w-resize", "col-resize", "sb_h_double_arrow", "right_side", "left_side"]),
 "ns-resize":   dict(svg=s_ns,         hot=(16, 16),     xname="sb_v_double_arrow", xalias=["ns-resize", "v_double_arrow", "size_ver", "row-resize", "split_v", "n-resize", "s-resize", "top_side", "bottom_side"],
                     hnames=["n-resize", "s-resize", "row-resize", "sb_v_double_arrow", "top_side", "bottom_side"]),
 "nesw-resize": dict(svg=s_nesw,       hot=(16, 16),     xname="fd_double_arrow",   xalias=["nesw-resize", "size_bdiag", "ne-resize", "sw-resize", "top_right_corner", "bottom_left_corner"],
                     hnames=["ne-resize", "sw-resize", "fd_double_arrow", "top_right_corner", "bottom_left_corner"]),
 "nwse-resize": dict(svg=s_nwse,       hot=(16, 16),     xname="bd_double_arrow",   xalias=["nwse-resize", "size_fdiag", "nw-resize", "se-resize", "top_left_corner", "bottom_right_corner"],
                     hnames=["nw-resize", "se-resize", "bd_double_arrow", "top_left_corner", "bottom_right_corner"]),
 "zoom-in":     dict(svg=lambda: s_zoom("+"), hot=(12.6, 12.6), xname="zoom-in",   xalias=["zoom_in"],                                            hnames=["zoom_in"]),
 "zoom-out":    dict(svg=lambda: s_zoom("-"), hot=(12.6, 12.6), xname="zoom-out",  xalias=["zoom_out"],                                           hnames=["zoom_out"]),
}

# every name Hyprland can ask hyprcursor for (CURSOR_SHAPE_NAMES in Hyprland 0.57, minus "invalid")
HYPRLAND_SHAPES = ["default", "context-menu", "help", "pointer", "progress", "wait", "cell", "crosshair", "text", "vertical-text", "alias", "copy",
                   "move", "no-drop", "not-allowed", "grab", "grabbing", "e-resize", "n-resize", "ne-resize", "nw-resize", "s-resize", "se-resize",
                   "sw-resize", "w-resize", "ew-resize", "ns-resize", "nesw-resize", "nwse-resize", "col-resize", "row-resize", "all-scroll",
                   "zoom-in", "zoom-out", "dnd-ask", "all-resize"]

def frames(name):
    s = SHAPES[name]; n = s.get("frames")
    return [s["svg"](i) for i in range(n)] if n else [s["svg"]()]
