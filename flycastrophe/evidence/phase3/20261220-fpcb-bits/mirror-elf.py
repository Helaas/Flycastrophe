#!/usr/bin/env python3
"""Writes four tiny SH4 programs that jump to themselves through a register, for the block lookup by pc.

  mirror-elf.py OUTDIR   ->  loop-8c.elf loop-8d.elf (no MMU)  loop-8c-mmu.elf loop-8d-mmu.elf (MMU on)

The -8d ones run from RAM's second 16 MB mirror (0x8D010100), the -8c ones are the same from 0x8C010100.
The MMU ones carry the string by which Flycast knows Windows CE's kernel, so that it turns its full MMU on.
An .elf boots with the emulated BIOS at 0x8C010000. The loop counts in r1 and stores the count at 0x8C020000."""
import os, struct, sys

BASE, LOOP, COUNT, MMUCR = 0x8C010000, 0x100, 0x8C020000, 0xFF000010


def program(target, mmu):
    ops = [0xD000, 0xD200, 0xE101]               # mov.l lit0,r0; mov.l lit1,r2; mov #1,r1
    if mmu:
        ops += [0xD300, 0x2312] + [0x0009] * 8   # mov.l lit2,r3; mov.l r1,@r3 (MMUCR.AT)
    ops += [0x402B, 0x0009]                      # jmp @r0; nop
    if len(ops) % 2:
        ops.append(0x0009)
    lits, first = [target, COUNT, MMUCR], len(ops) * 2
    for i, op in enumerate(ops):
        if op & 0xF0FF == 0xD000:
            n = {0: 0, 2: 1, 3: 2}[op >> 8 & 15]
            ops[i] = op | (first + n * 4 - ((i * 2 + 4) & ~3)) // 4
    image = bytearray(0x1200)
    code = struct.pack(f'<{len(ops)}H3I', *ops, *lits)
    image[:len(code)] = code
    image[LOOP:LOOP + 8] = struct.pack('<4H', 0x7101, 0x2212, 0x402B, 0x0009)  # add #1,r1; mov.l r1,@r2; jmp @r0; nop
    if mmu:
        magic = 'SH-4 Kernel'.encode('utf-16-le')
        image[0x10A8:0x10A8 + len(magic)] = magic
    ehdr = struct.pack('<16sHHIIIIIHHHHHH', b'\x7fELF\x01\x01\x01' + bytes(9), 2, 42, 1, BASE, 52, 84, 0, 52, 32, 1, 40, 1, 0)  # one empty section: libelf wants one
    phdr = struct.pack('<8I', 1, 0x1000, BASE, BASE, len(image), len(image), 7, 0x1000)
    return (ehdr + phdr).ljust(0x1000, b'\0') + bytes(image)


os.makedirs(sys.argv[1], exist_ok=True)
for name, top in (('8c', 0x8C000000), ('8d', 0x8D000000)):
    for mmu in (False, True):
        with open(os.path.join(sys.argv[1], f'loop-{name}{"-mmu" if mmu else ""}.elf'), 'wb') as f:
            f.write(program(top + 0x10000 + LOOP, mmu))
