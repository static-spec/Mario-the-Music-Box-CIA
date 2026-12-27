"""Build the patch and write the faster player code: apply.py <code.bin in> <code.bin out>"""
import os, struct, subprocess, sys
src, out = sys.argv[1], sys.argv[2]
B = 0x100000; CAVE, CAVE_END = 0x101000, 0x1024c4
SYM = dict(get_data=0x4bdbbc, get_width=0x4bdbd0, get_height=0x4bdbe4, get_stride=0x4bdbf8, get_solid=0x4bdc58, MAGIC=0xff4d4246)
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '')
P = 'arm-none-eabi-'
XP = 'noxp' not in sys.argv          # RPG Maker XP behaviour: hooks.c
if XP: SYM['MAGIC'] = 0xff4e4f54
subprocess.check_call([P + 'as', '-mcpu=mpcore', '-o', D + 'p.o', D + 'patch.S'] + ['--defsym=%s=0x%x' % ('MAGIC', SYM['MAGIC'])] + (['--defsym=XP=1'] if XP else []))
BACK = {'a_%x' % a: a for a in (0x1b65f8, 0x1b65b4, 0x1b640c, 0x221a44, 0x33592c, 0x250db4, 0x142a30, 0x2cf880, 0x2064e8)}
if XP:
    subprocess.check_call([P + 'as', '-mcpu=mpcore', '-o', D + 'glue.o', D + 'glue.S'])
    subprocess.check_call([P + 'gcc', '-mcpu=mpcore', '-marm', '-mfloat-abi=hard', '-Os', '-ffreestanding', '-ffunction-sections', '-fno-builtin', '-Wall', '-c', '-o', D + 'hooks.o', D + 'hooks.c'])
    SYM.update(BACK)
CAVE2, CAVE2_END = 0x29e000, 0x29ee00          # body of the test-play debug screen, which a normal start never opens
open(D + 'p.ld', 'w').write('SECTIONS { .one 0x%x : { %sp.o(.text*) %shooks.o(.text.tone_state .text.fog_hold) } .two 0x%x : { %sglue.o(.text*) %shooks.o(.text* .rodata*) } /DISCARD/ : { *(.ARM.*) *(.comment) } }' % (CAVE, D, D, CAVE2, D, D))
subprocess.check_call([P + 'ld', '-T', D + 'p.ld', '-o', D + 'p.elf', D + 'p.o'] + ([D + 'glue.o', D + 'hooks.o'] if XP else []) + ['--defsym=%s=0x%x' % (k, v) for k, v in SYM.items() if k != 'MAGIC'])
blobs = []
for sec, at, end in (('.one', CAVE, CAVE_END), ('.two', CAVE2, CAVE2_END)):
    subprocess.check_call([P + 'objcopy', '-O', 'binary', '-j', sec, D + 'p.elf', D + 'p.bin'])
    b_ = open(D + 'p.bin', 'rb').read() if XP or sec == '.one' else b''
    assert at + len(b_) <= end, (sec, len(b_), end - at)
    blobs.append((at, b_))
syms = {l.split()[2]: int(l.split()[0], 16) for l in subprocess.check_output([P + "nm", D + "p.elf"], text=True).splitlines() if len(l.split()) == 3}
c = bytearray(open(src, 'rb').read())
def word(a, old, new):
    got = struct.unpack_from('<I', c, a - B)[0]
    assert old is None or got == old, '%x holds %08x, expected %08x' % (a, got, old)
    struct.pack_into('<I', c, a - B, new)
def branch(a, old, to, link=False):
    word(a, old, (0xeb000000 if link else 0xea000000) | (((to - a - 8) >> 2) & 0xffffff))
for at, b_ in blobs:
    c[at - B:at - B + len(b_)] = b_
branch(0x102cd4, 0xe92d4ff0, syms['over'])                        # pixman over_8888_8888
branch(0x36c57c, 0xebf7540e, syms['conv'], True)                  # CtrUi::UpdateDisplay: BlitFast
branch(0x103948, 0xe92d4ff0, syms['over_n'])                      # pixman over_8888_n_8888
for t, dst in ((0x90ba70, 0x20028888), (0x90ba90, 0x20020888)):   # table rows for a colour order the player never uses: now "opaque picture at a fixed strength"
    word(t + 4, 0x20038888, 0x20020888); word(t + 20, {0x20028888: 0x20038888, 0x20020888: 0x20030888}[dst], dst); word(t + 28, 0x4e2e64, syms['wrap_solid'])
if 'nofile' not in sys.argv:
    for a, r, n in ((0x18c040, 0xe3a02a01, 0xe3a02902), (0x18c168, 0xe2841a01, 0xe2841902), (0x18c1e4, 0xe2843a01, 0xe2843902), (0x18c27c, 0xe2853a01, 0xe2853902),
                    (0x18c760, 0xe2852a01, 0xe2852902), (0x18c7fc, 0xe2843a01, 0xe2843902), (0x18c89c, 0xe2843a01, 0xe2843902), (0x18d27c, 0xe2843a01, 0xe2843902)):
        word(a, r, n)                                             # file buffer 4 KB -> 32 KB
    for a in (0x18c03c, 0x18c074, 0x18c144, 0x18c16c, 0x18c17c, 0x18c1e8, 0x18c1f4, 0x18c280, 0x18c284, 0x18c764, 0x18c768, 0x18c800, 0x18c804, 0x18c8a0, 0x18c8a4, 0x18d280, 0x18d288):
        w = struct.unpack_from('<I', c, a - B)[0]
        assert w & 0xfff == 0x2d, hex(a)
        struct.pack_into('<I', c, a - B, w + 64 - 45)             # and aligned
    for a in (0x189208, 0x1897a0, 0x18c8bc):
        word(a, 0x1030, 0x8000 + 64)
branch(0x66af60, 0xe352000f, syms['fast_memcpy']); branch(0x66bfa8, 0xe3100003, syms['fast_memset'])      # memcpy, memset
word(0x90ffd4, 0x8000, 0x40000)                                   # main stack 32 KB -> 256 KB: loading a save from inside a room runs over the old one
word(0x145a64, 0xe352060a, 0xe3520628)                            # image cache 10 MB -> 40 MB
branch(0x145a68, 0x9a00004f, 0x145bc0); struct.pack_into('<I', c, 0x145a68 - B, struct.unpack_from('<I', c, 0x145a68 - B)[0] & 0x0fffffff | 0x90000000)   # below the limit: keep
word(0x134c10, 0xe3530603, 0xe353060c)                            # sound cache 3 MB -> 12 MB
word(0x134c38, 0xaaffffea, 0xeaffffea)                            # below the limit: keep
if XP:
    NOP = 0xe320f000
    bl = lambda a, old, f, cond=0xe: word(a, old, (cond << 28 | 0x0b000000) | (((syms[f] - a - 8) >> 2) & 0xffffff))
    b = lambda a, old, f, cond=0xe: word(a, old, (cond << 28 | 0x0a000000) | (((syms[f] - a - 8) >> 2) & 0xffffff))
    # walking and jumping pace, leg animation (tables: frames per step picture while walking / on the spot, jump distance per frame)
    word(0x1b578c, 0xe3a01001, 0xe1a00004); bl(0x1b5790, 0xe5933038, 'step'); word(0x1b5794, 0xe5942000, 0xe1a01000); word(0x1b5798, 0xe0833001, 0xe5942000); word(0x1b57a4, 0xe1a01311, NOP)
    for t, old, new in ((0x78745c, (12, 10, 8, 6, 5, 4), (17, 15, 14, 11, 9, 8)), (0x787474, (16, 12, 10, 8, 7, 6), (26, 23, 20, 17, 14, 11)), (0x7874d4, (8, 12, 16, 24, 32, 64), (4, 6, 9, 13, 18, 36))):
        for k in range(6): word(t + 4 * k, old[k], new[k])
    # scripted walks
    bl(0x1b65e8, 0xc3a02000, 'h_delay', 0xc); b(0x1b6624, 0x8afffff3, 'h_newcmd', 8)
    b(0x1b6638, 0xe59f19f4, 'h_toward'); b(0x1b6694, 0xe59f1998, 'h_away')
    word(0x1b6d04, 0xc3a02014, 0xc3a02003); word(0x1b6d08, 0xd2822014, 0xd2822003)
    bl(0x1ceec0, 0xe5923044, 'h_refresh'); word(0x1cf494, 0x0a00001d, NOP)
    bl(0x222c80, None, 'h_corner'); bl(0x223f34, None, 'foot')
    # camera
    b(0x204f84, 0xe59f2014, 'h_camx'); b(0x204fb8, 0xe59f2014, 'h_camy')
    b(0x250db0, 0xe3a04000, 'h_tick'); bl(0x2d9770, None, 'h_panx'); bl(0x2d977c, None, 'h_pany')
    word(0x2cfc24, 0x5a000000, 0x7d000000)      # flashes cover the pictures, not the text box
    word(0x13df20, 0xe3a0346e, 0xe3a0344b)      # animations take part in the screen tone
    b(0x142ac8, None, 'h_pictone'); b(0x2cf808, 0xe590701c, 'h_flash')
    # the game's own menus
    b(0x2064e4, 0xe92d47f0, 'h_map'); b(0x222b80, 0xeaff582f, 'menu')
    # text: 20 letters a second, A shows the rest, one sound per letter
    bl(0x335770, 0xe59431a4, 'h_skip'); word(0x336358, 0x91c938, 0x9cff24); word(0x335f80, None, 0xe3a00001)
    word(0x33590c, None, NOP); word(0x335920, 0xe28cc001, 0xe3a0c003); b(0x335928, 0xe580c1a4, 'h_talk')
open(out, 'wb').write(c)
print('patched: %s' % ', '.join('%d bytes at %x' % (len(b_), at) for at, b_ in blobs))
