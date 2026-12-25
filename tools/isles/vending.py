from common import *
def machine(s):  # the working vending machine, unchanged
    s.deco(7, 13, 4.4, 0, 6.5, 2, 'c4212f'); s.deco(5, 7.6, .3, -.8, 6.1, -.25, '1c2a4a')
    for r in range(3):
        for c in range(4): s.deco(.8, 1.5, .3, -2.7+c*1.25, 8.3-r*2.4, -.45, ('4ac3ff', 'ffc83d', 'ff5fa2')[r], 'n')
        s.deco(4.8, .25, .4, -.8, 7.3-r*2.4, -.5, 'd6d9de')
    s.deco(6.4, 1.9, .3, 0, 11.6, -.25, 'f4efe6'); s.deco(.8, 1.7, .4, 0, 11.6, -.4, 'ffc83d', 'n'); s.deco(1.2, 2.2, .3, 2.6, 7, -.3, '2f3138'); s.deco(4.6, 1.1, .3, -.8, 1.3, -.3, '17181c'); s.light(0, 2, -1.2, 'ff8a8a', 1.5)
def vending():  # roadside soda bar
    s = isle('vending', 18, -3, 5.3, 52)
    s.land(depth=8, ores=ORE)
    for x in range(-3, 4):
        for z in range(-2, 4): s.put('PolishedDiorite' if (x+z) % 2 else 'PolishedDeepslate', x, 0, z) if s.on(x, z) else None
    machine(s)
    s.box('Calcite', -3, 1, 3, 7, 4, 1); s.box('CrimsonPlanks', -3, 2, 3, 7, 1, 1)
    for x in (-3, 3): s.box('Calcite', x, 1, 2, 1, 4, 1)
    for i in range(8): s.pt(-3.5+i, 5, .6, 1, .24, 5.4, 'd3323a' if i % 2 == 0 else 'f4efe6'); s.pt(-3.5+i, 4.72, -2.05, 1, .5, .1, 'd3323a' if i % 2 == 0 else 'f4efe6')
    for x in (-3.4, 3.4): s.pt(x, 2.6, -1.8, .16, 4.4, .16, 'd6d9de')
    s.pt(0, 4.72, -2.13, 7.9, .07, .06, '4ae3ff', 'n'); s.pt(0, 4.93, -2.13, 7.9, .07, .06, 'ff5fa2', 'n')
    # roof sign: a big soda cup
    for i in range(7): w = 1.15+i*.13; s.pt(0, 5.32+i*.42, .2, w, .42, w, 'f4efe6' if i in (2, 3, 4) else 'd3323a')
    s.pt(0, 6.6, -.53, .5, .5, .1, 'ffc83d', 'n', (0, 0, 45)); s.pt(0, 8.14, .2, 2.2, .18, 2.2, 'f4efe6'); s.pt(0, 8.34, .2, 1.8, .22, 1.8, 'd6d9de')
    s.pt(.3, 9.15, .2, .22, 1.6, .22, 'ff5fa2', 'n', (0, 0, -10)); s.pt(.78, 9.98, .2, .9, .22, .22, 'ff5fa2', 'n', (0, 0, 14)); s.light(0, 6.5, -1.5, 'ff7ab8', 1.2)
    for x in (-2.4, -1.5, 1.6, 2.5): s.pt(x, .75, -1.2, .12, .5, .12, 'd6d9de'); s.pt(x, 1.05, -1.2, .5, .16, .5, 'd3323a')
    back = sorted((p for p in s.top if p[1] >= 4 and (p[0], s.g(*p)+1, p[1]) not in s.b), key=lambda p: p[0])
    s.tree(*back[0], 6, 'JungleLog', r=2); s.tree(*back[-1], 5, 'JungleLog', r=1.9); s.torch(3, -3); s.torch(-3, -3)
    s.pt(2.6, 1.2, 1.6, 1, 1.4, .8, '2f8f8a'); s.pt(2.6, 1.95, 1.6, 1.06, .1, .86, 'd6d9de')
    s.path([(0, -6), (0, -2)]); s.bush(-2, -4) if s.on(-2, -4) else 0
    s.vines(.42); s.grass(.2, size=.3); s.flowers(18, ['ff8fb5', 'ffd54a', '7fd0ff']); s.chunk(7, -3, 4, 1.4); return s
if __name__ == '__main__': save(vending())
