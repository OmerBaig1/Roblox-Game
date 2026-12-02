"""
Small icons that replace every emoji in the UI (Nov 30): same ink style as ui_art.py, drawn on a 512 canvas.

    python icon_art.py OUTPUT_FOLDER [name ...]     # writes name.png for each, plus _sheet.png (all of them)
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from ui_art import Canvas, INK, GOLD, GREEN, BLUE, PINK, PURPLE, RED, STEEL, DARK, WHITE, bolt, sneaker

SKIN = ((255, 220, 180), (230, 160, 110))
BROWN = ((205, 140, 80), (130, 70, 30))
CYAN = ((170, 250, 255), (40, 180, 230))
ORANGE = ((255, 200, 90), (240, 110, 20))
SILVER = ((240, 244, 252), (150, 160, 185))
BRONZE = ((240, 175, 110), (170, 90, 40))
SNOW = ((235, 250, 255), (140, 200, 245))


def ring(c, x, y, r, w):
    return c.cut(c.circ(x, y, r), c.circ(x, y, r - w))


# ------------------------------------------------------------------ UI
def trophy(c):
    c.paint(c.cut(c.ell(118, 190, 70, 80), c.ell(118, 190, 40, 50)), *GOLD, ink=9)
    c.paint(c.cut(c.ell(394, 190, 70, 80), c.ell(394, 190, 40, 50)), *GOLD, ink=9)
    c.paint(c.poly([(130, 96), (382, 96), (366, 236), (316, 306), (196, 306), (146, 236)], 30), *GOLD, ink=10, gloss=c.ell(196, 150, 20, 46, 10))
    c.paint(c.box(256, 350, 60, 90, 8), *GOLD, ink=8)
    c.paint(c.box(256, 430, 230, 70, 14), *BROWN, ink=9)
    c.flat(c.box(256, 430, 120, 22, 6), (255, 225, 120))
    c.sparkle(430, 80, 34)


def medal(col, n):
    def f(c):
        c.paint(c.poly([(150, 40), (240, 40), (290, 230), (210, 250)], 6), *RED, ink=8, shade=.15)
        c.paint(c.poly([(272, 40), (362, 40), (302, 250), (222, 230)], 6), *BLUE, ink=8, shade=.15)
        c.paint(c.circ(256, 330, 140), *col, ink=10, gloss=c.ell(200, 260, 34, 18, -35))
        c.flat(ring(c, 256, 330, 108, 10), col[1], .7)
        c.text(str(n), 256, 336, 150, col[1])
    return f


def fire(c):
    outer = c.smooth(c.circ(256, 330, 150), c.poly([(256, 30), (360, 220), (152, 220)]), 60)
    outer = c.smooth(outer, c.poly([(130, 170), (190, 260), (120, 300)]), 40)
    outer = c.smooth(outer, c.poly([(392, 140), (390, 280), (320, 250)]), 40)
    c.paint(outer, (255, 150, 40), (220, 40, 30), ink=10)
    inner = c.smooth(c.circ(256, 370, 90), c.poly([(256, 170), (320, 300), (192, 300)]), 40)
    c.paint(inner, (255, 245, 150), (255, 190, 40), ink=0, shade=0)


def calendar(c):
    c.paint(c.box(256, 280, 380, 340, 34), WHITE, (215, 220, 235), ink=10, shade=.15)
    c.paint(c.clip(c.box(256, 280, 380, 340, 34), c.box(256, 155, 400, 90)), *RED, ink=0, shade=0)
    c.flat(c.box(256, 200, 380, 10), INK)
    for x in (170, 342):
        c.paint(c.box(x, 108, 34, 80, 17), *STEEL, ink=7)
    c.text("7", 256, 320, 170, (225, 40, 60))


def lock(c):
    c.paint(c.cut(c.box(256, 190, 220, 260, 110), c.box(256, 210, 130, 220, 65)), *SILVER, ink=10)
    c.paint(c.box(256, 340, 320, 230, 30), *GOLD, ink=10, gloss=c.ell(170, 270, 40, 12, 0))
    c.flat(c.circ(256, 320, 30), INK)
    c.flat(c.box(256, 370, 24, 70, 8), INK)


def pause(c):
    c.paint(c.circ(256, 256, 210), *BLUE, ink=10, gloss=c.ell(170, 140, 50, 22, -35))
    for x in (200, 312):
        c.paint(c.box(x, 256, 58, 200, 16), WHITE, (220, 230, 250), ink=7, shade=.1)


def question(c):
    c.paint(c.circ(256, 256, 210), *BLUE, ink=10, gloss=c.ell(170, 140, 50, 22, -35))
    c.text("?", 256, 262, 290, WHITE, ink=6)


def runner(c):
    col = BLUE
    c.paint(c.line(250, 200, 220, 320, 34), *col, ink=9)                       # body
    c.paint(c.line(220, 320, 300, 390, 26), *col, ink=8)                       # front thigh
    c.paint(c.line(300, 390, 280, 470, 22), *col, ink=8)
    c.paint(c.line(220, 320, 150, 380, 26), *col, ink=8)                       # back leg
    c.paint(c.line(150, 380, 80, 360, 22), *col, ink=8)
    c.paint(c.line(245, 220, 330, 260, 22), *col, ink=8)                       # front arm
    c.paint(c.line(330, 260, 380, 200, 20), *col, ink=8)
    c.paint(c.line(245, 220, 170, 200, 22), *col, ink=8)
    c.paint(c.line(170, 200, 130, 250, 20), *col, ink=8)
    c.paint(c.circ(275, 120, 56), *SKIN, ink=9)
    for i in range(3):
        c.paint(c.line(70, 200 + i * 50, 20 + i * 10, 200 + i * 50, 9, 3), WHITE, WHITE, ink=4, shade=0)


def shopkeeper(c):
    c.paint(c.ell(256, 300, 150, 165), *SKIN, ink=10)
    c.paint(c.poly([(96, 210), (416, 210), (380, 120), (132, 120)], 20), *BLUE, ink=10)
    c.paint(c.box(256, 220, 360, 40, 18), (50, 60, 110), (25, 30, 70), ink=9, shade=0)
    c.paint(c.circ(256, 160, 30), *GOLD, ink=7)
    for x in (200, 312):
        c.flat(c.ell(x, 300, 16, 22), INK)
    c.paint(c.ell(256, 380, 60, 22), (255, 140, 140), (210, 80, 90), ink=6, shade=0)


def shoe(c):
    sneaker(c, 250, 240, 225, RED)


def flash(c):
    bolt(c, 256, 256, 220, 10)


def house(c):
    c.paint(c.box(236, 330, 300, 220, 14), (255, 240, 210), (220, 190, 150), ink=10)
    c.paint(c.poly([(56, 250), (236, 90), (416, 250)], 14), *RED, ink=10)
    c.paint(c.box(236, 380, 70, 120, 10), *BROWN, ink=8)
    c.paint(c.box(150, 320, 60, 56, 6), *CYAN, ink=7, shade=0)
    c.paint(c.circ(400, 400, 80), *GREEN, ink=9)
    c.flat(c.box(400, 400, 90, 26, 8), WHITE)
    c.flat(c.box(400, 400, 26, 90, 8), WHITE)


def hand(c):
    palm = c.box(256, 330, 230, 220, 70)
    fingers = [c.line(x, 300, x + dx, 110 + dy, 30) for x, dx, dy in ((170, -14, 30), (226, -4, 0), (284, 4, 4), (338, 14, 40))]
    thumb = c.line(150, 360, 70, 260, 32)
    c.paint(c.union(palm, thumb, *fingers), *SKIN, ink=10)


def controller(c):
    body = c.smooth(c.box(256, 250, 360, 170, 70), c.union(c.circ(130, 320, 90), c.circ(382, 320, 90)), 40)
    c.paint(body, *PURPLE, ink=10, gloss=c.ell(190, 200, 50, 14, 0))
    c.paint(c.union(c.box(140, 260, 100, 32, 8), c.box(140, 260, 32, 100, 8)), DARK[0], DARK[1], ink=6, shade=0)
    for (x, y), col in zip(((372, 220), (412, 260), (372, 300), (332, 260)), (GREEN, RED, BLUE, GOLD)):
        c.paint(c.circ(x, y, 22), *col, ink=6, shade=0)


def sparkles(c):
    c.sparkle(220, 270, 190, (255, 230, 90), ink=9)
    c.sparkle(400, 120, 90, (255, 200, 240), ink=7)
    c.sparkle(410, 400, 70, (170, 230, 255), ink=6)


def trader(c):
    c.paint(c.circ(256, 260, 200), *GOLD, ink=10)
    for x in (176, 336):
        c.paint(c.box(x, 220, 130, 80, 30), (60, 60, 90), (20, 20, 40), ink=8, shade=0, gloss=c.ell(x - 30, 200, 20, 8, -20))
    c.flat(c.box(256, 210, 60, 16, 6), INK)
    c.paint(c.clip(ring(c, 256, 300, 90, 22), c.box(256, 380, 300, 120)), INK, INK, ink=0, shade=0)


def target(c):
    for r, col in ((220, RED), (165, (WHITE, (225, 225, 235))), (110, RED), (55, (WHITE, (225, 225, 235)))):
        c.paint(c.circ(256, 256, r), *col, ink=9, shade=.15)


def magnifier(c):
    c.paint(c.line(330, 330, 450, 450, 34), *BROWN, ink=10)
    c.paint(c.circ(210, 210, 130), *CYAN, ink=0, shade=0)
    c.flat(c.ell(170, 160, 40, 18, -40), WHITE, .8)
    c.paint(ring(c, 210, 210, 150, 36), *SILVER, ink=10)


def egg(c):
    c.paint(c.ell(256, 280, 160, 210), (255, 250, 235), (230, 215, 185), ink=10, gloss=c.ell(200, 170, 30, 50, -20))
    for x, y, r in ((300, 220, 30), (200, 330, 24), (320, 360, 18), (240, 160, 14)):
        c.flat(c.circ(x, y, r), (120, 200, 120))


def siren(c):
    c.paint(c.box(256, 420, 320, 70, 16), DARK[0], DARK[1], ink=10)
    dome = c.union(c.circ(256, 300, 130), c.box(256, 350, 260, 100))
    c.paint(c.clip(dome, c.box(256, 300, 300, 260)), *RED, ink=10, gloss=c.ell(200, 240, 26, 50, -20))
    for a in (-60, -30, 0, 30, 60):
        r = np.radians(a - 90)
        c.paint(c.line(256 + np.cos(r) * 175, 280 + np.sin(r) * 175, 256 + np.cos(r) * 235, 280 + np.sin(r) * 235, 14), *GOLD, ink=6, shade=0)


def friends(c):
    for x, col in ((330, GREEN), (190, BLUE)):
        c.paint(c.clip(c.ell(x, 440, 130, 120), c.box(x, 390, 300, 200)), *col, ink=10)
        c.paint(c.circ(x, 220, 80), *SKIN, ink=10)


def download(c):
    c.paint(c.poly([(196, 60), (316, 60), (316, 230), (400, 230), (256, 390), (112, 230), (196, 230)], 14), *BLUE, ink=10)
    c.paint(c.box(256, 440, 360, 50, 20), *GREEN, ink=9)


# ------------------------------------------------------------------ INDEX AREAS
def a_basement(c):
    c.paint(c.poly([(70, 256), (190, 110), (440, 110), (440, 400), (190, 400)], 18), *ORANGE, ink=10)
    c.flat(c.circ(170, 256, 30), INK)
    c.flat(c.circ(170, 256, 18), (255, 255, 255))
    c.text("$", 320, 260, 210, (140, 60, 10))


def a_arcade(c):
    c.paint(c.box(256, 380, 360, 140, 40), *DARK, ink=10)
    c.paint(c.line(256, 340, 256, 160, 22), *SILVER, ink=8)
    c.paint(c.circ(256, 140, 70), *RED, ink=10, gloss=c.ell(230, 110, 18, 10, -30))
    for x, col in ((130, GOLD), (382, GREEN)):
        c.paint(c.ell(x, 370, 34, 22), *col, ink=6, shade=0)


def a_toy(c):
    for x in (150, 362):
        c.paint(c.circ(x, 130, 60), *BROWN, ink=9)
        c.flat(c.circ(x, 130, 28), (255, 200, 160))
    c.paint(c.circ(256, 260, 170), *BROWN, ink=10)
    c.paint(c.ell(256, 320, 80, 60), (255, 220, 170), (230, 180, 130), ink=7, shade=0)
    c.flat(c.ell(256, 300, 26, 18), INK)
    for x in (196, 316):
        c.flat(c.circ(x, 230, 18), INK)


def a_pirate(c):
    c.paint(c.line(90, 60, 90, 470, 14), *BROWN, ink=8)
    c.paint(c.poly([(100, 80), (450, 100), (430, 330), (100, 320)], 10), (60, 60, 80), (20, 20, 35), ink=10, shade=0)
    c.paint(c.line(200, 150, 350, 280, 14), WHITE, (220, 220, 230), ink=6, shade=0)
    c.paint(c.line(350, 150, 200, 280, 14), WHITE, (220, 220, 230), ink=6, shade=0)
    c.paint(c.circ(275, 190, 56), WHITE, (220, 220, 230), ink=7, shade=0)
    for x in (255, 297):
        c.flat(c.circ(x, 186, 13), INK)


def a_haunted(c):
    body = c.union(c.circ(256, 210, 150), c.box(256, 330, 300, 240))
    for i in range(4):
        body = c.cut(body, c.circ(143 + i * 75, 460, 40))
    c.paint(body, (250, 250, 255), (190, 200, 235), ink=10)
    for x in (205, 307):
        c.flat(c.ell(x, 220, 24, 34), INK)
    c.flat(c.ell(256, 310, 30, 36), INK)


def a_cyber(c):
    c.flat(c.circ(380, 120, 60), (255, 240, 170))
    for x, w, h, col in ((110, 110, 260, PURPLE), (230, 120, 360, BLUE), (350, 110, 220, PINK), (430, 80, 300, PURPLE)):
        c.paint(c.box(x, 460 - h / 2, w, h, 8), *col, ink=9)
        for yy in range(int(460 - h + 30), 440, 46):
            c.flat(c.box(x - w * .2, yy, 18, 18, 3), (255, 245, 150))
            c.flat(c.box(x + w * .2, yy, 18, 18, 3), (255, 245, 150))


def a_ninja(c):
    pts = []
    for i in range(8):
        a = np.radians(i * 45 - 90)
        r = 220 if i % 2 == 0 else 70
        pts.append((256 + np.cos(a) * r, 256 + np.sin(a) * r))
    c.paint(c.cut(c.poly(pts, 6), c.circ(256, 256, 34)), *SILVER, ink=10)


def a_robot(c):
    c.paint(c.line(256, 120, 256, 60, 10), *STEEL, ink=7)
    c.paint(c.circ(256, 50, 28), *RED, ink=7)
    c.paint(c.box(256, 280, 340, 300, 50), *STEEL, ink=10)
    for x in (190, 322):
        c.paint(c.circ(x, 240, 46), *CYAN, ink=8, shade=0)
    c.paint(c.box(256, 360, 180, 50, 12), DARK[0], DARK[1], ink=7, shade=0)
    for x in (206, 256, 306):
        c.flat(c.box(x, 360, 10, 40), (200, 210, 230))


def a_dragon(c):
    for x, d in ((170, -1), (342, 1)):
        c.paint(c.poly([(x, 160), (x + d * 70, 40), (x + d * 10, 120)], 6), *GOLD, ink=8)
    head = c.smooth(c.circ(256, 240, 150), c.ell(256, 360, 120, 90), 40)
    c.paint(head, *GREEN, ink=10)
    for x in (190, 322):
        c.paint(c.ell(x, 220, 34, 26), (255, 240, 120), (240, 180, 20), ink=6, shade=0)
        c.flat(c.ell(x, 220, 9, 22), INK)
    for x in (226, 286):
        c.flat(c.ell(x, 380, 12, 9), (20, 90, 40))


def a_space(c):
    planet = c.circ(256, 256, 150)
    band = c.cut(c.ell(256, 256, 240, 70, -18), c.ell(256, 256, 190, 44, -18))
    c.paint(c.clip(band, -c.clip(c.box(256, 150, 600, 212), planet)), *GOLD, ink=8, shade=0)
    c.paint(planet, *PURPLE, ink=10, gloss=c.ell(200, 180, 40, 20, -30))
    c.paint(c.clip(band, c.box(256, 360, 600, 210)), *GOLD, ink=8, shade=0)
    c.sparkle(90, 90, 30)


def a_atlantis(c):
    c.paint(c.line(256, 470, 256, 180, 20), *GOLD, ink=8)
    c.paint(c.box(256, 200, 260, 40, 16), *GOLD, ink=8)
    for x, top in ((140, 50), (256, 30), (372, 50)):
        c.paint(c.poly([(x - 26, 200), (x, top), (x + 26, 200)], 4), *GOLD, ink=8)


def a_pyramids(c):
    c.flat(c.circ(400, 110, 56), (255, 220, 100))
    c.paint(c.poly([(40, 450), (220, 150), (400, 450)], 6), (255, 220, 140), (210, 150, 70), ink=10)
    c.paint(c.poly([(250, 450), (370, 250), (480, 450)], 6), (255, 210, 130), (200, 140, 60), ink=10)


def a_candy(c):
    c.paint(c.line(256, 300, 256, 490, 16), WHITE, (220, 220, 230), ink=8, shade=0)
    c.paint(c.circ(256, 200, 160), *PINK, ink=10)
    for r in (120, 70):
        c.flat(ring(c, 256, 200, r, 22), (255, 255, 255), .9)
    c.flat(c.circ(256, 200, 20), (255, 255, 255))


def a_frozen(c):
    for i in range(6):
        a = np.radians(i * 60)
        x1, y1 = 256 + np.cos(a) * 210, 256 + np.sin(a) * 210
        c.paint(c.line(256, 256, x1, y1, 18), *SNOW, ink=7, shade=0)
        for t in (.55,):
            bx, by = 256 + np.cos(a) * 210 * t, 256 + np.sin(a) * 210 * t
            for s in (-1, 1):
                b = a + s * np.radians(40)
                c.paint(c.line(bx, by, bx + np.cos(b) * 70, by + np.sin(b) * 70, 12), *SNOW, ink=6, shade=0)


def a_west(c):
    c.paint(c.ell(256, 330, 230, 70), *BROWN, ink=10)
    c.paint(c.poly([(150, 330), (170, 140), (256, 170), (342, 140), (362, 330)], 30), *BROWN, ink=10)
    c.paint(c.box(256, 300, 214, 34, 6), *RED, ink=7, shade=0)


def a_jungle(c):
    c.paint(c.box(256, 270, 260, 400, 60), *BROWN, ink=10)
    for x in (200, 312):
        c.paint(c.ell(x, 210, 40, 28), WHITE, (220, 220, 220), ink=7, shade=0)
        c.flat(c.circ(x, 214, 14), INK)
    c.paint(c.box(256, 350, 140, 50, 20), (255, 240, 210), (220, 200, 170), ink=7, shade=0)
    for i in range(3):
        c.paint(c.ell(150 + i * 106, 70, 60, 30, (-20, 0, 20)[i]), *GREEN, ink=7)


def a_carnival(c):
    c.paint(c.box(256, 380, 330, 160, 6), *RED, ink=10)
    c.flat(c.box(256, 400, 80, 120, 30), INK)
    roof = c.poly([(70, 310), (256, 110), (442, 310)], 10)
    c.paint(roof, WHITE, (225, 225, 235), ink=10, shade=0)
    for i in range(3):
        x = 116 + i * 140
        c.flat(c.clip(c.poly([(x - 26, 320), (256, 100), (x + 26, 320)]), roof), (230, 40, 60))
    c.paint(c.line(256, 110, 256, 40, 8), *STEEL, ink=6)
    c.paint(c.poly([(262, 40), (340, 60), (262, 84)], 4), *GOLD, ink=6, shade=0)


def a_skyway(c):
    c.paint(c.poly([(200, 230), (330, 230), (140, 420), (90, 400)], 10), *SILVER, ink=9)
    c.paint(c.poly([(60, 220), (110, 150), (150, 230)], 6), *RED, ink=8)
    c.paint(c.ell(256, 230, 220, 56), WHITE, (200, 210, 235), ink=10)
    c.paint(c.poly([(200, 230), (310, 230), (140, 60), (100, 80)], 10), *SILVER, ink=9)
    for x in (300, 350, 400):
        c.flat(c.circ(x, 220, 12), (60, 150, 230))


def a_crystal(c):
    pts = [(130, 170), (200, 90), (312, 90), (382, 170), (256, 440)]
    c.paint(c.poly(pts, 6), *CYAN, ink=10)
    c.flat(c.poly([(130, 170), (382, 170), (256, 440)]), (90, 200, 245), .6)
    c.flat(c.poly([(200, 90), (256, 170), (312, 90)]), (230, 255, 255), .8)
    c.sparkle(410, 90, 40)


def a_cosmic(c):
    loop = c.union(ring(c, 166, 256, 110, 46), ring(c, 346, 256, 110, 46))
    c.paint(loop, *PURPLE, ink=10, gloss=c.ell(120, 190, 26, 10, -30))
    c.sparkle(256, 90, 46, (255, 230, 120))
    c.sparkle(420, 420, 34, (190, 230, 255))


# ------------------------------------------------------------------ WORLD SIGNS + PETS
def skull(c):
    for a, b in (((120, 360), (392, 470)), ((392, 360), (120, 470))):
        c.paint(c.line(*a, *b, 24), WHITE, (215, 215, 225), ink=9, shade=.1)
    c.paint(c.smooth(c.circ(256, 210, 150), c.box(256, 330, 170, 90, 30), 30), WHITE, (215, 215, 225), ink=10)
    for x in (196, 316):
        c.flat(c.ell(x, 225, 40, 46), INK)
    c.flat(c.poly([(256, 270), (236, 310), (276, 310)]), INK)
    for x in (220, 256, 292):
        c.flat(c.box(x, 352, 8, 40, 3), INK)


def radiation(c):
    c.paint(c.circ(256, 256, 236), (255, 225, 60), (240, 170, 20), ink=10, shade=.15)
    blade = np.full(c.x.shape, 1e9, np.float32)
    ang = np.degrees(np.arctan2(c.y - 256, c.x - 256))
    for a0 in (-90, 30, 150):
        d = (ang - a0 + 180) % 360 - 180
        wedge = (np.abs(d) - 30) * np.hypot(c.x - 256, c.y - 256) * np.pi / 180
        blade = np.minimum(blade, c.clip(wedge, c.cut(c.circ(256, 256, 200), c.circ(256, 256, 64))))
    c.flat(blade, INK)
    c.flat(c.circ(256, 256, 40), INK)


def biohazard(c):
    c.paint(c.circ(256, 256, 236), (255, 225, 60), (240, 170, 20), ink=10, shade=.15)
    shape = np.full(c.x.shape, 1e9, np.float32)
    for a in (-90, 30, 150):
        r = np.radians(a)
        ox, oy = 256 + np.cos(r) * 78, 256 + np.sin(r) * 78
        ix, iy = 256 + np.cos(r) * 108, 256 + np.sin(r) * 108
        shape = np.minimum(shape, c.cut(c.circ(ox, oy, 92), c.circ(ix, iy, 62)))
    shape = c.cut(shape, c.circ(256, 256, 34))
    shape = np.minimum(shape, ring(c, 256, 256, 120, 16))
    c.flat(shape, INK)


def paw(c):
    c.paint(c.ell(256, 330, 120, 100), *ORANGE, ink=10, gloss=c.ell(210, 290, 24, 12, -20))
    for x, y, rot in ((120, 210, -25), (200, 130, -8), (312, 130, 8), (392, 210, 25)):
        c.paint(c.ell(x, y, 46, 60, rot), *ORANGE, ink=9)


ALL = {
    "trophy": trophy, "medal1": medal(GOLD, 1), "medal2": medal(SILVER, 2), "medal3": medal(BRONZE, 3), "fire": fire,
    "calendar": calendar, "lock": lock, "pause": pause, "question": question, "runner": runner, "shopkeeper": shopkeeper,
    "shoe": shoe, "bolt": flash, "house": house, "hand": hand, "controller": controller, "sparkles": sparkles,
    "trader": trader, "target": target, "magnifier": magnifier, "egg": egg, "siren": siren, "friends": friends, "download": download,
    "a_basement": a_basement, "a_arcade": a_arcade, "a_toy": a_toy, "a_pirate": a_pirate, "a_haunted": a_haunted,
    "a_cyber": a_cyber, "a_ninja": a_ninja, "a_robot": a_robot, "a_dragon": a_dragon, "a_space": a_space,
    "a_atlantis": a_atlantis, "a_pyramids": a_pyramids, "a_candy": a_candy, "a_frozen": a_frozen, "a_west": a_west,
    "a_jungle": a_jungle, "a_carnival": a_carnival, "a_skyway": a_skyway, "a_crystal": a_crystal, "a_cosmic": a_cosmic,
    "skull": skull, "radiation": radiation, "biohazard": biohazard, "paw": paw,
}

if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    names = sys.argv[2:] or list(ALL)
    for name in names:
        c = Canvas(512, 512)
        ALL[name](c)
        c.save(os.path.join(out, name + ".png"))
        print(name, end=" ", flush=True)
    # a contact sheet with the names under each picture, on a mid-grey so outlines show
    cols, cell = 8, 180
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell, rows * (cell + 24)), (70, 64, 96, 255))
    font = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 15)
    d = ImageDraw.Draw(sheet)
    for i, name in enumerate(names):
        im = Image.open(os.path.join(out, name + ".png")).resize((cell - 20, cell - 20), Image.LANCZOS)
        x, y = (i % cols) * cell, (i // cols) * (cell + 24)
        sheet.alpha_composite(im, (x + 10, y + 6))
        d.text((x + cell / 2, y + cell + 8), name, fill="white", font=font, anchor="mm")
    sheet.save(os.path.join(out, "_sheet.png"))
    print()
