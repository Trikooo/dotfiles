#!/usr/bin/env python3
"""
Omarchy Dark Icon Pack Generator (Official Brand SVGs Edition)
--------------------------------------------------------------
Generates two pure vector SVG variants for all 21 apps:
  1. rounded/  -> Exact Apple 60% corner-smoothing squircle (22.37% corner radius)
  2. squared/  -> Sharp squared corners (0px radius)

Design & Lighting Rules:
  - Background: exact linear gradient #232323 (0%) -> #0E0E0E (100%)
  - NO outer drop shadows anywhere (neither on tiles nor on glyphs)
  - 2 inner shadow layers on the tile:
      1) White 25%, y: +4px, blur: 8px (stdDeviation=4) — top overhead light
      2) Black 65%, y: -6px, blur: 12px (stdDeviation=6) — complementary bottom bevel
  - Real official public SVG logos fetched into /home/antigravity/omarchy-icons/sources/
    for all 13 branded apps (Antigravity, Chromium, Discord, Foot, LocalSend, Neovim,
    Notion, Obsidian, OpenCode, Pi, Superwhisper, Vim, Zen Browser).
  - Top-lit brand gradients + glyph inner shadows (no drop shadow) on every logo.
  - Original bespoke non-Apple designs for generic utilities (Browser, Calculator,
    Disks, Files, Media Viewer, Print Settings, Screenshot, Terminal).
"""

import base64
import math
import os
import re
import xml.etree.ElementTree as ET

OUT_ROOT = "/home/antigravity/omarchy-icons"
SRC_DIR = os.path.join(OUT_ROOT, "sources")
ROUNDED_DIR = os.path.join(OUT_ROOT, "rounded")
SQUARED_DIR = os.path.join(OUT_ROOT, "squared")
ARTIFACT_DIR = "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/7df3ef00-a710-4b7d-b6a9-c597595d4bb6"

os.makedirs(ROUNDED_DIR, exist_ok=True)
os.makedirs(SQUARED_DIR, exist_ok=True)


# ---------------------------------------------------------------------------
# Exact Apple / Figma 60% Corner-Smoothing Geometry Helpers
# ---------------------------------------------------------------------------

def figma_corner_params(R, smoothing, budget):
    if R <= 0:
        return 0.0, 0.0, 0.0, 0.0, 0.0, 0.0
    p = (1.0 + smoothing) * R
    if p > budget:
        s_eff = max(0.0, budget / R - 1.0)
        p = (1.0 + s_eff) * R
    else:
        s_eff = smoothing
    angle_beta = math.radians(90.0 * (1.0 - s_eff))
    angle_theta = math.radians(45.0 * s_eff)
    c = R * math.tan(angle_theta / 2.0) * math.cos(angle_theta)
    d = R * math.tan(angle_theta / 2.0) * math.sin(angle_theta)
    arc_seg = math.sin(angle_beta / 2.0) * R * math.sqrt(2.0)
    b = (p - arc_seg - c - d) / 3.0
    a = 2.0 * b
    return R, p, a, b, c, d


def corner_segments_from_vertex(vx, vy, in_dx, in_dy, out_dx, out_dy, R, smoothing=0.6, budget=1e9):
    cross = in_dx * out_dy - in_dy * out_dx
    sweep = 1 if cross > 0 else 0
    R, p, a, b, c, d = figma_corner_params(R, smoothing, budget)
    if R <= 0:
        return (vx, vy), [], (vx, vy)
    ux, uy = -in_dx, -in_dy
    vx_dir, vy_dir = out_dx, out_dy

    def pt(du, dv):
        return (vx + du * ux + dv * vx_dir, vy + du * uy + dv * vy_dir)

    p0 = pt(p, 0.0)
    p1 = pt(p - a, 0.0)
    p2 = pt(p - a - b, 0.0)
    p3 = pt(p - a - b - c, d)
    p4 = pt(d, p - a - b - c)
    p5 = pt(0.0, p - a - b)
    p6 = pt(0.0, p - a)
    p7 = pt(0.0, p)

    def fmt(q):
        return f"{q[0]:.2f} {q[1]:.2f}"

    cmds = [
        f"C {fmt(p1)} {fmt(p2)} {fmt(p3)}",
        f"A {R:.2f} {R:.2f} 0 0 {sweep} {fmt(p4)}",
        f"C {fmt(p5)} {fmt(p6)} {fmt(p7)}",
    ]
    return p0, cmds, p7


def smooth_polygon_path(vertices, radii, smoothing=0.6):
    n = len(vertices)
    edge_lens, edge_dirs = [], []
    for i in range(n):
        x1, y1 = vertices[i]
        x2, y2 = vertices[(i + 1) % n]
        dx, dy = x2 - x1, y2 - y1
        L = math.hypot(dx, dy)
        edge_lens.append(L)
        edge_dirs.append((dx / L, dy / L))
    parts = []
    for i in range(n):
        vx, vy = vertices[i]
        in_dir = edge_dirs[(i - 1) % n]
        out_dir = edge_dirs[i]
        prev_len = edge_lens[(i - 1) % n]
        next_len = edge_lens[i]
        r_prev = radii[(i - 1) % n]
        r_curr = radii[i]
        r_next = radii[(i + 1) % n]
        b_prev = prev_len * (r_curr / (r_curr + r_prev)) if (r_curr + r_prev) > 0 else prev_len
        b_next = next_len * (r_curr / (r_curr + r_next)) if (r_curr + r_next) > 0 else next_len
        budget = min(b_prev, b_next)
        start_pt, cmds, _ = corner_segments_from_vertex(
            vx, vy, in_dir[0], in_dir[1], out_dir[0], out_dir[1], r_curr, smoothing=smoothing, budget=budget
        )
        parts.append(f"{'M' if i == 0 else 'L'} {start_pt[0]:.2f} {start_pt[1]:.2f}")
        parts.extend(cmds)
    parts.append("Z")
    return " ".join(parts)


def smooth_rect_path(x, y, w, h, r_tl, r_tr=None, r_br=None, r_bl=None, smoothing=0.6):
    if r_tr is None:
        r_tr = r_br = r_bl = r_tl
    verts = [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]
    return smooth_polygon_path(verts, [r_tl, r_tr, r_br, r_bl], smoothing=smoothing)


def apple_squircle_path(size=1024.0, corner_radius_ratio=0.2237, smoothing=0.6, inset=0.0):
    s = size - 2.0 * inset
    r = s * corner_radius_ratio
    return smooth_rect_path(inset, inset, s, s, r, smoothing=smoothing)


def circle_ccw(cx, cy, r):
    return (
        f"M {cx + r:.2f} {cy:.2f} "
        f"A {r:.2f} {r:.2f} 0 1 0 {cx - r:.2f} {cy:.2f} "
        f"A {r:.2f} {r:.2f} 0 1 0 {cx + r:.2f} {cy:.2f} Z"
    )


def extract_single_path_d(filename):
    """Extract the <path d="..."> from a fetched official single-path SVG."""
    txt = open(os.path.join(SRC_DIR, filename), encoding="utf-8").read()
    m = re.search(r'<path[^>]*\sd="([^"]+)"', txt)
    assert m, f"Could not find path d in {filename}"
    return m.group(1)


def strip_xml_prolog_and_outer_svg(filename):
    """Return inner XML of an official SVG file cleanly."""
    txt = open(os.path.join(SRC_DIR, filename), encoding="utf-8").read()
    txt = re.sub(r'<\?xml[^>]*\?>', '', txt)
    m = re.search(r'<svg[^>]*>(.*)</svg>', txt, re.S)
    assert m, f"No outer svg in {filename}"
    return m.group(1).strip()


# ---------------------------------------------------------------------------
# Shared Icon Shell (#232323 -> #0E0E0E, 2 Tile Inner Shadows, Glyph Inner Shadow ONLY)
# ---------------------------------------------------------------------------

SQUIRCLE_D = apple_squircle_path(1024.0, 0.2237, 0.6, inset=0.0)


def wrap_icon_svg(title, extra_defs, glyph_markup, rounded=True):
    if rounded:
        clip_shape = f'<path d="{SQUIRCLE_D}" />'
        tile_shape = f'<path d="{SQUIRCLE_D}" fill="url(#tile-bg)" filter="url(#tile-inner-shadows)" />'
    else:
        clip_shape = '<rect x="0" y="0" width="1024" height="1024" />'
        tile_shape = '<rect x="0" y="0" width="1024" height="1024" fill="url(#tile-bg)" filter="url(#tile-inner-shadows)" />'

    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024" fill="none">
  <title>{title}</title>
  <defs>
    <clipPath id="tile-clip">
      {clip_shape}
    </clipPath>

    <!-- Exact background gradient: #232323 (0%) -> #0E0E0E (100%) -->
    <linearGradient id="tile-bg" x1="512" y1="0" x2="512" y2="1024" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#232323" />
      <stop offset="100%" stop-color="#0E0E0E" />
    </linearGradient>

    <!-- 2 Tile Inner Shadows (NO drop shadow):
         1) White 25%, y: +4px, blur: 8px (stdDeviation=4) — overhead top light
         2) Black 65%, y: -6px, blur: 12px (stdDeviation=6) — complementary bottom bevel -->
    <filter id="tile-inner-shadows" x="0" y="0" width="1024" height="1024" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
      <feOffset in="SourceAlpha" dx="0" dy="4" result="topOff" />
      <feGaussianBlur in="topOff" stdDeviation="4" result="topBlur" />
      <feComposite in="SourceAlpha" in2="topBlur" operator="out" result="topCut" />
      <feFlood flood-color="#FFFFFF" flood-opacity="0.25" result="topColor" />
      <feComposite in="topColor" in2="topCut" operator="in" result="innerLight" />

      <feOffset in="SourceAlpha" dx="0" dy="-6" result="botOff" />
      <feGaussianBlur in="botOff" stdDeviation="6" result="botBlur" />
      <feComposite in="SourceAlpha" in2="botBlur" operator="out" result="botCut" />
      <feFlood flood-color="#000000" flood-opacity="0.65" result="botColor" />
      <feComposite in="botColor" in2="botCut" operator="in" result="innerDark" />

      <feMerge>
        <feMergeNode in="SourceGraphic" />
        <feMergeNode in="innerDark" />
        <feMergeNode in="innerLight" />
      </feMerge>
    </filter>

    <!-- Logo Glyph Inner Shadow ONLY (NO drop shadow):
         Top overhead white inner highlight + subtle bottom dark inner bevel -->
    <filter id="glyph-inner-shadow" x="0" y="0" width="1024" height="1024" filterUnits="userSpaceOnUse" color-interpolation-filters="sRGB">
      <feOffset in="SourceAlpha" dx="0" dy="3" result="gTopOff" />
      <feGaussianBlur in="gTopOff" stdDeviation="3" result="gTopBlur" />
      <feComposite in="SourceAlpha" in2="gTopBlur" operator="out" result="gTopCut" />
      <feFlood flood-color="#FFFFFF" flood-opacity="0.35" result="gTopCol" />
      <feComposite in="gTopCol" in2="gTopCut" operator="in" result="gInnerTop" />

      <feOffset in="SourceAlpha" dx="0" dy="-3" result="gBotOff" />
      <feGaussianBlur in="gBotOff" stdDeviation="3" result="gBotBlur" />
      <feComposite in="SourceAlpha" in2="gBotBlur" operator="out" result="gBotCut" />
      <feFlood flood-color="#000000" flood-opacity="0.30" result="gBotCol" />
      <feComposite in="gBotCol" in2="gBotCut" operator="in" result="gInnerBot" />

      <feMerge>
        <feMergeNode in="SourceGraphic" />
        <feMergeNode in="gInnerBot" />
        <feMergeNode in="gInnerTop" />
      </feMerge>
    </filter>

{extra_defs}
  </defs>

  <g clip-path="url(#tile-clip)">
    {tile_shape}
    <g filter="url(#glyph-inner-shadow)">
{glyph_markup}
    </g>
  </g>
</svg>
'''


# ---------------------------------------------------------------------------
# 13 Official Fetched Brand Logos + 8 Bespoke Generic Utility Glyphs
# ---------------------------------------------------------------------------

def glyph_antigravity():
    """Official Google Antigravity SVG (sources/antigravity.svg, viewBox 0 0 600 600)."""
    inner = strip_xml_prolog_and_outer_svg("antigravity.svg")
    # Center 600x600 official SVG at (512, 512) scaled to 612x612 (scale = 1.02, offset = 206, 206)
    # Using nested <svg> preserves exact official mask/filter coordinate space 0..600!
    markup = f'''      <svg x="206" y="206" width="612" height="612" viewBox="0 0 600 600" overflow="visible">
        {inner}
      </svg>'''
    return "", markup


def glyph_browser():
    """Bespoke modern Browser: sleek architectural globe-meridian mark (not a Safari copy)."""
    defs = '''    <linearGradient id="br-main" x1="512" y1="220" x2="512" y2="804" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#BAE6FD" />
      <stop offset="48%" stop-color="#38BDF8" />
      <stop offset="100%" stop-color="#0284C7" />
    </linearGradient>'''
    markup = '''      <g stroke="url(#br-main)" stroke-width="44" stroke-linecap="round" stroke-linejoin="round" fill="none">
        <circle cx="512" cy="512" r="280" />
        <ellipse cx="512" cy="512" rx="138" ry="280" stroke-width="34" />
        <line x1="512" y1="232" x2="512" y2="792" stroke-width="30" />
        <path d="M 252 418 Q 512 456 772 418" stroke-width="32" />
        <path d="M 252 606 Q 512 568 772 606" stroke-width="32" />
      </g>'''
    return defs, markup


def glyph_calculator():
    """Bespoke modern Calculator: 2x2 Apple-60%-smoothed operator tiles with warm orange '=' tile."""
    defs = '''    <linearGradient id="calc-silver" x1="512" y1="212" x2="512" y2="812" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#F4F4F5" />
      <stop offset="55%" stop-color="#D4D4D8" />
      <stop offset="100%" stop-color="#9CA3AF" />
    </linearGradient>
    <linearGradient id="calc-orange" x1="672" y1="534" x2="672" y2="812" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FDBA74" />
      <stop offset="45%" stop-color="#FB923C" />
      <stop offset="100%" stop-color="#EA580C" />
    </linearGradient>'''
    t_tl = smooth_rect_path(212, 212, 278, 278, 62, smoothing=0.6)
    t_tr = smooth_rect_path(534, 212, 278, 278, 62, smoothing=0.6)
    t_bl = smooth_rect_path(212, 534, 278, 278, 62, smoothing=0.6)
    t_br = smooth_rect_path(534, 534, 278, 278, 62, smoothing=0.6)
    markup = f'''      <path d="{t_tl}" fill="url(#calc-silver)" />
      <rect x="285" y="333" width="132" height="36" rx="18" fill="#181818" />
      <rect x="333" y="285" width="36" height="132" rx="18" fill="#181818" />

      <path d="{t_tr}" fill="url(#calc-silver)" />
      <rect x="607" y="333" width="132" height="36" rx="18" fill="#181818" />

      <path d="{t_bl}" fill="url(#calc-silver)" />
      <g transform="rotate(45 351 673)">
        <rect x="285" y="655" width="132" height="36" rx="18" fill="#181818" />
        <rect x="333" y="607" width="36" height="132" rx="18" fill="#181818" />
      </g>

      <path d="{t_br}" fill="url(#calc-orange)" />
      <rect x="607" y="630" width="132" height="34" rx="17" fill="#141414" />
      <rect x="607" y="684" width="132" height="34" rx="17" fill="#141414" />'''
    return defs, markup


def glyph_chromium():
    """Official Chromium Logo SVG (sources/chromium-color.svg, Wikimedia Commons official vector)."""
    inner = strip_xml_prolog_and_outer_svg("chromium-color.svg")
    # Apply subtle overhead lighting overlay over official Chromium logo so it integrates seamlessly
    defs = '''    <linearGradient id="chr-light" x1="512" y1="206" x2="512" y2="818" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF" stop-opacity="0.22" />
      <stop offset="50%" stop-color="#FFFFFF" stop-opacity="0.0" />
      <stop offset="100%" stop-color="#000000" stop-opacity="0.18" />
    </linearGradient>'''
    markup = f'''      <svg x="206" y="206" width="612" height="612" viewBox="0 0 135.47 135.47">
        {inner}
      </svg>
      <circle cx="512" cy="512" r="306" fill="url(#chr-light)" />'''
    return defs, markup


def glyph_discord():
    """Official Discord SVG (sources/discord.svg, Simple Icons official vector, viewBox 0 0 24 24)."""
    d = extract_single_path_d("discord.svg")
    defs = '''    <linearGradient id="disc-grad" x1="12" y1="2.5" x2="12" y2="21.5" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#9BA8FF" />
      <stop offset="48%" stop-color="#5865F2" />
      <stop offset="100%" stop-color="#3C47D6" />
    </linearGradient>'''
    # Scale 24x24 -> 648x648 centered at (512,512): translate(188, 188) scale(27)
    markup = f'''      <g transform="translate(188 188) scale(27)">
        <path d="{d}" fill="url(#disc-grad)" />
      </g>'''
    return defs, markup


def glyph_disks():
    """D1: Sleek Modern NVMe / SSD Enclosure (anodized aluminum drive body + recessed bezel + emerald status LED)."""
    defs = '''    <linearGradient id="d1-body" x1="512" y1="196" x2="512" y2="828" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ECEFF4" />
      <stop offset="48%" stop-color="#B8C0CC" />
      <stop offset="100%" stop-color="#747E8C" />
    </linearGradient>
    <linearGradient id="d1-tray" x1="512" y1="650" x2="512" y2="828" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#47505E" />
      <stop offset="100%" stop-color="#272D36" />
    </linearGradient>
    <linearGradient id="d1-led" x1="678" y1="712" x2="678" y2="760" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#6EE7B7" />
      <stop offset="100%" stop-color="#10B981" />
    </linearGradient>'''
    chassis = smooth_rect_path(256, 196, 512, 632, 82, smoothing=0.6)
    bezel = smooth_rect_path(256, 652, 512, 176, 20, 20, 82, 82, smoothing=0.6)
    fin1 = smooth_rect_path(344, 304, 336, 26, 13, smoothing=0.6)
    fin2 = smooth_rect_path(344, 368, 336, 26, 13, smoothing=0.6)
    fin3 = smooth_rect_path(344, 432, 224, 26, 13, smoothing=0.6)
    slot = smooth_rect_path(328, 722, 240, 28, 14, smoothing=0.6)
    markup = f'''      <path d="{chassis}" fill="url(#d1-body)" />
      <path d="{bezel}" fill="url(#d1-tray)" />
      <path d="{fin1}" fill="#1E2229" opacity="0.22" />
      <path d="{fin2}" fill="#1E2229" opacity="0.22" />
      <path d="{fin3}" fill="#1E2229" opacity="0.22" />
      <path d="{slot}" fill="#14171C" />
      <circle cx="678" cy="736" r="24" fill="url(#d1-led)" />'''
    return defs, markup


def glyph_files():
    """F4: Single-Silhouette Minimal Split Folder (brushed silver-slate with clean horizontal negative-space cut)."""
    defs = '''    <linearGradient id="f4-top" x1="512" y1="244" x2="512" y2="412" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#D4D8E0" />
      <stop offset="100%" stop-color="#8C95A4" />
    </linearGradient>
    <linearGradient id="f4-bot" x1="512" y1="398" x2="512" y2="780" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#F1F5F9" />
      <stop offset="48%" stop-color="#C8D0DC" />
      <stop offset="100%" stop-color="#8A94A6" />
    </linearGradient>'''
    top_d = (
        "M 196 322 C 196 266 218 246 274 246 L 420 246 "
        "C 452 246 470 258 492 284 L 508 302 C 524 318 540 324 570 324 "
        "L 754 324 C 806 324 828 344 828 386 L 828 394 L 196 394 Z"
    )
    bot_d = smooth_rect_path(196, 424, 632, 354, 34, 34, 72, 72, smoothing=0.6)
    markup = f'''      <path d="{top_d}" fill="url(#f4-top)" />
      <path d="{bot_d}" fill="url(#f4-bot)" />'''
    return defs, markup


def glyph_foot():
    """Official Foot terminal logo (sources/foot.svg from codeberg.org/dnkl/foot — footprint + cursor extracted, no border/bg)."""
    txt = open(os.path.join(SRC_DIR, "foot.svg"), encoding="utf-8").read()
    # Extract the official <g ... id="foot">...</g> and <rect id="cursor" .../>
    m_foot = re.search(r'(<g[^>]*id="foot".*?</g>\s*</g>)', txt, re.S)
    assert m_foot, "foot group not found"
    foot_g = m_foot.group(1)
    # Replace hardcoded #fbf1c7 fill with our top-lit warm cream-to-pewter gradient (preserving Foot's signature Gruvbox cream #fbf1c7!)
    foot_g = re.sub(r'style="fill:#fbf1c7"', 'fill="url(#ft-grad)"', foot_g)
    defs = '''    <linearGradient id="ft-grad" x1="512" y1="210" x2="512" y2="810" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFDF5" />
      <stop offset="45%" stop-color="#FBF1C7" />
      <stop offset="100%" stop-color="#B8AD8A" />
    </linearGradient>'''
    # In foot.svg, the footprint+cursor spans roughly x=21..70 (w=49, cx=45.5), y=24..72 (h=48, cy=48)
    # Scale by 11.2 -> ~550x538, centered at (512, 512): tx = 512 - 45.5*11.2 = 2.4, ty = 512 - 48*11.2 = -25.6
    # Wait: use local gradient inside the scaled group OR userSpaceOnUse! Because foot_g has its own matrix transform,
    # let's use objectBoundingBox on ft-grad (x1=0 y1=0 x2=0 y2=1) so every piece gets the exact top-lit gradient cleanly!
    defs = '''    <linearGradient id="ft-grad" x1="0" y1="0" x2="0" y2="1" gradientUnits="objectBoundingBox">
      <stop offset="0%" stop-color="#FFFDF5" />
      <stop offset="48%" stop-color="#FBF1C7" />
      <stop offset="100%" stop-color="#B5AA86" />
    </linearGradient>'''
    markup = f'''      <g transform="translate(512 512) scale(11.4) translate(-46 -48)">
        {foot_g}
        <rect x="48" y="64" width="22" height="4.5" rx="1.5" fill="url(#ft-grad)" />
      </g>'''
    return defs, markup


def glyph_localsend():
    """Official LocalSend SVG (sources/localsend.svg, viewBox 0 0 512 512)."""
    d = extract_single_path_d("localsend.svg")
    defs = '''    <linearGradient id="ls-grad" x1="256" y1="0" x2="256" y2="512" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#5EEAD4" />
      <stop offset="50%" stop-color="#14B8A6" />
      <stop offset="100%" stop-color="#0F766E" />
    </linearGradient>'''
    # Scale 512x512 -> 614x614 centered at (512, 512): translate(205, 205) scale(1.2)
    markup = f'''      <g transform="translate(205 205) scale(1.2)">
        <path d="{d}" fill="url(#ls-grad)" />
      </g>'''
    return defs, markup


def glyph_media_viewer():
    """Sleek modern Media Viewer: optically centered rounded Play triangle in a balanced velvety cerulean blue gradient."""
    defs = '''    <linearGradient id="mv-play" x1="512" y1="228" x2="512" y2="796" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#68A8E8" />
      <stop offset="48%" stop-color="#3B82D0" />
      <stop offset="100%" stop-color="#245A9E" />
    </linearGradient>'''
    # Optically centered equilateral-ish play triangle with generous smooth rounded vertices
    # Spans roughly x=316..772 (centroid shifted right +22px for exact optical balance at 512,512), y=236..788
    play_d = (
        "M 328 308 "
        "C 328 242 396 202 454 236 "
        "L 732 398 "
        "C 788 430 788 512 788 512 "
        "C 788 512 788 594 732 626 "
        "L 454 788 "
        "C 396 822 328 782 328 716 Z"
    )
    # Wait: make the right tip a single crisp continuous smooth rounded curve!
    play_d = (
        "M 326 306 "
        "C 326 242 394 202 450 234 "
        "L 730 398 "
        "C 786 430 786 594 730 626 "
        "L 450 790 "
        "C 394 822 326 782 326 718 Z"
    )
    # Even better: mathematically exact equilateral play triangle with symmetric cubic-smoothed corners (R=68)
    # Vertices: V0=(322, 232), V1=(774, 512), V2=(322, 792) -> optical center x ≈ (322+322+774)/3 + 38 = 510!
    pts = [(322.0, 232.0), (776.0, 512.0), (322.0, 792.0)]
    r_cut = 76.0
    segs = []
    for i in range(3):
        p_prev = pts[(i - 1) % 3]
        p_curr = pts[i]
        p_next = pts[(i + 1) % 3]
        v1 = (p_prev[0] - p_curr[0], p_prev[1] - p_curr[1])
        v2 = (p_next[0] - p_curr[0], p_next[1] - p_curr[1])
        l1, l2 = math.hypot(*v1), math.hypot(*v2)
        u1 = (v1[0] / l1, v1[1] / l1)
        u2 = (v2[0] / l2, v2[1] / l2)
        s = (p_curr[0] + u1[0] * r_cut, p_curr[1] + u1[1] * r_cut)
        e = (p_curr[0] + u2[0] * r_cut, p_curr[1] + u2[1] * r_cut)
        # Smooth Apple-like cubic shoulder pulled slightly toward vertex (k=0.72)
        c1 = (p_curr[0] + u1[0] * (r_cut * 0.28), p_curr[1] + u1[1] * (r_cut * 0.28))
        c2 = (p_curr[0] + u2[0] * (r_cut * 0.28), p_curr[1] + u2[1] * (r_cut * 0.28))
        segs.append((s, c1, c2, e))
    d_parts = [f"M {segs[0][0][0]:.2f} {segs[0][0][1]:.2f}"]
    for i, (s, c1, c2, e) in enumerate(segs):
        if i > 0:
            d_parts.append(f"L {s[0]:.2f} {s[1]:.2f}")
        d_parts.append(f"C {c1[0]:.2f} {c1[1]:.2f} {c2[0]:.2f} {c2[1]:.2f} {e[0]:.2f} {e[1]:.2f}")
    d_parts.append("Z")
    play_d = " ".join(d_parts)
    markup = f'''      <path d="{play_d}" fill="url(#mv-play)" />'''
    return defs, markup


def clean_embedded_svg(inner):
    """Strip foreign editor namespaces (sketch:, inkscape:, sodipodi:) and convert xlink:href -> href for strict standalone SVG validity."""
    inner = re.sub(r'<title[^>]*>.*?</title>', '', inner, flags=re.S)
    inner = re.sub(r'<description[^>]*>.*?</description>', '', inner, flags=re.S)
    inner = re.sub(r'<metadata[^>]*>.*?</metadata>', '', inner, flags=re.S)
    inner = re.sub(r'<sodipodi:namedview[^>]*/>', '', inner, flags=re.S)
    inner = re.sub(r'<sodipodi:namedview[^>]*>.*?</sodipodi:namedview>', '', inner, flags=re.S)
    inner = re.sub(r'\s+(?:sketch|inkscape|sodipodi|dc|cc|rdf):[a-zA-Z0-9_-]+="[^"]*"', '', inner)
    inner = inner.replace('xlink:href=', 'href=')
    return inner.strip()


def glyph_neovim():
    """Official Neovim SVG (sources/neovim-wiki.svg from Wikimedia Commons, viewBox 0 0 602 734)."""
    inner = clean_embedded_svg(strip_xml_prolog_and_outer_svg("neovim-wiki.svg"))
    markup = f'''      <svg x="256" y="200" width="512" height="624" viewBox="0 0 602 734">
        {inner}
      </svg>'''
    return "", markup


def glyph_notion():
    """Official Notion SVG (sources/notion.svg, Simple Icons real 3D isometric Notion cube-N, viewBox 0 0 24 24)."""
    d = extract_single_path_d("notion.svg")
    defs = '''    <linearGradient id="nt-grad" x1="12" y1="1.2" x2="12" y2="22.8" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF" />
      <stop offset="52%" stop-color="#E4E4E7" />
      <stop offset="100%" stop-color="#A1A1AA" />
    </linearGradient>'''
    markup = f'''      <g transform="translate(200 200) scale(26)">
        <path d="{d}" fill="url(#nt-grad)" />
      </g>'''
    return defs, markup


def glyph_obsidian():
    """Official Obsidian SVG (sources/obsidian-color.svg directly from obsidian.md, viewBox 0 0 512 512)."""
    inner = clean_embedded_svg(strip_xml_prolog_and_outer_svg("obsidian-color.svg"))
    markup = f'''      <svg x="192" y="192" width="640" height="640" viewBox="0 0 512 512">
        {inner}
      </svg>'''
    return "", markup


def glyph_opencode():
    """Official OpenCode SVG (sources/opencode.svg from opencode.ai — exact official paths, stripped of bg rect)."""
    defs = '''    <linearGradient id="oc-outer" x1="256" y1="96" x2="256" y2="416" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF" />
      <stop offset="55%" stop-color="#D4D4D8" />
      <stop offset="100%" stop-color="#9CA3AF" />
    </linearGradient>
    <linearGradient id="oc-inner" x1="256" y1="224" x2="256" y2="352" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#71717A" />
      <stop offset="100%" stop-color="#3F3F46" />
    </linearGradient>'''
    markup = '''      <g transform="translate(25.6 25.6) scale(1.9)">
        <path d="M320 224V352H192V224H320Z" fill="url(#oc-inner)" />
        <path fill-rule="evenodd" clip-rule="evenodd" d="M384 416H128V96H384V416ZM320 160H192V352H320V160Z" fill="url(#oc-outer)" />
      </g>'''
    return defs, markup


def glyph_pi():
    """Official Pi SVG (sources/pi.svg from pi.dev, viewBox 0 0 560 560)."""
    defs = '''    <linearGradient id="pi-grad" x1="280" y1="0" x2="280" y2="560" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF" />
      <stop offset="52%" stop-color="#E2E8F0" />
      <stop offset="100%" stop-color="#94A3B8" />
    </linearGradient>'''
    markup = '''      <g transform="translate(220.8 220.8) scale(1.04)">
        <path d="M420 280H280V140H0V0H420V280Z" fill="url(#pi-grad)" />
        <path d="M560 560H420V280H560V560Z" fill="url(#pi-grad)" />
        <path d="M140 560H0V140H140V280H280V420H140V560Z" fill="url(#pi-grad)" />
      </g>'''
    return defs, markup


def glyph_print_settings():
    """Exact flat Apple-60%-smoothed printer from sample-printer-icon."""
    defs = '''    <linearGradient id="pr-grad" x1="512" y1="112" x2="512" y2="912" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#F2F2F2" />
      <stop offset="55%" stop-color="#C8C8C8" />
      <stop offset="100%" stop-color="#939393" />
    </linearGradient>'''
    top_paper = smooth_rect_path(288, 112, 448, 156, 44, 44, 14, 14, smoothing=0.6)
    body_verts = [
        (96, 304), (928, 304), (928, 696), (772, 696),
        (772, 524), (252, 524), (252, 696), (96, 696),
    ]
    body_radii = [96, 96, 76, 18, 32, 32, 18, 76]
    body_d = smooth_polygon_path(body_verts, body_radii, smoothing=0.6)
    dot_d = circle_ccw(816, 412, 24)
    bot_paper = smooth_rect_path(288, 560, 448, 352, 22, 22, 48, 48, smoothing=0.6)
    markup = f'''      <g transform="translate(512 512) scale(0.76) translate(-512 -512)">
        <path d="{top_paper}" fill="url(#pr-grad)" />
        <path d="{body_d} {dot_d}" fill="url(#pr-grad)" fill-rule="evenodd" />
        <path d="{bot_paper}" fill="url(#pr-grad)" />
      </g>'''
    return defs, markup


def glyph_screenshot():
    """Bespoke modern Screenshot: 4 viewfinder brackets framing a crisp shutter lens."""
    defs = '''    <linearGradient id="sc-frame" x1="512" y1="216" x2="512" y2="808" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF" />
      <stop offset="55%" stop-color="#D4D4D8" />
      <stop offset="100%" stop-color="#94A3B8" />
    </linearGradient>
    <linearGradient id="sc-lens" x1="512" y1="444" x2="512" y2="580" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#7DD3FC" />
      <stop offset="55%" stop-color="#38BDF8" />
      <stop offset="100%" stop-color="#0284C7" />
    </linearGradient>'''
    markup = '''      <g stroke="url(#sc-frame)" stroke-width="52" stroke-linecap="round" stroke-linejoin="round" fill="none">
        <path d="M 224 384 L 224 300 C 224 244 244 224 300 224 L 384 224" />
        <path d="M 640 224 L 724 224 C 780 224 800 244 800 300 L 800 384" />
        <path d="M 800 640 L 800 724 C 800 780 780 800 724 800 L 640 800" />
        <path d="M 384 800 L 300 800 C 244 800 224 780 224 724 L 224 640" />
      </g>
      <circle cx="512" cy="512" r="144" stroke="url(#sc-frame)" stroke-width="44" fill="none" />
      <circle cx="512" cy="512" r="66" fill="url(#sc-lens)" />'''
    return defs, markup


def glyph_superwhisper():
    """Real official 3D Möbius Superwhisper ribbon extracted directly from Superwhisper's official 1024px macOS icon."""
    png_path = os.path.join(SRC_DIR, "superwhisper_3d_extracted.png")
    with open(png_path, "rb") as f:
        b64 = base64.b64encode(f.read()).decode("ascii")
    # Extracted image is 704 x 641 (aspect 1.0983) -> scale cleanly to 672 x 612 centered optically at (512, 498)
    markup = f'''      <image x="176" y="192" width="672" height="612" href="data:image/png;base64,{b64}" preserveAspectRatio="xMidYMid meet" />'''
    return "", markup


def glyph_terminal():
    """Bespoke sleek Terminal: bold precision chevron '>' + emerald cursor underscore '_'."""
    defs = '''    <linearGradient id="tm-chev" x1="360" y1="296" x2="360" y2="728" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF" />
      <stop offset="55%" stop-color="#D4D4D8" />
      <stop offset="100%" stop-color="#9CA3AF" />
    </linearGradient>
    <linearGradient id="tm-cur" x1="660" y1="648" x2="660" y2="732" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#6EE7B7" />
      <stop offset="55%" stop-color="#10B981" />
      <stop offset="100%" stop-color="#047857" />
    </linearGradient>'''
    cur_d = smooth_rect_path(548, 650, 260, 76, 32, smoothing=0.6)
    markup = f'''      <path d="M 224 312 L 434 512 L 224 712" stroke="url(#tm-chev)" stroke-width="84" stroke-linecap="round" stroke-linejoin="round" fill="none" />
      <path d="{cur_d}" fill="url(#tm-cur)" />'''
    return defs, markup


def glyph_vim():
    """Official Vim Logo SVG (sources/vim-color.svg, Wikimedia official multi-color Vim diamond + Vim letters)."""
    inner = clean_embedded_svg(strip_xml_prolog_and_outer_svg("vim-color.svg"))
    markup = f'''      <svg x="200" y="200" width="624" height="624" viewBox="0 0 544.17 544.86">
        {inner}
      </svg>'''
    return "", markup


def glyph_zen_browser():
    """Official Zen Browser SVG (sources/zen-browser.svg, Simple Icons official vector, viewBox 0 0 24 24)."""
    d = extract_single_path_d("zen-browser.svg")
    defs = '''    <linearGradient id="zen-grad" x1="12" y1="0" x2="12" y2="24" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FFFFFF" />
      <stop offset="52%" stop-color="#E4E4E7" />
      <stop offset="100%" stop-color="#A1A1AA" />
    </linearGradient>'''
    # Scale 24x24 -> 600x600 centered at (512,512): translate(212, 212) scale(25)
    markup = f'''      <g transform="translate(212 212) scale(25)">
        <path d="{d}" fill="url(#zen-grad)" />
      </g>'''
    return defs, markup


APPS = [
    ("antigravity", "Antigravity", glyph_antigravity),
    ("browser", "Browser", glyph_browser),
    ("calculator", "Calculator", glyph_calculator),
    ("chromium", "Chromium", glyph_chromium),
    ("discord", "Discord", glyph_discord),
    ("disks", "Disks", glyph_disks),
    ("files", "Files", glyph_files),
    ("foot", "Foot", glyph_foot),
    ("localsend", "LocalSend", glyph_localsend),
    ("media-viewer", "Media Viewer", glyph_media_viewer),
    ("neovim", "Neovim", glyph_neovim),
    ("notion", "Notion", glyph_notion),
    ("obsidian", "Obsidian", glyph_obsidian),
    ("opencode", "OpenCode", glyph_opencode),
    ("pi", "Pi", glyph_pi),
    ("print-settings", "Print Settings", glyph_print_settings),
    ("screenshot", "Screenshot", glyph_screenshot),
    ("superwhisper", "Superwhisper", glyph_superwhisper),
    ("terminal", "Terminal", glyph_terminal),
    ("vim", "Vim", glyph_vim),
    ("zen-browser", "Zen Browser", glyph_zen_browser),
]


def main():
    for slug, label, fn in APPS:
        defs, markup = fn()
        svg_r = wrap_icon_svg(f"{label} (Omarchy Rounded)", defs, markup, rounded=True)
        svg_s = wrap_icon_svg(f"{label} (Omarchy Squared)", defs, markup, rounded=False)

        with open(os.path.join(ROUNDED_DIR, f"{slug}.svg"), "w", encoding="utf-8") as f:
            f.write(svg_r)
        with open(os.path.join(SQUARED_DIR, f"{slug}.svg"), "w", encoding="utf-8") as f:
            f.write(svg_s)

    def write_sheet(svg_dir, out_html, heading):
        grid_html = "\n".join(
            f'<div class="cell"><div class="icon"><img src="file://{os.path.join(svg_dir, slug + ".svg")}" alt="{label}" /></div><div class="label">{label}</div></div>'
            for slug, label, _ in APPS
        )
        html = f'''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<style>
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  html, body {{
    width: 1680px;
    height: 820px;
    overflow: hidden;
    background: #1B1B1B;
    color: #A1A1AA;
    font-family: "JetBrains Mono", "SF Mono", Menlo, monospace;
    padding: 40px 52px 44px;
  }}
  h1 {{
    font-size: 20px;
    font-weight: 500;
    color: #E4E4E7;
    margin-bottom: 34px;
    letter-spacing: 0.02em;
  }}
  .grid {{
    display: grid;
    grid-template-columns: repeat(7, 1fr);
    gap: 36px 28px;
  }}
  .cell {{
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 14px;
  }}
  .icon {{
    width: 172px;
    height: 172px;
  }}
  .icon img {{
    width: 100%;
    height: 100%;
    display: block;
  }}
  .label {{
    font-size: 14px;
    color: #A1A1AA;
    text-align: center;
  }}
</style>
</head>
<body>
  <h1>{heading}</h1>
  <div class="grid">
    {grid_html}
  </div>
</body>
</html>
'''
        with open(out_html, "w", encoding="utf-8") as f:
            f.write(html)

    write_sheet(
        ROUNDED_DIR,
        os.path.join(ARTIFACT_DIR, "scratch", "sheet_rounded.html"),
        "Omarchy Icon Pack — Rounded (Apple 60% Corner Smoothing, Official Logos)",
    )
    write_sheet(
        SQUARED_DIR,
        os.path.join(ARTIFACT_DIR, "scratch", "sheet_squared.html"),
        "Omarchy Icon Pack — Squared (Sharp Corners, Official Logos)",
    )
    print(f"Rebuilt {len(APPS)} apps x 2 variants = {len(APPS)*2} SVGs using official public brand logos!")


if __name__ == "__main__":
    main()
