# Read-only walk of Devious Devices NG's masters (Skyrim SE plugin binaries): which device lists exist,
# what they hold, which device types and keywords there are, where a given device sits.
# Written 2026-12-20 for the look at the device categories that the core's rules do not cover yet.
# Usage (the three masters as the game loads them - in his MO2 library under
# "E:\Authoria\mods\[NoDelete] [003.00014] Devious Devices NG\"):
#   python -I -B -X utf8 dd_reader.py <Integration.esm> <Expansion.esm> <Assets.esm> <command> [args]
#     counts                              what each file holds (a check of the reader)
#     lists                               every zad_dev_* list: entries, leaves, whether the lists quest declares it
#     types                               inventory devices by their script type keyword: counts, extra keywords, lists
#     kw                                  zad_* keywords and how many devices carry them
#     find word[,word...]                 devices whose editor id or name contains any of the words
#     devices <Keyword>                   devices whose rendered armor carries the keyword (wide lines)
#     names <Keyword> | nolist:<Type> | list:<list>   the same, compact, several asks at once
#     rule <Rule name>                    what the groups of our rule hold and what our Plain would take
# (the property marks come from build\include\zadDeviceLists.psc - the copy of the lists quest's source
#  our build makes; without a built include folder they read "?")
import sys, struct, zlib, re, os, collections

SHORT = {"integration": "Integration", "expansion": "Expansion", "assets": "Assets"}


def short(name):
    b = os.path.basename(name).lower()
    for k, v in SHORT.items():
        if b.endswith(k + ".esm"):
            return v
    return os.path.basename(name).replace(".esm", "").replace(".esp", "")


def cstr(d):
    return d.split(b"\0")[0].decode("utf-8", "replace")


def full(d):
    # localized files: a plain NUL-terminated string; others: u16 length + chars
    if len(d) >= 2:
        n = struct.unpack_from("<H", d, 0)[0]
        if n + 2 == len(d) or (2 + n < len(d) and d[2 + n] == 0):
            return d[2:2 + n].decode("utf-8", "replace")
    return cstr(d)


def subrecs(body):
    pos = 0
    n = len(body)
    while pos + 6 <= n:
        sig = body[pos:pos + 4]
        ln = struct.unpack_from("<H", body, pos + 4)[0]
        p = pos + 6
        if sig == b"XXXX":
            ln = struct.unpack_from("<I", body, p)[0]
            p += 4
            sig = body[p:p + 4]
            p += 2
        yield sig, body[p:p + ln]
        pos = p + ln


def parse_vmad(b):
    # VMAD of Skyrim SE (version 5): [(script name, [(property, type, value)])]
    try:
        ver, ofmt, unk = struct.unpack_from("<HHH", b, 0)
        p = 6
        nl, = struct.unpack_from("<H", b, p)
        p += 2
        name = b[p:p + nl].decode("latin1", "replace")
        p += nl
        if ver >= 4 and p < len(b) and b[p] == 0:
            p += 1
        cnt, = struct.unpack_from("<H", b, p)
        p += 2
        props = []

        def rd_obj(p):
            # as this compiler's masters store it: 00 00 | ff ff | form id  (the first u16 is not an alias field of the
            # property header - a float right after flags = 01 is four bytes wide); 0002 | form id | alias u16; 0001 | alias u16
            st, = struct.unpack_from("<H", b, p)
            p += 2
            if st == 0:
                st, = struct.unpack_from("<H", b, p)
                p += 2
            fid = 0
            if st == 0xFFFF:
                fid, = struct.unpack_from("<I", b, p)
                p += 4
            elif st == 2:
                fid, = struct.unpack_from("<I", b, p)
                p += 6
            elif st == 1:
                p += 2
            else:
                raise ValueError("object status %04x" % st)
            return p, fid

        def rd_str(p):
            sl, = struct.unpack_from("<H", b, p)
            p += 2
            return p + sl, b[p:p + sl].decode("latin1", "replace")

        for _ in range(cnt):
            p, pn = rd_str(p)
            t = b[p]
            fl = b[p + 1]
            p += 2
            if t == 0:
                v = None
            elif t == 1:
                p, v = rd_obj(p)
            elif t == 2:
                p, v = rd_str(p)
            elif t == 3:
                v, = struct.unpack_from("<i", b, p)
                p += 4
            elif t == 4:
                v, = struct.unpack_from("<f", b, p)
                p += 4
            elif t == 5:
                v = b[p]
                p += 1
            elif t in (11, 12, 13, 14, 15):
                # as these masters store arrays: a u32 count, then the elements (11 is an OBJECT array -
                # "EquipConflictingDevices" - each element laid out like an object; 12 a STRING array -
                # "struggleIdlesHob" holds animation names)
                c, = struct.unpack_from("<I", b, p)
                p += 4
                if c > 100000 or c > len(b) - p:
                    raise ValueError("array count %d" % c)
                v = []
                for _ in range(c):
                    if t == 11:
                        p, o = rd_obj(p)
                        v.append(o)
                    elif t == 12:
                        p, o = rd_str(p)
                        v.append(o)
                    elif t == 13:
                        o, = struct.unpack_from("<i", b, p)
                        p += 4
                        v.append(o)
                    elif t == 14:
                        o, = struct.unpack_from("<f", b, p)
                        p += 4
                        v.append(o)
                    else:
                        o = b[p]
                        p += 1
                        v.append(o)
            else:
                raise ValueError("property type %d" % t)
            props.append((pn, t, v))
        return [(name, props)]
    except Exception as e:  # a shape this reader does not know: the three properties a device needs, by pattern
        props = []
        for pn in ("deviceRendered", "zad_DeviousDevice", "deviceInventory"):
            m = re.search(pn.encode() + rb"\x01.\x00\x00\xff\xff(.{4})", b, re.S)
            if m:
                props.append((pn, 1, struct.unpack("<I", m.group(1))[0]))
        m = re.search(rb"deviceName\x02.(..)", b, re.S)
        if m:
            sl = struct.unpack("<H", m.group(1))[0]
            props.append(("deviceName", 2, b[m.end():m.end() + sl].decode("latin1", "replace")))
        return [("?" + str(e)[:60], props)]


class PlFile:
    def __init__(self, path):
        self.path = path
        self.data = open(path, "rb").read()
        d = self.data
        assert d[:4] == b"TES4", path
        self.size = struct.unpack_from("<I", d, 4)[0]
        self.masters = []
        pos = 24
        end = 24 + self.size
        while pos + 6 <= end:
            sig = d[pos:pos + 4]
            ln = struct.unpack_from("<H", d, pos + 4)[0]
            if sig == b"MAST":
                self.masters.append(d[pos + 6:pos + 6 + ln].split(b"\0")[0].decode("latin1"))
            pos += 6 + ln
        self.tag = short(path)
        self.kw = {}
        self.lvli = {}
        self.armo = {}
        self.quests = []
        self.flst = {}
        self.n = collections.Counter()

    def norm(self, fid):
        idx = fid >> 24
        base = fid & 0xFFFFFF
        if idx < len(self.masters):
            return (short(self.masters[idx]), base)
        return (self.tag, base)

    def take(self, sig, key, body):
        self.n[sig.decode("latin1")] += 1
        if sig == b"KYWD":
            for s, d in subrecs(body):
                if s == b"EDID":
                    self.kw[key] = cstr(d)
                    break
        elif sig == b"LVLI":
            ent = []
            flags = 0
            edid = ""
            for s, d in subrecs(body):
                if s == b"EDID":
                    edid = cstr(d)
                elif s == b"LVLF":
                    flags = d[0] if d else 0
                elif s == b"LVLO" and len(d) >= 10:
                    ent.append(self.norm(struct.unpack_from("<I", d, 4)[0]))
            self.lvli[key] = dict(edid=edid, ent=ent, flags=flags)
        elif sig == b"ARMO":
            edid = ""
            name = ""
            kws = []
            scripts = []
            for s, d in subrecs(body):
                if s == b"EDID":
                    edid = cstr(d)
                elif s == b"FULL":
                    name = full(d)
                elif s == b"KWDA":
                    kws = [self.norm(x[0]) for x in struct.iter_unpack("<I", d[:len(d) // 4 * 4])]
                elif s == b"VMAD":
                    scripts += parse_vmad(d)
            props = {pn: v for (_, pl) in scripts for (pn, _, v) in pl}
            a = dict(key=key, edid=edid, name=name, kws=kws, scripts=scripts, props=props)
            t = props.get("zad_DeviousDevice")
            r = props.get("deviceRendered")
            a["type"] = self.norm(t) if isinstance(t, int) else None
            a["render"] = self.norm(r) if isinstance(r, int) else None
            self.armo[key] = a
        elif sig == b"QUST":
            edid = ""
            scripts = []
            for s, d in subrecs(body):
                if s == b"EDID":
                    edid = cstr(d)
                elif s == b"VMAD":
                    scripts += parse_vmad(d)
            self.quests.append((key, edid, scripts))
        elif sig == b"FLST":
            edid = ""
            ent = []
            for s, d in subrecs(body):
                if s == b"EDID":
                    edid = cstr(d)
                elif s == b"LNAM":
                    ent += [self.norm(x[0]) for x in struct.iter_unpack("<I", d[:len(d) // 4 * 4])]
            self.flst[key] = dict(edid=edid, ent=ent)

    def walk(self):
        d = self.data
        types = {b"KYWD", b"LVLI", b"ARMO", b"QUST", b"FLST"}

        def rec(pos, end):
            guard = 0
            end = min(end, len(d))
            while pos + 24 <= end:
                sig = d[pos:pos + 4]
                size, flags, fid = struct.unpack_from("<III", d, pos + 4)
                if sig == b"GRUP":
                    if size <= 24 or pos + size > len(d) + 24:
                        break
                    rec(pos + 24, pos + size)
                    pos += size
                    continue
                if pos + 24 + size > len(d):
                    break
                body = d[pos + 24:pos + 24 + size]
                if flags & 0x00040000:
                    try:
                        body = zlib.decompress(body[4:])
                    except Exception:
                        body = b""
                if sig in types:
                    self.take(sig, (self.tag, fid & 0xFFFFFF), body)
                pos += 24 + size
                guard += 1
                if guard > 4000000:
                    break
        rec(24 + self.size, len(d))


TYPE_KW = ["zad_DeviousPlug", "zad_DeviousBelt", "zad_DeviousBra", "zad_DeviousCollar", "zad_DeviousArmCuffs", "zad_DeviousLegCuffs",
           "zad_DeviousArmbinder", "zad_DeviousArmbinderElbow", "zad_DeviousHeavyBondage", "zad_DeviousHobbleSkirt", "zad_DeviousHobbleSkirtRelaxed",
           "zad_DeviousAnkleShackles", "zad_DeviousStraitJacket", "zad_DeviousCuffsFront", "zad_DeviousPetSuit", "zad_DeviousYoke", "zad_DeviousYokeBB",
           "zad_DeviousCorset", "zad_DeviousClamps", "zad_DeviousGloves", "zad_DeviousHood", "zad_DeviousSuit", "zad_DeviousElbowTie", "zad_DeviousGag",
           "zad_DeviousGagLarge", "zad_DeviousGagPanel", "zad_DeviousPlugVaginal", "zad_DeviousPlugAnal", "zad_DeviousHarness", "zad_DeviousBlindfold",
           "zad_DeviousBoots", "zad_DeviousPiercingsNipple", "zad_DeviousPiercingsVaginal", "zad_DeviousBondageMittens", "zad_DeviousPonyGear"]

# the groups our rules name (SN_Rules.Group) and their "not with" types (SN_Rules.Other)
RULES = {
    "Gag": (["zad_dev_gags_ball", "zad_dev_gags_ring", "zad_dev_gags_panel", "zad_dev_gags_rope", "zad_dev_gags_metal", "zad_dev_gags_muzzle"],
            "zad_DeviousGag", ["zad_DeviousHood", "zad_DeviousBlindfold"]),
    "Blindfold": (["zad_dev_blindfolds_leather", "zad_dev_blindfolds_ebonite", "id:05469A"], "zad_DeviousBlindfold", ["zad_DeviousHood"]),
    "Hood": (["zad_dev_hoods"], "zad_DeviousHood", []),
    "Arm cuffs": (["zad_dev_armcuffs_leather", "zad_dev_armcuffs_ebonite", "zad_dev_armcuffs_metal", "zad_dev_armcuffs_rope"], "zad_DeviousArmCuffs", []),
    "Leg cuffs": (["zad_dev_legcuffs_leather", "zad_dev_legcuffs_ebonite", "zad_dev_legcuffs_metal", "zad_dev_legcuffs_rope"], "zad_DeviousLegCuffs", []),
    "Bondage gloves": (["zad_dev_gloves_leather", "zad_dev_gloves_ebonite"], "zad_DeviousGloves", []),
    "Bondage mittens": (["zad_dev_mittens_ebonite", "zad_dev_mittens_leather"], "zad_DeviousBondageMittens", []),
    "Bondage boots": (["zad_dev_boots_leather", "zad_dev_boots_ebonite", "zad_dev_boots_metal"], "zad_DeviousBoots", []),
    "Harness": (["zad_dev_harnesses_leather", "zad_dev_harnesses_ebonite", "zad_dev_harnesses_rope", "zad_dev_harnesses_metal"], "zad_DeviousHarness",
                ["zad_DeviousBelt", "zad_DeviousCollar", "zad_DeviousCorset"]),
    "Corset": (["id:0546A6", "id:0546A7"], "zad_DeviousCorset", []),
    "Nipple piercings": (["zad_dev_piercings_nipple"], "zad_DeviousPiercingsNipple", []),
    "Vaginal piercings": (["zad_dev_piercings_vaginal"], "zad_DeviousPiercingsVaginal", []),
    "Anal plug": (["zad_dev_plugs_anal"], "zad_DeviousPlugAnal", []),
    "Hobble skirt": (["id:0038CC", "zad_dev_suits_hobbledresses_leather", "zad_dev_suits_hobbledresses_ebonite"], "zad_DeviousHobbleSkirt", []),
    "Ankle shackles": (["zad_dev_ankleshackles"], "zad_DeviousAnkleShackles", []),
    "Armbinder": (["zad_dev_armbinders_leather", "zad_dev_armbinders_ebonite"], "zad_DeviousArmbinder", []),
    "Elbowbinder": (["zad_dev_elbowbinders_leather", "zad_dev_elbowbinders_rope", "zad_dev_elbowbinders_ebonite"], "zad_DeviousArmbinderElbow", []),
    "Yoke": (["zad_dev_yokes"], "zad_DeviousYoke", []),
    "Pet suit": (["id:0022ED"], "zad_DeviousPetSuit", []),
    "Straitjacket": (["zad_dev_suits_straitjackets_single", "zad_dev_suits_straitjackets_catsuit"], "zad_DeviousStraitJacket", ["zad_DeviousHobbleSkirt"]),
}


def main():
    files = [PlFile(p) for p in sys.argv[1:4]]
    for f in files:
        f.walk()
    cmd = sys.argv[4] if len(sys.argv) > 4 else "counts"
    args = sys.argv[5:]
    KW = {}
    LV = {}
    AR = {}
    Q = []
    FL = {}
    for f in files:
        KW.update(f.kw)
        LV.update(f.lvli)
        AR.update(f.armo)
        Q += f.quests
        FL.update(f.flst)

    def kname(k):
        return KW.get(k, "?%s:%06X" % k) if k else "-"

    def lname(k):
        e = LV.get(k)
        if e:
            return e["edid"] or "?%s:%06X" % k
        return kname(k)

    def leaves(key, depth=0, seen=()):
        e = LV.get(key)
        if not e or key in seen or depth > 10:
            return [key]
        out = []
        for x in e["ent"]:
            out += leaves(x, depth + 1, seen + (key,)) if x in LV else [x]
        return out

    def listkey(name):
        if name.startswith("id:"):
            base = int(name[3:], 16)
            return ("Expansion", base)
        for k, e in LV.items():
            if e["edid"] == name:
                return k
        return None

    bybase = collections.defaultdict(list)
    for fk in LV:
        bybase[fk[1]].append(fk)
    # what Papyrus can reach: the properties the script of the lists quest declares (our build's copy of its source)
    PROPS = set()
    hp = os.path.join(os.path.dirname(os.path.abspath(__file__)), "include", "zadDeviceLists.psc")
    if os.path.exists(hp):
        PROPS = set(re.findall(r"LeveledItem Property (\w+)", open(hp, encoding="utf-8", errors="replace").read()))
    holders = collections.defaultdict(list)
    for k, e in LV.items():
        if e["edid"] in PROPS:
            holders[k].append(e["edid"])
    inlist = collections.defaultdict(set)     # inventory armor key -> device lists that hold it (directly or through a group)
    for lk, e in LV.items():
        if e["edid"].startswith("zad_dev_") and e["edid"] != "zad_dev_all":
            for x in e["ent"]:
                for y in (leaves(x) if x in LV else [x]):
                    if y in AR:
                        inlist[y].add(lk)
    inv = [a for a in AR.values() if any(kname(k) == "zad_InventoryDevice" for k in a["kws"])]
    invkey = set(a["key"] for a in inv)

    def rkw(a, only_zad=True):
        r = AR.get(a["render"]) if a.get("render") else None
        if not r:
            return None
        return [kname(k) for k in r["kws"] if (kname(k).startswith("zad") or not only_zad)]

    def describe(a):
        r = AR.get(a["render"]) if a.get("render") else None
        ls = sorted(lname(x) for x in inlist.get(a["key"], ()))
        return "%-10s %-52s %-40s | type %-24s | render %s | in: %s" % (
            a["key"][0][:10], a["edid"][:52], a["name"][:40], kname(a["type"]) if a["type"] else "-",
            ("no render" if not r else " ".join(k[4:] if k.startswith("zad_") else k for k in rkw(a)))[:230], ", ".join(ls) or "-")

    if cmd == "counts":
        for f in files:
            print("%s: %d bytes, masters %s; KYWD %d, LVLI %d, ARMO %d, QUST %d, FLST %d" % (
                f.tag, len(f.data), [short(m) for m in f.masters], f.n["KYWD"], f.n["LVLI"], f.n["ARMO"], f.n["QUST"], f.n["FLST"]))
        bad = [a["edid"] for a in AR.values() if any(s.startswith("?") for s, _ in a["scripts"])]
        print("armors whose script block this reader could not read whole:", len(bad), bad[:6])
        print("   why:", collections.Counter(s for a in AR.values() for s, _ in a["scripts"] if s.startswith("?")).most_common(5))
        print("armors without a parsed deviceRendered among those with a script:", sum(1 for a in AR.values() if a["scripts"] and not a.get("render")))
        print("inventory devices:", len(inv))
        print("quests:", [(edid, [(sn[:28], len(pl)) for sn, pl in scripts]) for key, edid, scripts in Q if "DeviceLists" in edid or "zadLibs" in edid])

    elif cmd == "lists":
        print("=== every zad_dev_* list (entries: direct; leaves: devices reached through nested lists; holders: script properties that point at it)")
        fam = collections.defaultdict(list)
        for k, e in sorted(LV.items(), key=lambda kv: kv[1]["edid"]):
            if e["edid"].startswith("zad_dev_"):
                fam[e["edid"][8:].split("_")[0]].append((k, e))
        for fm in sorted(fam):
            for k, e in fam[fm]:
                nested = [x for x in e["ent"] if x in LV]
                lf = [x for x in leaves(k) if x in AR]
                others = [x for x in e["ent"] if x not in LV and x not in AR]
                print("  %-44s %s:%06X  direct %3d (groups %d)  leaves %3d  prop: %s" % (
                    e["edid"], k[0][:4], k[1], len(e["ent"]), len(nested), len(lf),
                    ", ".join(sorted(holders.get(k, ["no property"])))[:60]))
                if nested:
                    print("        groups: " + ", ".join("%s(%d)" % (lname(x), len(leaves(x))) for x in nested))

    elif cmd == "types":
        print("=== inventory devices by the type keyword their script names (render: extra zad keywords on the rendered armor)")
        by = collections.defaultdict(list)
        for a in inv:
            by[kname(a["type"]) if a["type"] else "(no type property)"].append(a)
        for t in sorted(by, key=lambda x: -len(by[x])):
            L = by[t]
            extra = collections.Counter()
            lists = collections.Counter()
            nolist = 0
            for a in L:
                for k in (rkw(a) or []):
                    if k != t and k not in ("zad_Lockable", "zad_DeviousDevice"):
                        extra[k] += 1
                ls = inlist.get(a["key"]) or ()
                if not ls:
                    nolist += 1
                for x in ls:
                    lists[lname(x)] += 1
            print("%-28s %4d devices | in no list: %3d | files: %s" % (t, len(L), nolist, dict(collections.Counter(a["key"][0] for a in L))))
            print("     extra keywords: " + (", ".join("%s %d" % kv for kv in extra.most_common(14)) or "-")[:300])
            print("     lists: " + (", ".join("%s %d" % kv for kv in lists.most_common(12)) or "-")[:300])

    elif cmd == "kw":
        print("=== zad_* keywords on devices: rendered armors / inventory items that carry each")
        cnt = collections.Counter()
        cnti = collections.Counter()
        renders = set(a["render"] for a in inv if a.get("render"))
        for k in renders:
            if k in AR:
                for x in AR[k]["kws"]:
                    n = kname(x)
                    if n.startswith("zad"):
                        cnt[n] += 1
        for a in inv:
            for x in a["kws"]:
                n = kname(x)
                if n.startswith("zad"):
                    cnti[n] += 1
        for n, c in sorted(cnt.items(), key=lambda kv: (-kv[1], kv[0])):
            print("  %-52s render %4d  inventory %4d" % (n, c, cnti.get(n, 0)))

    elif cmd == "find":
        words = [w.lower() for w in args[0].split(",")]
        print("=== devices with any of %s in the editor id or the name" % words)
        for a in sorted(inv, key=lambda a: (a["edid"])):
            if any(w in a["edid"].lower() or w in a["name"].lower() for w in words):
                print("  " + describe(a))

    elif cmd == "devices":
        kn = args[0]
        print("=== devices whose rendered armor carries %s" % kn)
        n = 0
        for a in sorted(inv, key=lambda a: (a["edid"])):
            ks = rkw(a) or []
            if kn in ks:
                n += 1
                print("  " + describe(a))
        print("  total", n)

    elif cmd == "names":
        # compact, one line per device: editor id, name, zad keywords of the rendered armor, the lists that hold it
        for what in args:
            print("=== %s" % what)
            n = 0
            if what.startswith("list:"):
                k = listkey(what[5:])
                if not k:
                    print("  no such list")
                    continue
                rows = [AR[y] for y in leaves(k) if y in AR]
            elif what.startswith("nolist:"):
                rows = [a for a in inv if kname(a["type"]) == what[7:] and a["key"] not in inlist]
            else:
                rows = [a for a in inv if what in (rkw(a) or [])]
            for a in sorted(rows, key=lambda a: (a["name"], a["edid"])):
                n += 1
                print("  %-46s %-42s %-60s %s" % (a["edid"].replace("zadx_", "+").replace("zad_", "")[:46], a["name"][:42],
                      " ".join(k[4:].replace("Devious", "") for k in (rkw(a) or []) if k != "zad_Lockable")[:60],
                      ",".join(sorted(lname(x)[8:] for x in inlist.get(a["key"], ())))[:60]))
            print("  total %d" % n)

    elif cmd == "rule":
        groups, tkw, others = RULES[args[0]]
        print("=== rule %s: groups %s; type %s; not with %s" % (args[0], groups, tkw, others))
        seen = set()
        for g in groups:
            k = listkey(g)
            if not k:
                print("  !! no list", g)
                continue
            lf = leaves(k)
            print("  %s: %d leaves" % (g, len(lf)))
            for x in lf:
                if x in seen:
                    continue
                seen.add(x)
                a = AR.get(x)
                if not a or x not in invkey:
                    print("     not an inventory device: %s" % kname(x))
                    continue
                ks = rkw(a)
                why = []
                if a["key"][0] not in ("Integration", "Expansion"):
                    why.append("not DD's own file")
                if ks is None:
                    why.append("no render")
                else:
                    if tkw not in ks:
                        why.append("no " + tkw[4:])
                    why += ["also " + o[11:] for o in others if o in ks]
                    if any(kname(q) in ("zad_QuestItem", "zad_BlockGeneric") for q in a["kws"]):
                        why.append("quest / protected")
                print("     %-4s %-50s %-38s %s" % ("TAKE" if not why else "skip", a["edid"][:50], a["name"][:38], ("; ".join(why) or " ".join(k[4:] for k in ks if k != tkw)[:120])))


main()


def quests(paths):
    # every quest of the three masters with its scripts and the object properties that point at a device list
    files = [PlFile(p) for p in paths]
    for f in files:
        f.walk()
    LV = {}
    for f in files:
        LV.update(f.lvli)
    bybase = {fk[1]: fk for fk in LV}
    for f in files:
        for key, edid, scripts in f.quests:
            print("%s:%06X %s" % (key[0][:4], key[1], edid))
            for sn, pl in scripts:
                n = sum(1 for pn, t, v in pl if isinstance(v, int) and (v & 0xFFFFFF) in bybase)
                print("    script %-34s props %3d  pointing at a device list: %d" % (sn, len(pl), n))
                for pn, t, v in pl:
                    if isinstance(v, int) and (v & 0xFFFFFF) in bybase:
                        print("        %-44s -> %s" % (pn, LV[bybase[v & 0xFFFFFF]]["edid"]))
