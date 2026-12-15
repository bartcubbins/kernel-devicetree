#!/usr/bin/env python3
"""ufdt_apply_overlay only says that the fixups failed. This checks every
reference in the overlay's __fixups__ (to labels of the base device tree) and
__local_fixups__ (to its own nodes) and prints each bad one as
"<fragment target>/<node> : <property>: <what is wrong>".

Usage: dtbo_check.py <base.dtb> <overlay.dtbo>
"""

import struct
import sys

FDT_MAGIC = 0xD00DFEED
FDT_BEGIN_NODE, FDT_END_NODE, FDT_PROP, FDT_NOP, FDT_END = 1, 2, 3, 4, 9


def parse(path):
    """{node path: {property: value}} of a flattened device tree."""
    with open(path, "rb") as f:
        blob = f.read()
    magic, _, off_struct, off_strings = struct.unpack_from(">4I", blob, 0)
    if magic != FDT_MAGIC:
        sys.exit("{}: not a device tree blob".format(path))
    nodes, stack, pos = {}, [], off_struct
    while True:
        (token,) = struct.unpack_from(">I", blob, pos)
        pos += 4
        if token == FDT_BEGIN_NODE:
            end = blob.index(b"\0", pos)
            name = blob[pos:end].decode()
            pos = (end + 4) & ~3
            node = "/" if not stack else stack[-1].rstrip("/") + "/" + name
            nodes[node] = {}
            stack.append(node)
        elif token == FDT_END_NODE:
            stack.pop()
        elif token == FDT_PROP:
            length, nameoff = struct.unpack_from(">2I", blob, pos)
            start = off_strings + nameoff
            name = blob[start:blob.index(b"\0", start)].decode()
            nodes[stack[-1]][name] = blob[pos + 8:pos + 8 + length]
            pos = (pos + 8 + length + 3) & ~3
        elif token == FDT_END:
            return nodes
        elif token != FDT_NOP:
            sys.exit("{}: bad token {}".format(path, token))


def strings(value):
    return [s.decode() for s in value.split(b"\0") if s]


def cells(value):
    return list(struct.unpack(">{}I".format(len(value) // 4), value))


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    base, overlay = parse(sys.argv[1]), parse(sys.argv[2])
    symbols = set(base.get("/__symbols__", {}))
    # "<path>:<property>:<offset>" -> label, of the references to the base
    fixups = {
        ref: label
        for label, value in overlay.get("/__fixups__", {}).items()
        for ref in strings(value)
    }
    phandles = {cells(props["phandle"])[0] for props in overlay.values() if len(props.get("phandle", b"")) == 4}
    problems = set()

    def location(path):
        """/fragment@3/__overlay__/sound -> &spf_core_platform/sound"""
        parts = path.split("/")
        if len(parts) < 3 or parts[2] != "__overlay__":
            return path
        fragment = overlay.get("/" + parts[1], {})
        if "target-path" in fragment:
            target = strings(fragment["target-path"])[0]
        else:
            target = "&" + fixups.get("/{}:target:0".format(parts[1]), parts[1])
        return "/".join([target] + parts[3:])

    def cell(path, prop, offset):
        """The cell a reference is at; None (a problem) if there is none."""
        value = overlay.get(path, {}).get(prop)
        if value is None:
            problems.add((location(path), prop, "no such node or property"))
        elif offset + 4 > len(value):
            problems.add((location(path), prop, "has {} cell(s), a reference is at cell {}".format(
                len(value) // 4, offset // 4 + 1)))
        else:
            return cells(value[offset:offset + 4])[0]
        return None

    for ref, label in fixups.items():
        path, prop, offset = ref.rsplit(":", 2)
        if label not in symbols:
            problems.add((location(path), prop, "&{} is no label of the base device tree".format(label)))
        cell(path, prop, int(offset))

    for node, props in overlay.items():
        if not node.startswith("/__local_fixups__/"):
            continue
        path = node[len("/__local_fixups__"):]
        for prop, value in props.items():
            for offset in cells(value):
                ph = cell(path, prop, offset)
                if ph is not None and ph not in phandles:
                    problems.add((location(path), prop, "cell {} is phandle 0x{:x} of no node".format(
                        offset // 4 + 1, ph)))

    for where, prop, what in sorted(problems):
        print("  {} : {}: {}".format(where, prop, what))


if __name__ == "__main__":
    main()
