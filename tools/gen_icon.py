#!/usr/bin/env python3
"""Generates the JellyPebble app icon (full-bleed square, iOS applies the mask).
Writes icon.svg; tools/render_icon.gd rasterises it to assets/icons/icon_1024.png."""
import math, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def pebble(pid, cx, cy, r, base, light, dark, glow):
    return f'''
  <radialGradient id="{pid}b" cx="{cx - r*0.28}" cy="{cy - r*0.34}" r="{r*1.35}" gradientUnits="userSpaceOnUse">
    <stop offset="0" stop-color="{light}"/>
    <stop offset="0.55" stop-color="{base}"/>
    <stop offset="1" stop-color="{dark}"/>
  </radialGradient>
  <radialGradient id="{pid}s" cx="{cx}" cy="{cy + r*0.98}" r="{r*1.05}" gradientUnits="userSpaceOnUse" gradientTransform="translate(0 {cy + r*0.98}) scale(1 0.22) translate(0 {-(cy + r*0.98)})">
    <stop offset="0" stop-color="#1b1040" stop-opacity="0.45"/>
    <stop offset="1" stop-color="#1b1040" stop-opacity="0"/>
  </radialGradient>''', f'''
  <ellipse cx="{cx}" cy="{cy + r*0.98}" rx="{r*1.05}" ry="{r*0.23}" fill="url(#{pid}s)"/>
  <circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#{pid}b)"/>
  <path d="M {cx - r*0.50} {cy + r*0.77} A {r*0.92} {r*0.92} 0 0 0 {cx + r*0.50} {cy + r*0.77}" stroke="{glow}" stroke-opacity="0.35" stroke-width="{r*0.05}" fill="none" stroke-linecap="round"/>
  <ellipse cx="{cx - r*0.30}" cy="{cy - r*0.44}" rx="{r*0.42}" ry="{r*0.24}" fill="#ffffff" fill-opacity="0.55" transform="rotate(-32 {cx - r*0.30} {cy - r*0.44})"/>
  <ellipse cx="{cx - r*0.30}" cy="{cy - r*0.44}" rx="{r*0.26}" ry="{r*0.13}" fill="#ffffff" fill-opacity="0.45" transform="rotate(-32 {cx - r*0.30} {cy - r*0.44})"/>
  <circle cx="{cx + r*0.14}" cy="{cy - r*0.62}" r="{r*0.075}" fill="#ffffff" fill-opacity="0.9"/>'''


def sparkle(x, y, s, op=1.0):
    k = s * 0.22
    return (f'<path d="M {x} {y-s} Q {x+k} {y-k} {x+s} {y} Q {x+k} {y+k} {x} {y+s} '
            f'Q {x-k} {y+k} {x-s} {y} Q {x-k} {y-k} {x} {y-s} Z" fill="#ffffff" fill-opacity="{op}"/>')


# big coral (left), mint (right) on the floor; lemon resting on both
floor = 860
r1, r2, r3 = 255, 185, 140
c1 = (375, floor - r1)
c2 = (730, floor - r2)
# solve for the lemon centre touching both (distance r1+r3 and r2+r3), the upper solution
d = math.dist(c1, c2)
a = ((r1 + r3) ** 2 - (r2 + r3) ** 2 + d * d) / (2 * d)
h = math.sqrt(max((r1 + r3) ** 2 - a * a, 0))
mx = c1[0] + a * (c2[0] - c1[0]) / d
my = c1[1] + a * (c2[1] - c1[1]) / d
c3 = (mx + h * (c2[1] - c1[1]) / d, my - h * (c2[0] - c1[0]) / d)
if c3[1] > my:  # pick the solution above
    c3 = (mx - h * (c2[1] - c1[1]) / d, my + h * (c2[0] - c1[0]) / d)

defs, body = [], []
for args in [("p1", *c1, r1, "#ff7a8a", "#ffc2cb", "#d9435e", "#ffd6dc"),
             ("p2", *c2, r2, "#2ec4b6", "#a6f0e6", "#158f86", "#c9fbf4"),
             ("p3", *c3, r3, "#ffd23f", "#fff2b0", "#e8a512", "#fff6cf")]:
    d_, b_ = pebble(*args)
    defs.append(d_)
    body.append(b_)

svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
 <defs>
  <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
   <stop offset="0" stop-color="#8a7bff"/>
   <stop offset="1" stop-color="#4b3bc7"/>
  </linearGradient>
  <radialGradient id="halo" cx="512" cy="430" r="520" gradientUnits="userSpaceOnUse">
   <stop offset="0" stop-color="#ffffff" stop-opacity="0.28"/>
   <stop offset="1" stop-color="#ffffff" stop-opacity="0"/>
  </radialGradient>{''.join(defs)}
 </defs>
 <rect width="1024" height="1024" fill="url(#bg)"/>
 <rect width="1024" height="1024" fill="url(#halo)"/>
 <circle cx="150" cy="170" r="46" fill="#ffffff" fill-opacity="0.10"/>
 <circle cx="110" cy="560" r="22" fill="#ffffff" fill-opacity="0.10"/>
 {''.join(body)}
 {sparkle(c3[0] + r3 * 1.05, c3[1] - r3 * 0.95, 70)}
 {sparkle(c3[0] + r3 * 1.65, c3[1] - r3 * 0.25, 34, 0.85)}
 {sparkle(c1[0] - r1 * 0.95, c1[1] - r1 * 1.05, 40, 0.8)}
</svg>
'''
open(os.path.join(ROOT, "icon.svg"), "w").write(svg)
print("wrote icon.svg; lemon centre", tuple(round(v) for v in c3))
