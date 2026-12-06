# Generates MeowtownCore/BuiltInEvents.swift: every year-one event, with 16x16 icons drawn as 8x8 grids at 2x.
PAL = dict(K=0x3B2A2A, R=0xC8312F, r=0xE24B4A, D=0xA8241F, Y=0xF2C14E, y=0xBA7517, O=0xE8862A, o=0xF6B26B,
           G=0x639922, g=0x3B6D11, L=0x97C459, B=0x6E4529, b=0xA9744A, P=0xF4C0D1, p=0xD4537E, W=0xFFF7EE,
           w=0xD9C6B2, U=0x5B8DEF, u=0x2F5FB3, s=0xB5D4F4, V=0x8E6CC9, C=0xF6E3C6, N=0x8A8A8A, n=0xC9C9C9)

def rects(grid):
    assert len(grid) == 8 and all(len(r) == 8 for r in grid), grid
    out = []
    for y, row in enumerate(grid):
        x = 0
        while x < 8:
            ch = row[x]
            if ch == '.': x += 1; continue
            x2 = x
            while x2 + 1 < 8 and row[x2 + 1] == ch: x2 += 1
            out.append(f"PixelRect({x*2}, {y*2}, {(x2-x+1)*2}, 2, 0x{PAL[ch]:06X})")
            x = x2 + 1
    return out

def item(id_, name, grid=None, raw=None):
    rs = raw if raw is not None else rects(grid)
    body = ",\n                ".join(rs)
    return f'EventItem(id: "{id_}", name: LocalizedText("{name}"), art: [\n                {body}])'

# Lunar New Year items keep their original hand-made art.
LNY = {
 "lny.mandarin": ("Mandarin orange", ["PixelRect(4, 5, 8, 8, 0xE8862A)", "PixelRect(5, 4, 6, 10, 0xE8862A)", "PixelRect(6, 6, 2, 2, 0xF6B26B)", "PixelRect(7, 2, 2, 2, 0x3B6D11)", "PixelRect(9, 2, 3, 2, 0x639922)"]),
 "lny.redPacket": ("Red packet", ["PixelRect(4, 2, 8, 12, 0xC8312F)", "PixelRect(4, 2, 8, 3, 0xA8241F)", "PixelRect(7, 6, 2, 2, 0xF2C14E)", "PixelRect(6, 9, 4, 1, 0xF2C14E)"]),
 "lny.plumBlossom": ("Plum blossom", ["PixelRect(3, 11, 10, 1, 0x6E4529)", "PixelRect(9, 7, 1, 4, 0x6E4529)", "PixelRect(4, 8, 3, 3, 0xF4C0D1)", "PixelRect(5, 9, 1, 1, 0xD4537E)", "PixelRect(10, 4, 3, 3, 0xF4C0D1)", "PixelRect(11, 5, 1, 1, 0xD4537E)"]),
 "lny.drum": ("Little drum", ["PixelRect(4, 5, 8, 7, 0xC8312F)", "PixelRect(4, 4, 8, 1, 0xF2C14E)", "PixelRect(4, 12, 8, 1, 0xF2C14E)", "PixelRect(5, 6, 1, 5, 0xF6E3C6)", "PixelRect(10, 6, 1, 5, 0xF6E3C6)"]),
 "lny.knot": ("Lucky knot", ["PixelRect(7, 1, 2, 3, 0xC8312F)", "PixelRect(5, 4, 6, 6, 0xC8312F)", "PixelRect(7, 6, 2, 2, 0xF2C14E)", "PixelRect(6, 10, 1, 4, 0xC8312F)", "PixelRect(9, 10, 1, 4, 0xC8312F)"]),
}
GOAT = ["PixelRect(4, 6, 8, 5, 0xF2C14E)", "PixelRect(10, 3, 4, 4, 0xF2C14E)", "PixelRect(13, 2, 1, 2, 0xBA7517)", "PixelRect(11, 2, 1, 1, 0xBA7517)", "PixelRect(4, 11, 1, 3, 0xBA7517)", "PixelRect(6, 11, 1, 3, 0xBA7517)", "PixelRect(9, 11, 1, 3, 0xBA7517)", "PixelRect(11, 11, 1, 3, 0xBA7517)", "PixelRect(12, 4, 1, 1, 0x3B2A2A)"]
lny_finds = [item(k, n, raw=r) for k, (n, r) in LNY.items()]

EVENTS = []
def ev(var, id_, name, blurb, start, end, finds, visitor, keepsake, after):
    EVENTS.append(dict(var=var, id=id_, name=name, blurb=blurb, start=start, end=end, finds=finds, visitor=visitor, keepsake=keepsake, after=after))

# Room decorations, in 320 x 240 scene pixels, hung along the top of the living room.
def lanterns(body, light, band):
    r = [(0, 6, 320, 1, 0x3B2A2A)]
    for x in (30, 95, 160, 225, 290):
        r += [(x+4, 7, 1, 4, 0x3B2A2A), (x, 11, 9, 12, body), (x+2, 12, 3, 10, light), (x, 11, 9, 1, band), (x, 22, 9, 1, band), (x+4, 23, 1, 4, band)]
    return r
def bunting(colours):
    r = [(0, 6, 320, 1, 0x3B2A2A)]
    for i, x in enumerate(range(6, 314, 22)):
        c = colours[i % len(colours)]
        r += [(x, 7, 12, 3, c), (x+2, 10, 8, 3, c), (x+4, 13, 4, 3, c)]
    return r
def fairy(colours):
    r = [(0, 8, 320, 1, 0x3B2A2A)]
    for i, x in enumerate(range(10, 320, 20)):
        r += [(x, 9, 1, 2, 0x3B2A2A), (x-1, 11, 3, 4, colours[i % len(colours)])]
    return r
def floor_pumpkins():
    r = []
    for x in (18, 270):
        r += [(x+6, 196, 2, 4, 0x3B6D11), (x, 200, 16, 12, 0xE8862A), (x+4, 200, 1, 12, 0xF6B26B), (x+10, 200, 1, 12, 0xF6B26B)]
    return r
DECOR = {
  "lunarNewYear": lanterns(0xC8312F, 0xE24B4A, 0xF2C14E),
  "lunarNewYear2028": lanterns(0xC8312F, 0xE24B4A, 0xF2C14E),
  "gardenWeek2027": bunting([0x97C459, 0xF4C0D1, 0xF2C14E]),
  "thankYouWeek2027": bunting([0xF4C0D1, 0xD4537E, 0xFFF7EE]),
  "rainyDays2027": bunting([0x5B8DEF, 0xB5D4F4, 0xF2C14E]),
  "catDay2027": bunting([0xE8862A, 0xFFF7EE, 0x3B2A2A]),
  "midAutumn2027": lanterns(0xF2C14E, 0xFFF0B3, 0xBA7517),
  "pumpkinPatch2027": bunting([0xE8862A, 0x8E6CC9, 0xBA7517]),
  "winterLights2027": fairy([0xF2C14E, 0xE24B4A, 0x5B8DEF, 0x639922]),
  "anniversary2028": bunting([0x5B8DEF, 0xF2C14E, 0xE24B4A, 0xF4C0D1]),
}

ev("lunarNewYear2027", "lunarNewYear", "Lunar New Year",
   "Red lanterns are going up all over town. Reach your goal to find something festive each day.",
   "2027-02-01", "2027-02-20", lny_finds, ("Ang Ang", "Dances in on big walking days", "orangeWhite"),
   item("lny.goat", "Golden goat", raw=GOAT), 7)

ev("gardenWeek2027", "gardenWeek2027", "Garden week",
   "Everything's sprouting. Reach your goal to bring something home for the garden each day.",
   "2027-04-17", "2027-04-30", [
    item("garden.seeds", "Seed packet", ["..CCCC..", ".CGGGGC.", ".CGLLGC.", ".CGGGGC.", ".CCCCCC.", ".CbbbbC.", ".CbbbbC.", ".CCCCCC."]),
    item("garden.wateringCan", "Watering can", ["......U.", "..UUUU.U", ".UsssUU.", "UUsssU..", ".UUUUU..", ".UUUUU..", "..UUU...", "........"]),
    item("garden.sprout", "Sprout", ["...G.G..", "..GLGLG.", "...GgG..", "....g...", "....g...", ".bBBBBb.", "..BBBB..", "..BBBB.."]),
    item("garden.ladybird", "Ladybird", ["...KK...", "..KRRK..", ".RRKRRR.", ".RKRRKR.", ".RRKRRR.", ".RKRRKR.", "..RRRR..", "........"]),
    item("garden.gloves", "Garden gloves", [".G.G.G..", ".GGGGG.G", ".GGGGGGG", ".GGGGGG.", ".GLLLLG.", ".GGGGG..", ".ggggg..", "........"]),
   ], ("Clover", "Naps in flower pots", "tabby"),
   item("garden.greenhouse", "Little greenhouse", ["...nn...", "..nssn..", ".nssssn.", "nsGsGssn", "nsGLGLsn", "nBBBBBBn", "nBBBBBBn", "nnnnnnnn"]), 7)

ev("thankYouWeek2027", "thankYouWeek2027", "Thank-you week",
   "A week for saying thanks. Reach your goal to find something to give each day.",
   "2027-05-03", "2027-05-09", [
    item("thanks.card", "Thank-you card", ["........", "PPPPPPPP", "PWWWWWWP", "PWpWWpWP", "PWWppWWP", "PWWWWWWP", "PPPPPPPP", "........"]),
    item("thanks.ribbon", "Ribbon", ["........", ".pp..pp.", "pPPppPPp", ".ppPPpp.", "...pp...", "..p..p..", ".p....p.", "........"]),
    item("thanks.posy", "Posy", ["..P.p...", ".PpPpP..", "..GPGp..", "...GG...", "...GG...", "..YYYY..", "...YY...", "........"]),
    item("thanks.teacup", "Teacup", ["...n.n..", "....n...", ".WWWWW..", ".WUUUWWW", ".WWWWW.W", ".WWWWWWW", "..WWW...", "nnnnnnn."]),
    item("thanks.heart", "Paper heart", ["........", ".pp.pp..", "pPPpPPp.", "pPPPPPp.", ".pPPPp..", "..pPp...", "...p....", "........"]),
   ], ("Posy", "Delivers little notes", "calico"),
   item("thanks.basket", "Flower basket", [".P.p.Y..", "PpPpYpP.", ".GPGpG..", "bbbbbbbb", ".bBbBbB.", ".BbBbBb.", "..bbbb..", "........"]), 5)

ev("rainyDays2027", "rainyDays2027", "Rainy-day cosy",
   "Rainy season is here. Walk when it suits you and find something cosy for indoors each day.",
   "2027-06-07", "2027-06-20", [
    item("rain.umbrellaStand", "Umbrella stand", ["...U....", "..UUU...", ".UuUuU..", "...K....", "...K....", ".NNNNN..", ".NnnnN..", ".NNNNN.."]),
    item("rain.raincoat", "Raincoat", ["..YYYY..", ".YYYYYY.", "YYYyYYYY", "YYYyYYYY", ".YYyYYY.", ".YYyYYY.", ".YYYYYY.", "........"]),
    item("rain.boots", "Puddle boots", ["........", ".RR..RR.", ".RR..RR.", ".RR..RR.", ".RRR.RRR", "RRRRRRRR", "ssssssss", "........"]),
    item("rain.cocoa", "Cocoa", ["..n.n...", "...n....", ".UBBBU..", ".UUUUUUU", ".UUUUU.U", ".UUUUUUU", "..UUUU..", "........"]),
    item("rain.paperBoat", "Paper boat", ["........", "...W....", "...WW...", "..WWWW..", "nWWWWWWn", ".nWWWWn.", "ssssssss", "........"]),
   ], ("Drip", "Watches the rain from the window", "blueGrey"),
   item("rain.cushion", "Window seat cushion", ["........", ".UUUUUU.", "UsUsUsUU", "UUUUUUUU", "UsUsUsUU", ".UUUUUU.", "........", "........"]), 7)

ev("catDay2027", "catDay2027", "International Cat Day",
   "8 August is Cat Day. Reach your goal to find a treat for every cat in town.",
   "2027-08-02", "2027-08-08", [
    item("catday.mouse", "Toy mouse", ["........", "......n.", ".nnnn.n.", "nnnnnn..", "nKnnnnn.", "nnnnnn..", "..P.....", "........"]),
    item("catday.feather", "Feather wand", ["......Pp", "....PPp.", "...Pp...", "..b.....", ".b......", "b.......", "........", "........"]),
    item("catday.catnip", "Catnip", ["..G..G..", ".GLG.GL.", "..GLGLG.", "...GLG..", "....g...", "....g...", "....g...", "........"]),
    item("catday.box", "Cardboard box", ["b......b", ".b....b.", "bBBBBBBb", "BbbbbbbB", "BbbbbbbB", "BbbbbbbB", "BBBBBBBB", "........"]),
    item("catday.bellBall", "Bell ball", ["...RR...", "..RRRR..", ".RRRRRR.", "RRYYYYRR", "RRYKKYRR", ".RRYYRR.", "..RRRR..", "........"]),
   ], ("Biscuit", "Brings the neighbourhood cats along", "cream"),
   item("catday.medal", "Cat Day medal", ["..U..U..", "...UU...", "...UU...", "..YYYY..", ".YyYYyY.", ".YYKKYY.", ".YYYYYY.", "..YYYY.."]), 5)

ev("midAutumn2027", "midAutumn2027", "Mid-Autumn",
   "The moon is full on 15 September. Reach your goal to find something for the lantern walk.",
   "2027-09-06", "2027-09-19", [
    item("moon.mooncake", "Mooncake", ["........", "..yyyy..", ".yYYYYy.", ".yYyyYy.", ".yYyyYy.", ".yYYYYy.", "..yyyy..", "........"]),
    item("moon.rabbitLantern", "Rabbit lantern", [".W..W...", ".W..W...", ".WWWW...", "WWRWWW..", "WWWWWWW.", "WWWWWWp.", ".W..W...", "........"]),
    item("moon.osmanthus", "Osmanthus", ["........", ".Y..Y...", "YyY.YyY.", ".Y.G.Y..", "...G....", "..G.Y...", ".G.YyY..", "....Y..."]),
    item("moon.pomelo", "Pomelo", ["...g....", "..gG....", ".LLLLL..", "LLLLLLL.", "LLGLLLL.", "LLLLLLL.", ".LLLLL..", "........"]),
    item("moon.teaSet", "Tea set", ["........", "..W.....", ".WWW..W.", "WWUWW.WW", "WWWWW...", ".WWW..W.", "........", "nnnnnnnn"]),
   ], ("Luna", "Loves the full moon", "silver"),
   item("moon.lantern", "Moon lantern", ["...K....", "..YYYY..", ".YYYYYY.", "YYYYYyYY", "YYYyYYYY", "YYYYYYYY", ".YYYYYY.", "..YYYY.."]), 7)

ev("pumpkinPatch2027", "pumpkinPatch2027", "Pumpkin patch",
   "Pumpkins and cosy scarves all over town. Reach your goal to find something autumnal each day.",
   "2027-10-24", "2027-10-31", [
    item("pumpkin.pumpkin", "Pumpkin", ["...g....", "...g....", ".OOOOOO.", "OoOOoOOO", "OoOOoOOO", "OoOOoOOO", ".OOOOOO.", "........"]),
    item("pumpkin.scarf", "Knitted scarf", ["........", "RRRRRRR.", "RWWWWWR.", "RRRRRRR.", ".....RR.", ".....RW.", ".....RR.", ".....RW."]),
    item("pumpkin.acorn", "Acorn", ["...b....", ".BBBBBB.", ".BbBbBB.", "..OOOO..", "..OOOO..", "..OOOO..", "...OO...", "........"]),
    item("pumpkin.apple", "Apple", ["....g...", "...gL...", ".RRRRRR.", "RRrRRRRR", "RrRRRRRR", "RRRRRRRR", ".RRRRRR.", "..RR.RR."]),
    item("pumpkin.blanket", "Cosy blanket", ["........", "VVVVVVVV", "VCVCVCVC", "VVVVVVVV", "CVCVCVCV", "VVVVVVVV", "p.p.p.p.", "........"]),
   ], ("Pip", "Dressed as a pumpkin", "black"),
   item("pumpkin.bed", "Pumpkin bed", ["........", "...g....", ".OOOOOO.", "OOWWWWOO", "OWWWWWWO", "OOOOOOOO", ".OOOOOO.", "........"]), 5)

ev("winterLights2027", "winterLights2027", "Winter lights",
   "Fairy lights are twinkling in every window. Reach your goal to find something sparkly each day.",
   "2027-12-10", "2027-12-31", [
    item("winter.fairyLights", "Fairy lights", ["KKKKKKKK", ".Y..R..U", ".Y..R..U", "....G...", "....G...", "........", "........", "........"]),
    item("winter.snowGlobe", "Snow globe", ["..ssss..", ".sWsssW.", ".ssGGss.", ".sGGGGs.", "..ssss..", ".BBBBBB.", "BBBBBBBB", "........"]),
    item("winter.gingerbread", "Gingerbread", ["...bb...", "..bKKb..", "..bbbb..", "bbbWbbbb", ".bbWbb..", ".bbbbb..", ".bb.bb..", "........"]),
    item("winter.mitten", "Mitten", ["..UUU...", ".UUUUU..", ".UUUUUU.", "UUUUUUU.", "UUUUUUU.", ".UUUUU..", ".WWWWW..", "........"]),
    item("winter.star", "Star", ["...Y....", "...Y....", "YYYYYYY.", ".YYYYY..", "..YYY...", ".YY.YY..", "Y.....Y.", "........"]),
   ], ("Frost", "Snuggles up by the fairy lights", "white"),
   item("winter.twinklyStar", "Twinkly star", ["...Y....", "..YyY...", "YYYYYYYY", ".YYyYYY.", "..YYYY..", ".YY..YY.", "YY....YY", "........"]), 7)

ev("anniversary2028", "anniversary2028", "One year of Meowtown",
   "Meowtown is turning one. Reach your goal to find something for the party each day.",
   "2028-01-10", "2028-01-19", [
    item("party.hat", "Party hat", ["...Y....", "...P....", "..PPU...", "..PUP...", ".PPUPP..", ".PUPPU..", "PPPPPPP.", "........"]),
    item("party.cake", "Cake", ["...R....", "...Y....", ".WWWWWW.", ".PPPPPP.", ".WWWWWW.", ".CCCCCC.", "nnnnnnnn", "........"]),
    item("party.balloon", "Balloon", ["..RRR...", ".RrRRR..", ".RRRRR..", ".RRRRR..", "..RRR...", "...R....", "...K....", "....K..."]),
    item("party.confetti", "Confetti", ["R...U...", "..Y...P.", ".G...R..", "U...Y...", "..P...G.", "Y...U...", "..R...Y.", "........"]),
    item("party.photoFrame", "Photo frame", ["BBBBBBBB", "BssssssB", "BssYsssB", "BsGGsssB", "BGGGGGGB", "BGGGGGGB", "BBBBBBBB", "........"]),
   ], ("Colin", "The meownager, here to say thank you", "ginger"),
   item("party.rosette", "Anniversary rosette", [".UU.UU..", "UUUUUUU.", "UUYYYUU.", ".UYyYU..", "UUYYYUU.", ".UUUUU..", ".R...R..", "R.....R."]), 5)

ev("lunarNewYear2028", "lunarNewYear2028", "Lunar New Year",
   "Lunar New Year is back. Find any festive things you missed last year, and a new keepsake for the Year of the Monkey.",
   "2028-01-20", "2028-02-09", lny_finds, ("Ang Ang", "Dances in on big walking days", "orangeWhite"),
   item("lny.monkey", "Golden monkey", ["..yy....", ".yYYy...", ".YKYK...", ".YYYY.y.", "..YYYYy.", ".YYYYY..", ".Y..Y...", "........"]), 7)

out = ['import Foundation', '',
 '// Generated by tools/gen_events.py: edit the script, not this file.', '',
 '/// The year-one events, built into the app so they work offline and need no CloudKit. A CloudKit copy with a',
 '/// higher version replaces one of these, and new events can still arrive from CloudKit (docs/EVENTS.md).',
 '/// Items keep their ids from year to year, so a returning event carries on with what you missed.',
 'public enum BuiltInEvents {']
out.append('    public static let all: [GameEvent] = [' + ', '.join(e['var'] for e in EVENTS) + ']')
out.append('')
out.append('    /// Kept for tests and older references: the first event, Lunar New Year 2027 (Year of the Goat).')
out.append('    public static var lunarNewYear2027: GameEvent { lunarNewYear2027Event }')
out.append('')
for e in EVENTS:
    vname = e['var'] + ('Event' if e['var'] == 'lunarNewYear2027' else '')
    vn, vnote, coat = e['visitor']
    finds = ",\n            ".join(e['finds'])
    out.append(f'''    public static let {vname} = GameEvent(
        id: "{e['id']}",
        version: 1,
        name: LocalizedText("{e['name']}"),
        blurb: LocalizedText("{e['blurb']}"),
        start: "{e['start']}",
        end: "{e['end']}",
        finds: [
            {finds}
        ],
        visitor: EventVisitor(name: LocalizedText("{vn}"), note: LocalizedText("{vnote}"), coat: Coat.{coat}.rawValue),
        keepsake: {e['keepsake']},
        keepsakeAfter: {e['after']},
        decor: [{", ".join(f"PixelRect({x}, {y}, {w}, {h}, 0x{c:06X})" for x, y, w, h, c in DECOR[e['id']])}]
    )
''')
out.append('}')
src = "\n".join(out).replace('public static let all: [GameEvent] = [lunarNewYear2027,', 'public static let all: [GameEvent] = [lunarNewYear2027Event,')
open('/home/claude/meowtown/Packages/MeowtownCore/Sources/MeowtownCore/BuiltInEvents.swift', 'w').write(src + "\n")
print(len(EVENTS), "events")
