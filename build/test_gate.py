# Regression tests of compiled guards and of what a compiled function does, executed from the
# disassembly the compiler prints:
#   - MPN_State: the Petplay gate - the resolver functions (Deals / OwnerQ / Em / PQ) and the
#     patch probe (PatchOk) on every case (0.28.3);
#   - MPN_UI: the owner-candidate filter (NamedCandidate) on every case (0.28.4);
#   - MPN_Bridge: the end of the relationship from the panel (ApplyOwnerEnd) on every case (0.29.0); the owner's
#     word about the start and the end (OwnerStartText / OwnerEndText / WordState / DeliverStartWord /
#     DeliverEndWord, and the order of the tick) on every case (0.30.0, 0.31.0);
#   - pc_Owner (the patched script of Mothra's Petplay): Begin does not show Petplay's begin story under our AI mode (0.30.0);
#   - MPN_Blocks: when each cooldown starts (0.31.0) - a scene from its end, a trick and an errand from their order,
#     a rule's own one from leaving the pet (RulesOffWatch) and only the global one from its order;
#   - MPN_Bridge: the plugin's laws against the mod's suspend and its switch "Laws and registration" (ApplyLaws /
#     SetLawsOn, 0.32.0);
#   - MPN_Actions: the visit to the court refused while laws and registration are switched off (VisitCourt, 0.32.0);
#   - pc_DealsQuest (the patched script of Mothra's Petplay): the law rows against the saved copy of the player's
#     values (MPN_LawsCopied / MPN_LawShown / MPN_PeeShown / MPN_SetRowById / MPN_SettingsCatalog / MPN_Setting, 0.32.0),
#     and CompleteDealAI gives no bond (0.33.0);
#   - the bond as the core's own number (0.33.0): MPN_State (Bond / BondSet / BondForget / BondChange / BondAdopt /
#     OwnerBondText), MPN_Bridge (SetOwner, the carrying-over of an old save in ActivateAIMode), MPN_Actions
#     (AdjustBond / PunishPet), MPN_Events (the texts), pc_Owner (AddBond does nothing under our AI mode);
#   - the core's own rules, Gag first (0.34.0): SN_Rules (the hours, the catalog line, Start, the lists, Tick, Complete /
#     End, Release - one player notification per removal), MPN_Bridge (StartRule by the row's source, RulesOnPetText,
#     WithoutCoreRules, PublishRulesNow, the order of the tick and of owner change), MPN_Actions (PutCoreRule,
#     CompleteRule / EndRule routed to the core), MPN_Events (the "freed" event), MPN_UI (RuleHours); 0.34.1 - SN_Rules.Pick:
#     the six groups of Devious Devices' gags the rule names, never its general list; only a device of Devious Devices
#     itself; not a hood or a blindfold; 0.34.2 - the table of twenty rules (the device lists each asks for, the hours 4 / 12
#     by default, the heavy tag, the former names of Petplay), Plain on every rule's "other" type, the heavy rule's blocks
#     (outside a city, town or home by the player's switch "Disable heavy bondage outside towns"; over heavy bondage worn),
#     the start of a heavy rule, and WithoutCoreRules on the bridge; 0.34.3 - Start for EVERY rule of the table with the native
#     GetWornDevice answering by its real rule (the device's MAIN script keyword, map MAIN - read from DD NG's masters), the
#     "another device sits there" trap for a light, a heavy and a mittens rule, and the keyword the device is unlocked by.
#   - MPN_Bridge: a plugin added mid-playthrough catches up with our owner at load (0.35.0) - OwnerLoadSync on every
#     case; ApplyOwnerChange as a catch-up (no word to the owner, the rules stay, the lines on screen); the pressed trigger
#     before the lists are built and again after (the order of the tick), DeliverTrigger and OwnerKnowsTrigger on every
#     case, MPN_ArmTrigger (wakes the bridge at once, announces a replaced trigger), Tenths (the parts of a slow build);
#   - MPN_UI: "Trigger now" without an owner - the line at once, nothing armed (0.35.0);
#   - pp_eventManager (the patched script of Mothra's Petplay): the place check of the catalog starts nothing (0.35.1) - "A Day in
#     the City" has a shouldTriggerEnterCity that starts its quest and waits; the catalog answers by plain conditions, the owner's
#     action starts the quest (MPN_StartSceneQuest; MPN_Actions.StartSceneByName and the deferred start in OnUpdate).
#   - the lists at once (0.36.0): MPN_Blocks reads the status list once (Unpack / Tally / AvailKeysOf / Finish / CodesOf / WithState,
#     AddKind's key list); MPN_Bridge builds light for the open panel (PublishSnapshot with its catalogs cached, the tick that skips
#     the build unless the panel asks, ListsTouched) over the REAL MPN_Blocks; MPN_UI (WantsList, PushOnce in batches); MPN_Actions
#     tells the bridge of an order (NoteActivity); SN_Rules looks a name up in the table's line; MPN_State caches the forms of other
#     files; pc_DealsQuest does not work out the rules the core keeps.
#   - the lists at once WITHOUT TIMERS (0.36.2): under the panel's pause the mod's timers do not fire (his run of 2026-12-20 - a
#     request made through a timer was never served), so MPN_UI counts its requests (PanelAsk / PanelOpened / ListsServed) and
#     MPN_Bridge.ServePanel builds for them inside the command that asked; MPN_Blocks.BusyAge tells a living build from a dead mark.
#
# Why they exist: from 0.28.1 to 0.28.2 the second check of the resolvers sat inside
# the first If, after an unconditional Return - it never ran, and reading the disassembly as
# "matching the source" did not show it. On the 0.28.2 build the gate test reports 8 of 12 cases
# wrong; on 0.28.3 and later all must pass.
#
# Usage (any number of disassembly files; each is checked for the functions it holds):
#   papyrus.exe read <MPN_State.pex> > state.txt
#   papyrus.exe read <MPN_UI.psc>    > ui.txt
#   papyrus.exe read <MPN_Bridge.pex> > bridge.txt
#   papyrus.exe read <pc_Owner.pex>  > owner.txt
#   papyrus.exe read <MPN_Blocks.pex> > blocks.txt
#   papyrus.exe read <MPN_Actions.pex> > actions.txt
#   papyrus.exe read <pc_DealsQuest.pex> > deals.txt
#   papyrus.exe read <MPN_Events.pex> > events.txt
#   papyrus.exe read <SN_Rules.pex>   > rules.txt
#   papyrus.exe read <pp_eventManager.pex> > eventmanager.txt
#   papyrus.exe read <SN_Collar.pex>    > collar.txt        (0.39.1)
#   papyrus.exe read <MPN_Scenes.pex>   > scenes.txt        (0.40.0)
#   papyrus.exe read <pc_PetQuests.pex> > petquests.txt     (0.40.1: the errands' texts)
#   (all of them at once: python -I -B -X utf8 build/txt_release.py dist/ServitudeNet-<version>.zip - into build/_txt_release)
#   python -I build/test_gate.py state.txt ui.txt bridge.txt owner.txt blocks.txt actions.txt deals.txt events.txt rules.txt eventmanager.txt collar.txt scenes.txt petquests.txt
# (exit code 0 = all cases OK)
import json, os, re, sys

class Funcs(dict):
    """The functions of one script: name -> instructions; .params: name -> the names of its parameters;
    .locals: name -> {variable -> its type} (0.33.0, for casts: `as Int` of 3.7 is 3);
    .gflags (0.37.0): name -> True for a Global function."""
    params = {}
    locals = {}
    gflags = {}

def own_tables(funcs):
    """0.36.0: .params / .locals are shared by every loaded script (class attributes); a script that is to run inside another
    one's test gets its own two, holding its functions only."""
    funcs.params = {n: funcs.params[n] for n in funcs}
    funcs.locals = {n: funcs.locals[n] for n in funcs}
    funcs.gflags = {n: funcs.gflags.get(n, False) for n in funcs}
    return funcs

def load(path):
    t = open(path, encoding="utf-8", errors="replace").read().replace("\r", "").split("\n")
    idx = [i for i, l in enumerate(t) if l.strip().startswith("name: '") and l.count("\t") == 3]
    out = Funcs()
    for k, i in enumerate(idx):
        end = idx[k + 1] if k + 1 < len(idx) else len(t)
        name = t[i].strip()[7:-1]
        ins, par, want, loc = [], [], None, {}
        for l in t[i:end]:
            m = re.match(r"\s*params count: '(\d+)'", l)
            if m:
                want = int(m.group(1))
                continue
            m = re.match(r"\s*flags\((0x[0-9A-Fa-f]+)\): \[(.*)\]\s*$", l)     # 0.37.0: ['Global'] marks a global function
            if m:
                out.gflags[name] = "Global" in m.group(2)
                continue
            m = re.match(r"\t{4}(\w+(?:\[\])?) (:*\w+)$", l)       # "<Type> <name>": a parameter, then the local variables (0.35.1: the compiler's own temporaries too - "::temp0" - a cast goes by their type; 0.36.0: an array type "String[]" is a type too - before, such a parameter was skipped and the ones after it shifted)
            if m:
                if want is not None and len(par) < want:
                    par.append(m.group(2))
                else:
                    loc[m.group(2)] = m.group(1)
                continue
            m = re.match(r"\s*opcode: '(\w+)', args: \[(.*)\]\s*$", l)
            if m:
                ins.append((m.group(1), split_args(m.group(2))))
        out[name] = ins
        out.params[name] = par
        out.locals[name] = loc
    return out

def split_args(s):
    # A string literal is taken whole: its commas and brackets do not count. Its closing quote is
    # the first quote followed by ")" after which the list ends or the next argument begins
    # (identified by its token) - so an apostrophe inside the text ("pet's") does not end it, nor
    # does a text that itself starts with "), " (0.33.0, for the literal "), now ").
    tokens = ("ident(", "integer(", "float(", "string(", "boolean(", "none")
    args, depth, cur, i, n = [], 0, "", 0, len(s)
    while i < n:
        if s.startswith("string('", i):
            p, k = i + 8, -1                         # p: where a closing quote may stand (at once, for '')
            while p < n:
                q = s.find("'", p)
                if q < 0:
                    break
                rest = s[q + 2:]
                if s[q + 1:q + 2] == ")" and (rest == "" or rest[0] == "]" or (rest.startswith(", ") and rest[2:].startswith(tokens))):
                    k = q
                    break
                p = q + 1
            if k < 0:
                k = n
            cur += s[i:k + 2]
            i = k + 2
            continue
        ch = s[i]
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        if ch == "," and depth == 0:
            args.append(cur.strip()); cur = ""
        else:
            cur += ch
        i += 1
    if cur.strip():
        args.append(cur.strip())
    return args

def val(a):
    m = re.match(r"(\w+)\((.*)\)$", a)
    return (m.group(1), m.group(2)) if m else (a, None)

class Paused(Exception):
    """0.36.3: the hook Sim.stop_before stopped the top-level function before an instruction - another stack's turn."""


class Sim:
    def __init__(self, funcs, stubs, obj=None, linked=None, members=()):
        # obj: the script's own name as its disassembly names it - a Hidden script's global functions call each other
        # as callstatic <Script>.<Function>; such a call runs the real function when no stub stands in
        # linked (0.36.0): {script: its loaded functions} - a static of another linked script runs for real too
        # stop_before (0.36.3): a predicate (op, args) asked before every instruction of the TOP-LEVEL function; when it
        # answers True the run stops there (Paused) and resume() goes on - two stacks of the game interleaved by a test
        # members (0.37.0): the names of the script's member variables - what a method that runs for real writes to one
        # of them is the object's when the method returns (the run's copy of the frame sees the new value too)
        self.funcs, self.stubs, self.log, self.obj, self.linked, self.members = funcs, stubs, [], obj, linked, tuple(members)
        self.stop_before, self.paused, self.depth = None, None, 0
        self.frames = []             # 0.39.1: the frames of the calls running now, the innermost last - a stand-in of a property read may look at the object it is asked of
    def run(self, name, env=None):
        env = env if env is not None else {}
        return self.call(name, env)
    def call(self, name, env):
        return self._run(name, env, 0)
    def resume(self):
        name, v, ip = self.paused
        self.paused = None
        self.depth = 0
        return self._run(name, v, ip)
    def _run(self, name, v, ip):
        ins = self.funcs[name]
        self.depth += 1
        self.frames.append(v)
        def get(a):
            kind, x = val(a)
            if kind == "ident":
                return v.get(x)
            if kind == "integer":
                return int(x)
            if kind == "float":
                return float(x)
            if kind == "string":
                return x[1:-1]
            if kind == "none":
                return None
            if kind == "boolean":
                return x.strip("0") != "" or x == "1"
            raise ValueError(a)
        def put(a, value):
            kind, x = val(a)
            assert kind == "ident", a
            v[x] = value
        while True:
            if ip >= len(ins):                 # a function without a return value just ends
                self.depth -= 1
                self.frames.pop()
                return None
            op, args = ins[ip]
            if self.depth == 1 and self.stop_before is not None and self.stop_before(op, args):
                self.paused = (name, v, ip)    # 0.36.3: here another stack of the game gets its turn
                raise Paused
            if op in ("callstatic", "callmethod"):
                if op == "callstatic":
                    fn = val(args[0])[1] + "." + val(args[1])[1]
                    params = [get(a) for a in args[4:]]
                else:
                    fn = "self." + val(args[0])[1]
                    params = [val(args[1])[1]] + [get(a) for a in args[4:]]
                def real(fname, values):
                    # a function of the same script runs for real when no stub stands in: its parameters by name,
                    # and (a method) the caller's variables as it sees them - what it writes to them stays in its copy
                    inner = dict(v) if op == "callmethod" else {}
                    inner.update(zip(self.funcs.params.get(fname, []), values))
                    r = self.call(fname, inner)
                    if op == "callmethod" and self.members:
                        v.update({k: inner[k] for k in self.members if k in inner})
                    return r
                if fn in self.stubs:
                    try:
                        r = self.stubs[fn](*params)
                    except TypeError as e:                # 0.36.0: a stand-in of the wrong arity names itself and the call
                        raise KeyError("%s - its stand-in takes other arguments (%s; called with %r)" % (fn, e, params))
                elif op == "callmethod" and val(args[0])[1] in self.funcs:
                    r = real(val(args[0])[1], params[1:])
                elif op == "callstatic" and self.obj and val(args[0])[1] == self.obj and val(args[1])[1] in self.funcs:
                    r = real(val(args[1])[1], params)
                elif op == "callstatic" and self.linked and val(args[0])[1] in self.linked and val(args[1])[1] in self.linked[val(args[0])[1]]:
                    # 0.36.0: a static of another script the test linked in runs for real (the bridge's build over the real MPN_Blocks)
                    other = self.linked[val(args[0])[1]]
                    r = Sim(other, self.stubs, val(args[0])[1], self.linked).call(val(args[1])[1], dict(zip(other.params.get(val(args[1])[1], []), params)))
                else:
                    raise KeyError(fn)
                if val(args[2])[1] != "::NoneVar":
                    put(args[2], r)
                ip += 1
            elif op == "not":
                put(args[0], not bool(get(args[1]))); ip += 1
            elif op == "assign":                      # into a declared local the value takes the local's type, as in the engine
                kind, x = val(args[0])
                v_ = get(args[1])
                t = self.funcs.locals.get(name, {}).get(x) if kind == "ident" and not x.startswith("::") else None
                if isinstance(v_, (int, float)) and not isinstance(v_, bool):
                    if t == "Int" and isinstance(v_, float):
                        v_ = int(v_)                  # a cast on a temporary (`as Int` cuts 3.7 to 3) shows only here
                    elif t == "Float" and isinstance(v_, int):
                        v_ = float(v_)
                put(args[0], v_); ip += 1
            elif op == "cast":                       # `as <type>` of a declared local: Int cuts 3.7 to 3, as the engine does
                c = get(args[1])
                kind, x = val(args[0])
                t = self.funcs.locals.get(name, {}).get(x) if kind == "ident" else None
                if t in ("Int", "Float", "Bool"):
                    put(args[0], {"Int": lambda: int(c), "Float": lambda: float(c), "Bool": lambda: bool(c)}[t]())
                elif t is not None and c is not None and getattr(c, "script", None) not in (None, t) and t not in getattr(c, "parents", ()):
                    put(args[0], None)             # 0.35.1: a cast to a script the stand-in does not carry gives None, as in the engine; 0.40.2: a stand-in may name the types it inherits from (`parents`) - an Armor casts to Form
                else:
                    put(args[0], c)
                ip += 1
            elif op == "propset":                      # a property is written (the script's own or another object's): kept in .log
                self.log.append(("propset", val(args[0])[1], get(args[2]) if len(args) > 2 else None)); ip += 1
            elif op == "propget":                      # dst <- a member of another object (stub "get:<object>.<member>")
                put(args[2], self.stubs["get:" + val(args[1])[1] + "." + val(args[0])[1]]()); ip += 1
            elif op in ("cmp_lt", "cmp_le", "cmp_eq", "cmp_ne", "cmp_ge", "cmp_gt"):
                a, b = get(args[1]), get(args[2])     # one comparison at a time: an empty variable must not fail a "<" that is not asked for
                put(args[0], {"cmp_lt": lambda: a < b, "cmp_le": lambda: a <= b, "cmp_eq": lambda: a == b, "cmp_ne": lambda: a != b,
                              "cmp_ge": lambda: a >= b, "cmp_gt": lambda: a > b}[op]()); ip += 1
            elif op == "imul":
                put(args[0], get(args[1]) * get(args[2])); ip += 1
            elif op == "iadd":
                put(args[0], get(args[1]) + get(args[2])); ip += 1
            elif op in ("isub", "idiv", "fadd", "fsub", "fmul", "fdiv"):   # the same arithmetic on whole numbers and floats
                a, b = get(args[1]), get(args[2])
                put(args[0], {"isub": lambda: a - b, "idiv": lambda: a // b if b else 0, "fadd": lambda: a + b, "fsub": lambda: a - b,
                              "fmul": lambda: a * b, "fdiv": lambda: a / b if b else 0.0}[op]()); ip += 1   # the asked one only
            elif op in ("ineg", "fneg"):              # the unary minus
                put(args[0], -get(args[1])); ip += 1
            elif op == "strcat":                      # dst <- the strings joined
                put(args[0], "".join(str(get(a)) for a in args[1:] if get(a) is not None)); ip += 1
            elif op in ("stricmp", "strcmp"):         # dst <- equal (the engine compares strings without case)
                put(args[0], str(get(args[1])).lower() == str(get(args[2])).lower()); ip += 1
            elif op == "array_length":
                put(args[0], len(get(args[1]))); ip += 1
            elif op == "array_getelement":
                put(args[0], get(args[1])[get(args[2])]); ip += 1
            elif op == "array_setelement":               # 0.34.0: a row put into a list built in a loop
                get(args[0])[get(args[1])] = get(args[2]); ip += 1
            elif op == "array_findelement":              # 0.36.0: Array.Find - the first element equal to the value from the start index, -1 when there is none
                arr, start = get(args[0]), get(args[3])
                put(args[1], next((i for i in range(start, len(arr)) if arr[i] == get(args[2])), -1)); ip += 1
            elif op == "array_create":                  # 0.41.1: `new T[n]` (the list of the errands' kinds) - n elements, each the empty value of the variable's own type
                t = str(self.funcs.locals.get(name, {}).get(val(args[0])[1], "")).lower()
                fill = "" if t.startswith("string") else 0.0 if t.startswith("float") else False if t.startswith("bool") else 0 if t.startswith("int") else None
                put(args[0], [fill] * get(args[1])); ip += 1
            elif op == "jmpf":
                ip = ip + get(args[1]) if not get(args[0]) else ip + 1
            elif op == "jmpt":
                ip = ip + get(args[1]) if get(args[0]) else ip + 1
            elif op == "jmp":
                ip = ip + get(args[0])
            elif op == "ret":
                self.depth -= 1
                self.frames.pop()
                return get(args[0]) if args else None
            else:
                raise ValueError("opcode not modelled: " + op)

def gate(path):
    funcs = load(path)
    bad = 0
    print("=== resolvers: (Petplay installed, our files present) -> what comes back ===")
    for fn, formfn in (("Deals", "FormIDDeals"), ("OwnerQ", "FormIDOwner"), ("Em", "FormIDEventManager"), ("PQ", "FormIDPetQuests")):
        for installed, patch in ((False, False), (True, False), (True, True)):
            state = {"patchCalls": 0}
            obj = "QUEST-OBJECT" if installed else None
            def patchok():
                state["patchCalls"] += 1
                return patch
            stubs = {
                "MPN_State.PetplayInstalled": lambda: installed,
                "MPN_State.PatchOk": patchok,
                "MPN_State." + formfn: lambda: 0x199B4A,
                "Game.GetFormFromFile": lambda fid, esp: obj,
            }
            r = Sim(funcs, stubs).run(fn)
            want = "QUEST-OBJECT" if (installed and patch) else None
            wantCalls = 1 if installed else 0
            ok = (r == want and state["patchCalls"] == wantCalls)
            bad += (not ok)
            print("  %-8s installed=%-5s files=%-5s -> %-13s PatchOk asked %d time(s)   %s" % (
                fn, installed, patch, r, state["patchCalls"], "OK" if ok else "FAIL"))
    print("=== PatchOk: what it answers, and how many engine errors the one call costs ===")
    # the cache key is unset by MPN_Bridge.OnGameLoaded before anything asks (modelled by leaving it out of `saved`);
    # a save can only carry an OLD ask / answer pair, and the new ask never repeats the old number
    for label, esp, patched, level, saved in (
        ("Petplay absent", False, False, 0, {}),
        ("Petplay present, our files absent", True, False, 0, {}),
        ("  same, save holds the old ask / answer pair", True, False, 0, {"MPN_PatchAsk": 777, "MPN_PatchAnswer": 7771}),
        ("Petplay present, our files present", True, True, 1, {}),
        ("  same, save holds the old ask / answer pair", True, True, 1, {"MPN_PatchAsk": 777, "MPN_PatchAnswer": 7771}),
        ("  same, our files older than the bridge needs", True, True, 0, {}),
    ):
        st = dict(saved)
        st.pop("MPN_PatchOk", None)
        errs = {"engine": 0}
        def getint(key, default):
            return st.get(key, default)
        def setint(key, value):
            st[key] = value
        def ask_level(self_):
            if patched:
                st["MPN_PatchAnswer"] = st["MPN_PatchAsk"] * 10 + level
                return None
            errs["engine"] += 1          # the engine's own line: Method MPN_PatchLevel not found
            return None                  # nothing written, nothing returned
        stubs = {
            "MPN_State.KeyPatch": lambda: "MPN_PatchOk",
            "MPN_State.KeyPatchAsk": lambda: "MPN_PatchAsk",
            "MPN_State.KeyPatchAnswer": lambda: "MPN_PatchAnswer",
            "MPN_State.FormIDDeals": lambda: 0x199B4A,
            "MPN_State.PatchLevel": lambda: 1,
            "StorageUtil.GetIntValue": lambda who, key, default: getint(key, default),
            "StorageUtil.GetStringValue": lambda who, key, default="": default,     # 0.41.1: CoreBlock asks whether the event needs a mod - none does here
            "StorageUtil.SetIntValue": lambda who, key, value: setint(key, value),
            "Game.GetFormFromFile": lambda fid, esp_: ("QUEST-OBJECT" if patched else "ORIGINAL-OBJECT") if esp else None,
            "Utility.RandomInt": lambda a, b: 778,      # this session's number: not the saved one
            "self.MPN_PatchLevel": ask_level,
        }
        r = Sim(funcs, stubs).run("PatchOk")
        r2 = Sim(funcs, stubs).run("PatchOk")      # second ask of the same session
        want = patched and level == 1
        ok = (r == want and r2 == want and errs["engine"] == (1 if (esp and not patched) else 0))
        bad += (not ok)
        print("  %-50s -> %-5s (second ask %-5s), engine lines %d, key=%s   %s" % (
            label, r, r2, errs["engine"], st.get("MPN_PatchOk"), "OK" if ok else "FAIL"))
    return bad

def named(path):
    """The owner-candidate filter MPN_UI.NamedCandidate (0.28.4): a named NPC only."""
    funcs = load(path)
    print("=== NamedCandidate: (base, unique, race, playable, name) -> is it offered as an owner ===")
    bad = 0
    for label, base, unique, race, playable, name in (
        ("no base at all", None, False, "RACE", True, "Someone"),
        ("a guard / a courier (not a unique NPC)", "BASE", False, "RACE", True, "Whiterun Guard"),
        ("no race", "BASE", True, None, True, "Someone"),
        ("an animal (not a playable race)", "BASE", True, "RACE", False, "Cat"),
        ("an empty name", "BASE", True, "RACE", True, ""),
        ("a named NPC of a playable race", "BASE", True, "RACE", True, "Ysolda"),
    ):
        stubs = {
            "self.GetLeveledActorBase": lambda self_: base,
            "self.IsUnique": lambda self_: unique,
            "self.GetRace": lambda self_: race,
            "self.IsPlayable": lambda self_: playable,
            "self.GetDisplayName": lambda self_: name,
        }
        r = Sim(funcs, stubs).run("NamedCandidate")
        want = bool(base and unique and race and playable and name)
        ok = (r == want)
        bad += (not ok)
        print("  %-42s -> %-5s   %s" % (label, r, "OK" if ok else "FAIL"))
    return bad

def end(path):
    """The end of the relationship from the panel, MPN_Bridge.ApplyOwnerEnd (0.29.0)."""
    funcs = load(path)
    print("=== ApplyOwnerEnd: (owner, integration, Petplay's own owner) -> what the mod does ===")
    bad = 0
    for label, who, ready, ow, theirs in (
        ("no owner - nothing to end", None, True, "OW", "JENASSA"),
        ("integration, Petplay's owner in place", "JENASSA", True, "OW", "JENASSA"),
        ("integration, Petplay has no owner of its own", "JENASSA", True, None, None),
        ("no integration", "JENASSA", False, None, None),
    ):
        calls = []
        state = {"owner": who}
        stubs = {
            "self.MPReady": lambda self_: ready,
            "MPN_State.Owner": lambda: state["owner"],
            "MPN_State.OwnerQ": lambda: ow,
            "MPN_State.MPOwner": lambda: theirs,
            "self.EndOwnership": lambda self_: calls.append("Petplay EndOwnership"),
            "SN_Collar.Choice": lambda: 2,
            "SN_Collar.TakeOff": lambda pl, idx: calls.append("our collar off (choice %d)" % idx),
            "SN_Rules.Release": lambda: calls.append("our rules released"),          # 0.34.0: the core's own rules go with the owner
            "self.SetOwner": lambda self_, new: (calls.append("our owner -> %s" % new), state.__setitem__("owner", new)),
            "self.ArmEndWord": lambda self_, who: calls.append("end word armed for %s" % who),
            "self.MirrorSuspend": lambda self_, new: calls.append("pause mirror -> %s" % new),
            "self.GetDisplayName": lambda self_: self_,
            "Debug.Trace": lambda *a: None,
        }
        env = {"ownerEndPending": True, "ownerBusy": False}
        Sim(funcs, stubs).run("ApplyOwnerEnd", env)
        want = [] if who is None else (
            ["Petplay EndOwnership", "our rules released", "our owner -> None", "end word armed for %s" % who, "pause mirror -> None"] if (ready and ow and theirs) else
            ["our collar off (choice 2)", "our rules released", "our owner -> None", "end word armed for %s" % who, "pause mirror -> None"])
        ok = calls == want and env["ownerEndPending"] is False and env["ownerBusy"] is False
        bad += (not ok)
        print("  %-46s %-5s %s   %s" % (label, "->", "; ".join(calls) if calls else "nothing", "OK" if ok else "FAIL (wanted %s)" % want))
    return bad

def words(path):
    """The owner's word about the start and the end of the relationship (0.30.0): the texts and their delivery."""
    funcs = load(path)
    bad = 0
    print("=== OwnerStartText / OwnerEndText: what the owner is told ===")
    for label, fn, collar, want in (
        ("start, a collar chosen", "OwnerStartText", True,
         "Liami has acknowledged you as their owner, and you agreed to command them. "
         "You put on them the collar that Liami must always wear."),
        ("start, no collar", "OwnerStartText", False,
         "Liami has acknowledged you as their owner, and you agreed to command them."),
        ("end", "OwnerEndText", False,
         "Liami was your submissive, but you agreed to pause this relationship."),
    ):
        stubs = {"MPN_State.PetName": lambda: "Liami"}
        env = {"collar": collar} if fn == "OwnerStartText" else {}
        r = Sim(funcs, stubs).run(fn, env)
        ok = r == want
        bad += (not ok)
        print("  %-28s %s   %s" % (label, ascii(r) if ok else "FAIL: got %s" % ascii(r), "OK" if ok else ""))
    print("=== WordState: (AI mode, suspension, world ready, age of the word) -> 1 send / 0 wait / -1 drop ===")
    for label, ai, sus, ready, age, want in (
        ("AI mode off", False, False, True, 1.0, -1),
        ("the mod is suspended", True, True, True, 1.0, -1),
        ("older than a minute", True, False, True, 61.0, -1),
        ("a menu is open / the NPC is not loaded", True, False, False, 1.0, 0),
        ("the world is ready", True, False, True, 1.0, 1),
    ):
        st = {"aiActive": ai, "::PlayerRef_var": "TESITA"}
        stubs = {
            "Utility.GetCurrentRealTime": lambda: 100.0 + age,
            "MPN_State.IsSuspended": lambda: sus,
            "self.NarrationReady": lambda self_, who: ready,
            "self.IsInCombat": lambda obj: False,             # the NPC and the player alike
        }
        r = Sim(funcs, stubs).run("WordState", dict(st, who="JENASSA", armedRT=100.0))
        ok = r == want
        bad += (not ok)
        print("  %-42s -> %-3s %s" % (label, r, "OK" if ok else "FAIL (wanted %d)" % want))
    print("=== DeliverStartWord / DeliverEndWord: (AI mode, suspension, world ready, age) -> what goes out ===")
    for label, ai, sus, ready, age, want in (
        ("AI mode off - both words are dropped", False, False, True, 1.0, "clear"),
        ("the mod is suspended - dropped", True, True, True, 1.0, "clear"),
        ("a menu is open / the NPC is not loaded - it waits", True, False, False, 1.0, "wait"),
        ("older than a minute - dropped", True, False, True, 61.0, "clear"),
        ("the world is ready - each goes out on its own call", True, False, True, 1.0, "send"),
        ("nothing armed - nothing happens", True, False, True, 1.0, "empty"),
    ):
        calls = []
        st = {"endWordTo": "JENASSA" if want != "empty" else None, "startWordTo": "YSOLDA" if want != "empty" else None,
              "endWordRT": 100.0, "startWordRT": 100.0, "startWordCollar": True, "aiActive": ai, "::PlayerRef_var": "TESITA"}
        stubs = {
            "Utility.GetCurrentRealTime": lambda: 100.0 + age,
            "MPN_State.IsSuspended": lambda: sus,
            "self.NarrationReady": lambda self_, who: ready,
            "self.IsInCombat": lambda obj: False,             # the NPC and the player alike
            "self.OwnerEndText": lambda self_: "<end>",
            "self.OwnerStartText": lambda self_, collar: "<start collar=%s>" % collar,
            "SkyrimNetApi.DirectNarration": lambda text, who, pl: calls.append((text, who)) or 0,
            "self.GetDisplayName": lambda self_: self_,
            "Debug.Trace": lambda *a: None,
        }
        sim = Sim(funcs, stubs)
        sim.run("DeliverStartWord", st)          # the tick's order: the start word first, the lists, then the end word
        sim.run("DeliverEndWord", st)
        sent = [c for c in calls if c[0].startswith("<")]
        if want == "send":
            ok = sent == [("<start collar=True>", "YSOLDA"), ("<end>", "JENASSA")] and st["endWordTo"] is None and st["startWordTo"] is None
        elif want == "clear":
            ok = not sent and st["endWordTo"] is None and st["startWordTo"] is None
        elif want == "empty":
            ok = not sent and st["endWordTo"] is None and st["startWordTo"] is None
        else:
            ok = not sent and st["endWordTo"] == "JENASSA" and st["startWordTo"] == "YSOLDA"
        bad += (not ok)
        print("  %-52s -> %s   %s" % (label, sent if sent else ("kept" if want == "wait" else "nothing"), "OK" if ok else "FAIL"))
    # The tick itself: the start word must go out BEFORE the lists are built (0.31.0 - the first snapshot after a
    # relationship starts took about 15 s in his game), the end word and the rule watch after it.
    upd = [val(args[0] if op == "callmethod" else args[1])[1] for op, args in funcs["OnUpdate"] if op in ("callmethod", "callstatic")]
    chain = ["ApplyOwnerChange", "DeliverStartWord", "PublishSnapshot", "DeliverEndWord", "RulesOffWatch"]
    order = [upd.index(f) for f in chain] if all(f in upd for f in chain) else None
    ok = order == sorted(order)
    bad += (not ok)
    print("=== OnUpdate: the change itself, then the start word, then the lists, then the end word and the rule watch ===")
    print("  %s   %s" % (chain if ok else "WRONG ORDER: %s" % order, "OK" if ok else "FAIL"))
    chg = funcs["ApplyOwnerChange"]
    noted = any("MPN_LastOwnerAct" in " ".join(args) for op, args in chg)
    ok = noted
    bad += (not ok)
    print("=== ApplyOwnerChange: the initiative timer starts with the relationship (no nudge in the same tick) ===")
    print("  %s   %s" % ("MPN_LastOwnerAct is written" if ok else "MPN_LastOwnerAct is NOT written", "OK" if ok else "FAIL"))
    return bad

def begin(path):
    """The patched pc_Owner.Begin (0.30.0): under our AI mode Petplay's own begin story is not shown - the bridge speaks."""
    funcs = load(path)
    print("=== pc_Owner.Begin: (our AI mode) -> does Petplay's begin story go out ===")
    bad = 0
    for label, ai, want in (
        ("AI mode on - no story from Petplay", True, ["checkMarriage", "skip to pet", "repair spouse links"]),
        ("AI mode off - Petplay's story as before", False, ["checkMarriage", "skip to pet", "repair spouse links", "story <Petplay's begin text>"]),
    ):
        calls = []
        running = {"n": 0}
        def is_running(mm):                      # the quest is started inside Begin (checkMarriage) - not running at the first ask
            running["n"] += 1
            return running["n"] > 1
        stubs = {
            "self.MCM": lambda self_: "MCM",
            "self.Lib": lambda self_: "LIB",
            "self.Choose": lambda m, who: True,
            "self.Main": lambda self_: "MM",
            "self.IsRunning": is_running,
            "self.checkMarriage": lambda lib: calls.append("checkMarriage"),
            "Utility.Wait": lambda s: None,
            "self.GetStage": lambda mm: 100,
            "self.debugSkipToPet": lambda mm: calls.append("skip to pet"),
            "self.Deals": lambda self_: "DEALS",
            "self.RepairSpouseLinks": lambda d: calls.append("repair spouse links"),
            "SN_Collar.Active": lambda: False,
            "self.IsSpouse": lambda self_, who: False,
            "self.SetBond": lambda self_, v: None,
            "self.Rank": lambda self_: 0,
            "self.GetDisplayName": lambda who: who,
            "self.log": lambda lib, text, a, b: None,
            "self.MPN_AIOn": lambda self_: ai,
            "self.BeginText": lambda self_, who, spouse: "<Petplay's begin text>",
            "self.Story": lambda self_, t: calls.append("story " + t),
            "get:mm.spouse": lambda: "JENASSA",
        }
        env = {"who": "JENASSA", "::Debt_var": 0, "::SpouseStartBond_var": 20.0, "::FollowerStartBond_var": 10.0,
               "::Bond_var": 0.0, "wasSpouse": False, "initDone": False, "lastRank": -1}
        Sim(funcs, stubs).run("Begin", env)
        ok = calls == want
        bad += (not ok)
        print("  %-40s %-5s %s   %s" % (label, "->", "; ".join(calls) if calls else "nothing", "OK" if ok else "FAIL (wanted %s)" % want))
    return bad

def objname(path):
    """The script's name as its disassembly states it ("" when not found)."""
    for l in open(path, encoding="utf-8", errors="replace").read().splitlines():
        m = re.match(r"\s*object name: '(\w+)'", l)
        if m:
            return m.group(1)
    return ""

def cd(path):
    """The cooldowns of MPN_Blocks as the user specified them on 2026-12-19 (0.31.0): scenes count from their end,
    tricks and errands from their start, a rule's own cooldown from leaving the pet and only its global one from the order."""
    funcs = load(path)
    bad = 0
    obj = objname(path)

    def store(day):
        """StorageUtil on None, as far as these functions go: values by key, string lists by key."""
        st = {"now": day}
        st["MPN_RulesNow"], st["MPN_RulesSeen"] = [], []
        get = {
            "int": lambda who, key, default: st[key] if isinstance(st.get(key), int) else default,
            "float": lambda who, key, default: st[key] if isinstance(st.get(key), (int, float)) else default,
        }
        stubs = {
            "Utility.GetCurrentGameTime": lambda: st["now"],
            "StorageUtil.GetIntValue": get["int"],
            "StorageUtil.SetIntValue": lambda who, key, value: st.__setitem__(key, value),
            "StorageUtil.UnSetIntValue": lambda who, key: st.pop(key, None),
            "StorageUtil.GetFloatValue": get["float"],
            "StorageUtil.SetFloatValue": lambda who, key, value: st.__setitem__(key, value),
            "StorageUtil.GetStringValue": lambda who, key, default="": default,     # 0.41.1: CoreBlock asks whether the event needs a mod - none does here
            "StorageUtil.StringListFind": lambda who, key, v: -1,                 # 0.42.0: CoreBlock's look into the repeat window (the window is off in these stores)
            "StorageUtil.StringListCount": lambda who, key: len(st[key]) if isinstance(st.get(key), list) else 0,
            "StorageUtil.StringListGet": lambda who, key, i: st[key][i],
            "StorageUtil.StringListAdd": lambda who, key, value, allow=True: (st[key].append(value) if allow or value not in st.setdefault(key, []) else None),
            "StorageUtil.StringListClear": lambda who, key: st.__setitem__(key, []),
            "StringUtil.Find": lambda s, sub, start=0: s.find(sub, start),
            "StringUtil.GetLength": lambda s: len(s),
            "StringUtil.Substring": lambda s, start, length: s[start:start + length] if length > 0 else s[start:],
            "Debug.Trace": lambda *a: None,
            # the rest of CoreBlock's questions, outside the cooldowns (this script's functions call each other statically)
            "MPN_Blocks.FailedHere": lambda name: False,
            "MPN_Blocks.MaxRules": lambda: 10,
            "MPN_Blocks.HasTag": lambda tags, tag: False,
        }
        return st, Sim(funcs, stubs, obj)

    def report(label, got, want):
        nonlocal bad
        ok = got == want
        bad += (not ok)
        print("  %-62s %s   %s" % (label, got if ok else "FAIL: got %s, wanted %s" % (got, want), "OK" if ok else ""))

    print("=== which cooldown starts, and when (game days; a rule ordered for 2 days with an own cooldown of 1 day) ===")
    st, sim = store(0.0)
    st["MPN_CDGlobal"] = 24                      # hours
    st["MPN_CD|rule|Gag"] = 1                    # days
    st["MPN_CD|scene|A night on display"] = 2
    sim.run("StartGlobalCooldown", {"kind": "rule", "name": "Gag"})       # what the rule's order does now
    report("a rule is ordered (day 0): the global one only",
           (st.get("MPN_CDGlobalAt"), "MPN_CDAt|rule|Gag" in st), (0.0, False))
    st["MPN_RulesNow"] = ["Gag|Active - gagged|active, gagged"]
    sim.run("RulesOffWatch")                     # the first tick only remembers what stands on the pet
    report("first tick: remembers the rule, starts nothing", ("MPN_CDAt|rule|Gag" in st, st["MPN_RulesSeen"]), (False, ["Gag"]))
    st["now"] = 1.0
    st["MPN_RulesNow"] = ["Gag|Active - gagged|active, gagged"]
    sim.run("RulesOffWatch")
    report("day 1, the rule still runs: nothing", ("MPN_CDAt|rule|Gag" in st,), (False,))
    report("day 1: the rule is blocked as active, not as cooling down",
           sim.run("CoreBlock", {"kind": "rule", "name": "Gag", "tags": ""}), "active")
    st["now"] = 2.0
    st["MPN_RulesNow"] = []                      # expired, the owner freed the pet / the rule closed
    sim.run("RulesOffWatch")
    report("day 2, the rule left the pet: its own cooldown starts NOW", st.get("MPN_CDAt|rule|Gag"), 2.0)
    report("day 2: blocked by the cooldown, a full day left",
           (sim.run("CoreBlock", {"kind": "rule", "name": "Gag", "tags": ""}), sim.run("CdLeft", {"kind": "rule", "name": "Gag"})), ("cooldown", 1.0))
    st["now"] = 2.9
    report("day 2.9: still blocked", sim.run("CoreBlock", {"kind": "rule", "name": "Gag", "tags": ""}), "cooldown")
    st["now"] = 3.0
    report("day 3: the rest is over", sim.run("CoreBlock", {"kind": "rule", "name": "Gag", "tags": ""}), "")
    report("the global cooldown ran from the order: over 24 h later", round(sim.run("CdGlobalLeft", {}), 3), 0.0)
    st["now"] = 0.5
    report("half a day after the order the global one still blocks everything",
           sim.run("CoreBlock", {"kind": "rule", "name": "Cuff", "tags": ""}), "cooldown")

    st, sim = store(0.0)
    st["MPN_CDGlobal"] = 24
    st["MPN_CD|scene|A night on display"] = 2
    sim.run("StartCooldowns", {"kind": "scene", "name": "A night on display"})   # a scene's honest end
    report("a scene ended (day 0): both", (st.get("MPN_CDGlobalAt"), st.get("MPN_CDAt|scene|A night on display")), (0.0, 0.0))
    st["now"] = 5.0
    st["MPN_CD|trick|Solo show"] = 3
    sim.run("StartCooldowns", {"kind": "trick", "name": "Solo show"})           # a trick's / an errand's order
    report("a trick ordered (day 5): both, from the order", (st.get("MPN_CDGlobalAt"), st.get("MPN_CDAt|trick|Solo show")), (5.0, 5.0))

    st, sim = store(0.0)
    st["MPN_CDGlobal"] = 0
    st["MPN_CD|rule|Gag"] = 1
    sim.run("StartGlobalCooldown", {"kind": "rule", "name": "Gag"})
    report("global cooldown switched off: the order starts nothing", "MPN_CDGlobalAt" in st, False)
    st["MPN_RulesNow"] = ["Gag|Active|active", "Cuff|Active|active"]
    sim.run("RulesOffWatch")
    st["now"] = 4.0
    st["MPN_RulesNow"] = []                      # the relationship ended - every rule that stood gets its rest
    sim.run("RulesOffWatch")
    report("the relationship ends (day 4): the rule with a cooldown gets it, the one without nothing, the global one nothing",
           (st.get("MPN_CDAt|rule|Gag"), "MPN_CDAt|rule|Cuff" in st, "MPN_CDGlobalAt" in st, st["MPN_RulesSeen"]), (4.0, False, False, []))

    st, sim = store(0.0)
    st["MPN_CDGlobal"] = 12
    st["MPN_CD|rule|Gag"] = 1
    sim.run("StartOwnCooldown", {"kind": "rule", "name": "Gag"})
    report("own only: the global one is not touched", "MPN_CDGlobalAt" in st, False)
    sim.run("StartCooldowns", {"kind": "scene", "name": "X"})
    sim.run("StartCooldowns", {"kind": "scene", "name": "Y"})
    report("a second scene ends: the global cooldown starts again from it", (st.get("MPN_CDGlobalAt"), st["MPN_RulesSeen"]), (0.0, []))
    return bad

def putrule(path):
    """MPN_Actions.PutRule (0.31.0): the order of a rule starts the global cooldown only."""
    funcs = load(path)
    put = " ".join(a for op, args in funcs["PutRule"] for a in args)
    got = ("StartGlobalCooldown" in put, "StartCooldowns" in put)
    print("=== PutRule: the order of a rule starts the global cooldown and not its own one ===")
    print("  %-62s %s   %s" % ("StartGlobalCooldown called / StartCooldowns called", got, "OK" if got == (True, False) else "FAIL"))
    return 0 if got == (True, False) else 1

def laws(path):
    """MPN_Bridge.ApplyLaws / SetLawsOn (0.32.0): the plugin's laws stand allowed while the mod is suspended OR its laws
    and registration are switched off - two independent reasons over one saved copy of the player's values."""
    funcs = load(path)
    bad = 0
    print("=== ApplyLaws: (the mod suspended, laws and registration on) -> what is asked of the plugin ===")
    for sus, on, want in ((False, True, "laws back"), (True, True, "laws allowed"), (False, False, "laws allowed"), (True, False, "laws allowed")):
        calls = []
        stubs = {
            "MPN_State.IsSuspended": lambda: sus,
            "MPN_State.LawsOn": lambda: on,
            "MPN_State.MPLawsSuspend": lambda: calls.append("laws allowed"),
            "MPN_State.MPLawsRestore": lambda: calls.append("laws back"),
        }
        Sim(funcs, stubs).run("ApplyLaws", {})
        ok = calls == [want]
        bad += (not ok)
        print("  suspended=%-5s laws on=%-5s -> %-13s %s" % (sus, on, "; ".join(calls) if calls else "nothing", "OK" if ok else "FAIL (wanted %s)" % want))
    print("=== SetLawsOn: (the switch was, it is moved to) -> key written, laws applied, dossier rewritten, lists rebuilt ===")
    for was, to, want in (
        (True, False, ["key = 0", "apply", "dossier", "tick in 1.0 s"]),
        (False, True, ["key = 1", "apply", "dossier", "tick in 1.0 s"]),
        (True, True, ["key = 1"]),
        (False, False, ["key = 0"]),
    ):
        st = {"lawsOn": was}
        calls = []
        stubs = {
            "MPN_State.LawsOn": lambda: st["lawsOn"],
            "MPN_State.KeyLawsOn": lambda: "MPN_LawsOn",
            "StorageUtil.SetIntValue": lambda who, key, v: (calls.append("key = %d" % v), st.__setitem__("lawsOn", v == 1)),
            "self.ApplyLaws": lambda self_: calls.append("apply"),
            "MPN_State.Deals": lambda: "DEALS",
            "self.PublishLaws": lambda self_, d: calls.append("dossier"),
            "self.RegisterForSingleUpdate": lambda self_, s: calls.append("tick in %s s" % s),
            "Debug.Trace": lambda *a: None,
        }
        Sim(funcs, stubs).run("SetLawsOn", {"on": to})
        ok = calls == want
        bad += (not ok)
        print("  was on=%-5s moved to on=%-5s -> %s   %s" % (was, to, "; ".join(calls) if calls else "nothing", "OK" if ok else "FAIL (wanted %s)" % want))
    return bad

def court(path):
    """MPN_Actions.VisitCourt (0.32.0): with laws and registration switched off the visit to the court is refused - from
    the list and from the owner's memory alike - before anything of the court is looked at. Registration and the Crown
    Pet coronation ride on the same visit. The core's own block keeps its place in front."""
    funcs = load(path)
    bad = 0
    print("=== VisitCourt: (laws and registration, the core's block) -> what the owner is told, is the visit set ===")
    for on, core, want in (
        (True, "", ["tick in 3.0 s", "The court visit is set"]),
        (False, "", ["trace laws", "REFUSAL(laws)"]),
        (False, "place", ["trace place", "REFUSAL(place)"]),
    ):
        calls = []
        stubs = {
            "MPN_State.GuardOk": lambda who: True,
            "MPN_State.Deals": lambda: "DEALS",
            "self.JarlSlot": lambda self_: "J9",
            "MPN_Blocks.CoreBlock": lambda kind, name, tags: core,
            "MPN_State.LawsOn": lambda: on,
            "MPN_Blocks.Trace": lambda kind, name, code: calls.append("trace " + code),
            "MPN_Blocks.Refusal": lambda kind, name, code: "REFUSAL(" + code + ")",
            "self.Pet": lambda self_: "PET",
            "MPN_Events.SendFeedback": lambda text, who, pet: calls.append(text.split(":")[0] if text.startswith("The court visit is set") else text),
            "self.HoldHere": lambda self_: 0,
            "self.NightRunning": lambda self_: False,
            "self.StartPending": lambda self_: False,
            "MPN_State.Em": lambda: None,
            "self.IsRegistered": lambda self_, h: False,
            "self.NoteActivity": lambda self_, what, name: None,
            "self.RegisterForSingleUpdate": lambda self_, s: calls.append("tick in %s s" % s),
        }
        sim = Sim(funcs, stubs)
        env = {"akSpeaker": "OWNER", "mpnPendingCourt": False, "mpnPendingEventName": ""}   # the script's own variables start empty
        sim.run("VisitCourt", env)
        ok = calls == want and bool(env["mpnPendingCourt"]) == (on and core == "") and sim.log == []
        bad += (not ok)
        print("  laws %-5s core block %-6s -> visit %-3s %-55s   %s" % (
            on, core or "none", "set" if env["mpnPendingCourt"] else "no", "; ".join(calls), "OK" if ok else "FAIL (wanted %s)" % want))
    return bad

def lawcopy(path):
    """pc_DealsQuest (the patched script of Mothra's Petplay): the law rows against the saved copy of the player's values
    (0.32.0). The copy exists while the mod is suspended (0.23.0) or its laws and registration are switched off: a law
    row shows the copy's value and an edit goes to the copy - the live bounty, what the guards go by, stays 0 until the
    laws come back. Without a copy the rows show and edit the live bounty. The categories stay in the catalog while the
    laws are switched off; only the mod's suspend hides Laws."""
    funcs = load(path)
    bad = 0
    def store(copied, suspend=0, saved=None):
        st = {"MPN_SUSLAW": 1 if copied else 0, "MPN_Suspend": suspend}
        st.update(saved or {})
        return st
    common = {
        "self.Setup": lambda self_: None, "self.SetupLaws": lambda self_: None,
        "self.PillorySlot": lambda self_: None, "self.WalkSlot": lambda self_: None, "self.JarlSlot": lambda self_: None,
        "self.PQ": lambda self_: None,                     # 0.42.2: the errands (the category Errands) - not asked by a law row's way
        "self.CrimeName": lambda self_, c, pet: "Nudity",
        "PapyrusUtil.ClampInt": lambda x, lo, hi: int(max(lo, min(hi, x))),
        "pc_PNO.Installed": lambda: True,
    }
    print("=== the settings while the laws are switched off: the law rows show the saved values, the categories stay ===")
    canned = {"observe": "Registration|observe|num", "petlaw0": "Laws|petlaw0|num", "waitmode": "Waiting|waitmode|choice"}
    for label, copied, susp, live, want_row, want_cats in (
        ("laws on, no copy", False, 0, 250, "Laws|petlaw0|num|Nudity|250|0|1000|gold||", ["Registration", "Laws", "Waiting"]),
        ("laws switched off, copy exists", True, 0, 0, "Laws|petlaw0|num|Nudity|250|0|1000|gold||", ["Registration", "Laws", "Waiting"]),
        ("mod suspended, copy exists", True, 1, 0, "Laws|petlaw0|num|Nudity|250|0|1000|gold||", ["Registration", "Waiting"]),
    ):
        st = store(copied, susp, {"MPN_SUSLAW|petlaw0": 250})
        getint = lambda who, key, default: st[key] if key in st else default
        base = dict(common, **{"StorageUtil.GetIntValue": getint, "self.MPN_LawBounty": lambda self_, li: live})
        row = Sim(funcs, base).run("MPN_SetRowById", {"id": "petlaw0"})
        rows = Sim(funcs, dict(base, **{
            "Utility.CreateStringArray": lambda n, fill=None: [],
            "self.MPN_SettingIds": lambda self_: ["observe", "petlaw0", "waitmode"],
            "self.MPN_SetRowById": lambda self_, id: canned[id],
            "self.MPN_SetRowFor": lambda self_, id, *rest: canned[id],      # 0.39.0: the catalog hands over the quests it asked once (0.42.2: the errands too)
            "StringUtil.Find": lambda s, sub, start=0: s.find(sub),
            "self.MPN_SetAdd": lambda self_, out, r: out + [r],
        })).run("MPN_SettingsCatalog") or []
        cats = [r.split("|")[0] for r in rows]
        ok = row == want_row and cats == want_cats
        bad += (not ok)
        print("  %-34s row %-48s categories %s   %s" % (label, row, cats, "OK" if ok else "FAIL (wanted %s, %s)" % (want_row, want_cats)))
    print("=== MPN_SetSetting: (state, the setting) -> where the edit goes; the live bounty is written only without a copy ===")
    for label, copied, susp, sid, v, want in (
        ("laws on, a law -> the live bounty", False, 0, "petlaw0", 300.0, ["live law 0 = 300", "row"]),
        ("laws off, a law -> the copy", True, 0, "petlaw0", 300.0, ["copy petlaw0 = 300", "row"]),
        ("laws off, over the ceiling -> clamped", True, 0, "petlaw3", 5000.0, ["copy petlaw3 = 1000", "row"]),
        ("mod suspended, a law -> nothing", True, 1, "petlaw0", 300.0, []),
        ("laws on, pee law (PNO) -> live value", False, 0, "peepet", 40.0, ["row"]),
        ("laws off, pee law (PNO) -> the copy", True, 0, "peeperson", 40.0, ["copy peeperson = 40", "row"]),
    ):
        st = store(copied, susp)
        calls = []
        def add(self_, out, r):
            calls.append("row")
            return out + [r]
        stubs = dict(common, **{
            "Utility.CreateStringArray": lambda n, fill=None: [],
            "StorageUtil.GetIntValue": lambda who, key, default: st[key] if key in st else default,
            "StorageUtil.SetIntValue": lambda who, key, value: calls.append("copy %s = %d" % (key.replace("MPN_SUSLAW|", ""), value)),
            "StorageUtil.GetStringValue": lambda who, key, default="": default,     # 0.41.1: CoreBlock asks whether the event needs a mod - none does here
            "self.MPN_LawBountySet": lambda self_, li, n: calls.append("live law %d = %d" % (li, n)),
            "self.MPN_SetAdd": add,
            "self.MPN_SetRowById": lambda self_, id: "ROW",
        })
        sim = Sim(funcs, stubs)
        env = {"id": sid, "v": v}
        out = sim.run("MPN_SetSetting", env)
        # the live pee bounties are the script's own variables: written only where the copy does not stand in
        written = [k for k in env if k.startswith("::PeeBounty")]
        want_written = ["::PeeBountyPet_var"] if sid == "peepet" else []
        ok = calls == want and sorted(written) == sorted(want_written) and (env.get("::PeeBountyPet_var") == 40 if want_written else True) and len(out) == (1 if want else 0)
        bad += (not ok)
        print("  %-42s -> %-28s live written: %-20s   %s" % (
            label, "; ".join(calls) or "nothing", ", ".join(k[2:-4] for k in written) or "none",
            "OK" if ok else "FAIL (wanted %s, live written %s)" % (want, want_written)))
    return bad

def rec(calls, name, result=None):
    """A stub for a method of the script under test: writes its name into the log and answers `result`."""
    def f(self_, *a):
        calls.append(name)
        return result
    return f

def bond_core(path):
    """MPN_State: the bond as the core's own number (0.33.0) - Bond / BondSet / BondForget / BondChange / BondAdopt and the
    text the panel reads. Whole numbers 0..100; before 0.33.0 the key MPN_Bond carried the mirror of Petplay's bond."""
    funcs = load(path)
    bad = 0
    def store(init=None, owner=None):
        st = dict(init or {})
        stubs = {
            "MPN_State.KeyBond": lambda: "MPN_Bond",
            "MPN_State.KeyBondSet": lambda: "MPN_BondSet",
            "StorageUtil.GetStringValue": lambda who, key, default="": default,     # 0.41.1: CoreBlock asks whether the event needs a mod - none does here
            "StorageUtil.GetIntValue": lambda who, key, default: st[key] if key in st else default,
            "StorageUtil.SetIntValue": lambda who, key, value: st.__setitem__(key, value),
            "StorageUtil.UnSetIntValue": lambda who, key: st.pop(key, None),
            "PapyrusUtil.ClampInt": lambda x, lo, hi: int(max(lo, min(hi, x))),
            "MPN_State.Owner": lambda: owner,
        }
        return st, stubs
    print("=== BondChange: (the number before, the change) -> the number after, how far it really moved ===")
    for start, delta, want_value, want_moved in ((10, 5, 15, 5), (10, -25, 0, -10), (98, 5, 100, 2), (100, 3, 100, 0), (0, -10, 0, 0)):
        st, stubs = store({"MPN_BondSet": 1, "MPN_Bond": start})
        moved = Sim(funcs, stubs, "MPN_State").run("BondChange", {"delta": delta})
        ok = (moved, st["MPN_Bond"]) == (want_moved, want_value)
        bad += (not ok)
        print("  %3d %+d -> %3d, moved %+d   %s" % (start, delta, st["MPN_Bond"], moved, "OK" if ok else "FAIL (wanted %d, %+d)" % (want_value, want_moved)))
    print("=== a number that is not ours yet reads 0; BondSet keeps it inside 0..100; BondForget erases it ===")
    st, stubs = store()
    sim = Sim(funcs, stubs, "MPN_State")
    a = (sim.run("Bond"), sim.run("HasBond"))
    sim.run("BondSet", {"v": 150})
    b = (st.get("MPN_Bond"), sim.run("HasBond"))
    sim.run("BondForget")
    c = (sim.run("Bond"), sim.run("HasBond"), "MPN_Bond" in st, "MPN_BondSet" in st)
    ok = a == (0, False) and b == (100, True) and c == (0, False, False, False)
    bad += (not ok)
    print("  before %s, after BondSet(150) %s, after BondForget %s   %s" % (a, b, c, "OK" if ok else "FAIL"))
    print("=== BondAdopt (a save of an older build: no flag, the key holds Petplay's mirror): (an owner?, the mirror) -> our number ===")
    for label, has_owner, init, want in (
        ("an owner, mirror 62", True, {"MPN_Bond": 62}, 62),
        ("an owner, no key (no Petplay)", True, {}, 10),
        ("an owner, mirror -25", True, {"MPN_Bond": -25}, 0),
        ("no owner, mirror 62", False, {"MPN_Bond": 62}, "forgotten"),
    ):
        st, stubs = store(init)
        Sim(funcs, stubs, "MPN_State").run("BondAdopt", {"hasOwner": has_owner})
        got = "forgotten" if "MPN_Bond" not in st else st["MPN_Bond"]
        ok = got == want
        bad += (not ok)
        print("  %-30s -> %-9s   %s" % (label, got, "OK" if ok else "FAIL (wanted %s)" % want))
    st, stubs = store({"MPN_Bond": 62})
    sim = Sim(funcs, stubs, "MPN_State")
    sim.run("BondAdopt", {"hasOwner": True})
    st["MPN_Bond"] = 70
    sim.run("BondAdopt", {"hasOwner": True})
    ok = st["MPN_Bond"] == 70
    bad += (not ok)
    print("  a second adopt, after a change, leaves the number alone: %d   %s" % (st["MPN_Bond"], "OK" if ok else "FAIL"))
    print("=== OwnerBondText (what Core shows): no owner -> ''; an old save adopts the mirror; our number as it is ===")
    for label, owner, init, want, want_flag in (
        ("no owner", None, {"MPN_BondSet": 1, "MPN_Bond": 55}, "", 1),
        ("old save, an owner, mirror 62", "LYDIA", {"MPN_Bond": 62}, "62", 1),
        ("our number 55", "LYDIA", {"MPN_BondSet": 1, "MPN_Bond": 55}, "55", 1),
    ):
        st, stubs = store(init, owner)
        r = Sim(funcs, stubs, "MPN_State").run("OwnerBondText")
        r = str(r)                                     # `as String` of a temporary: the engine makes the text, the reader has no type for it
        ok = r == want and st.get("MPN_BondSet") == want_flag
        bad += (not ok)
        print("  %-30s -> %-4r flag %s   %s" % (label, r, st.get("MPN_BondSet"), "OK" if ok else "FAIL (wanted %r, flag %s)" % (want, want_flag)))
    return bad

def bond_bridge(path):
    """MPN_Bridge (0.33.0): SetOwner gives a NEW owner the bond 10 and forgets it when the owner is cleared (the same owner
    again - untouched); ActivateAIMode carries a save of an older build over once and drops the stale rank / tone keys."""
    funcs = load(path)
    bad = 0
    print("=== SetOwner: (who was the owner, who is set now) -> the bond, the alias ===")
    for before, who, want in (
        (None, "A", ["bond = 10", "alias -> A"]), ("A", "A", ["alias -> A"]), ("A", "B", ["bond = 10", "alias -> B"]),
        ("A", None, ["alias cleared", "bond forgotten"]),
    ):
        calls = []
        stubs = {
            "MPN_State.OwnerAlias": lambda: "ALIAS",
            "self.GetActorReference": lambda self_: before,
            "MPN_State.BondSet": lambda v: calls.append("bond = %d" % v),
            "MPN_State.BondForget": lambda: calls.append("bond forgotten"),
            "self.ForceRefTo": lambda self_, w: calls.append("alias -> %s" % w),
            "self.Clear": lambda self_: calls.append("alias cleared"),
        }
        Sim(funcs, stubs).run("SetOwner", {"who": who})
        ok = calls == want
        bad += (not ok)
        print("  %-6s -> %-6s %s   %s" % (before or "nobody", who or "nobody", "; ".join(calls) or "nothing", "OK" if ok else "FAIL (wanted %s)" % want))
    print("=== ActivateAIMode on a save: (the number is already ours?, is there an owner) -> adoption, stale keys dropped ===")
    stale = ["unset MPN_Rank", "unset MPN_RankName", "unset MPN_Tone", "unset MPN_ToneName"]
    gone = ["unset MPN_OffensePending", "unset MPN_LastOffense"]          # 0.42.0: the two keys of the pending offense - dropped at every (re)applying, owner or no
    for ours, owner, want in ((False, "LYDIA", ["adopt: owner"] + stale + gone), (True, "LYDIA", ["adopt: owner"] + gone), (False, None, ["adopt: no owner"] + stale + gone)):
        calls = []
        stubs = {
            "self.OwnerSync": lambda self_: None,
            "MPN_State.HasBond": lambda: ours,
            "MPN_State.Owner": lambda: owner,
            "MPN_State.BondAdopt": lambda has: calls.append("adopt: %s" % ("owner" if has else "no owner")),
            "StorageUtil.UnSetIntValue": lambda who, key: calls.append("unset " + key),
            "StorageUtil.UnSetStringValue": lambda who, key: calls.append("unset " + key),
            "self.MPReady": lambda self_: False,
            "MPN_State.Deals": lambda: None, "MPN_State.Em": lambda: None,
            "self.MirrorSuspend": lambda self_, w: None, "self.ApplyLaws": lambda self_: None,
            "MPN_State.KeyAI": lambda: "MPN_AI",
            "StorageUtil.SetIntValue": lambda who, key, v: calls.append("%s = %d" % (key, v)),
            "self.PublishPetplayFlag": lambda self_: None,
            "MPN_Blocks.KeyRulesSeen": lambda: "MPN_RulesSeen",
            "StorageUtil.StringListClear": lambda who, key: None,
            "self.RegisterForSingleUpdate": lambda self_, s: None,
            "MPN_Events.SendAIEvent": lambda *a: None, "Debug.Notification": lambda *a: None,
        }
        env = {"reassert": True}
        Sim(funcs, stubs).run("ActivateAIMode", env)
        got = [c for c in calls if c != "MPN_AI = 1"]
        ok = got == want and env.get("aiActive") is True
        bad += (not ok)
        print("  ours %-5s owner %-5s -> %s   %s" % (ours, owner or "none", "; ".join(got), "OK" if ok else "FAIL (wanted %s)" % want))
    return bad

def bond_actions(path):
    """MPN_Actions (0.33.0): ServitudeNetAdjustBond and ServitudeNetPunishPet write the core's bond and nothing else - no
    call into Petplay, no gold. The change is a whole number; AdjustBond keeps its limits (-5..+5, once per 3 game hours)."""
    funcs = load(path)
    bad = 0
    def run(fn, env, bond, last=-1.0):
        st = {"MPN_Bond": bond, "MPN_BondSet": 1, "MPN_LastBondAdj": last}
        calls = []
        def change(delta):                       # stands in for MPN_State.BondChange, which bond_actions' sibling executes for real
            new = max(0, min(100, st["MPN_Bond"] + delta))
            moved = new - st["MPN_Bond"]
            st["MPN_Bond"] = new
            return moved
        stubs = {
            "MPN_State.GuardOk": lambda who: True,
            "StorageUtil.GetFloatValue": lambda who, key, default: st[key] if key in st else default,
            "StorageUtil.SetFloatValue": lambda who, key, value: st.__setitem__(key, value),
            "Utility.GetCurrentGameTime": lambda: 100.0,
            "PapyrusUtil.ClampFloat": lambda x, lo, hi: max(lo, min(hi, x)),
            "MPN_State.BondChange": change,
            "MPN_State.Bond": lambda: st["MPN_Bond"],
            "self.Pet": lambda self_: "PET",
            "MPN_Events.SendFeedback": lambda text, who, pet: calls.append("feedback: judged recently"),
            "MPN_Events.SendBondEvent": lambda ch, value, reason, who, pet: calls.append("event: bond %+d (%s), now %d" % (ch, reason, value)),
            "MPN_Events.SendPunishmentEvent": lambda reason, loss, who, pet: calls.append("event: punished (%s), bond -%d" % (reason, loss)),
            "MPN_Events.NotifyBond": lambda moved: calls.append("notify %+d" % moved),
            "self.NoteActivity": lambda *a: None,
        }
        sim = Sim(funcs, stubs)
        sim.run(fn, env)
        return calls, st, sim
    print("=== AdjustBond: (the number, the change asked, hours since the last judgement) -> what happens ===")
    hour = 1.0 / 24.0                                   # game time counts days
    for bond, asked, last, want_calls, want_bond, want_last in (
        (10, 3.7, -1.0, ["event: bond +3 (perfect), now 13", "notify +3"], 13, 100.0),
        (10, 12.0, -1.0, ["event: bond +5 (perfect), now 15", "notify +5"], 15, 100.0),
        (10, -12.0, -1.0, ["event: bond -5 (perfect), now 5", "notify -5"], 5, 100.0),
        (10, 0.4, -1.0, [], 10, -1.0),
        (10, 3.0, 100.0 - hour, ["feedback: judged recently"], 10, 100.0 - hour),
        (10, 3.0, 100.0 - 4 * hour, ["event: bond +3 (perfect), now 13", "notify +3"], 13, 100.0),
        (98, 5.0, -1.0, ["event: bond +5 (perfect), now 100", "notify +2"], 100, 100.0),
        (100, 5.0, -1.0, ["event: bond +5 (perfect), now 100", "notify +0"], 100, 100.0),     # told NotifyBond 0: that call is silent (bond_events)
    ):
        calls, st, sim = run("AdjustBond", {"akSpeaker": "OWNER", "afChange": asked, "asReason": "perfect"}, bond, last)
        ok = calls == want_calls and st["MPN_Bond"] == want_bond and st["MPN_LastBondAdj"] == want_last and sim.log == []
        bad += (not ok)
        print("  bond %3d, asked %5s, last judged %4s h ago -> number %3d, %s   %s" % (
            bond, asked, "-" if last < 0 else round((100.0 - last) * 24), st["MPN_Bond"], "; ".join(calls) or "nothing",
            "OK" if ok else "FAIL (wanted %s, number %d, stamp %s)" % (want_calls, want_bond, want_last)))
    print("=== PunishPet: (the number, the loss asked) -> the loss taken, the event, the notification ===")
    for bond, asked, want_calls, want_bond in (
        (10, 7.0, ["event: punished (disappointing their owner), bond -7", "notify -7"], 3),
        (10, 0.0, ["event: punished (disappointing their owner), bond -10", "notify -10"], 0),
        (10, -5.0, ["event: punished (disappointing their owner), bond -10", "notify -10"], 0),
        (90, 40.0, ["event: punished (disappointing their owner), bond -25", "notify -25"], 65),
        (5, 10.0, ["event: punished (disappointing their owner), bond -10", "notify -5"], 0),
    ):
        calls, st, sim = run("PunishPet", {"akSpeaker": "OWNER", "asOffense": "", "afBondLoss": asked}, bond)
        ok = calls == want_calls and st["MPN_Bond"] == want_bond and sim.log == []
        bad += (not ok)
        print("  bond %3d, asked %5s -> number %3d, %s   %s" % (bond, asked, st["MPN_Bond"], "; ".join(calls), "OK" if ok else "FAIL (wanted %s)" % want_calls))
    got = funcs.params.get("PunishPet")
    ok = got == ["akSpeaker", "asOffense", "afBondLoss"]            # the YAML maps speaker + offense + bondLoss: no gold any more
    bad += (not ok)
    print("  the compiled parameters of PunishPet: %s   %s" % (got, "OK" if ok else "FAIL"))
    return bad

def bond_events(path):
    """MPN_Events (0.33.0): the texts - the owner's punishment event without gold, the judgement event, the player's
    notification of a bond change (silent when the number did not move)."""
    funcs = load(path)
    bad = 0
    def run(fn, env):
        out = []
        stubs = {
            "self.GetDisplayName": lambda self_: {"akOwner": "Lydia", "akPet": "Alex"}[self_],   # the name of the object as the disassembly writes it
            "SkyrimNetApi.RegisterEvent": lambda type_, text, who, pet: out.append(text),
            "Debug.Notification": lambda text: out.append(text),
        }
        Sim(funcs, stubs, "MPN_Events").run(fn, env)
        return out
    print("=== the texts the owner and the player get ===")
    for label, fn, env, want in (
        ("punishment, loss 10", "SendPunishmentEvent", {"reason": "broke their rule", "bondLoss": 10, "akOwner": "Lydia", "akPet": "Alex"},
         "Lydia punished Alex for broke their rule (bond -10)."),
        ("judgement, +3 -> 13", "SendBondEvent", {"change": 3, "value": 13, "reason": "perfect manners", "akOwner": "Lydia", "akPet": "Alex"},
         "Lydia judged Alex: bond +3 (perfect manners), now 13/100."),
        ("judgement, -5 -> 5", "SendBondEvent", {"change": -5, "value": 5, "reason": "perfect manners", "akOwner": "Lydia", "akPet": "Alex"},
         "Lydia judged Alex: bond -5 (perfect manners), now 5/100."),
        ("notification, +3", "NotifyBond", {"moved": 3}, "[ServitudeNet] Your bond improved by 3."),
        ("notification, -10", "NotifyBond", {"moved": -10}, "[ServitudeNet] Your bond dropped by 10."),
        ("notification, no move", "NotifyBond", {"moved": 0}, None),
    ):
        got = run(fn, env)
        ok = got == ([want] if want is not None else [])
        bad += (not ok)
        print("  %-22s %r   %s" % (label, got[0] if got else "nothing", "OK" if ok else "FAIL (wanted %r)" % want))
    return bad

def bond_patch(path):
    """The patched scripts of Mothra's Petplay (0.33.0): under our AI mode AddBond does nothing at all (Petplay's own bond is
    frozen, so no rank notification argues with our number); CompleteDealAI gives no bond for a rule that was kept."""
    funcs = load(path)
    bad = 0
    if "AddBond" in funcs:
        print("=== pc_Owner.AddBond: (our AI mode) -> does Petplay's own bond move ===")
        for ai, want in ((True, []), (False, ["SetBond(13.0)", "log"])):
            calls = []
            stubs = {
                "self.MPN_AIOn": lambda self_: ai, "self.HasOwner": lambda self_: True,
                "get:self.Bond": lambda: 10.0,
                "self.SetBond": lambda self_, v: calls.append("SetBond(%s)" % v),
                "self.Lib": lambda self_: "LIB", "self.log": rec(calls, "log"),
                "self.Rank": lambda self_: 1, "self.RankChanged": rec(calls, "RankChanged"),
            }
            env = {"amount": 3.0, "why": "deal kept", "lastRank": 1, "::Bond_var": 10.0}
            Sim(funcs, stubs).run("AddBond", env)
            ok = calls == want
            bad += (not ok)
            print("  AI mode %-5s -> %s   %s" % (ai, "; ".join(calls) or "nothing", "OK" if ok else "FAIL (wanted %s)" % want))
    if "CompleteDealAI" in funcs:
        print("=== pc_DealsQuest.CompleteDealAI (the owner closes a kept rule): what it does ===")
        calls = []
        stubs = {
            "get:self.MAX_SLOTS": lambda: 10, "get:self.slotDeal": lambda: [5],
            "self.ClearSlot": lambda self_, s: calls.append("ClearSlot(%d)" % s),
            "self.GiveReward": rec(calls, "GiveReward"), "self.RewardMoment": rec(calls, "RewardMoment"),
            "self.PetNow": lambda self_: False, "self.log": rec(calls, "log"),
        }
        r = Sim(funcs, stubs).run("CompleteDealAI", {"slot": 0, "::slotDeal_var": [5], "slotDeal": [5]})   # slot 0 holds rule 5
        want = ["ClearSlot(0)", "GiveReward", "RewardMoment", "log"]
        ok = calls == want and r == "" and not any("AddBond" in str(a) for op, a in funcs["CompleteDealAI"] if op in ("callmethod", "callstatic"))
        bad += (not ok)
        print("  -> %s, returns %r   %s" % ("; ".join(calls), r, "OK" if ok else "FAIL (wanted %s, no AddBond)" % want))
    return bad

# the core's device rules since 0.34.2, in the order of SN_Rules.Name
RULES = ("Gag", "Blindfold", "Hood", "Arm cuffs", "Leg cuffs", "Bondage gloves", "Bondage mittens", "Bondage boots", "Harness", "Corset",
         "Nipple piercings", "Vaginal piercings", "Anal plug", "Hobble skirt", "Ankle shackles", "Armbinder", "Elbowbinder", "Yoke", "Pet suit", "Straitjacket")


def core_rules(path):
    """SN_Rules (0.34.0 - 0.34.2) - the core's own device rules: the table (0.34.2: twenty rules, the device lists each names, the
    hours 4 / 12 by default, the heavy tag, the former names of Petplay), the number of hours, the catalog line and its blocks (a
    heavy rule outside a city, town or home by the player's switch, over heavy bondage already worn), the device taken for the
    rule (0.34.1: only from the groups of Devious Devices' lists that the rule names; only a device of Devious Devices itself;
    only of its own type), the start (locked, timed), the lists for the owner and the panel, the tick (the time is up - the owner
    is told; three game hours without a word - off by itself), Complete / End, the release on AI mode off and at the end of the
    relationship - and exactly one player notification per removal."""
    funcs = load(path)
    bad = 0
    SIX = ("zad_dev_gags_ball", "zad_dev_gags_ring", "zad_dev_gags_panel", "zad_dev_gags_rope", "zad_dev_gags_metal", "zad_dev_gags_muzzle")
    HEAVY = ("Armbinder", "Elbowbinder", "Yoke", "Pet suit", "Straitjacket")
    # a keyword property of Devious Devices -> the word the stubs answer with ("k:" + it is what HasKeyword is asked)
    KWPROP = {"zad_DeviousGag": "Gag", "zad_DeviousBlindfold": "Blindfold", "zad_DeviousHood": "Hood", "zad_DeviousArmCuffs": "Arm cuffs",
              "zad_DeviousLegCuffs": "Leg cuffs", "zad_DeviousGloves": "Bondage gloves", "zad_DeviousBondageMittens": "Bondage mittens",
              "zad_DeviousBoots": "Bondage boots", "zad_DeviousHarness": "Harness", "zad_DeviousCorset": "Corset", "zad_DeviousPiercingsNipple": "Nipple piercings",
              "zad_DeviousPiercingsVaginal": "Vaginal piercings", "zad_DeviousPlugAnal": "Anal plug", "zad_DeviousHobbleSkirt": "Hobble skirt",
              "zad_DeviousAnkleShackles": "Ankle shackles", "zad_DeviousArmbinder": "Armbinder", "zad_DeviousArmbinderElbow": "Elbowbinder",
              "zad_DeviousYoke": "Yoke", "zad_DeviousPetSuit": "Pet suit", "zad_DeviousStraitJacket": "Straitjacket",
              "zad_DeviousBelt": "Belt", "zad_DeviousCollar": "Collar", "zad_DeviousHeavyBondage": "HeavyBondage", "zad_QuestItem": "QI", "zad_BlockGeneric": "BG",
              "zad_Lockable": "Lockable", "zad_InventoryDevice": "InventoryDevice"}     # 0.37.0: how Devious Devices itself tells a device
    # the lists each rule asks for, in order: a property of the device-list quest by name, a list without a property as "id:" + its base id
    GROUPS = {
        "Gag": SIX,
        "Blindfold": ("zad_dev_blindfolds_leather", "zad_dev_blindfolds_ebonite", "id:05469a"),
        "Hood": ("zad_dev_hoods",),
        "Arm cuffs": ("zad_dev_armcuffs_leather", "zad_dev_armcuffs_ebonite", "zad_dev_armcuffs_metal", "zad_dev_armcuffs_rope"),
        "Leg cuffs": ("zad_dev_legcuffs_leather", "zad_dev_legcuffs_ebonite", "zad_dev_legcuffs_metal", "zad_dev_legcuffs_rope"),
        "Bondage gloves": ("zad_dev_gloves_leather", "zad_dev_gloves_ebonite"),
        "Bondage mittens": ("zad_dev_mittens_ebonite", "zad_dev_mittens_leather"),
        "Bondage boots": ("zad_dev_boots_leather", "zad_dev_boots_ebonite", "zad_dev_boots_metal"),
        "Harness": ("zad_dev_harnesses_leather", "zad_dev_harnesses_ebonite", "zad_dev_harnesses_rope", "zad_dev_harnesses_metal"),
        "Corset": ("id:0546a6", "id:0546a7"),
        "Nipple piercings": ("zad_dev_piercings_nipple",),
        "Vaginal piercings": ("zad_dev_piercings_vaginal",),
        "Anal plug": ("zad_dev_plugs_anal",),
        "Hobble skirt": ("id:0038cc", "zad_dev_suits_hobbledresses_leather", "zad_dev_suits_hobbledresses_ebonite"),
        "Ankle shackles": ("zad_dev_ankleshackles",),
        "Armbinder": ("zad_dev_armbinders_leather", "zad_dev_armbinders_ebonite"),
        "Elbowbinder": ("zad_dev_elbowbinders_leather", "zad_dev_elbowbinders_rope", "zad_dev_elbowbinders_ebonite"),
        "Yoke": ("zad_dev_yokes",),
        "Pet suit": ("id:0022ed",),
        "Straitjacket": ("zad_dev_suits_straitjackets_single", "zad_dev_suits_straitjackets_catsuit"),
    }
    DEV = {"HOOD": {"Gag", "Hood"}, "BLIND": {"Gag", "Blindfold"}, "NOTYPE": set()}    # a device of the tests -> the device types of its rendered armor
    # the MAIN keyword Devious Devices' scripts give the devices of each rule (read from its masters on 2026-12-20): what its
    # native GetWornDevice matches. For eight rules it is NOT the rule's own keyword - that cost 0.34.3
    MAIN = {"Gag": "Gag", "Blindfold": "Blindfold", "Hood": "Hood", "Arm cuffs": "ArmCuffs", "Leg cuffs": "LegCuffs", "Bondage gloves": "Gloves",
            "Bondage mittens": "Gloves", "Bondage boots": "Boots", "Harness": "Harness", "Corset": "Corset", "Nipple piercings": "PiercingsNipple",
            "Vaginal piercings": "PiercingsVaginal", "Anal plug": "PlugAnal", "Hobble skirt": "Suit", "Ankle shackles": "LegCuffs",
            "Armbinder": "HeavyBondage", "Elbowbinder": "HeavyBondage", "Yoke": "HeavyBondage", "Pet suit": "HeavyBondage", "Straitjacket": "HeavyBondage"}
    # how the stubs name a keyword of Devious Devices: "k:" + the word the keyword getters answer with (see KWPROP)
    stubkw = lambda word: "k:" + KWPROP.get("zad_Devious" + word, word)
    FORMS = {"INV": 0x8D000D74, "BAD": 0x8D000D74, "HOOD": 0x8D002313, "BLIND": 0x8D002314, "NOTYPE": 0x8D004999,   # Expansion.esm, file 0x8D
             "INT": 0x8C000123,                                                                               # Integration.esm, file 0x8C
             "FOREIGN": 0xFE000313, "OTHERMOD": 0xA1000123}                                                   # another mod's device

    def world(dd=True, phase=0, end=None, hours=None, now=100.0, rt=1000.0, worn=False, ours=True, menu=False, suspended=False,
              loaded=True, combat=False, picks=("INV",), lock_ok=True, barred=False, equipped=True, count=1, armed=0.0, lists=True, rnd=0,
              rule="Gag", loc=0, heavyout=1, heavyworn=False, dev=None, items=(), start=None):
        devices = dict(DEV)
        devices.update(dev or {})
        st = {"now": now, "rt": rt, "ours": ours, "menu": menu, "picks": list(picks), "lock_ok": lock_ok,
              "notices": [], "events": [], "narr": [], "calls": [], "onpet": [], "cd": [], "waits": 0, "equipped": equipped, "count": count,
              "groups": [], "asked": [], "draws": 0, "rnd": rnd, "lists": lists, "MPN_Rule|heavy": heavyout, "MPN_LocClass": loc,
              "wornkw": ({"k:" + rule} if worn else set()) | ({"k:HeavyBondage"} if heavyworn else set())}
        # 0.37.0: what the pet wears - a piece: (its form, its name, the Devious Devices keywords it carries, the slot masks it is found by)
        st["items"] = {f: (nm, set(dw)) for f, nm, dw, masks in items}
        st["names"] = {f: nm for f, nm, dw, masks in items}
        st["masks"] = [(f, masks) for f, nm, dw, masks in items]        # what the pet wears can change within a case - these are cleared in place

        def types(name):                    # a device a test named, else the rule's own type
            return devices.get(name, {rule})
        if hours is not None:
            st["MPN_Hours|rule|" + rule] = hours
        if phase:
            st["MPN_CRule|P|" + rule] = phase
            if rule != "Naked":             # 0.37.0: a task rule has no device
                st["MPN_CRule|I|" + rule] = "INV"          # the rule is on the pet: its device is known
                st["MPN_CRule|R|" + rule] = "REND"
        if start is not None:
            st["MPN_CRule|S|" + rule] = start
        if end is not None:
            st["MPN_CRule|E|" + rule] = end
        if armed:
            st["MPN_CRule|W|" + rule] = armed
        st["MPN_Barred"] = ["deal|" + rule] if barred else []

        def get(who, key, default=0):
            return st[key] if key in st else default

        def unlock(self_, pl, inv, rend, kw, destroy, generic=False):
            st["calls"].append("UnlockDevice(destroy=%s)" % destroy)
            st["unlockkw"] = kw
            st["equipped"] = False
            return True

        def pick(self_, l):
            v = st["picks"].pop(0) if len(st["picks"]) > 1 else st["picks"][0]
            st["picked"] = v                  # the device offered last: keywords and its file are asked about it
            st["draws"] += 1
            return v

        def group(n):                         # one of Devious Devices' device lists is asked for by name; "asked" - only by Pick itself
            st["groups"].append(n)
            if st.pop("own", False):
                st["asked"].append(n)
            return "LIST" if st["lists"] else None

        def byform(base, f):                  # a list without a property on the quest: by its base id (the quest itself: 0xCA01)
            if base == 0xCA01:
                return "LISTS"
            st["groups"].append("id:%06x" % base)
            return "LIST" if st["lists"] else None

        def haskw(self_, kw):
            if self_ == "a":                           # 0.37.0: a piece the pet wears (Dressed) - the piece GetWornForm answered last, by the DD keywords the test gave it
                return st.get("worn") in st["items"] and kw[2:] in st["items"][st["worn"]][1]
            if self_ == "inv":
                return kw == "k:QI" and st.get("picked") == "BAD"            # a quest device of Devious Devices
            return self_ == "rend" and kw[2:] in types(st.get("picked"))

        def formid(self_):
            return FORMS.get(st.get("picked"), 0x8D000D74) if self_ == "inv" else {"d": 0x8D00CA01, "dd": 0x8C00F624}[self_]

        def rnd(a, b):                        # a fixed sequence of groups: a, a+1, ... b, a; asked right before Pick names its group
            r = a + (st["rnd"] - a) % (b - a + 1)
            st["rnd"] += 1
            st["own"] = True
            return r
        stubs = {
            "SN_Collar.DD": lambda: "DD" if dd else None,
            "PO3_SKSEFunctions.IsPluginFound": lambda f: dd,
            "Game.GetFormFromFile": byform,
            # 0.36.0: the lists quest is looked up through the core's cache; here it stands for the same lookup (CachedForm has its own cases below)
            "MPN_State.CachedForm": lambda base, f, tag: byform(base, f),
            "Game.GetPlayer": lambda: "PL",
            "self.WornHasKeyword": lambda self_, kw: kw in st["wornkw"],
            "self.GetRandomDevice": pick,
            "self.HasKeyword": haskw, "self.GetFormID": formid,
            "Math.RightShift": lambda v, s: v >> s, "Utility.RandomInt": rnd,
            "Math.Ceiling": lambda x: float(int(x) + (1 if x > int(x) else 0)),
            "self.LockDevice": lambda self_, pl, inv, force: st["calls"].append("LockDevice(%s)" % inv) or st["lock_ok"],
            "self.GetWornDevice": lambda self_, pl, kw: (("INV" if st["ours"] else "OTHER") if kw == stubkw(MAIN[rule]) else None),   # the native answers by the device's MAIN keyword only
            "self.GetRenderedDevice": lambda self_, inv: "REND", "self.GetDeviceKeyword": lambda self_, inv: stubkw(MAIN[rule]),
            "Utility.Wait": lambda s: st.__setitem__("waits", st["waits"] + 1),
            "Utility.GetCurrentGameTime": lambda: st["now"], "Utility.GetCurrentRealTime": lambda: st["rt"],
            "Utility.IsInMenuMode": lambda: st["menu"],
            "StorageUtil.GetIntValue": get, "StorageUtil.SetIntValue": lambda who, key, v: st.__setitem__(key, v),
            "StorageUtil.UnsetIntValue": lambda who, key: st.pop(key, None),
            "StorageUtil.GetFloatValue": get, "StorageUtil.SetFloatValue": lambda who, key, v: st.__setitem__(key, v),
            "StorageUtil.UnsetFloatValue": lambda who, key: st.pop(key, None),
            "StorageUtil.SetFormValue": lambda who, key, v: st.__setitem__(key, v), "StorageUtil.GetFormValue": get,
            "StorageUtil.UnsetFormValue": lambda who, key: st.pop(key, None),
            "StorageUtil.StringListFind": lambda who, key, value: st[key].index(value) if value in st.get(key, []) else -1,
            "PapyrusUtil.ClampInt": lambda v, lo, hi: max(lo, min(hi, v)),
            "StringUtil.Find": lambda s, sub, start=0: s.lower().find(sub.lower(), start),     # 0.36.0: Replaces looks a name up in the table's line
            "Utility.CreateStringArray": lambda n, fill="": [fill] * n, "Utility.ResizeStringArray": lambda arr, n, fill="": list(arr) + [fill] * (n - len(arr)),
            "MPN_Blocks.Row": lambda name, tags, block, line: (name + "|" + tags + "|" + block + "|" + line) if block else (name + "|" + tags + "||" + line + "|" + line),
            "MPN_Blocks.BlockText": lambda block: block.split("|", 1)[1],
            "MPN_Blocks.RulesNowAdd": lambda name, tp, to, tags="": st["onpet"].append((name, tp, to)),     # 0.41.0: the tags of the rule go with it (the fourth argument)
            "MPN_Blocks.Requires": lambda kind, name, plugin: (st.__setitem__("MPN_Req|" + kind + "|" + name, plugin) if plugin
                                                               else st.pop("MPN_Req|" + kind + "|" + name, None)),     # 0.41.1: the mod a rule needs, as the core keeps it
            "MPN_Blocks.StartGlobalCooldown": lambda kind, name: st["cd"].append((kind, name)),
            "MPN_Events.SendDealEvent": lambda action, deal, details, who, pet: st["events"].append((action, deal, details)),
            "MPN_State.IsSuspended": lambda: suspended, "MPN_State.PetName": lambda: "Alex",
            "SkyrimNetApi.DirectNarration": lambda text, who, pet: st["narr"].append(text),
            "Debug.Notification": lambda text: st["notices"].append(text), "Debug.Trace": lambda *a: None,
            "self.GetName": lambda self_: st["names"].get(st.get("worn"), "Red Ball Gag") if self_ == "a" else "Red Ball Gag",     # "a": the piece worn (Dressed)
            "self.IsEquipped": lambda self_, what: st["equipped"] if what == "INV" else (st["ours"] and what == "REND"), "self.UnlockDevice": unlock,
            "self.GetItemCount": lambda self_, inv: st["count"], "self.RemoveItem": lambda self_, inv, n, silent, other: st["calls"].append("RemoveItem"),
            "self.Is3DLoaded": lambda self_: loaded, "self.IsInCombat": lambda self_: combat,
            "self.GetDisplayName": lambda self_: {"owner": "Lydia"}.get(self_, self_),
            # 0.37.0: the slots the pet wears something in, the texts of the store, the list of the rules being violated
            "self.GetWornForm": lambda self_, mask: st.__setitem__("worn", next((f for f, masks in st["masks"] if mask in masks), None)) or st["worn"],
            "StorageUtil.GetStringValue": lambda who, key, default="": st.get(key, default),
            # 0.40.2: Devious Devices' list «DDC_StoredBondage» on the ACTOR (the devices it hid for a furniture pose) - a FormList of the store
            "StorageUtil.FormListCount": lambda who, key: len(st.get(key, [])), "StorageUtil.FormListGet": lambda who, key, i: st.get(key, [])[i],
            "StorageUtil.SetStringValue": lambda who, key, v: st.__setitem__(key, v),
            "StorageUtil.UnsetStringValue": lambda who, key: st.pop(key, None),
            "MPN_Blocks.RulesViolatedAdd": lambda name: st.setdefault("MPN_RulesViolated", []).append(name) if name not in st.get("MPN_RulesViolated", []) else -1,
        }
        stubs.update({"get:d." + n: (lambda n=n: group(n)) for n in {g for gs in GROUPS.values() for g in gs if not g.startswith("id:")}})
        stubs.update({"get:dd." + p: (lambda t=t: "k:" + t) for p, t in KWPROP.items()})
        return st, Sim(funcs, stubs, "SN_Rules")

    def first(seq):
        return seq[0] if seq else None

    def report(label, got, want):
        ok = got == want
        print("  %-58s %s   %s" % (label, got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % (want,)))
        return 0 if ok else 1
    print("=== Hours / SetHours: (what the player typed) -> the number of game hours that stands (1..48, 12 by default) ===")
    for typed, want in ((None, 12), (6, 6), (1, 1), (0, 1), (100, 48)):
        st, sim = world()
        if typed is not None:
            sim.run("SetHours", {"name": "Gag", "h": typed})
        bad += report("typed %s" % typed, sim.run("Hours", {"name": "Gag"}), want)

    print("=== Catalog: (Devious Devices, hours, a gag worn, a recent order) -> the rule's row for the owner's list ===")
    line = "Gag - Silence your pet with a gag for "       # 0.40.1: every hint starts with a capital (the user's word of 2026-12-25)
    naked_line = "Naked - Keep your pet naked for 12 hours"
    # 0.41.0: the row of a device rule carries its tag ("device") in the tags field - it used to stand empty
    for label, kw, want in (
        ("Devious Devices, 12 h", {}, ["Gag|device||" + line + "12 hours|" + line + "12 hours"]),
        ("6 h", {"hours": 6}, ["Gag|device||" + line + "6 hours|" + line + "6 hours"]),
        ("1 h", {"hours": 1}, ["Gag|device||" + line + "1 hour|" + line + "1 hour"]),
        ("a gag is worn", {"worn": True}, ["Gag|device|busy|your pet already wears something of that kind|" + line + "12 hours"]),
        ("the rule was ordered lately (0.42.0: the repeat window is the core's block - the rule's own row carries no code of it; the real CoreBlock is run in cut_420)",
         {"barred": True}, ["Gag|device||" + line + "12 hours|" + line + "12 hours"]),
        ("no Devious Devices: the device rule stands grey instead of leaving (0.41.1) - the same row without a block of its own", {"dd": False},
         ["Gag|device||" + line + "12 hours|" + line + "12 hours"]),
        ("no Devious Devices and a device is worn: still the grey row - nothing of Devious Devices is asked", {"dd": False, "worn": True},
         ["Gag|device||" + line + "12 hours|" + line + "12 hours"]),
    ):
        st, sim = world(**kw)
        rows = sim.run("Catalog")
        got = [r for r in rows if r.split("|")[0] == "Gag"]
        bad += report(label, got, want)
    # 0.41.1 (his word of 25.12.2026: what used to hide without its mod stands grey «Requires …»): without Devious Devices the
    # twenty device rules stay in the catalog - each the same row without a block of its own - and each is declared to the
    # core as needing the mod (MPN_Blocks.Requires, the key MPN_Req|rule|<name>); the task rule needs nothing. With the mod
    # nothing is required; a device whose list this build of Devious Devices lacks still leaves the catalog - no mod to name
    st_dd, sim_dd = world()
    full = sim_dd.run("Catalog")
    grey = ["|".join(x.split("|")[:2] + [""] + x.split("|")[3:5]) for x in full]
    st, sim = world(dd=False)
    bad += report("no Devious Devices: the task rule and all twenty device rules stand in the catalog, grey - nothing picked, nothing unlocked",
                  [sim.run("Catalog"), st["calls"]], [grey, []])
    bad += report("...each device rule is declared to the core as needing Devious Devices; the task rule needs nothing",
                  [st.get("MPN_Req|rule|" + x.split("|")[0], "") for x in full], ["" if x.split("|")[0] == "Naked" else "Devious Devices" for x in full])
    bad += report("with Devious Devices nothing is required of any rule", [k for k in st_dd if k.startswith("MPN_Req|")], [])
    st, sim = world(lists=False)
    bad += report("Devious Devices there, but no list for the device: the rule still leaves the catalog - no mod to name - and nothing is required",
                  [[r.split("|")[0] for r in sim.run("Catalog")], [k for k in st if k.startswith("MPN_Req|")]],
                  [["Naked"], []])

    print("=== The table (0.34.2): every rule -> the device lists it asks for, its hours by default, its tag ===")
    for r in RULES:
        st, sim = world()
        asked = [st["groups"][-1] for i in range(len(GROUPS[r])) if sim.run("Group", {"d": "LISTS", "name": r, "i": i})]
        rows = sim.run("Catalog")
        row = [x for x in rows if x.startswith(r + "|")]
        got = [asked, sim.run("GroupCount", {"name": r}), sim.run("Hours", {"name": r}), bool(sim.run("Owns", {"name": r})),
               row[0].split("|")[1] if len(row) == 1 else row]
        want = [list(GROUPS[r]), len(GROUPS[r]), 4 if r in HEAVY else 12, True, "device,heavy" if r in HEAVY else "device"]   # 0.41.0: Device for every rule that puts a device on, Heavy besides for the heavy five
        ok = got == want and len(rows) == len(RULES) + 1          # 0.37.0: + the task rule Naked
        bad += (not ok)
        print("  %-18s %d h  %-5s %-42s %s" % (r, got[2], got[4] or "-", ", ".join(g.replace("zad_dev_", "") for g in got[0]),
                                              "OK" if ok else ("FAIL (the catalog holds %d rows, wanted %d)" % (len(rows), len(RULES) + 1)) if got == want else "FAIL (wanted %r)" % (want,)))
    st, sim = world()
    bad += report("the order of the table", [sim.run("Name", {"i": i}) for i in range(22)], list(RULES) + ["Naked", ""])
    bad += report("one-liners (the hours follow the rule)", [sim.run("OneLiner", {"name": n}) for n in ("Blindfold", "Harness", "Anal plug", "Yoke", "Straitjacket", "Naked")],
                  ["Blindfold your pet for 12 hours", "Strap a harness on your pet for 12 hours", "Put an anal plug in your pet for 12 hours",
                   "Lock a yoke on your pet for 4 hours", "Strap your pet into a straitjacket for 4 hours", "Keep your pet naked for 12 hours"])
    bad += report("Replaces: our names and the names Petplay knew", [bool(sim.run("Replaces", {"name": n})) for n in ("Gag", "Vaginal piercings", "Vaginal piercing", "Arm and leg cuffs", "Straitjacket", "Naked", "Naked in town", "Nipple clamps", "")],
                  [True, True, True, True, True, True, True, False, False])

    print("=== Plain (0.34.2): (the rule, what the offered device is by its types) -> taken for the rule? ===")
    for label, r, dv, want in (
        ("Blindfold: a blindfold", "Blindfold", {"Blindfold"}, True),
        ("Blindfold: a blindfold that is also a hood", "Blindfold", {"Blindfold", "Hood"}, False),
        ("Harness: a harness", "Harness", {"Harness"}, True),
        ("Harness: a harness with a chastity belt", "Harness", {"Harness", "Belt"}, False),
        ("Harness: a harness with a collar", "Harness", {"Harness", "Collar"}, False),
        ("Harness: a harness with a corset", "Harness", {"Harness", "Corset"}, False),
        ("Straitjacket: a straitjacket", "Straitjacket", {"Straitjacket"}, True),
        ("Straitjacket: a straitjacket dress with a hobble skirt", "Straitjacket", {"Straitjacket", "Hobble skirt"}, False),
        ("Corset: a rope harness (the rope group of the corset lists)", "Corset", {"Harness"}, False),
        ("Bondage mittens: mittens - they carry the gloves keyword too", "Bondage mittens", {"Bondage mittens", "Bondage gloves"}, True),
        ("Ankle shackles: fetters - they carry the leg cuffs keyword too", "Ankle shackles", {"Ankle shackles", "Leg cuffs"}, True),
        ("Hood: a hood that also gags and blindfolds", "Hood", {"Hood", "Gag", "Blindfold"}, True),
        ("Armbinder: an armbinder", "Armbinder", {"Armbinder"}, True),
        ("Armbinder: an elbow binder (the rope group of the armbinder lists)", "Armbinder", {"Elbowbinder"}, False),
        ("Elbowbinder: a rope armbinder - an elbow binder by type", "Elbowbinder", {"Elbowbinder"}, True),
    ):
        st, sim = world(rule=r, dev={"X": dv})
        st["picked"] = "X"                  # the device as if Devious Devices had just offered it
        bad += report(label, bool(sim.run("Plain", {"name": r, "inv": "X"})), want)

    print("=== A heavy rule's block (0.34.2): (where the pet is, the player's switch, heavy bondage worn) -> the owner's reason ===")
    place = "place|heavy bondage only in a city, town or home"
    for label, kw, want in (
        ("in a town", {}, ""),
        ("in the wild, the switch on", {"loc": 2}, place),
        ("in a dungeon, the switch on", {"loc": 1}, place),
        ("in the wild, the switch off", {"loc": 2, "heavyout": 0}, ""),
        ("heavy bondage is worn already", {"heavyworn": True}, "busy|your pet is already in heavy bondage"),
        ("heavy bondage is worn, the switch off", {"heavyworn": True, "heavyout": 0}, "busy|your pet is already in heavy bondage"),
        ("the rule's own device is worn", {"worn": True}, "busy|your pet already wears something of that kind"),
    ):
        st, sim = world(rule="Armbinder", **kw)
        bad += report(label, sim.run("BlockReason", {"name": "Armbinder"}), want)
    st, sim = world(rule="Blindfold", loc=2)
    bad += report("a light rule in the wild: nothing", sim.run("BlockReason", {"name": "Blindfold"}), "")
    st, sim = world(rule="Armbinder", loc=2)
    bad += report("in the wild, the switch on: the catalog row carries the block", [x for x in sim.run("Catalog") if x.startswith("Armbinder|")],
                  ["Armbinder|device,heavy|" + place + "|Armbinder - Bind your pet's arms in an armbinder for 4 hours"])
    st, sim = world(rule="Armbinder", loc=2, heavyout=0)
    bad += report("in the wild, the switch off: the row is free", [x for x in sim.run("Catalog") if x.startswith("Armbinder|")],
                  ["Armbinder|device,heavy||Armbinder - Bind your pet's arms in an armbinder for 4 hours|Armbinder - Bind your pet's arms in an armbinder for 4 hours"])

    print("=== Pick (0.34.1): (what Devious Devices offers, one after another) -> the device taken, how many draws ===")
    for label, kw, want in (
        ("a gag of Devious Devices", {"picks": ("INV",)}, ["INV", 1]),
        ("a gag of Devious Devices defined in Integration.esm", {"picks": ("INT",)}, ["INT", 1]),
        ("a quest device, then a gag", {"picks": ("BAD", "INV")}, ["INV", 2]),
        ("a device of another mod (a light plugin), then a gag", {"picks": ("FOREIGN", "INV")}, ["INV", 2]),
        ("a device of another mod, then a gag", {"picks": ("OTHERMOD", "INV")}, ["INV", 2]),
        ("a gag that is also a hood, then a gag", {"picks": ("HOOD", "INV")}, ["INV", 2]),
        ("a gag that is also a blindfold, then a gag", {"picks": ("BLIND", "INV")}, ["INV", 2]),
        ("a device without the rule's keyword, then a gag", {"picks": ("NOTYPE", "INV")}, ["INV", 2]),
        ("twelve devices of another mod in a row: nothing", {"picks": ("FOREIGN",)}, [None, 12]),
        ("Devious Devices without its gag lists", {"lists": False}, [None, 0]),
        ("no Devious Devices", {"dd": False}, [None, 0]),
        ("a rule the table does not know", {}, [None, 0]),
    ):
        st, sim = world(**kw)
        name = "X" if "rule the table" in label else "Gag"
        got = [sim.run("Pick", {"name": name}), st["draws"]]
        ok = got == want and sim.log == []
        bad += (not ok)
        print("  %-58s %s   %s" % (label, got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % (want,)))
    # (a rule's count of groups is asked by probing the groups - "asked" holds only what Pick itself asked for)
    st, sim = world(picks=("FOREIGN", "INV"))
    sim.run("Pick", {"name": "Gag"})
    bad += report("a skipped device: the next try asks the next group", st["asked"], ["zad_dev_gags_ball", "zad_dev_gags_ring"])
    st, sim = world()
    taken = [sim.run("Pick", {"name": "Gag"}) for _ in range(6)]
    bad += report("six picks: the six groups once each, in order - never zad_dev_gags itself", [st["asked"], taken], [list(SIX), ["INV"] * 6])

    print("=== Start: (what stands in the way) -> the owner's answer, the state written, the event, the player's notification ===")
    nofit = "the device would not go on your pet - something already occupies that place. Pick another rule (or none)"
    for label, kw, want in (
        ("all clear, 12 h", {}, ["", 1, 100.5, "LockDevice(INV)", ("offered", "Gag", "locked on the pet for 12 hours"), ("rule", "Gag"), "[ServitudeNet] Gag - 12 hours."]),
        ("all clear, 6 h", {"hours": 6}, ["", 1, 100.25, "LockDevice(INV)", ("offered", "Gag", "locked on the pet for 6 hours"), ("rule", "Gag"), "[ServitudeNet] Gag - 6 hours."]),
        ("a gag is worn", {"worn": True}, ["your pet already wears something of that kind", 0, None, None, None, None, None]),
        ("the rule was ordered lately (0.42.0: Start itself no longer refuses - the repeat window is the core's block, asked by the router before any source; cut_420)",
         {"barred": True}, ["", 1, 100.5, "LockDevice(INV)", ("offered", "Gag", "locked on the pet for 12 hours"), ("rule", "Gag"), "[ServitudeNet] Gag - 12 hours."]),
        ("Devious Devices refuses to lock", {"lock_ok": False}, [nofit, 0, None, "LockDevice(INV)", None, None, None]),
        ("locked, but another device sits there", {"ours": False}, [nofit, 0, None, "LockDevice(INV)", None, None, None]),
        ("a protected device is skipped", {"picks": ("BAD", "INV")}, ["", 1, 100.5, "LockDevice(INV)", ("offered", "Gag", "locked on the pet for 12 hours"), ("rule", "Gag"), "[ServitudeNet] Gag - 12 hours."]),
        ("no device to pick", {"picks": (None,)}, ["you have no such device at hand", 0, None, None, None, None, None]),
        ("no Devious Devices", {"dd": False}, ["you have no such device at hand", 0, None, None, None, None, None]),
    ):
        st, sim = world(**kw)
        r = sim.run("Start", {"owner": "Lydia", "name": "Gag"})
        got = [r, st.get("MPN_CRule|P|Gag", 0), st.get("MPN_CRule|E|Gag"), first(st["calls"]), first(st["events"]), first(st["cd"]), first(st["notices"])]
        # a refusal must leave nothing behind: no rule, no event, no notification
        clean = r == "" or (st.get("MPN_CRule|P|Gag", 0) == 0 and st["events"] == [] and st["cd"] == [] and st["notices"] == [] and "MPN_CRule|E|Gag" not in st)
        ok = got == want and clean
        bad += (not ok)
        print("  %-40s %s   %s" % (label, got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % (want,)))

    print("=== Start, a heavy rule (0.34.2): (where the pet is, the player's switch, heavy bondage worn) -> the owner's answer, the event, the player's line ===")
    for label, kw, want in (
        ("in a town", {}, ["", 1, ("offered", "Armbinder", "locked on the pet for 4 hours"), "[ServitudeNet] Armbinder - 4 hours."]),
        ("in the wild, the switch on", {"loc": 2}, ["heavy bondage only in a city, town or home", 0, None, None]),
        ("in the wild, the switch off", {"loc": 2, "heavyout": 0}, ["", 1, ("offered", "Armbinder", "locked on the pet for 4 hours"), "[ServitudeNet] Armbinder - 4 hours."]),
        ("heavy bondage is worn already", {"heavyworn": True}, ["your pet is already in heavy bondage", 0, None, None]),
    ):
        st, sim = world(rule="Armbinder", **kw)
        r = sim.run("Start", {"owner": "Lydia", "name": "Armbinder"})
        got = [r, st.get("MPN_CRule|P|Armbinder", 0), first(st["events"]), first(st["notices"])]
        clean = r == "" or (st["events"] == [] and st["notices"] == [] and "MPN_CRule|E|Armbinder" not in st)
        ok = got == want and clean
        bad += (not ok)
        print("  %-34s %s   %s" % (label, got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % (want,)))

    print("=== Start, every rule of the table (0.34.3): the device goes on -> the rule is on. For eight rules Devious Devices gives the device a MAIN keyword other than the rule's own ===")
    for r in RULES:
        st, sim = world(rule=r)
        res = sim.run("Start", {"owner": "Lydia", "name": r})
        got = [res, st.get("MPN_CRule|P|" + r, 0), first(st["calls"]), first(st["events"]), st.get("MPN_CRule|R|" + r)]
        want = ["", 1, "LockDevice(INV)", ("offered", r, "locked on the pet for %d hours" % (4 if r in HEAVY else 12)), "REND"]
        ok = got == want
        bad += (not ok)
        print("  %-18s %s   %s" % (r, got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % (want,)))
    for r in ("Gag", "Straitjacket", "Bondage mittens"):
        st, sim = world(rule=r, ours=False)
        res = sim.run("Start", {"owner": "Lydia", "name": r})
        got = [res, st.get("MPN_CRule|P|" + r, 0), st["events"], st["notices"]]
        ok = got == [nofit, 0, [], []]
        bad += (not ok)
        print("  %-18s %s   %s" % (r + ": locked, another device sits there", got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % ([nofit, 0, [], []],)))
    for r, main in (("Gag", "k:Gag"), ("Straitjacket", "k:HeavyBondage"), ("Bondage mittens", "k:Bondage gloves")):
        st, sim = world(rule=r, phase=1)
        sim.run("RemoveDevice", {"name": r})
        bad += report(r + ": the device comes off, unlocked by the MAIN keyword of its script", [first(st["calls"]), st.get("unlockkw")], ["UnlockDevice(destroy=True)", main])

    print("=== the lists: (the phase, hours since the start) -> the owner's line, the panel's line ===")
    for label, phase, now, want_text, want_on in (
        ("running, just started", 1, 100.0, "Gag - 12 h left", ("Gag", "Active - 12 h left", "active, 12 h left")),
        ("running, 4.5 h in", 1, 100.0 + 4.5 / 24.0, "Gag - 8 h left", ("Gag", "Active - 8 h left", "active, 8 h left")),
        ("running, 20 min left", 1, 100.5 - 1.0 / 72.0, "Gag - 1 h left", ("Gag", "Active - 1 h left", "active, 1 h left")),
        ("over, waiting for the word", 2, 101.0, "Gag - no longer in effect, awaiting your word", ("Gag", "Over - waiting for your owner's word", "no longer in effect, awaiting your word")),
    ):
        st, sim = world(phase=phase, end=100.5, now=now)
        text = sim.run("DealsText")
        sim.run("PublishOnPet")
        bad += report(label, [text, first(st["onpet"]), sim.run("Has", {"name": "Gag"})], [want_text, want_on, True])
    st, sim = world()
    bad += report("no rule on the pet", [sim.run("DealsText"), (sim.run("PublishOnPet"), st["onpet"])[1], sim.run("Has", {"name": "Gag"})], ["", [], False])

    word = "The rule 'Gag' on your pet Alex is no longer in effect. The devices stay on until you free them - ServitudeNetCompleteRule."
    over = "[ServitudeNet] The 'Gag' rule is over - the Red Ball Gag comes off."
    print("=== Tick: (the phase, game time against the end, the world) -> phase, events, the owner's word, the device, the player's line ===")
    for label, kw, want in (
        ("running, 1 h to go", {"phase": 1, "end": 100.5, "now": 100.0 + 11.0 / 24.0}, [1, [], [], [], []]),
        ("running, the time is up, the world ready", {"phase": 1, "end": 100.5, "now": 100.5}, [2, [("kept", "Gag", "")], [word], [], []]),
        ("the time is up in a menu: armed, not sent", {"phase": 1, "end": 100.5, "now": 100.5, "menu": True}, [2, [("kept", "Gag", "")], [], [], []]),
        ("the time is up, the mod suspended", {"phase": 1, "end": 100.5, "now": 100.5, "suspended": True}, [2, [], [], [], []]),
        ("the time is up, no owner", {"phase": 1, "end": 100.5, "now": 100.5, "owner": None}, [2, [], [], [], []]),
        ("over, 2 h without a word", {"phase": 2, "end": 100.5, "now": 100.5 + 2.0 / 24.0}, [2, [], [], [], []]),
        ("over, 3 h without a word: off by itself", {"phase": 2, "end": 100.5, "now": 100.5 + 3.0 / 24.0},
         [0, [("closed", "Gag", "")], [], ["UnlockDevice(destroy=True)", "RemoveItem"], [over]]),
        ("3 h without a word, but a menu is open", {"phase": 2, "end": 100.5, "now": 100.5 + 3.0 / 24.0, "menu": True}, [2, [], [], [], []]),
        ("the word waited longer than a minute", {"phase": 2, "end": 100.5, "now": 100.6, "rt": 1061.0, "armed": 1000.0}, [2, [], [], [], []]),
        ("the word is armed, the world not ready: kept", {"phase": 2, "end": 100.5, "now": 100.6, "rt": 1030.0, "armed": 1000.0, "combat": True}, [2, [], [], [], []]),
        ("the word is armed, the world ready now: sent once", {"phase": 2, "end": 100.5, "now": 100.6, "rt": 1030.0, "armed": 1000.0}, [2, [], [word], [], []]),
    ):
        owner = kw.pop("owner", "Lydia")
        st, sim = world(**kw)
        sim.run("Tick", {"owner": owner})
        armed_left = st.get("MPN_CRule|W|Gag", 0.0) > 0.0
        got = [st.get("MPN_CRule|P|Gag", 0), st["events"], st["narr"], st["calls"], st["notices"]]
        ok = got == want and len(st["notices"]) <= 1 and sim.log == []
        bad += (not ok)
        print("  %-46s %s   %s" % (label, got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % (want,)))
    st, sim = world(phase=1, end=100.5, now=100.5, menu=True)
    sim.run("Tick", {"owner": "Lydia"})
    st["menu"] = False
    sim.run("Tick", {"owner": "Lydia"})
    bad += report("armed in a menu, sent by the next tick - the event not repeated", [st["events"], st["narr"], st.get("MPN_CRule|W|Gag", 0.0)], [[("kept", "Gag", "")], [word], 0.0])

    print("=== Complete / End: (the phase) -> the owner's answer, the device, the event, the player's line ===")
    takes = "[ServitudeNet] Lydia takes the Red Ball Gag off."
    for fn, label, phase, want in (
        ("Complete", "Complete: over - freed", 2, ["", ["UnlockDevice(destroy=True)", "RemoveItem"], ("freed", "Gag", ""), [takes]]),
        ("Complete", "Complete: still running - refused", 1, ["it is still running - ServitudeNetEndRule lifts it early", [], [], []]),
        ("End", "End: running - lifted", 1, ["", ["UnlockDevice(destroy=True)", "RemoveItem"], ("ended", "Gag", "the road ahead"), [takes]]),
        ("End", "End: over - refused", 2, ["it is already over - it waits for your word (ServitudeNetCompleteRule), not an end", [], [], []]),
    ):
        st, sim = world(phase=phase, end=100.5)
        r = sim.run(fn, {"owner": "Lydia", "name": "Gag", "reason": "the road ahead"})
        gone = r == "" and st.get("MPN_CRule|P|Gag", 0) == 0 and not any(k.startswith("MPN_CRule|") for k in st)
        stands = r != "" and st.get("MPN_CRule|P|Gag", 0) == phase          # a refusal leaves the rule standing as it was
        got = [r, st["calls"], st["events"][:1] and st["events"][0], st["notices"]]
        ok = got == want and (gone or stands)
        bad += (not ok)
        print("  %-40s %s   %s" % (label, got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % (want,)))

    print("=== Release (AI mode off, the end of the relationship): silent, at once or once the menu is closed ===")
    for label, kw, want_now in (("running, no menu", {"phase": 1, "end": 100.5}, True), ("over, no menu", {"phase": 2, "end": 100.5}, True)):
        st, sim = world(**kw)
        sim.run("Release")
        bad += report(label, [st.get("MPN_CRule|P|Gag", 0), st["calls"], st["notices"], st["events"]],
                      [0, ["UnlockDevice(destroy=True)", "RemoveItem"], [], []] if want_now else None)
    st, sim = world(phase=1, end=100.5, menu=True)
    sim.run("Release")
    pending = [st.get("MPN_CRule|P|Gag", 0), sim.run("Pending"), list(st["calls"]), list(st["notices"])]
    st["menu"] = False
    sim.run("ReleaseNow")
    bad += report("in a menu: pending, then off by ReleaseNow", [pending, st.get("MPN_CRule|P|Gag", 0), sim.run("Pending"), st["calls"], st["notices"]],
                  [[3, True, [], []], 0, False, ["UnlockDevice(destroy=True)", "RemoveItem"], []])
    st, sim = world()
    sim.run("Release")
    bad += report("nothing to release", [st.get("MPN_CRule|P|Gag", 0), st["calls"], sim.run("Pending")], [0, [], False])
    st, sim = world(phase=1, end=100.5, equipped=False, count=0, ours=False)
    sim.run("Release")
    bad += report("the device is gone already (another mod took it)", [st.get("MPN_CRule|P|Gag", 0), st["calls"]], [0, []])

    if "Task" not in funcs or "CheckBroken" not in funcs or "Dressed" not in funcs or "StartTask" not in funcs:
        print("=== 0.37.0: the task rule Naked and the violations checked by the core: MISSING in this build   FAIL")
        return bad + 1

    naked_row = "Naked|||Naked - Keep your pet naked for 12 hours|Naked - Keep your pet naked for 12 hours"
    print("=== 0.37.0: the task rule Naked - a row of the table without a device ===")
    st, sim = world()
    bad += report("Task / Owns: Naked alone is a task rule; every rule of the table is ours", [bool(sim.run("Task", {"name": n})) for n in ("Naked", "Gag", "Strip naked", "")] + [bool(sim.run("Owns", {"name": "Naked"}))],
                  [True, False, False, False, True])
    st, sim = world()
    bad += report("with Devious Devices: the last row of the catalog", sim.run("Catalog")[-1], naked_row)
    st, sim = world(dd=False)
    bad += report("BlockReason: no device to be busy with - nothing of its own", sim.run("BlockReason", {"name": "Naked"}), "")
    st, sim = world(dd=False, barred=True, rule="Naked")
    bad += report("...and not the repeat window either (0.42.0: it is the core's block - cut_420)", sim.run("BlockReason", {"name": "Naked"}), "")
    st, sim = world(dd=False)
    r = sim.run("Start", {"owner": "Lydia", "name": "Naked"})
    bad += report("Start without Devious Devices: not one device call, phase 1, end in 12 h, the start time, the event, the fact for Petplay, the player's line, no device kept",
                  [r, st.get("MPN_CRule|P|Naked", 0), st.get("MPN_CRule|E|Naked"), st.get("MPN_CRule|S|Naked"), st["calls"], first(st["events"]), st.get("MPN_PetNaked"),
                   first(st["notices"]), st.get("MPN_CRule|I|Naked"), first(st["cd"])],
                  ["", 1, 100.5, 1000.0, [], ("offered", "Naked", "for 12 hours"), 1, "[ServitudeNet] Naked - 12 hours.", None, ("rule", "Naked")])
    st, sim = world(dd=False, start=500.0)
    st["MPN_WarnAt|Naked"] = 999.0
    st["MPN_ViolHow|Naked"] = "old"
    sim.run("Start", {"owner": "Lydia", "name": "Naked"})
    bad += report("started again: the old start and the old case of a violation are forgotten", ["MPN_WarnAt|Naked" in st, "MPN_ViolHow|Naked" in st, st.get("MPN_CRule|S|Naked")], [False, False, 1000.0])
    st, sim = world(dd=False, hours=6, rule="Naked")
    r = sim.run("Start", {"owner": "Lydia", "name": "Naked"})
    bad += report("'Lasts' typed on the card: 6 hours everywhere", [r, st.get("MPN_CRule|E|Naked"), first(st["events"]), first(st["notices"])], ["", 100.25, ("offered", "Naked", "for 6 hours"), "[ServitudeNet] Naked - 6 hours."])

    nword = "The rule 'Naked' on your pet Alex is no longer in effect - ServitudeNetCompleteRule closes it."
    print("=== 0.37.0: the life of Naked - the phases of a device rule, nothing to take off ===")
    st, sim = world(rule="Naked", phase=1, end=100.5, now=100.5)
    sim.run("Tick", {"owner": "Lydia"})
    bad += report("the time is up: phase 2, the event 'kept', the owner's word (nothing to free, only to close), no device call, no player's line yet",
                  [st.get("MPN_CRule|P|Naked"), st["events"], st["narr"], st["calls"], st["notices"]], [2, [("kept", "Naked", "")], [nword], [], []])
    st, sim = world(rule="Naked", phase=2, end=100.5, now=100.5 + 3.0 / 24.0)
    sim.run("Tick", {"owner": "Lydia"})
    bad += report("three game hours without a word: closed by itself - no device call, the player's line, the fact for Petplay gone",
                  [st.get("MPN_CRule|P|Naked", 0), st["events"], st["calls"], st["notices"], st.get("MPN_PetNaked")], [0, [("closed", "Naked", "")], [], ["[ServitudeNet] The 'Naked' rule is over."], 0])
    for fn, phase, want in (("Complete", 2, ["", ("freed", "Naked", ""), "[ServitudeNet] Lydia ends the 'Naked' rule."]),
                            ("Complete", 1, ["it is still running - ServitudeNetEndRule lifts it early", None, None]),
                            ("End", 1, ["", ("ended", "Naked", "the road ahead"), "[ServitudeNet] Lydia lifts the 'Naked' rule."]),
                            ("End", 2, ["it is already over - it waits for your word (ServitudeNetCompleteRule), not an end", None, None])):
        st, sim = world(rule="Naked", phase=phase, end=100.5)
        r = sim.run(fn, {"owner": "Lydia", "name": "Naked", "reason": "the road ahead"})
        bad += report("%s, phase %d" % (fn, phase), [r, first(st["events"]), first(st["notices"]), st["calls"], st.get("MPN_CRule|P|Naked", 0), st.get("MPN_PetNaked")],
                      want + [[], 0 if r == "" else phase, 0 if r == "" else None])
    st, sim = world(rule="Naked", phase=1, end=100.5)
    sim.run("Release")
    bad += report("Release (AI mode off, the end of the relationship): off silently, no device call, the fact for Petplay gone",
                  [st.get("MPN_CRule|P|Naked", 0), st["calls"], st["notices"], st["events"], st.get("MPN_PetNaked")], [0, [], [], [], 0])
    st, sim = world(rule="Naked", phase=1, end=100.5, menu=True)
    sim.run("Release")
    pending = [st.get("MPN_CRule|P|Naked", 0), sim.run("Pending"), st.get("MPN_PetNaked")]
    st["menu"] = False
    sim.run("ReleaseNow")
    bad += report("in a menu: pending (the fact is not rewritten until the release), then off by ReleaseNow", [pending, st.get("MPN_CRule|P|Naked", 0), st["calls"], st.get("MPN_PetNaked")], [[3, True, None], 0, [], 0])
    st, sim = world(rule="Naked", phase=1, end=100.5, start=940.0)
    st["MPN_WarnAt|Naked"] = 999.0
    sim.run("Loaded")
    bad += report("a load (real time starts anew): the grace of the task rule and a waiting warning are dropped", ["MPN_CRule|S|Naked" in st, "MPN_WarnAt|Naked" in st], [False, False])

    print("=== 0.37.0: violations are the core's - (what the pet wears, the rule's device, the phase) -> how the rule is broken right now ===")
    A = lambda f, nm, dw=(), masks=(0x4,): (f, nm, dw, masks)      # a piece the pet wears: its form, its name, the Devious Devices keywords it carries, the slot masks it is found by
    st, sim = world()
    bad += report("the constants: the five seconds, the grace, the slots 32 / 33 / 34 / 35 / 36 / 46",
                  [sim.run("WarnDelay"), sim.run("NakedGrace"), [sim.run("NakedSlot", {"k": k}) for k in range(7)]], [5.0, 60.0, [4, 8, 16, 32, 64, 65536, 0]])
    for label, r, kw, want in (
        ("Naked: nothing worn", "Naked", {"items": ()}, ""),
        ("Naked: a cuirass", "Naked", {"items": (A("A1", "Steel Armor"),)}, "wearing Steel Armor"),
        ("Naked: a dress - clothes count too", "Naked", {"items": (A("A1", "Tavern Dress"),)}, "wearing Tavern Dress"),
        ("Naked: gloves and boots", "Naked", {"items": (A("A2", "Leather Bracers", (), (0x8,)), A("A3", "Fur Shoes", (), (0x20,)))}, "wearing Leather Bracers, Fur Shoes"),
        ("Naked: a cloak (slot 46)", "Naked", {"items": (A("A4", "Fur Cloak", (), (0x10000,)),)}, "wearing Fur Cloak"),
        ("Naked: long gloves (forearms) and greaves (calves)", "Naked", {"items": (A("A5", "Long Gloves", (), (0x10,)), A("A6", "Steel Greaves", (), (0x40,)))}, "wearing Long Gloves, Steel Greaves"),
        ("Naked: a helmet, a ring, an amulet - not looked at", "Naked", {"items": (A("H1", "Iron Helmet", (), (0x1, 0x1000)),)}, ""),
        ("Naked: a DD harness on the body and DD boots", "Naked", {"items": (A("D1", "Leather Harness", ("Lockable",), (0x4,)), A("D2", "Ebonite Boots", ("InventoryDevice",), (0x20, 0x40)))}, ""),
        ("Naked: a DD armbinder sits in the cloak slot", "Naked", {"items": (A("D3", "Leather Armbinder", ("Lockable",), (0x10000, 0x20, 0x40)),)}, ""),
        ("Naked: a DD corset and ordinary boots", "Naked", {"items": (A("D4", "Leather Corset", ("Lockable",), (0x4,)), A("A3", "Fur Shoes", (), (0x20,)))}, "wearing Fur Shoes"),
        ("Naked: one piece in two slots is named once", "Naked", {"items": (A("A7", "Steel Armor", (), (0x4, 0x10)),)}, "wearing Steel Armor"),
        ("Naked: no Devious Devices - anything worn counts", "Naked", {"items": (A("D1", "Leather Harness", ("Lockable",), (0x4,)),), "dd": False}, "wearing Leather Harness"),
        ("Gag: our device is on", "Gag", {}, ""),
        ("Gag: taken off, or another device in its place", "Gag", {"ours": False}, "the Red Ball Gag is off"),
        ("a rule that is not running is never broken", "Gag", {"phase": 0, "ours": False}, ""),
        ("nor one that is over and waits for the word", "Gag", {"phase": 2, "ours": False}, ""),
        ("nor one waiting for the release", "Gag", {"phase": 3, "ours": False}, ""),
    ):
        kw.setdefault("phase", 1)
        st, sim = world(rule=r, end=100.5, start=100.0, **kw)
        bad += report(label, sim.run("BrokenNow", {"name": r}), want)
    for label, kw, want in (("30 s after the order: the grace holds", {"start": 970.0}, ""), ("60 s after the order: checked", {"start": 940.0}, "wearing Steel Armor"),
                            ("no start written (a load, a rule from before 0.37.0): no grace", {"start": 0.0}, "wearing Steel Armor")):
        st, sim = world(rule="Naked", phase=1, end=100.5, items=(A("A1", "Steel Armor"),), **kw)
        bad += report("Naked, " + label, sim.run("BrokenNow", {"name": "Naked"}), want)

    # ---- 0.40.2: heavy bondage is asked by one test; a device Devious Devices hid for a furniture pose is not a broken rule ----
    if "HeavyWorn" not in funcs or "HiddenByDD" not in funcs:
        print("=== 0.40.2: HeavyWorn / HiddenByDD (SN_Rules): MISSING in this build   FAIL")
        bad += 1
    else:
        off = world(rule="Yoke", phase=1, end=100.5, ours=False)[1].run("BrokenNow", {"name": "Yoke"})
        bad += report("0.40.2: HeavyWorn - worn / not worn / no Devious Devices at all",
                      [world(rule="Yoke", heavyworn=True)[1].run("HeavyWorn"), world(rule="Yoke")[1].run("HeavyWorn"),
                       world(rule="Yoke", dd=False, heavyworn=True)[1].run("HeavyWorn")], [True, False, False])
        bad += report("0.40.2: ...the heavy rule is refused by that same test",
                      world(rule="Yoke", heavyworn=True)[1].run("BlockReason", {"name": "Yoke"}), "busy|your pet is already in heavy bondage")

        def hid(forms, rend="REND"):
            """The pet's rule is not on the body (ours=False); Devious Devices' list «DDC_StoredBondage» on the ACTOR holds forms."""
            st, sim = world(rule="Yoke", phase=1, end=100.5, ours=False)
            st["DDC_StoredBondage"] = list(forms)
            if rend is None:                      # a rule from before the worn form was remembered
                st.pop("MPN_CRule|R|Yoke", None)
            sim.stubs.update({"StorageUtil.FormListCount": lambda who, key: len(st.get(key, [])) if who == "PL" else 0,     # the list is on the ACTOR
                              "StorageUtil.FormListGet": lambda who, key, i: st.get(key, [])[i],
                              # the Sim hands a stand-in the NAME of the variable an object sits in (always "f" here), not the object - so the hidden form is read from the store
                              "self.HasKeyword": lambda self_, kw: kw == "k:Yoke" and st["DDC_StoredBondage"] == ["HID"]})   # only the form HID carries the rule's keyword (zad_DeviousYoke)
            return st, sim
        for label, forms, rend, want in (
                ("our worn form hidden by Devious Devices", ("REND",), "REND", ""),
                ("another device hidden - ours is off", ("OTHER",), "REND", off),
                ("nothing hidden - ours is off", (), "REND", off),
                ("no worn form remembered (a rule from before 0.34.3): a hidden device of the rule's kind", ("HID",), None, ""),
                ("the same by kind when the form is remembered too (a replacement is reported again once the scene is over)", ("HID",), "REND", "")):
            st, sim = hid(forms, rend)
            got = sim.run("BrokenNow", {"name": "Yoke"})
            if forms == ("REND",):
                # through CheckBroken too: the player is not warned, nothing is marked for the owner
                got = [got, sim.run("CheckBroken"), st["notices"], st.get("MPN_RulesViolated", [])]
                want = ["", False, [], []]
            bad += report("0.40.2: Yoke, " + label, got, want)

    # ---- 0.40.2: heavy bondage of OUR rules comes off for the core's scene and goes hh_back on afterwards (his second word of 2026-12-25) ----
    if "HideHeavy" not in funcs or "UnhideHeavy" not in funcs or "KeyHidden" not in funcs:
        bad += report("0.40.2: HideHeavy / UnhideHeavy / KeyHidden (SN_Rules)", "MISSING in this build", "present")
    else:
        def hh_lock_on(st):
            return lambda self_, pl_, inv, force=False: st["calls"].append("LockDevice(%s)" % inv) or st.__setitem__("ours", True) or st.__setitem__("equipped", True) or True
        st, sim = world(rule="Yoke", phase=1, end=100.5)                # on the pet, half an hour left
        sim.stubs["self.LockDevice"] = hh_lock_on(st)
        r = sim.run("HideHeavy", {"pl": "PL"})
        hh_first = [r, list(st["calls"]), st.get("MPN_CRule|H|Yoke"), st.get("MPN_CRule|P|Yoke")]
        hh_again = sim.run("HideHeavy", {"pl": "PL"})
        st["ours"] = False                                               # the device is off the body now
        hh_quiet = [sim.run("BrokenNow", {"name": "Yoke"}), sim.run("CheckBroken"), st["notices"], st.get("MPN_RulesViolated", [])]
        st["calls"] = []
        r = sim.run("UnhideHeavy", {"pl": "PL"})
        hh_back = [r, list(st["calls"]), st.get("MPN_CRule|H|Yoke"), sim.run("BrokenNow", {"name": "Yoke"})]
        bad += report("0.40.2: HideHeavy: the device of a heavy rule comes off by Devious Devices' unlock, the item stays, the rule runs on and is marked",
                      [hh_first, hh_again], [[1, ["UnlockDevice(destroy=False)"], 1, 1], 0])
        bad += report("0.40.2: ...while the scene lasts the rule is not a violation: no line to the player, nothing marked for the owner", hh_quiet, ["", False, [], []])
        bad += report("0.40.2: UnhideHeavy: the rule still runs - the device goes hh_back on the rule's own way, the mark is gone", hh_back, [1, ["LockDevice(INV)"], None, ""])

        st, sim = world(rule="Yoke", phase=1, end=100.5)
        sim.run("HideHeavy", {"pl": "PL"})
        st["ours"] = False
        st["now"] = 101.0                                                 # the term ran out while the scene lasted
        sim.run("Tick", {"owner": "Lydia"})
        st["calls"] = []
        r = sim.run("UnhideHeavy", {"pl": "PL"})
        hh_over = [r, list(st["calls"]), st.get("MPN_CRule|H|Yoke"), st.get("MPN_CRule|P|Yoke"), st.get("MPN_CRule|I|Yoke")]
        st["calls"] = []
        r = sim.run("Complete", {"owner": "Lydia", "name": "Yoke"})
        bad += report("0.40.2: ...a rule that ran out during the scene is NOT put hh_back on: it waits for the word as ever, the item lies in the bag; Complete takes the item away",
                      [hh_over, r, st["calls"], st.get("MPN_CRule|I|Yoke")], [[0, [], None, 2, "INV"], "", ["RemoveItem"], None])

        st, sim = world(rule="Yoke", phase=1, end=100.5)
        sim.run("HideHeavy", {"pl": "PL"})
        st["ours"] = False
        r = sim.run("End", {"owner": "Lydia", "name": "Yoke", "reason": "why"})
        hh_ended = [r, st["calls"][1:], st.get("MPN_CRule|H|Yoke"), st.get("MPN_CRule|P|Yoke", 0)]
        st["calls"] = []
        bad += report("0.40.2: ...a rule the owner ends during the scene is forgotten with its item and its mark; nothing is put hh_back afterwards",
                      [hh_ended, sim.run("UnhideHeavy", {"pl": "PL"}), st["calls"]], [["", ["RemoveItem"], None, 0], 0, []])

        st, sim = world(rule="Gag", phase=1, end=100.5)
        r = sim.run("HideHeavy", {"pl": "PL"})
        bad += report("0.40.2: ...a rule that is not heavy (Gag) is not touched", [r, st["calls"]], [0, []])
        st, sim = world(rule="Yoke", phase=1, end=100.5, dd=False)
        bad += report("0.40.2: ...no Devious Devices in the game: nothing to take off", [sim.run("HideHeavy", {"pl": "PL"}), st["calls"], st.get("MPN_CRule|H|Yoke")], [0, [], None])
        st, sim = world(rule="Yoke", phase=1, end=100.5, ours=False)
        st["MPN_CRule|H|Yoke"] = 1                                         # the mark alone keeps the rule hh_quiet (a stack saved by the new build, a device DD hid)
        bad += report("0.40.2: ...the mark alone: the rule is not reported broken", sim.run("BrokenNow", {"name": "Yoke"}), "")
        st, sim = world(rule="Yoke", phase=1, end=100.5)
        bad += report("0.40.2: UnhideHeavy with nothing marked: nothing done", [sim.run("UnhideHeavy", {"pl": "PL"}), st["calls"]], [0, []])

    def pipe(**kw):
        kw.setdefault("end", 100.5)
        return world(rule="Naked", phase=1, start=100.0, **kw)
    T = lambda worn: "[ServitudeNet] Rule 'Naked': you are wearing " + worn + " - take them off."      # 0.37.1: no «Your owner will hear of it» (his word)
    T1 = T("Steel Armor, Leather Boots")
    print("=== 0.37.0: the player first, the owner after five seconds (CheckBroken on every build of the lists) ===")
    st, sim = pipe(items=(A("A1", "Steel Armor"), A("A3", "Leather Boots", (), (0x20,))))
    r1 = sim.run("CheckBroken")
    r2 = sim.run("CheckBroken")
    bad += report("dressed: the first build warns the player once and asks the bridge to wake; nothing is marked for the owner yet",
                  [r1, r2, st["notices"], st.get("MPN_RulesViolated", []), st.get("MPN_WarnAt|Naked"), st.get("MPN_ViolHow|Naked")], [True, False, [T1], [], 1000.0, "wearing Steel Armor, Leather Boots"])
    st["rt"] = 1004.0
    sim.run("CheckBroken")
    bad += report("4 s later, still dressed: the owner does not know yet", st.get("MPN_RulesViolated", []), [])
    st["rt"] = 1005.0
    r = sim.run("CheckBroken")
    bad += report("5 s later, still dressed: marked - CheckRuleViolations speaks to the owner; no second warning, no second wake", [r, st.get("MPN_RulesViolated"), st["notices"]], [False, ["Naked"], [T1]])
    sim.run("CheckBroken")
    bad += report("...the next builds mark it again without doubling", st.get("MPN_RulesViolated"), ["Naked"])
    sim.run("PublishOnPet")
    bad += report("...the panel's and the owner's line of the rule carry the mark", first(st["onpet"]), ("Naked", "Active - 12 h left - being violated", "active, 12 h left, being violated right now"))
    st, sim = pipe(items=(A("A1", "Steel Armor"),))
    sim.run("CheckBroken")
    st["items"].clear()                                      # the pet undressed within the five seconds
    st["masks"].clear()
    sim.run("CheckBroken")
    st["rt"] = 1010.0
    sim.run("CheckBroken")
    bad += report("undressed within the five seconds: the warning is forgotten, the owner never learns",
                  [st["notices"], st.get("MPN_RulesViolated", []), "MPN_WarnAt|Naked" in st, "MPN_ViolHow|Naked" in st], [[T("Steel Armor")], [], False, False])
    st, sim = pipe(items=(A("A1", "Steel Armor"),), end=100.0, now=100.0)
    sim.run("CheckBroken")
    sim.run("Tick", {"owner": "Lydia"})
    st["rt"] = 1010.0
    r = sim.run("CheckBroken")
    bad += report("the rule ran out while the warning waited: the warning is dropped, nothing reaches the owner", [r, st.get("MPN_RulesViolated", []), "MPN_WarnAt|Naked" in st, st.get("MPN_CRule|P|Naked")], [False, [], False, 2])
    st, sim = world(rule="Gag", phase=1, end=100.5, ours=False)
    r = sim.run("CheckBroken")
    bad += report("a device rule, our device off: the player is warned with the device's name", [r, st["notices"], st.get("MPN_ViolHow|Gag")],
                  [True, ["[ServitudeNet] Rule 'Gag': the Red Ball Gag is off."], "the Red Ball Gag is off"])
    st["ours"] = True                                      # the device is back on within the five seconds
    sim.run("CheckBroken")
    st["rt"] = 1010.0
    r = sim.run("CheckBroken")
    bad += report("...and back on in time: forgotten", [r, st.get("MPN_RulesViolated", []), "MPN_WarnAt|Gag" in st], [False, [], False])
    st, sim = world(rule="Gag", phase=1, end=100.5, ours=False)
    sim.run("CheckBroken")
    st["rt"] = 1005.0
    sim.run("CheckBroken")
    marked = list(st.get("MPN_RulesViolated", []))
    sim.run("Release")                                     # the rule leaves the pet while it is marked
    st["rt"] = 1100.0
    r = sim.run("CheckBroken")
    bad += report("a marked device rule that then leaves the pet: nothing more is marked", [r, marked, st.get("MPN_RulesViolated"), st.get("MPN_CRule|P|Gag", 0)], [False, ["Gag"], ["Gag"], 0])
    return bad

def bridge_rules(path):
    """MPN_Bridge (0.34.0): a rule is started by the source of its row; the owner's "Rules on your pet" line and the pool list
    hold the rules of Petplay and of the core; Petplay's copy of a rule the core keeps now leaves its catalog; the tick and
    the change of owner call the core's rules in the right order."""
    funcs = load(path)
    bad = 0
    print("=== StartRule: (the source of the row, the core's block) -> who is asked to start ===")
    for label, src, block, want in (
        ("the core's own rule", "core", "", ["PutCoreRule(OWNER, Gag)"]),
        ("Petplay's rule", "mp", "", ["PutRule(OWNER, Blindfold)"]),
        ("blocked by the core", "core", "cooldown", ["refusal(cooldown)"]),
        ("no such rule", "", "", ["You know no rule called 'X'. Pick from your current list."]),
    ):
        calls = []
        stubs = {
            "MPN_State.GuardOk": lambda who: True,
            "MPN_Blocks.FindRow": lambda kinds, name, key="": "" if src == "" else "ROW",
            "MPN_Blocks.StName": lambda row: "Gag" if src == "core" else "Blindfold",
            "MPN_Blocks.StTags": lambda row: "",
            "MPN_Blocks.CoreBlock": lambda kind, name, tags: block,
            "MPN_Blocks.Trace": lambda *a: None,
            "MPN_Blocks.Refusal": lambda kind, name, code: "refusal(" + code + ")",
            "MPN_Events.SendFeedback": lambda text, who, pet: calls.append(text),
            "MPN_Blocks.StSource": lambda row: src,
            "self.PutCoreRule": lambda self_, who, name: calls.append("PutCoreRule(%s, %s)" % (who, name)),
            "self.PutRule": lambda self_, who, name: calls.append("PutRule(%s, %s)" % (who, name)),
        }
        sim = Sim(funcs, stubs)
        sim.run("StartRule", {"akSpeaker": "OWNER", "asRuleName": "X", "Self": "BRIDGE"})
        ok = calls == want
        bad += (not ok)
        print("  %-22s %s   %s" % (label, calls, "OK" if ok else "FAIL (wanted %s)" % want))

    print("=== RulesOnPetText / WithoutCoreRules / PublishRulesNow ===")
    for label, d, want in (("with Petplay", "D", "Blindfold - 3 h left; Gag - 12 h left"), ("without Petplay", None, "Gag - 12 h left")):
        stubs = {"self.MPN_DealsText": lambda self_: "Blindfold - 3 h left", "SN_Rules.DealsText": lambda: "Gag - 12 h left"}
        bad += report_b("RulesOnPetText, " + label, Sim(funcs, stubs).run("RulesOnPetText", {"d": d}), want)
    # (SN_Rules.Replaces stands in as what the compiled table answers - checked on its own in "The table")
    stubs = {"MPN_Blocks.RowName": lambda r: r.split("|")[0], "SN_Rules.Replaces": lambda nm: nm in RULES or nm in ("Vaginal piercing", "Arm and leg cuffs", "Naked in town"),
             "Utility.CreateStringArray": lambda n, fill="": [fill] * n, "Utility.ResizeStringArray": lambda arr, n, fill="": list(arr) + [fill] * (n - len(arr))}
    got = Sim(funcs, stubs).run("WithoutCoreRules", {"rows": ["Gag|- a", "Bondage boots|- b", "Vaginal piercing|- d", "Arm and leg cuffs|- e", "Nipple clamps|- f", "Naked in town|- g"]})
    bad += report_b("WithoutCoreRules: Petplay's copies of the core's rules leave - by their new and by their old names (0.34.2; 0.37.0: «Naked in town» is the core's Naked now)", got,
                    ["Nipple clamps|- f"])
    bad += report_b("WithoutCoreRules: an empty catalog stays empty", Sim(funcs, stubs).run("WithoutCoreRules", {"rows": []}), [])
    for label, d, want in (("without Petplay", None, ["begin", "violated begin", "check", "our rules"]),
                           ("with Petplay", "D", ["begin", "violated begin", "check", "our rules", "Petplay's slots"])):
        calls = []
        stubs = {"MPN_Blocks.RulesNowBegin": lambda: calls.append("begin"), "MPN_Blocks.RulesViolatedBegin": lambda: calls.append("violated begin"),
                 "SN_Rules.CheckBroken": lambda: calls.append("check") or False,       # 0.37.0: the core checks its own rules - before PublishOnPet
                 "SN_Rules.PublishOnPet": lambda: calls.append("our rules"),
                 "self.Setup": lambda self_: calls.append("Petplay's slots"), "get:d.MAX_SLOTS": lambda: 0}
        Sim(funcs, stubs).run("PublishRulesNow", {"d": d})
        ok = calls == want
        bad += (not ok)
        print("  %-34s %s   %s" % ("PublishRulesNow, " + label, calls, "OK" if ok else "FAIL (wanted %s)" % want))

    if "NextTick" in funcs and "SN_Rules.KeyHow" in calls_in(funcs, "NarrateViolation"):
        print("=== 0.37.0: a violation - the bridge wakes five seconds after the player's warning; the owner's line says how; the keys are forgotten with the rule ===")
        for label, wake, now, want in (("nothing waits: the usual ten seconds", 0.0, 100.0, [10.0, 0.0]), ("the player was just warned: five seconds", 105.0, 100.0, [5.0, 0.0]),
                                       ("two and a half seconds left", 102.5, 100.0, [2.5, 0.0]), ("half a second left: at least one", 100.5, 100.0, [1.0, 0.0]),
                                       ("the moment passed (a menu held the game): at once", 99.0, 100.0, [1.0, 0.0]), ("far ahead for some reason: the usual ten", 130.0, 100.0, [10.0, 0.0])):
            sim = Sim(funcs, {"Utility.GetCurrentRealTime": lambda now=now: now})
            env = {"violWake": wake, "triggerPinned": False}
            got = [sim.call("NextTick", env), env["violWake"]]
            bad += report_b("NextTick: " + label, got, want)
        if True:
            # 0.37.2: a trigger that pinned an event waits for the build that puts it into the owner's lists - the tick asks again every second
            for label, wake, want in (("a pinned trigger: every second", 0.0, 1.0), ("a pinned trigger, a violation wake further away: the shorter", 130.0, 1.0),
                                      ("a pinned trigger, a violation wake in two seconds: still every second", 102.0, 1.0)):
                sim = Sim(funcs, {"Utility.GetCurrentRealTime": lambda: 100.0})
                env = {"violWake": wake, "triggerPinned": True}
                got = [sim.call("NextTick", env), env["violWake"]]
                bad += report_b("NextTick: " + label, got, [want, 0.0])
        if "SampleHolds" in funcs:
            sim = Sim(funcs, {})
            print("=== 0.37.2: SampleHolds - does the previous sample still hold? (asked by SampleSticky and by the build before it, for the pin of «Trigger now») ===")
            for label, prev, pool, take, want in (("the same size, every row in the pool", ["rule|A", "rule|B"], ["rule|A", "rule|B", "rule|C"], 2, True),
                                                  ("another size", ["rule|A"], ["rule|A", "rule|B"], 2, False),
                                                  ("a row left the pool", ["rule|A", "rule|B"], ["rule|A", "rule|C"], 2, False),
                                                  ("no seats", [], ["rule|A"], 0, False),
                                                  ("an empty pool", [], [], 2, False),
                                                  ("an empty sample and no seats", [], [], 0, False)):
                got = sim.run("SampleHolds", {"prev": list(prev), "pool": list(pool), "take": take})
                bad += report_b("SampleHolds: " + label, got, want)
            bad += report_b("SampleSticky asks SampleHolds before it draws anew", "self.SampleHolds" in calls_in(funcs, "SampleSticky"), True)
            # SampleSticky itself: a sample that holds is returned as it was; one that does not is drawn from the start of the pool (RandomInt answers the first index)
            sim = Sim(funcs, dict(arrays(), **{"Utility.RandomInt": lambda a, b: a}))
            got = sim.run("SampleSticky", {"pool": ["rule|A", "rule|B", "rule|C"], "prev": ["rule|C", "rule|A"], "n": 2})
            bad += report_b("SampleSticky: the old sample in another order still holds and comes back untouched", got, ["rule|C", "rule|A"])
            got = sim.run("SampleSticky", {"pool": ["rule|A", "rule|B", "rule|C"], "prev": ["rule|X", "rule|A"], "n": 2})
            bad += report_b("SampleSticky: a row that left the pool - drawn anew", got, ["rule|A", "rule|B"])
            got = sim.run("SampleSticky", {"pool": ["rule|A", "rule|B", "rule|C"], "prev": [], "n": 2})
            bad += report_b("SampleSticky: no old sample - drawn anew", got, ["rule|A", "rule|B"])
            got = sim.run("SampleSticky", {"pool": ["rule|A", "rule|B", "rule|C"], "prev": ["rule|A", "rule|B", "rule|C"], "n": 5})
            bad += report_b("SampleSticky: more seats than the pool holds - the whole pool, untouched", got, ["rule|A", "rule|B", "rule|C"])
        else:
            print("=== 0.37.2: SampleHolds: MISSING in this build   FAIL")
            bad += 1
        bad += report_b("NextTick is a method, not a Global function (it reads the script's own violWake; the static check above names such a function)", funcs.gflags.get("NextTick"), False)
        seq = [val(a[0])[1] + "." + val(a[1])[1] if op == "callstatic" else "self." + val(a[0])[1] for op, a in funcs["OnUpdate"] if op in ("callstatic", "callmethod")]
        bad += report_b("the tick's last registration goes through NextTick", seq[-2:], ["self.NextTick", "self.RegisterForSingleUpdate"])
        calls = []
        stubs = {"MPN_Blocks.RulesNowBegin": lambda: calls.append("begin"), "MPN_Blocks.RulesViolatedBegin": lambda: calls.append("violated begin"),
                 "SN_Rules.CheckBroken": lambda: calls.append("check") or True, "SN_Rules.WarnDelay": lambda: 5.0, "Utility.GetCurrentRealTime": lambda: 100.0,
                 "SN_Rules.PublishOnPet": lambda: calls.append("our rules")}
        env = {"d": None, "violWake": 0.0}
        Sim(funcs, stubs).call("PublishRulesNow", env)
        bad += report_b("PublishRulesNow: the core has just warned the player - the bridge is to wake at +5 s; the check runs before the rules are listed",
                        [calls, env["violWake"]], [["begin", "violated begin", "check", "our rules"], 105.0])
        calls = []
        stubs["SN_Rules.CheckBroken"] = lambda: calls.append("check") or False
        env = {"d": None, "violWake": 0.0}
        Sim(funcs, stubs).call("PublishRulesNow", env)
        bad += report_b("PublishRulesNow: nothing to warn of - the wake is not touched", [calls, env["violWake"]], [["begin", "violated begin", "check", "our rules"], 0.0])
        said = []
        stubs = dict(memory({"MPN_ViolHow|Gag": "the Ebonite Ball Gag is off", "MPN_ViolHow|Naked": "wearing Steel Armor"}))
        stubs.update({"MPN_State.PetName": lambda: "Alex", "SN_Rules.KeyHow": lambda name: "MPN_ViolHow|" + name,
                      "SkyrimNetApi.DirectNarration": lambda text, who, pet: said.append(text), "Debug.Trace": lambda *a: None})
        sim = Sim(funcs, stubs)
        for label, name, count, want in (("a rule of Petplay with its own warning: the line as before", "Anal plug", 1, "Your pet Alex is breaking the rule 'Anal plug' right now - give them a verbal remark."),
                                         ("a device rule of the core: how", "Gag", 1, "Your pet Alex is breaking the rule 'Gag' right now - the Ebonite Ball Gag is off - give them a verbal remark."),
                                         ("the task rule, a repeat: how", "Naked", 2, "Your pet Alex is breaking the rule 'Naked' again - wearing Steel Armor - reprimand them and punish them (ServitudeNetPunishPet).")):
            sim.run("NarrateViolation", {"name": name, "count": count, "owner": "OWNER", "PlayerRef": "PL"})
            bad += report_b("NarrateViolation: " + label, said[-1], want)
        st = {"MPN_ViolNames": ["Gag", "X"], "MPN_ViolN|X": 1, "MPN_ViolAt|X": 5.0, "MPN_WarnAt|X": 4.0, "MPN_ViolHow|X": "how", "MPN_ViolAt|Gag": 5.0, "MPN_WarnAt|Gag": 4.0}
        stubs = dict(memory(st))
        stubs.update({"MPN_Blocks.OnPetRow": lambda name: "" if name == "X" else "row", "SN_Rules.KeyWarn": lambda name: "MPN_WarnAt|" + name,
                      "SN_Rules.KeyHow": lambda name: "MPN_ViolHow|" + name})
        Sim(funcs, stubs).run("ForgetLeftRules")
        bad += report_b("a rule that left the pet: its counters AND its warning are forgotten; a rule still on the pet keeps them",
                        [st["MPN_ViolNames"], sorted(k for k in st if k.endswith("|X")), sorted(k for k in st if k.endswith("|Gag"))], [["Gag"], [], ["MPN_ViolAt|Gag", "MPN_WarnAt|Gag"]])
        if "Loaded" in calls_in(funcs, "OnGameLoaded"):
            bad += report_b("a load: the core drops what waited on real time, and the pause between the owner's messages starts anew", 
                            ["SN_Rules.Loaded" in calls_in(funcs, "OnGameLoaded"), "MPN_ViolAt|" in " ".join(str(a) for op, a in funcs["OnGameLoaded"] if op == "strcat")], [True, True])
        print("=== 0.37.1: a load - the pool of broken rules starts empty (his run of 0.37.0: a save made mid-tick, the engine replays the saved stack once, and it told the owner a second after the load - before the player's line, without the how) ===")
        # the save: Naked is marked broken and the owner was told once; the saved stack is the tick's own, right behind its build
        st = {"MPN_RulesViolated": ["Naked"], "MPN_ViolNames": ["Naked"], "MPN_ViolN|Naked": 1, "MPN_ViolAt|Naked": 5.0, "MPN_WarnAt|Naked": 4.0, "MPN_ViolHow|Naked": "wearing Steel Armor",
              "MPN_CRule|S|Naked": 50.0, "MPN_CRule|P|Naked": 1}
        said = []
        stubs = dict(memory(st))
        stubs.update({"MPN_Blocks.RulesViolatedBegin": lambda: st.__setitem__("MPN_RulesViolated", []),      # MPN_Blocks.RulesViolatedBegin: one call, StringListClear
                      "SN_Rules.Loaded": lambda: [st.pop(k, None) for k in list(st) if k.startswith("MPN_CRule|S|") or k.startswith("MPN_WarnAt|")],
                      "self.NarrationReady": lambda self_, owner: True, "MPN_Blocks.OnPetRow": lambda name: "row",
                      "MPN_State.PetName": lambda: "Alex", "SN_Rules.KeyHow": lambda name: "MPN_ViolHow|" + name, "SN_Rules.KeyWarn": lambda name: "MPN_WarnAt|" + name,
                      "Utility.GetCurrentRealTime": lambda: 100.0, "SkyrimNetApi.DirectNarration": lambda text, who, pet: said.append(text),
                      "Debug.Trace": lambda *a: None, "Debug.Notification": lambda *a: None})
        # OnGameLoaded and ClearViolationLedger run for real; every other function of the bridge stands idle (a stand-in answering a default)
        two = own_tables(Funcs({"OnGameLoaded": funcs["OnGameLoaded"], "ClearViolationLedger": funcs["ClearViolationLedger"]}))
        Sim(two, with_defaults(two, "OnGameLoaded", stubs)).call("OnGameLoaded", {"Self": "QUEST", "PlayerRef": "PL", "::PlayerRef_var": "PL"})
        bad += report_b("a load: the pool of broken rules is emptied, the counters and the how of the told rule are dropped",
                        [st["MPN_RulesViolated"], st["MPN_ViolNames"], sorted(k for k in st if k.endswith("|Naked"))], [[], [], ["MPN_CRule|P|Naked"]])
        # the replayed stack goes on behind its build: what it narrates is read from the store as it stands now
        Sim(funcs, with_defaults(funcs, "CheckRuleViolations", stubs)).call("CheckRuleViolations", {"owner": "OWNER", "PlayerRef": "PL", "Self": "QUEST"})
        bad += report_b("...then the replayed tick behind its build: nothing reaches the owner (0.37.0: «…is breaking the rule 'Naked' right now - give them a verbal remark.»)", said, [])
        # the regular order after that: the first build warns the player, the mark comes five seconds later
        stubs["SN_Rules.CheckBroken"] = lambda: said.append("the player is warned") or True
        stubs["SN_Rules.WarnDelay"] = lambda: 5.0
        stubs["SN_Rules.PublishOnPet"] = lambda: None
        stubs["MPN_Blocks.RulesViolatedAdd"] = lambda name: st["MPN_RulesViolated"].append(name)
        Sim(funcs, with_defaults(funcs, "PublishRulesNow", stubs)).call("PublishRulesNow", {"d": None, "violWake": 0.0, "Self": "QUEST"})
        bad += report_b("the first regular build warns the player and arms the wake; the owner is told only by the next builds", [said, st["MPN_RulesViolated"]], [["the player is warned"], []])
    else:
        print("=== 0.37.0: the bridge's part in a violation (NextTick, the how in NarrateViolation): MISSING in this build   FAIL")
        bad += 1

    print("=== the order of the calls in the tick, in AI mode off and in the change of owner ===")
    def order(name):
        out = []
        for op, args in funcs[name]:
            if op in ("callstatic", "callmethod"):
                out.append(val(args[0])[1] + "." + val(args[1])[1] if op == "callstatic" else "self." + val(args[0])[1])
        return out
    for label, name, before, after in (
        ("the tick: our rules before the lists are built", "OnUpdate", "SN_Rules.Tick", "self.PublishSnapshot"),
        ("AI mode off: the rules released", "DeactivateAIMode", "SN_Rules.Release", "self.UnregisterForUpdate"),
        ("a new owner: the rules released before Petplay is asked", "ApplyOwnerChange", "SN_Rules.Release", "self.MPReady"),
        # 0.42.0: the MCM's mirror of the urge's gates (WhyNoUrge) is gone with the offense it explained
        ("the urge (the tick): our waiting rule is seen", "CheckOwnerInitiative", "self.RulesOnPetText", "self.MPReady"),
    ):
        seq = order(name)
        ok = before in seq and after in seq and seq.index(before) < seq.index(after)
        bad += (not ok)
        print("  %-54s %s   %s" % (label, "%s -> %s" % (before, after) if ok else seq, "OK" if ok else "FAIL"))
    return bad

def calls_in(funcs, name):
    """The calls a compiled function makes, in order: `Script.Function` for a static call, `self.X` for a method."""
    out = []
    for op, args in funcs[name]:
        if op in ("callstatic", "callmethod"):
            out.append(val(args[0])[1] + "." + val(args[1])[1] if op == "callstatic" else "self." + val(args[0])[1])
    return out

def run_members(funcs, stubs, name, members, args=None):
    """Runs a function of a quest script with its member variables (the disassembly keeps them as plain variables):
    returns the variables as the run left them."""
    env = dict(members)
    env.update(args or {})
    Sim(funcs, stubs).call(name, env)
    return env

def ui_press(path):
    """MPN_UI (0.35.0): "Trigger now" pressed without an owner tells the player at once, closes nothing and arms nothing - in the
    compiled handler the owner is asked and the line shown BEFORE the bridge is asked to arm the trigger."""
    funcs = load(path)
    fn = next((n for n, ins in funcs.items() if any(op == "callmethod" and val(a[0])[1] == "MPN_ArmTrigger" for op, a in ins)), None)
    seq = calls_in(funcs, fn) if fn else []
    ask = seq.index("MPN_State.Owner") if fn else -1
    note = next((i for i, (op, a) in enumerate(funcs[fn]) if op == "callstatic" and val(a[1])[1] == "Notification" and "No owner yet - choose an owner first." in a[-1]), -1) if fn else -1
    arm = next(i for i, (op, a) in enumerate(funcs[fn]) if op == "callmethod" and val(a[0])[1] == "MPN_ArmTrigger") if fn else -1
    returns = any(op == "ret" for op, a in funcs[fn][note:arm]) if fn and 0 <= note < arm else False
    ok = fn == "OnMlCmd" and 0 <= ask <= note < arm and returns
    print("=== MPN_UI: \"Trigger now\" without an owner - the line at once, nothing armed ===")
    print("  %-56s %s" % ("owner asked -> line shown -> return -> the bridge arms the trigger" if ok else "WRONG in %s: owner %d, line %d, arm %d, return %s" % (fn, ask, note, arm, returns), "OK" if ok else "FAIL"))
    return 0 if ok else 1

def catch_up(path):
    """MPN_Bridge (0.35.0): at load our owner is no longer wiped when the plugin has none of its own - the plugin catches up
    with it (his run of 2026-12-20: a save made without the plugin + the full build -> "Owner nobody" at load). A catch-up
    is not a start: no word to the owner, the rules stay, two lines on screen."""
    funcs = load(path)
    bad = 0
    if "OwnerLoadSync" not in funcs:
        print("=== OwnerLoadSync (0.35.0): MISSING in this build   FAIL")
        return 1
    print("=== OwnerLoadSync (at load): (Petplay works, our owner, the plugin's) -> our owner ===")
    for label, ready, ours, theirs, want in (
        ("Petplay absent", False, "LYDIA", None, []),
        ("no owner alias", True, None, None, []),
        ("the same owner on both sides", True, "JENASSA", "JENASSA", []),
        ("the plugin has another owner", True, "LYDIA", "JENASSA", ["set JENASSA"]),
        ("nobody on both sides", True, None, None, []),
        ("only ours - the plugin catches up", True, "LYDIA", None, ["catch-up LYDIA", "wake 1.0"]),
    ):
        calls = []
        stubs = {"MPN_State.OwnerAlias": lambda: None if label == "no owner alias" else "ALIAS",
                 "self.MPReady": lambda self_: ready,
                 "self.GetActorReference": lambda self_: ours,
                 "MPN_State.MPOwner": lambda: theirs,
                 "self.SetOwner": lambda self_, who: calls.append("set " + who),
                 "self.RegisterForSingleUpdate": lambda self_, t: calls.append("wake %s" % t)}
        st = run_members(funcs, stubs, "OwnerLoadSync", {})
        if st.get("ownerCatchUp") is True and st.get("ownerNext") == "LYDIA":
            calls.insert(0, "catch-up LYDIA")
        elif st.get("ownerCatchUp") is not None or st.get("ownerNext") is not None:
            calls.append("armed for nothing: %r / %r" % (st.get("ownerCatchUp"), st.get("ownerNext")))
        ok = calls == want
        bad += (not ok)
        print("  %-36s %-32s %s" % (label, calls, "OK" if ok else "FAIL (wanted %s; catch-up %r, next %r)" % (want, st.get("ownerCatchUp"), st.get("ownerNext"))))

    def trace_as(text):
        return {"chosen in the panel": "chosen", "catches up with": "catches up", "refused": "refused"}.get(
            next((k for k in ("chosen in the panel", "catches up with", "refused") if k in text), ""), "trace " + text)
    print("=== ApplyOwnerChange: (a panel choice / a catch-up, what the plugin answers) -> calls ===")
    for label, catch_up, mp_ready, theirs_seq, want_calls, want_notes in (
        ("a panel choice", False, True, [None, "LYDIA"],
         ["chosen", "release rules", "set LYDIA", "Petplay begins with LYDIA", "start word", "mirror"], []),
        ("a catch-up, the plugin starts", True, True, [None, "LYDIA"],
         ["catches up", "set LYDIA", "note", "Petplay begins with LYDIA", "note", "mirror"],
         ["[ServitudeNet] Mothra's Petplay plugin: getting ready...", "[ServitudeNet] Mothra's Petplay plugin: ready."]),
        ("a catch-up, the plugin refuses", True, True, [None, None, None],
         ["catches up", "set LYDIA", "note", "Petplay begins with LYDIA", "set None", "refused", "note", "mirror"],
         ["[ServitudeNet] Mothra's Petplay plugin: getting ready...", "[ServitudeNet] Mothra's Petplay plugin: couldn't start with Lydia."]),
        ("a catch-up, the plugin began by itself", True, True, ["JENASSA", "JENASSA"],
         ["catches up", "set JENASSA"], []),
        ("a catch-up, the plugin stopped working", True, False, [], ["catches up"], []),
    ):
        calls, notes, seq = [], [], list(theirs_seq)
        stubs = {"get:self.PlayerRef": lambda: "PLAYER",
                 "self.MPReady": lambda self_: mp_ready,
                 "MPN_State.OwnerQ": lambda: "OW",
                 "MPN_State.MPOwner": lambda: seq.pop(0) if seq else None,
                 "self.GetDisplayName": lambda self_: "Lydia",
                 "Debug.Trace": lambda text, sev=0: calls.append(trace_as(text)),
                 "Debug.Notification": lambda text: notes.append(text) or calls.append("note"),
                 "SN_Rules.Release": lambda: calls.append("release rules"),
                 "self.Begin": lambda ow, who: calls.append("Petplay begins with %s" % who),
                 "SN_Collar.Active": lambda: True,
                 "self.ArmStartWord": lambda self_, who, collar: calls.append("start word"),
                 "StorageUtil.SetFloatValue": lambda *a: None,
                 "Utility.GetCurrentGameTime": lambda: 0.0,
                 "self.SetOwner": lambda self_, who: calls.append("set %s" % who),
                 "MPN_State.Owner": lambda: "LYDIA",
                 "self.MirrorSuspend": lambda self_, who: calls.append("mirror")}
        st = run_members(funcs, stubs, "ApplyOwnerChange", {"ownerNext": "LYDIA", "ownerCatchUp": catch_up, "aiActive": True})
        ok = (calls == want_calls and notes == want_notes and st.get("ownerCatchUp") is False and st.get("ownerNext") is None
              and st.get("ownerBusy") is False)
        bad += (not ok)
        print("  %-40s %s   %s" % (label, calls if ok else "%r / notes %r / busy %r" % (calls, notes, st.get("ownerBusy")),
                                   "OK" if ok else "FAIL (wanted %r / %r)" % (want_calls, want_notes)))
    return bad

def trigger(path):
    """MPN_Bridge (0.35.0): the pressed "Trigger now" is tried before the lists are built (it waited behind a 48 s build in his
    run of 2026-12-20) and again after; the bridge wakes at once; a lost trigger is told on screen."""
    funcs = load(path)
    bad = 0
    if "DeliverTrigger" not in funcs:
        print("=== DeliverTrigger (0.35.0): MISSING in this build   FAIL")
        return 1
    seq = calls_in(funcs, "OnUpdate")
    pos = [i for i, f in enumerate(seq) if f == "self.DeliverTrigger"]
    ok = (len(pos) == 3 and pos[0] < seq.index("self.DeliverStartWord") < seq.index("self.OwnerSync") < pos[1]
          < seq.index("self.PublishSnapshot") < pos[2])
    bad += (not ok)
    print("=== the tick: a waiting trigger in a menu is looked at first; the pressed trigger before the lists and again after ===")
    print("  %s   %s" % ("light tick -> start word -> owner sync -> trigger -> the lists -> trigger" if ok else "WRONG: %s (trigger at %s)" % (seq, pos), "OK" if ok else "FAIL"))

    print("=== DeliverTrigger: (moment, owner, what the owner has, the world) -> sent / waits / dropped ===")
    for label, early, owner, mark, flag, ready, age, want in (
        ("before the lists, the owner is known", True, "OWNER", 1, 1, True, 0, ["send"]),
        ("before the lists, a new owner", True, "OWNER", 0, 0, True, 0, []),
        ("after the lists, a new owner", False, "OWNER", 0, 0, True, 0, ["send"]),
        ("before the lists, an errand the owner cannot give", True, "OWNER", 1, 0, True, 0, []),
        ("no owner", False, None, 0, 0, False, 0, ["drop", "note [ServitudeNet] No owner yet - choose an owner first."]),
        ("the world is not ready yet", False, "OWNER", 1, 1, False, 0, []),
        ("the world never became ready", False, "OWNER", 1, 1, False, 181, ["drop"]),
    ):
        calls = []
        kind = "errand" if "errand" in label else "rule"
        stubs = {"MPN_State.Owner": lambda: owner,
                 "self.NarrationReady": lambda self_, who: ready,
                 "MPN_State.KeyIsOwner": lambda: "MPN_IsOwner",
                 "StorageUtil.GetIntValue": lambda who, key, default=0: mark if key == "MPN_IsOwner" else flag,
                 "self.TriggerText": lambda self_, k, n, who, pet: "TEXT",
                 "MPN_State.PetName": lambda: "PET",
                 "get:self.PlayerRef": lambda: "PLAYER",
                 "SkyrimNetApi.DirectNarration": lambda text, who, pl: calls.append("send") or 0,
                 "Debug.Trace": lambda text, sev=0: calls.append("drop") if "dropped" in text else None,
                 "Debug.Notification": lambda text: calls.append("note " + text),
                 "Utility.GetCurrentRealTime": lambda: 100.0 + age,
                 # 0.37.2: the event of these cases stands in the owner's lists - the trigger goes out at once, nothing is pinned
                 "MPN_Blocks.Unpack": lambda key="": "F", "MPN_Blocks.StateOf": lambda f, k, n: "scope", "StorageUtil.GetStringValue": lambda who, key, default="": ""}
        st = run_members(funcs, stubs, "DeliverTrigger", {"triggerPending": True, "triggerKind": kind, "triggerName": "X", "triggerArmedRT": 100.0},
                         {"early": early})
        left = st["triggerPending"]
        ok = calls == want and left is (False if ("send" in want or "drop" in want) else True)
        bad += (not ok)
        print("  %-46s %-62s %s" % (label, calls if ok else "%r (triggerPending left %r)" % (calls, left), "OK" if ok else "FAIL (wanted %r)" % want))

    if not any(op == "assign" and val(args[0])[1] == "triggerPinned" for op, args in funcs["DeliverTrigger"]):
        print("=== 0.37.2: «Trigger now» for an event outside the owner's lists: MISSING in this build   FAIL")
        bad += 1
    else:
        print("=== 0.37.2: «Trigger now» for an event outside the owner's lists (his run of 0.37.0: Naked was not drawn, the model wrote no action) - the trigger pins it and waits for the build that puts it there ===")
        def trig(row_state, pin, early, age=0, pinned=False, kind="rule", name="X"):
            calls, store = [], ({"MPN_TriggerPin": pin} if pin else {})
            stubs = dict(memory(store))
            stubs.update({"MPN_State.Owner": lambda: "OWNER", "self.NarrationReady": lambda self_, who: True, "MPN_State.KeyIsOwner": lambda: "MPN_IsOwner",
                          "StorageUtil.GetIntValue": lambda who, key, default=0: 1 if key == "MPN_IsOwner" else 0,
                          "self.TriggerText": lambda self_, k, n, who, pet: "TEXT", "MPN_State.PetName": lambda: "PET", "get:self.PlayerRef": lambda: "PLAYER",
                          "MPN_Blocks.Unpack": lambda key="": "F", "MPN_Blocks.StateOf": lambda f, k, n: row_state,
                          "SkyrimNetApi.DirectNarration": lambda text, who, pl: calls.append("send") or 0,
                          "Debug.Trace": lambda text, sev=0: calls.append(text.split("[ServitudeNet] ")[1]), "Debug.Notification": lambda text: calls.append("note " + text),
                          "Utility.GetCurrentRealTime": lambda: 100.0 + age})
            st = run_members(funcs, stubs, "DeliverTrigger", {"triggerPending": True, "triggerPinned": pinned, "triggerKind": kind, "triggerName": name, "triggerArmedRT": 100.0},
                             {"early": early})
            return [calls, st["triggerPending"], st["triggerPinned"], store.get("MPN_TriggerPin")]
        PINNED = "trigger pinned - not in the owner's lists, it waits for the next build: rule|X"
        for label, kw, want in (
            ("available, not drawn: before the lists - pinned, nothing sent, the trigger waits", {"row_state": "hidden", "pin": "", "early": True},
             [[PINNED], True, True, "rule|X"]),
            ("...the lists are built (the row is in them now): after the lists - sent, the log says it was put there",
             {"row_state": "scope", "pin": "rule|X", "early": False, "pinned": True}, [["send", "trigger sent (0): rule|X - put into the owner's list"], False, False, "rule|X"]),
            ("...the build did not get the door yet: after the lists - waits, nothing sent", {"row_state": "hidden", "pin": "rule|X", "early": False, "pinned": True},
             [[], True, True, "rule|X"]),
            ("...the event became blocked meanwhile (the build dropped the pin): sent as before, no note", {"row_state": "blocked", "pin": "", "early": False, "pinned": True},
             [["send", "trigger sent (0): rule|X"], False, False, None]),
            ("...three minutes passed: sent as it is", {"row_state": "hidden", "pin": "rule|X", "early": False, "pinned": True, "age": 181},
             [["send", "trigger sent (0): rule|X"], False, False, "rule|X"]),
            ("already in the owner's lists: sent at once, nothing is pinned", {"row_state": "scope", "pin": "", "early": True}, [["send", "trigger sent (0): rule|X"], False, False, None]),
            ("blocked: sent at once (the action refuses, as before), nothing is pinned", {"row_state": "blocked", "pin": "", "early": True}, [["send", "trigger sent (0): rule|X"], False, False, None]),
            ("no such row in the lists: sent, nothing is pinned", {"row_state": "", "pin": "", "early": True}, [["send", "trigger sent (0): rule|X"], False, False, None]),
        ):
            got = trig(**kw)
            ok = got == want
            bad += (not ok)
            print("  %-100s %s" % (label, "OK" if ok else "FAIL\n      got %r\n      wanted %r" % (got, want)))
        # the pin itself is the only thing the trigger writes; the lists are written by the build alone (two stacks writing one list double rows)
        writes = [val(a[1])[1] for op, a in funcs["DeliverTrigger"] if op == "callstatic" and val(a[1])[1] in ("SetStringValue", "SetIntValue", "AdjustIntValue", "StringListAdd", "StringListSet", "StringListClear")]
        bad += line("the trigger writes the pin and nothing else - no menu, no count, no list", writes, ["SetStringValue"])

    print("=== OwnerKnowsTrigger: (kind, the owner's mark, the kind's flag) -> can the model answer now ===")
    for kind, mark, flag, want in (("rule", 1, 0, True), ("rule", 0, 1, False), ("scene", 1, 1, True), ("scene", 1, 0, False),
                                   ("errand", 1, 1, True), ("errand", 0, 1, False), ("trick", 1, 0, False), ("trick", 1, 1, True)):
        stubs = {"MPN_State.KeyIsOwner": lambda: "MPN_IsOwner", "StorageUtil.GetIntValue": lambda who, key, default=0: mark if key == "MPN_IsOwner" else flag}
        got = Sim(funcs, stubs).run("OwnerKnowsTrigger", {"trigOwner": "OWNER", "kind": kind})
        ok = got == want
        bad += (not ok)
        print("  %-12s mark %d, flag %d -> %-5s   %s" % (kind, mark, flag, got, "OK" if ok else "FAIL (wanted %s)" % want))

    print("=== MPN_ArmTrigger: wakes the bridge at once; a trigger that was still waiting is announced ===")
    for pending, want in ((False, ["wake 0.5"]), (True, ["note [ServitudeNet] 'Gag' was still waiting to start and is dropped.", "wake 0.5"])):
        calls = []
        stubs = {"MPN_State.IsSuspended": lambda: False,
                 "Debug.Notification": lambda text: calls.append("note " + text),
                 "Debug.Trace": lambda *a: None,
                 "Utility.GetCurrentRealTime": lambda: 0.0,
                 "self.RegisterForSingleUpdate": lambda self_, t: calls.append("wake %s" % t)}
        st = run_members(funcs, stubs, "MPN_ArmTrigger", {"aiActive": True, "triggerPending": pending, "triggerName": "Gag", "triggerPinned": True}, {"kind": "rule", "name": "Yoke"})
        ok = calls == want and st["triggerPending"] is True and st["triggerName"] == "Yoke" and st["triggerKind"] == "rule" and st.get("triggerPinned") is False
        bad += (not ok)
        print("  %-22s %-80s %s" % ("was waiting" if pending else "nothing waiting", calls if ok else "%r / members %r" % (calls, {k: st.get(k) for k in ("triggerPending", "triggerName", "triggerKind", "triggerPinned")}),
                                   "OK" if ok else "FAIL (wanted %r; a new press starts without a pin)" % want))

    print("=== Tenths (the parts of a slow build are printed to 0.1 s) ===")
    for s, want in ((0.0, "0.0"), (0.04, "0.0"), (1.26, "1.2"), (23.99, "23.9"), (120.0, "120.0")):
        got = Sim(funcs, {}).run("Tenths", {"s": s})
        ok = str(got) == want
        bad += (not ok)
        print("  %-8s -> %-6s %s" % (s, got, "OK" if ok else "FAIL (wanted %s)" % want))
    return bad

class Scene(object):
    """A stand-in for one of the plugin's events: .script is the script it carries - a cast to another script gives None
    (0.35.1). 0.41.0: .adultery - the event's own property the tag Adultery is read from (False unless a test sets it)."""
    def __init__(self, script, name, adultery=False):
        self.script, self.name, self.adultery = script, name, adultery

def day_scene(path):
    """pp_eventManager (the patched script of Mothra's Petplay, 0.35.1): the place check of the catalog starts nothing.
    "A Day in the City" has a shouldTriggerEnterCity that STARTS the scene's quest and waits; the catalog asked it on every build
    of the lists - about 13 s per build, with the panel open until it closed - and started the plugin's quest without the owner's
    word. Now the catalog answers by plain conditions, and only the owner's action starts the quest (MPN_StartSceneQuest)."""
    funcs = load(path)
    bad = 0
    print("=== MPN_EventStartsHere, \"A Day in the City\": (where, hour, owner near, switched off) -> starts here; nothing is started ===")
    for label, loc, hour, near, extended, want in (
        ("a city street, 12 h", "CITY", 12.0, True, False, True),
        ("a city, 9 h", "CITY", 9.0, True, False, True),
        ("a city, 16 h", "CITY", 16.0, True, False, True),
        ("a city, 8 h", "CITY", 8.0, True, False, False),
        ("a city, 17 h", "CITY", 17.0, True, False, False),
        ("an inn, 12 h", "INN", 12.0, True, False, False),
        ("no location at all", None, 12.0, True, False, False),
        ("a city, the owner far away", "CITY", 12.0, False, False, False),
        ("a city, switched off (extended)", "CITY", 12.0, True, True, False),
    ):
        day = Scene("pp_eventADayInTheCity", "A Day in the City")
        calls = []
        stubs = {
            "get:::lib_var.player": lambda: "PLAYER",
            "self.GetCurrentLocation": lambda obj: loc,
            "self.HasKeyword": lambda obj, kw: loc == "CITY" and kw == "KW city",
            "get:day.extended": lambda: extended,
            "self.isSpouseNearby": lambda self_: near,
            "self.GetValue": lambda obj: hour,
            "self.shouldTriggerEnterCity": lambda obj, l: calls.append("QUEST STARTED") or True,
            "self.shouldTriggerEnterLocation": lambda obj, old, l: calls.append("location check") or True,
            "self.shouldTriggerPoll": lambda obj: calls.append("poll check") or True,
        }
        got = Sim(funcs, stubs).run("MPN_EventStartsHere", {"e": day, "::lib_var": "LIB", "::GameHour_var": "GV",
                                                          "::LocTypePlayerHouse_var": "KW home", "::locTypeCity_var": "KW city"})
        ok = got == want and not calls
        bad += (not ok)
        print("  %-30s -> %-5s %-30s %s" % (label, got, ", ".join(calls) or "nothing started", "OK" if ok else "FAIL (wanted %s, nothing started)" % want))

    print("=== MPN_EventStartsHere, other scenes: the plugin's own (pure) checks as before ===")
    for label, home, city, location, poll, want, want_calls in (
        ("at home", True, False, True, False, True, ["location check"]),
        ("in the street, the city check says yes", False, True, False, False, True, ["city check"]),
        ("in a tavern, nothing says yes", False, False, False, False, False, ["city check", "location check", "poll check"]),
        ("only the poll says yes", False, False, False, True, True, ["city check", "location check", "poll check"]),
    ):
        e = Scene("ppc_customEvent06", "Walkies")
        calls = []
        stubs = {
            "get:::lib_var.player": lambda: "PLAYER",
            "self.GetCurrentLocation": lambda obj: "HERE",
            "self.HasKeyword": lambda obj, kw: home,
            "self.shouldTriggerEnterCity": lambda obj, l: calls.append("city check") or city,
            "self.shouldTriggerEnterLocation": lambda obj, old, l: calls.append("location check") or location,
            "self.shouldTriggerPoll": lambda obj: calls.append("poll check") or poll,
        }
        got = Sim(funcs, stubs).run("MPN_EventStartsHere", {"e": e, "::lib_var": "LIB", "::LocTypePlayerHouse_var": "KW home"})
        ok = got == want and calls == want_calls
        bad += (not ok)
        print("  %-38s -> %-5s %-55s %s" % (label, got, ", ".join(calls), "OK" if ok else "FAIL (wanted %s, %s)" % (want, want_calls)))

    # 0.41.1, his word of 2026-12-25 («По хорошему мы должны именно проверять условиями, а не запускать квест»): "Shop assistant".
    # Its own shouldTrigger (pex only - run here by the simulator over the SHIPPED file, all inputs) is not a check but the start
    # of the scene's quest with waits, and it wants a PREVIOUS location: without one it answers false at once and starts nothing.
    # The catalog passed none - so the quest was never started by the catalog (my first report of the finding was wrong there),
    # and the scene could never start under AI mode since 0.11.0. Now the catalog asks by plain conditions and never calls the
    # plugin's own check; only the owner's action starts the quest.
    print("=== MPN_EventStartsHere, \"Shop assistant\" (0.41.1): (where, hour, owner near) -> starts here; the plugin's own check is never asked ===")
    if "MPN_ShopAssistantStartsHere" not in funcs:
        print("=== MPN_ShopAssistantStartsHere: MISSING in this build   FAIL")
        bad += 1
    else:
        for label, loc, ref_type, hour, near, want in (
            ("a store, 12 h, the owner near", "STORE", True, 12.0, True, True),
            ("a store, 8:30", "STORE", True, 8.5, True, True),
            ("a store, 15:59", "STORE", True, 15.99, True, True),
            ("a store, 8:29", "STORE", True, 8.49, True, False),
            ("a store, 16 h (the plugin's own bound is strict)", "STORE", True, 16.0, True, False),
            ("another shop, 12 h", "OTHER", False, 12.0, True, False),
            ("no location at all - nothing of the store is asked", None, False, 12.0, True, False),
            ("a store, 12 h, the owner far away", "STORE", True, 12.0, False, False),
        ):
            shop = Scene("pp_eventShopAssistant", "Shop assistant")
            calls = []
            stubs = {
                "get:::lib_var.player": lambda: "PLAYER",
                "self.GetCurrentLocation": lambda obj: loc,
                "self.HasKeyword": lambda obj, kw: False,
                "get:shop.pp_storeLocation": lambda: "LRT shop",
                "self.HasRefType": lambda obj, rt: calls.append("ref type asked") or (rt == "LRT shop" and ref_type),
                "self.GetValue": lambda obj: hour,
                "self.isSpouseNearby": lambda self_: near,
                "self.shouldTriggerEnterCity": lambda obj, l: calls.append("QUEST STARTED (city)") or True,
                "self.shouldTriggerEnterLocation": lambda obj, old, l: calls.append("QUEST STARTED (location)") or True,
                "self.shouldTriggerPoll": lambda obj: calls.append("poll check") or True,
            }
            got = Sim(funcs, stubs).run("MPN_EventStartsHere", {"e": shop, "::lib_var": "LIB", "::GameHour_var": "GV",
                                                              "::LocTypePlayerHouse_var": "KW home", "::locTypeCity_var": "KW city"})
            want_calls = ["ref type asked"] if loc else []     # the type of the store is asked only where there is a location
            ok = got == want and calls == want_calls
            bad += (not ok)
            print("  %-50s -> %-5s %-30s %s" % (label, got, ", ".join(calls) or "nothing asked", "OK" if ok else "FAIL (wanted %s, %s)" % (want, want_calls)))

    if "MPN_StartSceneQuest" not in funcs:
        print("=== MPN_StartSceneQuest: MISSING in this build (0.35.1 is the first that has it)   FAIL")
        return bad + 1
    print("=== MPN_StartSceneQuest: (scene, the plugin's answer, are the scene's conditions still met) -> what is called, what comes back (1 start the scene / 0 its conditions changed / -1 its quest did not start) ===")
    # 0.42.1: the answer is one of three, not yes/no - a quest that did not start (-1) is the same trouble as a scene that closed
    # at its start, and MPN_Actions.OnUpdate notes the scene as failed HERE; until 0.42.1 both came back as false and the
    # owner heard only «could not start after all - conditions changed» (his run of 0.42.0: «Shop assistant» twice).
    # "A Day in the City": its own check answers false for BOTH - changed conditions and a quest that did not start; the
    # conditions are asked again here (MPN_DayInTheCityStartsHere, the catalog's own function - it runs for real).
    day_stubs = {"get:day.extended": lambda: False, "get:::lib_var.player": lambda: "PLAYER",
                 "self.GetCurrentLocation": lambda obj: "CITY", "self.HasKeyword": lambda obj, kw: kw == "KW city",
                 "self.GetValue": lambda obj: 12.0}
    for label, name, found, answer, near, want, want_calls in (
        ("any other scene", "Walkies", "OTHER", True, True, 1, []),      # no quest to start: the plugin's list is not even asked
        ("A Day in the City, the quest starts", "A Day in the City", "DAY", True, True, 1, ["MPN_EventByName(A Day in the City)", "shouldTriggerEnterCity(day)"]),
        ("A Day in the City, its answer is no, its conditions still hold: the quest did not start", "A Day in the City", "DAY", False, True, -1,
         ["MPN_EventByName(A Day in the City)", "shouldTriggerEnterCity(day)", "conditions asked"]),
        ("A Day in the City, its answer is no - the owner walked away: conditions changed", "A Day in the City", "DAY", False, False, 0,
         ["MPN_EventByName(A Day in the City)", "shouldTriggerEnterCity(day)", "conditions asked"]),
        ("A Day in the City, not in the plugin's list", "A Day in the City", None, True, True, 1, ["MPN_EventByName(A Day in the City)"]),
    ):
        calls = []
        scenes = {"DAY": Scene("pp_eventADayInTheCity", "A Day in the City"), "OTHER": Scene("ppc_customEvent06", "Walkies")}
        stubs = dict(day_stubs)
        stubs.update({
            "self.MPN_EventByName": lambda self_, n: calls.append("MPN_EventByName(%s)" % n) or (scenes[found] if found else None),
            "self.isSpouseNearby": lambda self_: calls.append("conditions asked") or near,
            "self.shouldTriggerEnterCity": lambda obj, l: calls.append("shouldTriggerEnterCity(%s)" % obj) or answer,
        })
        got = Sim(funcs, stubs).run("MPN_StartSceneQuest", {"name": name, "::lib_var": "LIB", "::GameHour_var": "GV", "::locTypeCity_var": "KW city"})
        ok = got == want and calls == want_calls
        bad += (not ok)
        print("  %-88s -> %-3s %-70s %s" % (label, got, ", ".join(calls) or "nothing", "OK" if ok else "FAIL (wanted %s, %s)" % (want, want_calls)))
    # 0.41.1: "Shop assistant" - the owner's action starts the scene's quest (the body of the plugin's own check after its conditions)
    # 0.42.1: three answers (1 / 0 / -1); the scene's conditions are asked FIRST and run for real (MPN_ShopAssistantStartsHere) - a
    # quest that did not start is the scene's failure HERE and gets noted; conditions that changed are not, and start no quest.
    print("=== MPN_StartSceneQuest, \"Shop assistant\" (0.41.1; 0.42.1 - three answers): (the conditions, is the quest starting, is it running) -> the quest is started or not, the plugin's 15 s clean-up, what comes back ===")
    if "MPN_StartShopAssistantQuest" not in funcs or "MPN_ShopAssistantStartsHere" not in funcs:
        print("=== MPN_StartShopAssistantQuest / MPN_ShopAssistantStartsHere: MISSING in this build   FAIL")
        bad += 1
    else:
        for label, found, store, hour, near, starting, running, want, want_waits, want_armed, want_start in (
            ("the quest starts after two more waits", True, True, 12.0, True, [True, True, False], True, 1, 2, True, True),
            ("the quest starts at once", True, True, 12.0, True, [False], True, 1, 0, True, True),
            ("the quest does not run - the scene cannot stand up here", True, True, 12.0, True, [False], False, -1, 0, False, True),
            ("the quest stays 'starting' - no endless wait: 10 rounds, then a failure", True, True, 12.0, True, "always", True, -1, 10, False, True),
            ("not in the plugin's list - left to the usual start", False, True, 12.0, True, [False], True, 1, 0, False, False),
            ("0.42.1: the player left the store while the owner talked - conditions changed, no quest is started", True, False, 12.0, True, [False], False, 0, 0, False, False),
            ("0.42.1: 16 h came - conditions changed, no quest is started", True, True, 16.0, True, [False], False, 0, 0, False, False),
            ("0.42.1: the owner walked away - conditions changed, no quest is started", True, True, 12.0, False, [False], False, 0, 0, False, False),
        ):
            calls = []
            left = list(starting) if starting != "always" else None
            stubs = {
                "self.MPN_EventByName": lambda self_, n: calls.append("MPN_EventByName(%s)" % n) or (Scene("pp_eventShopAssistant", "Shop assistant") if found else None),
                "get:::lib_var.player": lambda: "PLAYER",
                "self.GetCurrentLocation": lambda obj: "STORE",
                "self.HasKeyword": lambda obj, kw: False,
                "get:shop.pp_storeLocation": lambda: "LRT shop",
                "self.HasRefType": lambda obj, rt: rt == "LRT shop" and store,
                "self.GetValue": lambda obj: hour,
                "self.isSpouseNearby": lambda self_: near,
                "get:shop.esaq": lambda: "ESQ",
                "self.start": lambda obj: calls.append("start"),
                "Utility.Wait": lambda t: calls.append("wait %s" % t),
                "self.isStarting": lambda obj: True if left is None else (left.pop(0) if left else False),
                "self.isRunning": lambda obj: running,
                "self.RegisterForSingleUpdate": lambda obj, t: calls.append("armed %s" % t),
                "get:::lib_var.lib": lambda: "LOGLIB",
                "self.warn": lambda obj, msg: calls.append("warn"),
            }
            got = Sim(funcs, stubs).run("MPN_StartSceneQuest", {"name": "Shop assistant", "::lib_var": "LIB", "::GameHour_var": "GV"})
            ok = (got == want and "MPN_EventByName(Shop assistant)" in calls and calls.count("wait 2.0") == want_waits
                  and ("armed 15.0" in calls) == want_armed and ("start" in calls) == want_start)
            bad += (not ok)
            print("  %-84s -> %-3s %-60s %s" % (label, got, ", ".join(calls) or "nothing",
                                                 "OK" if ok else "FAIL (wanted %s, %d waits, armed %s, quest started %s)" % (want, want_waits, want_armed, want_start)))
    return bad

def scene_start(path):
    """MPN_Actions (0.35.1): the scene the owner asked for starts through StartSceneByName - the plugin starts the scene's quest first,
    then the start by name. 0.42.1: the answer is one of three - 1 the scene was started by name, 0 it was not let to (the scene's
    conditions changed, or the manager refused), -1 the scene's quest did not start (OnUpdate notes the scene as failed here).
    The deferred start in OnUpdate goes through it and no longer calls the plugin's start by name itself."""
    funcs = load(path)
    bad = 0
    if "StartSceneByName" not in funcs:
        print("=== StartSceneByName: MISSING in this build (0.35.1 is the first that has it)   FAIL")
        return 1
    print("=== StartSceneByName: (the plugin, its quest's answer, the manager) -> what is called, what comes back (1 started by name / 0 not let to / -1 its quest did not start) ===")
    for label, em, quest, by_name, want, want_calls in (
        ("no manager", None, 1, True, 0, []),
        ("the quest of the scene did not start", "EM", -1, True, -1, ["MPN_StartSceneQuest(A Day in the City)"]),
        ("0.42.1: the scene's conditions changed - a refusal, nothing to mark", "EM", 0, True, 0, ["MPN_StartSceneQuest(A Day in the City)"]),
        ("the quest started", "EM", 1, True, 1, ["MPN_StartSceneQuest(A Day in the City)", "startEventByName(A Day in the City)"]),
        ("the quest started, the manager refused the start by name", "EM", 1, False, 0,
         ["MPN_StartSceneQuest(A Day in the City)", "startEventByName(A Day in the City)"]),
    ):
        calls = []
        stubs = {
            "self.MPN_StartSceneQuest": lambda self_, n: calls.append("MPN_StartSceneQuest(%s)" % n) or quest,
            "self.startEventByName": lambda self_, n, ignore: calls.append("startEventByName(%s)" % n) or by_name,
            "self.MPN_ScenePlainName": lambda self_, n: n.replace(" (adultery)", ""),     # 0.40.0: the plugin's own name of a scene
        }
        got = Sim(funcs, stubs).run("StartSceneByName", {"em": em, "name": "A Day in the City"})
        ok = got == want and calls == want_calls
        bad += (not ok)
        print("  %-66s -> %-3s %-75s %s" % (label, got, ", ".join(calls) or "nothing", "OK" if ok else "FAIL (wanted %s, %s)" % (want, want_calls)))
    # 0.40.0: four scenes are marked "(adultery)" in the owner's lists - the plugin must be asked by its own, unmarked name
    calls = []
    stubs = {"self.MPN_StartSceneQuest": lambda self_, n: 1, "self.MPN_ScenePlainName": lambda self_, n: n.replace(" (adultery)", ""),
             "self.startEventByName": lambda self_, n, ignore: calls.append("startEventByName(%s)" % n) or True}
    got = Sim(funcs, stubs).run("StartSceneByName", {"em": "EM", "name": "Shop display (adultery)"})
    bad += line("a marked scene reaches the plugin by its own name", [got, calls], [1, ["startEventByName(Shop display)"]])
    if "OnUpdate" in funcs:
        order = calls_in(funcs, "OnUpdate")
        ok = "self.StartSceneByName" in order and "self.startEventByName" not in order
        bad += (not ok)
        print("  %-36s %s" % ("OnUpdate starts through it", "OK" if ok else "FAIL (OnUpdate: %s)" % [c for c in order if "tart" in c or "ventByName" in c]))
    return bad

def report_b(label, got, want):
    ok = got == want
    print("  %-50s %s   %s" % (label, got if ok else "%r" % (got,), "OK" if ok else "FAIL (wanted %r)" % (want,)))
    return 0 if ok else 1

def actions_rules(path):
    """MPN_Actions (0.34.0): a rule of the core is closed and lifted by the core itself; Petplay's rules go to Petplay as before."""
    funcs = load(path)
    bad = 0
    for fn, extra, core_fn, mp_fn, event in (("CompleteRule", {}, "Complete", "CompleteDealAI", "completed"), ("EndRule", {"asReason": "why"}, "End", "EndDealAI", "ended")):
        print("=== %s: (whose rule, the core's answer) -> what is called ===" % fn)
        for label, ours, err, want in (
            ("our rule, done", True, "", ["%s(OWNER, Gag)" % core_fn, "activity"]),
            ("our rule, refused by the core", True, "not now", ["%s(OWNER, Gag)" % core_fn, "feedback: The rule 'Gag' cannot %s: not now." % ("be completed" if core_fn == "Complete" else "be ended")]),
            ("Petplay's rule", False, "", ["SlotByDealName(Gag)", "%s(3)" % mp_fn, "event " + event, "activity"]),
        ):
            calls = []
            stubs = {
                "MPN_State.GuardOk": lambda who: True,
                "SN_Rules.Has": lambda name: ours,
                "SN_Rules." + core_fn: lambda who, name, reason="": calls.append("%s(%s, %s)" % (core_fn, who, name)) or err,
                "self.Pet": lambda self_: "PET",
                "MPN_Events.SendFeedback": lambda text, who, pet: calls.append("feedback: " + text),
                "self.NoteActivity": lambda self_, *a: calls.append("activity"),
                "MPN_State.Deals": lambda: "DEALS",
                "self.SlotByDealName": lambda self_, name: calls.append("SlotByDealName(%s)" % name) or 3,
                "self.SlotDeal": lambda self_, slot: 1, "self.MPN_RuleName": lambda self_, id_: "Gag",        # 0.40.2: the owner's name of the rule
                "self.DealName": lambda self_, id_: "Gag",                                                 # (till 0.40.1 - so the gate ends on an old build too)
                "self." + mp_fn: lambda self_, slot: calls.append("%s(%d)" % (mp_fn, slot)) or "",
                "MPN_Events.SendDealEvent": lambda action, deal, details, who, pet: calls.append("event " + action),
            }
            Sim(funcs, stubs).run(fn, dict({"akSpeaker": "OWNER", "asDealName": "Gag"}, **extra))
            ok = calls == want
            bad += (not ok)
            print("  %-32s %s   %s" % (label, calls, "OK" if ok else "FAIL (wanted %s)" % want))
    calls = []
    stubs = {"SN_Rules.Start": lambda who, name: calls.append("Start(OWNER, Gag)") or "",
             "MPN_Events.SendFeedback": lambda text, who, pet: calls.append("feedback: " + text),
             "self.Pet": lambda self_: "PET", "self.NoteActivity": lambda self_, kind, what: calls.append("history %s|%s" % (kind, what))}
    Sim(funcs, stubs).run("PutCoreRule", {"akSpeaker": "OWNER", "asRuleName": "Gag"})
    ok = calls == ["Start(OWNER, Gag)", "history deal|Gag"]
    bad += (not ok)
    print("  %-32s %s   %s" % ("PutCoreRule: started", calls, "OK" if ok else "FAIL"))
    calls = []
    stubs["SN_Rules.Start"] = lambda who, name: "not now"
    Sim(funcs, stubs).run("PutCoreRule", {"akSpeaker": "OWNER", "asRuleName": "Gag"})
    ok = calls == ["feedback: The rule 'Gag' cannot start: not now."]
    bad += (not ok)
    print("  %-32s %s   %s" % ("PutCoreRule: refused", calls, "OK" if ok else "FAIL"))
    return bad

def rule_events(path):
    """MPN_Events / MPN_UI (0.34.0): the event of a core rule closed by the owner's word - no reward in its text; the 13th
    field of an event record."""
    funcs = load(path)
    bad = 0
    if "SendDealEvent" in funcs:
        out = []
        stubs = {"self.GetDisplayName": lambda self_: {"akOwner": "Lydia", "akPet": "Alex"}[self_], "SkyrimNetApi.RegisterEvent": lambda type_, text, who, pet: out.append(text)}
        Sim(funcs, stubs, "MPN_Events").run("SendDealEvent", {"action": "freed", "deal": "Gag", "details": "", "akOwner": "Lydia", "akPet": "Alex"})
        ok = out == ["Lydia freed Alex from the rule 'Gag'."]
        bad += (not ok)
        print("=== SendDealEvent 'freed': %s   %s" % (out, "OK" if ok else "FAIL"))
    if "RuleHours" in funcs:
        for label, kind, ours, want in (("a rule of the core", "rule", True, "12"), ("Petplay's rule", "rule", False, ""), ("a scene", "scene", True, "")):
            got = Sim(funcs, {"SN_Rules.Owns": lambda nm: ours, "SN_Rules.Hours": lambda nm: 12}).run("RuleHours", {"kind": kind, "name": "Gag"})
            got = str(got) if got != "" else got            # `as String` of a temporary: the engine gives "12", the test sees the number
            ok = got == want
            bad += (not ok)
            print("  RuleHours, %-18s -> %r   %s" % (label, got, "OK" if ok else "FAIL (wanted %r)" % want))
    return bad

# ---------------------------------------------------------------------------
# 0.36.0 - the lists at once: the stand-ins the new cases share
# ---------------------------------------------------------------------------

def line(label, got, want):
    """0.36.0: one case of the new tests - prints it, returns 1 when it is wrong."""
    ok = got == want
    print("  %-72s %s" % (label, "OK" if ok else "FAIL: got %r, wanted %r" % (got, want)))
    return 0 if ok else 1

def memory(st):
    """StorageUtil on None over one dict - a value by its key, a string list by its key (a list); what a test did not set is absent.
    0.36.3: the integer lists and AdjustIntValue too, by the plugin's own source (Data.cpp: Lists<T,S>::ListAdd answers -1 and adds
    nothing when the value is there and duplicates are not allowed; Values<T,S>::AdjustValue adds, stores and answers the new value;
    ListRemoveAt answers whether there was an element) - read in the public copy github.com/eeveelo/PapyrusUtil."""
    def drop(who, key):
        st.pop(key, None)
    def list_add(lst, v, allow):
        if not allow and v in lst:
            return -1
        lst.append(v)
        return len(lst) - 1
    def list_remove(lst, v, all_):                 # 0.37.0: StringListRemove(Form, key, value, allInstances = false) - its return is not read by the mod
        n = lst.count(v) if all_ else (1 if v in lst else 0)
        for _ in range(n):
            lst.remove(v)
        return n
    return {
        "StorageUtil.AdjustIntValue": lambda who, key, amount: st.__setitem__(key, st.get(key, 0) + amount) or st[key],
        "StorageUtil.IntListAdd": lambda who, key, v, allow=True: list_add(st.setdefault(key, []), v, allow),
        "StorageUtil.IntListClear": lambda who, key: len(st.pop(key, []) or []),
        "StorageUtil.IntListCount": lambda who, key: len(st[key]) if isinstance(st.get(key), list) else 0,
        "StorageUtil.GetIntValue": lambda who, key, default=0: st.get(key, default),
        "StorageUtil.SetIntValue": lambda who, key, v: st.__setitem__(key, v),
        "StorageUtil.UnSetIntValue": drop, "StorageUtil.UnsetIntValue": drop,
        "StorageUtil.GetFloatValue": lambda who, key, default=0.0: st.get(key, default),
        "StorageUtil.SetFloatValue": lambda who, key, v: st.__setitem__(key, v),
        "StorageUtil.UnSetFloatValue": drop, "StorageUtil.UnsetFloatValue": drop,
        "StorageUtil.GetStringValue": lambda who, key, default="": st.get(key, default),
        "StorageUtil.SetStringValue": lambda who, key, v: st.__setitem__(key, v),
        "StorageUtil.UnSetStringValue": drop, "StorageUtil.UnsetStringValue": drop,
        "StorageUtil.GetFormValue": lambda who, key, missing=None: st.get(key, missing),
        "StorageUtil.SetFormValue": lambda who, key, v: st.__setitem__(key, v),
        "StorageUtil.UnSetFormValue": drop, "StorageUtil.UnsetFormValue": drop,
        "StorageUtil.HasFormValue": lambda who, key: key in st and st[key] is not None,
        "StorageUtil.StringListCount": lambda who, key: len(st[key]) if isinstance(st.get(key), list) else 0,
        "StorageUtil.StringListGet": lambda who, key, i: st[key][i],
        "StorageUtil.StringListAdd": lambda who, key, v, allow=True: list_add(st.setdefault(key, []), v, allow),
        "StorageUtil.StringListClear": lambda who, key: st.__setitem__(key, []),
        "StorageUtil.StringListSet": lambda who, key, i, v: st[key].__setitem__(i, v),
        "StorageUtil.StringListFind": lambda who, key, v: next((i for i, x in enumerate(st.get(key, [])) if x.lower() == str(v).lower()), -1),
        "StorageUtil.StringListHas": lambda who, key, v: any(x.lower() == str(v).lower() for x in st.get(key, [])),
        "StorageUtil.StringListRemoveAt": lambda who, key, i: st[key].pop(i),
        "StorageUtil.StringListRemove": lambda who, key, v, all_=False: list_remove(st.get(key, []), v, all_),
    }

def strings(split=None):
    """StringUtil as the engine has it: Find and == without regard to case, Substring with the length 0 giving the rest.
    0.39.0: Split - the line by its delimiter, the empty fields kept (not read from a source: a test hands in another answer
    through `split(s, delim)` - the fast road of 0.39.0 must hold on both)."""
    return {"StringUtil.Find": lambda s, sub, start=0: str(s).lower().find(str(sub).lower(), start),
            "StringUtil.GetLength": lambda s: len(str(s)),
            "StringUtil.Substring": lambda s, start, length: str(s)[start:start + length] if length > 0 else str(s)[start:],
            "StringUtil.AsChar": lambda n: chr(n),
            "StringUtil.Split": split or (lambda s, delim: str(s).split(delim))}

def arrays():
    """The array natives with the engine's fill - an empty string, a zero - and Resize cutting or growing, as the engine does."""
    grow = lambda a, n, fill: list(a)[:n] + [fill] * (n - len(a))
    return {"Utility.CreateStringArray": lambda n, fill="": [fill] * n, "Utility.ResizeStringArray": lambda a, n, fill="": grow(a, n, fill),
            "Utility.CreateIntArray": lambda n, fill=0: [fill] * n, "Utility.ResizeIntArray": lambda a, n, fill=0: grow(a, n, fill)}

def field():
    """0.41.1: a stand-in for MPN_Blocks.Field as the engine runs it - the n-th part of a row split by "|", "" when there is no such part."""
    return lambda s, n: str(s).split("|")[n] if 0 <= n < len(str(s).split("|")) else ""

DEFAULTS = {"Utility.GetCurrentRealTime": 0.0, "Utility.GetCurrentGameTime": 0.0, "Utility.IsInMenuMode": False, "Utility.RandomInt": 0}
NL = "\\n"      # how the disassembly prints a line break inside a string literal

def with_defaults(funcs, name, stubs, real=()):
    """For a long compiled function: every call that it - or a function of its own script that it runs - makes, and that has
    no stub and is not such a function, gets a stand-in answering a default; so a test names only what it is about.
    real: scripts whose statics the Sim runs for real (linked) - they get no stand-in."""
    real = tuple(script + "." for script in real)
    seen, todo, out = set(), [name], dict(stubs)
    while todo:
        fn = todo.pop()
        if fn in seen:
            continue
        seen.add(fn)
        for op, args in funcs[fn]:
            if op == "callmethod":
                callee = "self." + val(args[0])[1]
                if val(args[0])[1] in funcs:
                    todo.append(val(args[0])[1])      # a function of the same script runs for real - its own calls are collected next
                    continue
            elif op == "callstatic":
                callee = val(args[0])[1] + "." + val(args[1])[1]
                if callee.startswith(real):
                    continue
            elif op == "propget":
                callee = "get:" + val(args[1])[1] + "." + val(args[0])[1]
            else:
                continue
            if callee not in out:
                out[callee] = (lambda answer: lambda *a: answer)(DEFAULTS.get(callee))
    return out

# ---------------------------------------------------------------------------
# 0.36.0 - the lists at once: the cases
# ---------------------------------------------------------------------------

def single_pass(path):
    """MPN_Blocks (0.36.0): the status list is read and unpacked ONCE (Unpack); the counts, the keys, the marks, the prompt menus
    and the diagnostics come from the unpacked copy (Tally / AvailKeysOf / Finish / CodesOf / BlockedIn / WithState); AddKind finds
    a duplicate by the key list of its buffer, and Begin clears that list with the buffer."""
    funcs = load(path)
    if "Unpack" not in funcs or "Finish" not in funcs:
        print("=== MPN_Blocks, one pass over the list (0.36.0): MISSING in this build   FAIL")
        return 1
    bad = 0
    st = {"MPN_StatusLive": "MPN_Status"}
    stubs = dict(memory(st))
    stubs.update(strings())
    stubs.update(arrays())
    stubs["Debug.Trace"] = lambda text, sev=0: st.setdefault("traces", []).append(text)
    stubs["Utility.GetCurrentRealTime"] = lambda: 0.0
    stubs["MPN_Blocks.CoreBlock"] = lambda kind, name, tags: ""
    sim = Sim(funcs, stubs, objname(path))
    row = lambda kind, name, state, code: "%s|%s|%s|%s|%s - line|about %s||core" % (kind, name, state, code, name, name)

    print("=== WithState: only the third field of a row changes ===")
    full = row("rule", "Gag", "avail", "")
    bad += line("avail -> hidden", sim.run("WithState", {"row": full + "|heavy", "st": "hidden"}), row("rule", "Gag", "hidden", "") + "|heavy")
    bad += line("a blocked row keeps its code when it turns 'scope'", sim.run("WithState", {"row": "scene|X|blocked|place|t|d||mp", "st": "scope"}), "scene|X|scope|place|t|d||mp")
    bad += line("a row without three bars is left as it is", sim.run("WithState", {"row": "rule|Gag", "st": "hidden"}), "rule|Gag")

    print("=== Unpack / Tally / AvailKeysOf / StateOf / BlockedIn / CodesOf: the questions are answered from the unpacked copy ===")
    rows = [row("rule", "Gag", "avail", ""), row("rule", "Yoke", "blocked", "limit"), row("rule", "Hood", "scope", ""), row("rule", "Corset", "hidden", ""),
            row("scene", "Walkies", "avail", ""), row("scene", "Meeting with the Jarl", "scope", ""), row("errand", "Fetch", "avail", ""),
            row("trick", "Solo show", "blocked", "busy"), row("other", "Strange", "avail", "")]
    st["MPN_Status"], st["MPN_StatusB"] = list(rows), ["must not be read"]
    f = sim.run("Unpack", {"key": ""})
    bad += line("six entries per row: kind, name, state, code, text, the row itself", [f[0], f[1], f[2], f[3], f[4], f[5] == rows[0], len(f)],
                ["rule", "Gag", "avail", "", "Gag - line", True, 54])
    bad += line("Tally: kind * 4 + state (avail 0, blocked 1, scope 2, hidden 3); a kind that is not one of the four is not counted",
                sim.run("Tally", {"f": f}), [1, 1, 1, 1, 1, 0, 1, 0, 1, 0, 0, 0, 0, 1, 0, 0])
    bad += line("AvailKeysOf: any kind (a kind the core does not know counts too, as AvailKeys did)", sim.run("AvailKeysOf", {"f": f, "kinds": ""}),
                ["rule|Gag", "scene|Walkies", "errand|Fetch", "other|Strange"])
    bad += line("AvailKeysOf: rules only", sim.run("AvailKeysOf", {"f": f, "kinds": "rule"}), ["rule|Gag"])
    bad += line("StateOf: the court row / no such row", [sim.run("StateOf", {"f": f, "kinds": "scene", "name": "Meeting with the Jarl"}),
                sim.run("StateOf", {"f": f, "kinds": "scene", "name": "Nope"})], ["scope", ""])
    bad += line("BlockedIn: blocked / available / no such row", [sim.run("BlockedIn", {"f": f, "kinds": "trick", "name": "Solo show"}),
                sim.run("BlockedIn", {"f": f, "kinds": "rule", "name": "Gag"}), sim.run("BlockedIn", {"f": f, "kinds": "rule", "name": "Nope"})], [True, False, False])
    bad += line("CodesOf: the codes of the blocked rows, as BlockedCodes wrote them", sim.run("CodesOf", {"f": f}), "limit 1, busy 1")
    st["MPN_Status"] = [row("scene", "X", "blocked", ""), row("scene", "Y", "blocked", "place")]
    bad += line("CodesOf: a row blocked without a code", sim.run("CodesOf", {"f": sim.run("Unpack", {"key": ""})}), "no code 1, place 1")

    print("=== Finish: the marks, the four prompt menus, the sample lists and the counts in ONE pass ===")
    rows = [row("rule", "Gag", "avail", ""), row("rule", "Yoke", "blocked", "limit"), row("rule", "Hood", "avail", ""), row("rule", "Corset", "avail", ""),
            row("scene", "Walkies", "avail", ""), row("scene", "Meeting with the Jarl", "scope", ""), row("scene", "Inn", "blocked", "busy"),
            row("errand", "Fetch", "avail", ""), row("trick", "Solo show", "avail", "")]
    st["MPN_Status"] = list(rows)
    for k in ("MPN_SampleDeals", "MPN_SampleEvents", "MPN_SampleErrands", "MPN_SampleTricks"):
        st[k] = ["old"]
    after = sim.run("Finish", {"key": "MPN_Status", "f": sim.run("Unpack", {"key": ""}), "sample": ["rule|Gag", "scene|Walkies", "errand|Fetch"]})
    bad += line("states after the mark: drawn -> scope, the other available -> hidden, the rest untouched", [r.split("|")[2] for r in st["MPN_Status"]],
                ["scope", "blocked", "hidden", "hidden", "scope", "scope", "blocked", "scope", "hidden"])
    bad += line("a rewritten row keeps every other field", [st["MPN_Status"][0] == row("rule", "Gag", "scope", ""), st["MPN_Status"][1] == rows[1], st["MPN_Status"][5] == rows[5]], [True] * 3)
    bad += line("the prompt menus of the four kinds (the lines joined by a line break)", [st.get("MPN_%sMenu" % n) for n in ("Deal", "Event", "Errand", "Trick")],
                ["Gag - line", "Walkies - line" + NL + "Meeting with the Jarl - line", "Fetch - line", ""])
    bad += line("shown / total of the four kinds", [[st.get("MPN_%sShown" % n), st.get("MPN_%sTotal" % n)] for n in ("Deal", "Event", "Errand", "Trick")],
                [[1, 3], [2, 2], [1, 1], [0, 1]])
    bad += line("the sample lists of the four kinds", [st.get("MPN_Sample%s" % n) for n in ("Deals", "Events", "Errands", "Tricks")],
                [["Gag - line"], ["Walkies - line", "Meeting with the Jarl - line"], ["Fetch - line"], []])
    bad += line("what it returns is the count AFTER the mark", after, [0, 1, 1, 2, 0, 1, 2, 0, 0, 0, 1, 0, 0, 0, 0, 1])

    if any("MPN_TriggerPin" in a for op, args in funcs["Finish"] for a in args):
        print("=== 0.37.2: Finish - the event pinned by «Trigger now» stands in the owner's lists beyond the sample ===")
        rows = [row("rule", "Gag", "avail", ""), row("rule", "Yoke", "blocked", "limit"), row("rule", "Hood", "avail", ""), row("rule", "Corset", "avail", "")]
        def finish(sample, pin):
            st["MPN_Status"] = list(rows)
            st.pop("MPN_TriggerPin", None)
            if pin:
                st["MPN_TriggerPin"] = pin
            for k in ("MPN_SampleDeals", "MPN_SampleEvents", "MPN_SampleErrands", "MPN_SampleTricks"):
                st[k] = ["old"]
            return sim.run("Finish", {"key": "MPN_Status", "f": sim.run("Unpack", {"key": ""}), "sample": sample})
        states = lambda: [r.split("|")[2] for r in st["MPN_Status"]]
        after = finish(["rule|Gag"], "rule|Corset")
        bad += line("the pinned row is in scope next to the drawn one, the other available row stays hidden; the pin stays; the count sees it in scope",
                    [states(), st.get("MPN_DealMenu"), [st.get("MPN_DealShown"), st.get("MPN_DealTotal")], st.get("MPN_SampleDeals"), st.get("MPN_TriggerPin"), after[:4]],
                    [["scope", "blocked", "hidden", "scope"], "Gag - line" + NL + "Corset - line", [2, 3], ["Gag - line", "Corset - line"], "rule|Corset", [0, 1, 2, 1]])
        finish(["rule|Gag"], "rule|Yoke")
        bad += line("the pinned event became blocked: the pin is dropped, the row stays blocked, nothing is added to the menu",
                    ["MPN_TriggerPin" in st, st["MPN_Status"][1] == rows[1], st.get("MPN_DealMenu"), st.get("MPN_DealShown")], [False, True, "Gag - line", 1])
        finish(["rule|Gag"], "rule|Gag")
        bad += line("the pinned event is drawn as well: one row, counted once", [st.get("MPN_DealMenu"), st.get("MPN_DealShown"), st.get("MPN_SampleDeals")], ["Gag - line", 1, ["Gag - line"]])
        finish(["rule|Gag"], "")
        bad += line("no pin: as before, and none is written", [states(), "MPN_TriggerPin" in st], [["scope", "blocked", "hidden", "hidden"], False])
    else:
        print("=== 0.37.2: Finish with a pinned event: MISSING in this build   FAIL")
        bad += 1

    print("=== Begin / AddKind: the buffer and its list of keys start empty; a duplicate is one lookup ===")
    st["MPN_StatusB"], st["MPN_StatusBKeys"] = ["old row"], ["stale key"]
    bad += line("Begin: the free buffer and its key list are cleared, the door is taken", [sim.run("Begin"), st["MPN_StatusB"], st["MPN_StatusBKeys"], st.get("MPN_StatusBusy"), st.get("MPN_StatusDoor")],
                ["MPN_StatusB", [], [], None, [1]])
    for kind, src, sampled, cat in (
        ("rule", "core", True, ["Gag|||silence your pet|silence your pet", "Yoke|heavy|limit|the limit of rules is reached (2 of 2)|strap your pet"]),
        ("rule", "mp", True, ["Gag|||another copy|another copy"]),
        ("scene", "core", False, ["Gag|||a scene of the same name|a scene"]),
    ):
        sim.run("AddKind", {"kind": kind, "rows": cat, "sampled": sampled, "key": "W", "source": src, "oldKind": "", "oldName": ""})
    bad += line("the first row of a kind|name stays; the other source is not added; another kind may use the name", st["W"],
                ["rule|Gag|avail||silence your pet|silence your pet||core", "rule|Yoke|blocked|limit|the limit of rules is reached (2 of 2)|strap your pet|heavy|core",
                 "scene|Gag|scope||a scene of the same name|a scene||core"])
    bad += line("the key list holds each kind|name once", st["WKeys"], ["rule|Gag", "rule|Yoke", "scene|Gag"])
    bad += line("the duplicate is told in the log", [t for t in st.get("traces", []) if "duplicate event" in t],
                ["[ServitudeNet] duplicate event rule|Gag - the first one stays, 'mp' is not added"])
    if "BusyAge" in funcs:
        print("=== BusyAge (0.36.2): how many seconds ago the build that holds the door began ===")
        stubs["Utility.GetCurrentRealTime"] = lambda: 13.5
        st.pop("MPN_StatusDoor", None)
        bad += line("no door: -1", sim.run("BusyAge"), -1.0)
        st["MPN_StatusDoor"], st["MPN_StatusBusyAt"] = [1], 10.0
        bad += line("a door taken 3.5 seconds ago", sim.run("BusyAge"), 3.5)
    else:
        print("=== MPN_Blocks.BusyAge (0.36.2): MISSING in this build   FAIL")
        bad += 1
    return bad

def door(path):
    """MPN_Blocks (0.36.3): the door of the status build is ONE call of the store - two stacks that start a build in the same
    moment (the panel opens as the tick's build ends) get one winner; a build whose door was taken while it ran publishes
    nothing and does not release another's door; a door taken but not stamped is left alone, a dead one is broken after two
    minutes; the mark of the builds before 0.36.3 is ignored and removed. On an older build the two races are shown and FAIL."""
    funcs = load(path)
    if "LiveKey" not in funcs or "Commit" not in funcs:
        return 0
    bad = 0
    new = "TakeDoor" in funcs
    top = "TakeDoor" if new else "Begin"

    def world():
        st, clock = {"MPN_StatusLive": "MPN_Status", "MPN_StatusGen": 0}, {"t": 400.0}      # 400 s after the game started, as in his session
        stubs = dict(memory(st))
        stubs.update(strings())
        stubs["Utility.GetCurrentRealTime"] = lambda: clock["t"]
        return st, clock, stubs

    def text(x):
        return str(val(str(x)))

    def store_call(pred):
        """A hook for Sim.stop_before: stops the top-level function right AFTER its first call of the store that pred accepts."""
        seen = {"pending": False, "done": False}
        def hook(op, args):
            if not seen["done"] and op == "callstatic" and val(args[0])[1] == "StorageUtil" and pred(val(args[1])[1], args[4:]):
                seen["pending"], seen["done"] = True, True
                return False
            if seen["pending"]:
                seen["pending"] = False
                return True
            return False
        return hook
    door_write = lambda fn, a: fn in ("IntListAdd", "SetIntValue")     # the new door (one call) / the old mark (its first of two writes)

    print("=== two stacks start a build in the same moment (his log of 2026-12-20: the panel opens as the tick's build ends) ===")
    for label, pred in (("the second stack comes right after the first one's first call of the store", lambda fn, a: True),
                        ("the second stack comes right after the first one wrote the door / the old mark", door_write)):
        st, clock, stubs = world()
        x = Sim(funcs, stubs, objname(path))
        x.stop_before = store_call(pred)
        try:
            x.run(top)
        except Paused:
            pass
        y = Sim(funcs, stubs, objname(path)).run(top)
        second = x.resume() if x.paused else None
        got_in = [r for r in (second, y) if r not in (None, "", False)]
        bad += line(label + " -> how many stacks got in (what the second and the first one got)", [len(got_in), [second, y]],
                    [1, [True, False]] if new else [1, ["", "MPN_StatusB"]])
    if not new:
        print("=== MPN_Blocks, the door of the status build (0.36.3): MISSING in this build   FAIL")
        return bad + 1

    st, clock, stubs = world()
    sim = Sim(funcs, stubs, objname(path))
    print("=== the door: first ever, held, held a moment ago, dead, released ===")
    bad += line("no door yet (a new save): Begin takes it and answers the free buffer", [sim.run("Begin"), st.get("MPN_StatusDoor"), st.get("MPN_StatusOwner"), st.get("MPN_StatusBusyAt")],
                ["MPN_StatusB", [1], 1, 400.0])
    bad += line("   held: the second build does not start", sim.run("Begin"), "")
    bad += line("   the number of the build that holds the door; whose it is", [sim.run("BuildId"), sim.run("Mine", {"id": 1}), sim.run("Mine", {"id": 2}), sim.run("Mine", {"id": 0})],
                [1, True, False, False])
    clock["t"] = 403.0
    bad += line("   BusyAge: three seconds since it began", sim.run("BusyAge"), 3.0)
    st.pop("MPN_StatusBusyAt")
    bad += line("   taken a moment ago, the time not written yet: left alone, its age is 0", [sim.run("Begin"), sim.run("BusyAge")], ["", 0.0])
    clock["t"] = 400.0
    st["MPN_StatusBusyAt"] = 100.0
    bad += line("   dead (held for five minutes): broken, taken by the new build", [sim.run("Begin"), sim.run("BuildId"), st.get("MPN_StatusBusyAt")], ["MPN_StatusB", 2, 400.0])
    sim.run("Commit", {"work": "MPN_StatusB", "id": 2})
    bad += line("   released by its build: the list is live, the door, the number and the time are gone",
                [st["MPN_StatusLive"], st["MPN_StatusGen"], st.get("MPN_StatusDoor"), st.get("MPN_StatusOwner"), st.get("MPN_StatusBusyAt"), sim.run("BusyAge")],
                ["MPN_StatusB", 1, None, None, None, -1.0])
    bad += line("   the next build gets the OTHER buffer and the next number", [sim.run("Begin"), sim.run("BuildId")], ["MPN_Status", 3])

    print("=== a build whose door was taken while it ran: it publishes nothing and does not touch the other's door ===")
    st, clock, stubs = world()
    sim = Sim(funcs, stubs, objname(path))
    zombie = sim.run("Begin")                       # number 1, holds the door
    clock["t"] = 440.0                              # the panel would not wait half a minute: the bridge broke the door...
    sim.run("Commit", {"work": ""})
    other = sim.run("Begin")                        # ...and built itself: number 2 holds the door
    sim.run("Commit", {"work": zombie, "id": 1})    # the first build comes to its end late
    bad += line("the late build changes nothing: the live list, the number of the list, the door stays with the other build",
                [st["MPN_StatusLive"], st["MPN_StatusGen"], st.get("MPN_StatusDoor"), sim.run("BuildId")], ["MPN_Status", 0, [1], 2])
    sim.run("Commit", {"work": other, "id": 2})
    bad += line("the other build publishes and releases", [st["MPN_StatusLive"], st["MPN_StatusGen"], st.get("MPN_StatusDoor")], [other, 1, None])

    print("=== what the builds before 0.36.3 left in a save; the load ===")
    st, clock, stubs = world()
    st["MPN_StatusLive"] = "MPN_StatusB"
    st.update({"MPN_StatusBusy": 1, "MPN_StatusBusyAt": 380.0})      # a save of 0.36.2 made in the middle of a build
    sim = Sim(funcs, stubs, objname(path))
    bad += line("the old mark is not asked: the build starts", [sim.run("Begin"), st.get("MPN_StatusBusy")], ["MPN_Status", 1])
    sim.run("Commit", {"work": "", "id": 0})
    bad += line("a load (the bridge's OnGameLoaded): the door, the number, the time and the old mark are removed",
                [st.get("MPN_StatusDoor"), st.get("MPN_StatusOwner"), st.get("MPN_StatusBusyAt"), st.get("MPN_StatusBusy"), st["MPN_StatusLive"]],
                [None, None, None, None, "MPN_StatusB"])
    sim.run("Begin")
    sim.run("Commit", {"work": "MPN_StatusB", "id": 0})               # the engine fills the default (0) at the call
    bad += line("Commit without a number (the signature the old callers know): publishes and releases", [st["MPN_StatusLive"], st["MPN_StatusGen"], st.get("MPN_StatusDoor")],
                ["MPN_StatusB", 1, None])
    st, clock, stubs = world()
    sim = Sim(funcs, stubs, objname(path))
    sim.run("Begin")
    clock["t"] = 400.0                                             # the same instant: the age of the door is exactly 0
    bad += line("a build that began in this very instant is alive too (the age 0 read as dead until the test showed it)", sim.run("Begin"), "")
    clock["t"] = 519.9
    bad += line("   two minutes less a tenth: still alive", sim.run("Begin"), "")
    clock["t"] = 520.1
    bad += line("   two minutes and a tenth: dead, broken", [sim.run("Begin"), sim.run("BuildId")], ["MPN_StatusB", 2])
    clock["t"] = 300.0                                             # the clock went back (another game session's time in the stamp)
    bad += line("   a stamp from ahead of the clock counts as dead, its age as 0", [sim.run("Begin"), sim.run("BuildId"), sim.run("BusyAge")], ["MPN_StatusB", 3, 0.0])
    return bad

def table_line(path):
    """SN_Rules (0.36.0): a name of the table is looked up in one line of names (Replaces / NamesLine); the line names exactly the
    rules of the table, whole names only, and the old lookup (Index) agrees with the new one."""
    funcs = load(path)
    if "NamesLine" not in funcs:
        print("=== SN_Rules, the table's line (0.36.0): MISSING in this build   FAIL")
        return 1
    sim = Sim(funcs, strings(), objname(path))
    names = [sim.run("Name", {"i": i}) for i in range(sim.run("Count"))]
    text = sim.run("NamesLine")
    print("=== SN_Rules: NamesLine holds the %d rules of the table between bars; Index and Replaces agree ===" % len(names))
    bad = line("the line, the old lookup, the new lookup", [all("|%s|" % n in text for n in names), text.count("|") == len(names) + 1, text.startswith("|") and text.endswith("|"),
                [sim.run("Index", {"name": n}) for n in names] == list(range(len(names))), [sim.run("Replaces", {"name": n}) for n in names]], [True] * 4 + [[True] * len(names)])
    bad += line("former names of Petplay - yes (0.37.0: «Naked in town» is the core's Naked now); another deal, a part of a name - no",
                [sim.run("Replaces", {"name": n}) for n in ("Vaginal piercing", "Arm and leg cuffs", "Naked in town", "Gag ball", "Arm cuff", "gag")],
                [True, True, True, False, False, True])
    return bad

def cached_form(path):
    """MPN_State (0.36.0): a form of another file is looked up once per game session (CachedForm); a form the file does not
    have is not remembered and is asked for again; at load the cache is dropped (ForgetForms)."""
    funcs = load(path)
    if "CachedForm" not in funcs:
        print("=== MPN_State, the forms of other files kept in memory (0.36.0): MISSING in this build   FAIL")
        return 1
    print("=== CachedForm / ForgetForms: (the file has the form?) -> how many times the file is asked ===")
    bad = 0
    for label, found, want in (("the file has the form", "FORM", [1, "FORM"]), ("the file has no such form", None, [3, None])):
        st, asked = {}, []
        stubs = dict(memory(st))
        stubs["StorageUtil.GetFormValue"] = lambda who, key, missing=None: st.get(key)
        stubs["Game.GetFormFromFile"] = lambda base, f: asked.append(base) or found
        sim = Sim(funcs, stubs, objname(path))
        got = [sim.run("CachedForm", {"id": 0xCA01, "esp": "Devious Devices - Expansion.esm", "tag": "DDLists"}) for _ in range(3)]
        bad += line(label + ": three calls", [len(asked), got[0]], want)
    st, asked, cleared = {}, [], []
    stubs = dict(memory(st))
    stubs["StorageUtil.GetFormValue"] = lambda who, key, missing=None: st.get(key)
    stubs["StorageUtil.ClearFormValuePrefix"] = lambda prefix: cleared.append(prefix) or st.clear()
    stubs["Game.GetFormFromFile"] = lambda base, f: asked.append(base) or "FORM"
    sim = Sim(funcs, stubs, objname(path))
    sim.run("CachedForm", {"id": 0xCA01, "esp": "DD.esm", "tag": "DDLists"})
    sim.run("ForgetForms")
    sim.run("CachedForm", {"id": 0xCA01, "esp": "DD.esm", "tag": "DDLists"})
    bad += line("after ForgetForms (a load) the form is asked for again; everything under the prefix is dropped", [len(asked), cleared, sorted(st)],
                [2, ["MPN_Form|"], ["MPN_Form|DDLists"]])
    return bad

def deal_catalog(path):
    """pc_DealsQuest (0.36.0): the catalog asks MPN_DealOurs before the plugin's own costly check - a rule the core keeps itself
    is not worked out at all; MPN_DealOurs asks SN_Rules.Replaces with the deal's name."""
    funcs = load(path)
    if "MPN_DealOurs" not in funcs:
        print("=== pc_DealsQuest, the rules the core keeps (0.36.0): MISSING in this build   FAIL")
        return 1
    bad = 0
    names = {3: "Gag", 9: "Bondage boots", 5: "Naked in town", 27: "Strip naked"}
    sim = Sim(funcs, {"self.DealName": lambda self_, id: names.get(id, "Deal %d" % id), "SN_Rules.Replaces": lambda nm: nm in ("Gag", "Bondage boots", "Vaginal piercing")})
    print("=== MPN_DealOurs: a rule the core keeps - yes; any other deal - no ===")
    bad += line("by the deal's name", [sim.run("MPN_DealOurs", {"id": i}) for i in (3, 9, 5)], [True, True, False])
    asked = {"offered": [], "block": []}
    stubs = dict(arrays())
    stubs.update({"self.Setup": lambda self_: None, "get:self.NUM_DEALS": lambda: 30, "get:self.STRIP_DEAL": lambda: 27,
                  "self.DealInstant": lambda self_, id: False,
                  "self.MPN_DealOffered": lambda self_, id: asked["offered"].append(id) or True,
                  "self.MPN_DealOneLiner": lambda self_, id: "one", "self.MPN_OneLineDeal": lambda self_, t: t, "self.OfferText": lambda self_, id: "offer",
                  "self.DealName": lambda self_, id: names.get(id, "Deal %d" % id), "self.MPN_DealTags": lambda self_, id: "",
                  "self.MPN_DealBlockReason": lambda self_, id: asked["block"].append(id) or "",
                  # 0.41.1: the mod a deal needs - nothing here (MPN_DealMissing / the declaration to the core)
                  "self.MPN_DealMissing": lambda self_, id: "", "MPN_Blocks.Requires": lambda kind, name, plugin: None,
                  "MPN_Blocks.Row": lambda name, tags, block, text: name + "|" + tags + "|" + block + "|" + text,
                  "SN_Rules.Replaces": lambda nm: nm in ("Gag", "Bondage boots")})
    rows = Sim(funcs, stubs).run("MPN_DealCatalog")
    rest = [i for i in range(1, 31) if i not in (3, 9, 27)]
    print("=== MPN_DealCatalog: a rule the core keeps is neither offered nor worked out; the rest stand in the catalog ===")
    bad += line("the deals the plugin is asked about (ours 3 and 9, the strip deal 27 left out)", [asked["offered"], asked["block"]], [rest, rest])
    bad += line("the rows", [len(rows), rows[0], rows[-1]], [27, "Deal 1|||Deal 1 - one", "Deal 30|||Deal 30 - one"])

    if "SN_Rules.WarnPlayer" not in calls_in(funcs, "Strike") or "MPN_PetNaked" not in " ".join(str(a) for op, a in funcs["Violating"] if op == "callstatic"):
        print("=== 0.37.0: the module of Petplay - the law of nudity under our rule; the warning of a device rule through the core: MISSING in this build   FAIL")
        return bad + 1
    print("=== 0.37.0: the module of Petplay: the law of nudity reads the fact of the core ===")
    for label, body, kinds, fact, want in (("naked, no deal of Petplay on the pet", None, (), 0, True), ("...under the core's rule Naked (MPN_PetNaked = 1)", None, (), 1, False),
                                           ("dressed", "BODY", (), 0, False), ("Petplay's own naked deal on the pet", None, (4,), 0, False)):
        stubs = {"get:::lib_var.player": lambda: "PL", "self.GetWornForm": lambda self_, mask: body, "self.HasKind": lambda self_, k: k in kinds,
                 "StorageUtil.GetIntValue": lambda who, key, d=0: fact, "Utility.GetCurrentRealTime": lambda: 0.0}
        bad += line("the law of nudity: " + label, bool(Sim(funcs, with_defaults(funcs, "Violating", stubs)).run("Violating", {"c": 0, "pet": True})), want)

    print("=== 0.37.0: the module of Petplay: a device rule without a warning of its own warns the player through the core (AI mode) ===")

    def strike(warning="", ai=True, strikes=0, first_on=True, deal=3, second="I2"):
        calls = []
        stubs = {"self.MPN_AIOn": lambda self_: ai, "self.DealName": lambda self_, id: {3: "Anal plug", 2: "Arm and leg cuffs"}.get(id, "Deal"),
                 "self.Worn": lambda self_, rend: first_on if rend == "R1" else False,
                 "self.GetName": lambda self_: {"I1": "Rubber Plug", "I2": "Leather Cuffs"}.get(env.get(self_), self_),   # the stand-in gets the variable's name - the frame says which device it holds
                 "SN_Rules.WarnPlayer": lambda name, a, b: calls.append((name, a, b)), "Debug.Notification": lambda t: calls.append(("toast", t)),
                 "get:lib": lambda: "LIB", "self.log": lambda self_, *a: None}
        env = {"i": 0, "failing": True, "warning": warning, "slotStrikes": [strikes], "slotDeal": [deal], "slotPhase": [1],
               "slotItem": ["I1", "I2"], "slotItem2": [second], "slotRend": ["R1"], "slotRend2": ["R2"]}
        Sim(funcs, stubs).call("Strike", env)
        return [calls, env["slotStrikes"][0], env["slotPhase"][0]]
    plug = ("Anal plug", "Rule 'Anal plug': the Rubber Plug is off.", "the Rubber Plug is off")
    cuffs = ("Arm and leg cuffs", "Rule 'Arm and leg cuffs': the Leather Cuffs is off.", "the Leather Cuffs is off")
    for label, kw, want in (
        ("a device rule with one device, off: the first failing check warns the player through the core", {"first_on": False}, [[plug], 1, 1]),
        ("AI mode off: Petplay's own behaviour - no toast, nothing told", {"ai": False}, [[], 1, 1]),
        ("a rule with a warning of its own: Petplay's toast as before, nothing told", {"warning": "Your rule: no clothes in town. Take them off!"}, [[("toast", "Your rule: no clothes in town. Take them off!")], 1, 1]),
        ("two devices, the first one still on: the second is named", {"deal": 2}, [[cuffs], 1, 1]),
        ("two devices, the first one off as well: the first is named", {"deal": 2, "first_on": False},
         [[("Arm and leg cuffs", "Rule 'Arm and leg cuffs': the Rubber Plug is off.", "the Rubber Plug is off")], 1, 1]),
        ("the second failing check: nothing new", {"strikes": 1}, [[], 2, 1]),
        ("the third: in AI mode the rule stands, nothing is told here (the mark is read by the bridge, as before)", {"strikes": 2}, [[], 3, 1]),
    ):
        got = strike(**kw)
        ok = got[:2] == want[:2] and (want[2] is None or got[2] == want[2])
        bad += (not ok)
        print("  %-84s %s   %s" % (label, got[:2] if ok else "%r" % (got[:2],), "OK" if ok else "FAIL (wanted %r)" % (want[:2],)))
    env = {"i": 0, "failing": False, "warning": "", "slotStrikes": [4]}
    Sim(funcs, {}).call("Strike", env)
    bad += line("not failing: the counter resets, nothing is told", env["slotStrikes"][0], 0)
    return bad

def touched(path):
    """MPN_Actions (0.36.0): every order of the owner tells the bridge that the lists changed (NoteActivity -> ListsTouched), also
    when it writes no history line; the deferred starts of a scene and of the court visit mark the lists stale (ListsStale) - and since
    0.42.1 a scene noted as failed before its start too (its row is «failed here» now)."""
    funcs = load(path)
    if "self.ListsTouched" not in calls_in(funcs, "NoteActivity"):
        print("=== MPN_Actions, the orders tell the bridge (0.36.0): MISSING in this build   FAIL")
        return 1
    print("=== NoteActivity: the bridge is told before the history line is written, with a line and without ===")
    bad = 0
    for what, want in (("Gag", ["act", "touched", "history deal|Gag|5.0"]), ("", ["act", "touched"])):
        calls = []
        stubs = {"Utility.GetCurrentGameTime": lambda: 5.0, "self.ListsTouched": lambda self_: calls.append("touched"),
                 "StorageUtil.SetFloatValue": lambda who, key, v: calls.append("act"),
                 "StorageUtil.StringListAdd": lambda who, key, v, allow=True: calls.append("history " + v) or 0,
                 "StorageUtil.StringListCount": lambda who, key: 1}       # the history is short: nothing is trimmed
        Sim(funcs, stubs).run("NoteActivity", {"asKind": "deal", "asWhat": what, "Self": "QUEST"})
        bad += line("asWhat '%s'" % what, calls, want)
    bad += line("the deferred start of a scene, the court visit and (0.42.1) a scene noted as failed mark the lists stale",
                calls_in(funcs, "OnUpdate").count("self.ListsStale"), 3)
    return bad

def panel_now(path, blocks_path):
    """MPN_Bridge (0.36.0) over the REAL MPN_Blocks: the lists are built light for the open panel - the catalogs of the sources
    are asked again only when something changed; the marks, menus and counts come from the one pass; the result says whether
    a list became live; an order of the owner wakes the tick for the open panel."""
    funcs = load(path)
    if "ListsTouched" not in funcs or "ListsStale" not in funcs:
        print("=== MPN_Bridge, the lists at once (0.36.0): MISSING in this build   FAIL")
        return 1
    bad = 0
    blocks = own_tables(load(blocks_path))
    order = ["add scene:A night on display", "add rule:Gag,Yoke", "add rule:Naked in town", "add scene:Walkies", "add errand:Fetch", "add trick:Solo show", "add scene:Meeting with the Jarl"]
    cats = ["core rules", "filtered", "mp scenes", "mp errands", "mp tricks"]      # in the order the build asks them

    def world(**w):
        calls, st = [], {"MPN_StatusLive": "MPN_Status", "MPN_OfferCount": 3, "MPN_StatusGen": 0}
        st.update(w.get("store", {}))
        traces = []
        def add_kind(kind, rows, sampled=True, key="", source="", old_kind="", old_name=""):
            calls.append("add " + kind + ":" + ",".join(r.split("|")[0] for r in (rows or [])))
            for r in rows or []:
                p = r.split("|")
                kn = kind + "|" + p[0]
                if kn not in st.setdefault(key + "Keys", []):
                    st[key + "Keys"].append(kn)
                    st.setdefault(key, []).append("|".join([kind, p[0], "blocked" if p[2] else ("scope" if not sampled else "avail"), p[2], p[3], p[4], p[1], source]))
        def catalog(name, rows):
            return (calls.append(name), list(rows))[1]
        stubs = dict(memory(st))
        stubs.update(strings())
        stubs.update(arrays())
        stubs.update({
            "Utility.RandomInt": lambda a, b: a,
            "self.MPReady": lambda self_: True, "MPN_State.Deals": lambda: "D", "MPN_State.OwnerQ": lambda: "OW", "MPN_State.Owner": lambda: "OWNER",
            "self.MPN_RuleRenames": lambda self_: [],        # 0.40.2: the renamed rules of the plugin (the carryings-over of an old save)
            "MPN_State.KeyIsOwner": lambda: "MPN_IsOwner", "self.IsInInterior": lambda obj: True, "self.MPN_WhyNoDealText": lambda self_: "",
            "self.PublishPetplayFlag": lambda self_: None, "self.MirrorSuspend": lambda self_, who: None, "self.PublishLaws": lambda self_, d: None,
            "self.PublishRulesNow": lambda self_, d: None,
            "self.SceneCatalog": lambda self_: ["A night on display|inn||A night on display - line|A night on display - line"],
            "SN_Rules.Catalog": lambda: catalog("core rules", ["Gag|||Gag - line|Gag - line", "Yoke|heavy|limit|the limit of rules is reached (2 of 2)|Yoke - line"]),
            "MPN_State.MPDealCatalog": lambda: ["Gag|||petplay's copy of the gag|petplay's copy of the gag", "Naked in town|town||Naked in town - line|Naked in town - line"],
            "self.WithoutCoreRules": lambda self_, rows: (calls.append("filtered"), [r for r in rows if r.split("|")[0] != "Gag"])[1],
            "MPN_State.MPEventCatalog": lambda: catalog("mp scenes", ["Walkies|town||Walkies - line|Walkies - line"]),
            "MPN_State.MPErrandCatalog": lambda: catalog("mp errands", ["Fetch|town||Fetch - line|Fetch - line"]),
            "MPN_State.MPTrickCatalog": lambda: catalog("mp tricks", ["Solo show|||Solo show - line|Solo show - line"]),
            "self.JarlSlot": lambda self_: None, "self.IsOpen": lambda self_: w.get("open", False),
            "Utility.IsInMenuMode": lambda: w.get("menu", False),
            "Debug.Trace": lambda text, sev=0: traces.append(text),
            "MPN_Blocks.AddKind": add_kind,
            "MPN_Blocks.Conditions": lambda kind, name, text: None,      # 0.41.1: the court row hands the card its conditions (tested in conditions_411)
        })
        members = {"snapParts": "", "markedOwner": None, "wordDuePhase": "", "wordDueDeal": "", "lastTrace": "", "::PlayerRef_var": "PL", "Self": "QUEST",
                   "catValid": w.get("valid", False), "catRuleCore": None, "catRuleMP": None, "catSceneMP": None, "catErrandMP": None, "catTrickMP": None}
        return st, Sim(funcs, with_defaults(funcs, "PublishSnapshot", stubs, real=("MPN_Blocks",)), "MPN_Bridge", {"MPN_Blocks": blocks}), members, calls, traces

    def picture(st):
        return [[r.split("|")[1], r.split("|")[2], r.split("|")[3]] for r in st[st["MPN_StatusLive"]]]

    def shown(st):
        return [[st.get("MPN_%sShown" % n), st.get("MPN_%sTotal" % n), st.get("MPN_%sMenu" % n)] for n in ("Deal", "Event", "Errand", "Trick")]
    def owner_sees(traces):
        return [t[len("[ServitudeNet] owner sees: "):] for t in traces if t.startswith("[ServitudeNet] owner sees: ")]
    pic = [["A night on display", "scope", ""], ["Gag", "scope", ""], ["Yoke", "blocked", "limit"], ["Naked in town", "scope", ""],
           ["Walkies", "hidden", ""], ["Fetch", "hidden", ""], ["Solo show", "hidden", ""], ["Meeting with the Jarl", "blocked", "laws"]]
    seen = [[2, 2, "Gag - line" + NL + "Naked in town - line"], [1, 2, "A night on display - line"], [0, 1, ""], [0, 1, ""]]
    trace = "rules 2/2, scenes 1/2, errands 0/1, tricks 0/1; out of the lists: 2 blocked (limit 1, laws 1), 3 not drawn; place class 0; actions offered: scene 1, errand 1, trick 1"
    print("=== PublishSnapshot over the real MPN_Blocks: (the panel, light) -> are the sources asked; what the owner sees ===")
    st, sim, m, calls, traces = world()
    m["light"] = False
    got = sim.call("PublishSnapshot", m)
    bad += line("the world runs: every catalog is asked, a list becomes live, the catalogs are not kept",
                [got, [c for c in calls if c in cats], m["catValid"]], [True, cats, False])
    bad += line("   the build took the door, published with its own number and released the door",
                [st.get("MPN_StatusDoor"), st.get("MPN_StatusOwner"), st.get("MPN_StatusGen"), st["MPN_StatusLive"]], [None, None, 1, "MPN_StatusB"])
    bad += line("   the rows reach the list in the order of the sources", [c for c in calls if c.startswith("add ")], order)
    bad += line("   the list as it stands: name, state, code (3 of the 6 available are drawn: the owner sees at most 3)", picture(st), pic)
    bad += line("   what the owner sees: shown / total / the prompt menu", shown(st), seen)
    bad += line("   flags of the kinds, why no rule, the sample, the diagnostics line",
                [st["MPN_CanScene"], st["MPN_CanErrand"], st["MPN_CanTrick"], st["MPN_WhyNoDeal"], st["MPN_SampleAll"], owner_sees(traces)],
                [1, 1, 1, "", ["scene|A night on display", "rule|Gag", "rule|Naked in town"], [trace]])
    st, sim, m, calls, traces = world(open=True, menu=True)
    at, m["light"] = len(calls), True
    got = sim.call("PublishSnapshot", m)
    bad += line("the panel is open: the first light build asks the catalogs once - and keeps them", [got, [c for c in calls[at:] if c in cats], m["catValid"]],
                [True, cats, True])
    at = len(calls)
    got = sim.call("PublishSnapshot", m)
    bad += line("the next light build: the catalogs are NOT asked, the rows still reach the list, the lists are the same",
                [got, [c for c in calls[at:] if c in cats], [c for c in calls[at:] if c.startswith("add ")], m["catValid"], picture(st)],
                [True, [], order, True, pic])
    bad += line("   what the owner sees", shown(st), seen)
    st, sim, m, calls, traces = world(open=True, menu=True, store={"MPN_StatusDoor": [1], "MPN_StatusBusyAt": -5.0})
    m["light"] = True
    bad += line("another build is still running (it holds the door): nothing is built, the answer is False",
                [sim.call("PublishSnapshot", m), calls, st.get("MPN_StatusGen", 0), st.get("MPN_StatusOwner")], [False, [], 0, None])
    st, sim, m, calls, traces = world(open=True, menu=True)
    first_scene_catalog = sim.stubs["MPN_State.MPEventCatalog"]
    def scenes_with_the_door_stolen():
        # the panel would not wait: the bridge broke this build's door while the build asked a catalog, and built itself
        st["MPN_StatusDoor"] = []
        calls.append("the door is taken from this build")
        return first_scene_catalog()
    sim.stubs["MPN_State.MPEventCatalog"] = scenes_with_the_door_stolen
    m["light"] = True
    got = sim.call("PublishSnapshot", m)
    bad += line("the door was taken from the build while it ran: it answers False, publishes no list, no menus, no kind flags, no counts",
                [got, st["MPN_StatusLive"], st.get("MPN_StatusGen", 0), st.get("MPN_DealMenu"), st.get("MPN_CanScene"), owner_sees(traces), "the door is taken from this build" in calls],
                [False, "MPN_Status", 0, None, None, [], True])
    st, sim, m, calls, traces = world(open=True, menu=True)
    first_avail = sim.stubs.get("MPN_Blocks.AvailKeysOf")
    def avail_with_the_door_stolen(f, kinds=""):
        # the same later in the build - after the kind flags were written: the sample and the menus are not written
        st["MPN_StatusDoor"] = []
        calls.append("the door is taken from this build")
        return Sim(blocks, sim.stubs, "MPN_Blocks", {"MPN_Blocks": blocks}).call("AvailKeysOf", {"f": f, "kinds": kinds})
    sim.stubs["MPN_Blocks.AvailKeysOf"] = avail_with_the_door_stolen
    m["light"] = True
    got = sim.call("PublishSnapshot", m)
    bad += line("the door was taken after the kind flags, while the sample was drawn: it answers False, publishes no list, no menus, no counts (the flags of the build that holds the door come later)",
                [got, st["MPN_StatusLive"], st.get("MPN_StatusGen", 0), st.get("MPN_DealMenu"), owner_sees(traces), "the door is taken from this build" in calls],
                [False, "MPN_Status", 0, None, [], True])
    bridge_calls = calls_in(funcs, "PublishSnapshot")
    commit_calls = [a for op, a in funcs["PublishSnapshot"] if op == "callstatic" and val(a[1])[1] == "Commit"]
    order = ["MPN_Blocks.BuildId", "MPN_Blocks.Mine", "MPN_Blocks.Finish", "MPN_Blocks.Commit"]
    in_order = all(c in bridge_calls for c in order) and sorted(order, key=bridge_calls.index) == order
    argc = int(val(commit_calls[0][3])[1]) if commit_calls else 0
    bad += line("the build reads its number right after Begin, asks three times whether the door is still its own (before the kind flags, before the sample, before Finish) and commits with it",
                [in_order, bridge_calls.count("MPN_Blocks.Mine"), argc, [val(x)[1] for x in commit_calls[0][4:6]] if argc == 2 else []], [True, 3, 2, ["sk", "mine"]])

    if "SampleHolds" in funcs and any("MPN_TriggerPin" in a for op, args in blocks["Finish"] for a in args):
        print("=== 0.37.2: a pinned event in the list build - it stays in the owner's lists while the sample holds and leaves with the sample ===")
        st0, sim0, m0, c0, t0 = world()
        m0["light"] = False
        sim0.call("PublishSnapshot", m0)
        prev = list(st0.get("MPN_SampleAll", []))
        bad += line("   the sample of this world (three seats): what the next cases start from", [len(prev), "errand|Fetch" in prev], [3, False])
        st, sim, m, calls, traces = world(store={"MPN_TriggerPin": "errand|Fetch", "MPN_SampleAll": list(prev)})
        m["light"] = False
        got = sim.call("PublishSnapshot", m)
        bad += line("the pinned errand is in the owner's lists beyond the three seats; the sample is untouched; the pin is kept (the sample holds)",
                    [got, [r for r in picture(st) if r[0] in ("Walkies", "Fetch")], shown(st)[2], st.get("MPN_TriggerPin"), st.get("MPN_SampleAll")],
                    [True, [["Walkies", "hidden", ""], ["Fetch", "scope", ""]], [1, 1, "Fetch - line"], "errand|Fetch", prev])
        bad += line("   what the owner is told he sees", owner_sees(traces)[-1][:46], "rules 2/2, scenes 1/2, errands 1/1, tricks 0/1")
        m["light"] = True
        got = sim.call("PublishSnapshot", m)
        bad += line("   the next (light) build keeps it there", [got, [r for r in picture(st) if r[0] == "Fetch"], st.get("MPN_TriggerPin")], [True, [["Fetch", "scope", ""]], "errand|Fetch"])
        st["MPN_OfferCount"] = 2
        got = sim.call("PublishSnapshot", m)
        bad += line("   the player changed the number of seats - the sample is drawn anew and the pin goes with it",
                    [got, [r for r in picture(st) if r[0] in ("Walkies", "Fetch")], "MPN_TriggerPin" in st, shown(st)[2][:2]],
                    [True, [["Walkies", "hidden", ""], ["Fetch", "hidden", ""]], False, [0, 1]])
        st, sim, m, calls, traces = world(store={"MPN_TriggerPin": "scene|Meeting with the Jarl", "MPN_SampleAll": list(prev)})
        m["light"] = False
        got = sim.call("PublishSnapshot", m)
        bad += line("a pin whose event is blocked: dropped by the build, the lists as without it",
                    [got, "MPN_TriggerPin" in st, [r for r in picture(st) if r[0] == "Meeting with the Jarl"], shown(st)[1]], [True, False, [["Meeting with the Jarl", "blocked", "laws"]], [1, 2, "A night on display - line"]])
        st, sim, m, calls, traces = world(store={"MPN_TriggerPin": "errand|Fetch", "MPN_SampleAll": list(prev), "MPN_Resample": 1})
        m["light"] = False
        got = sim.call("PublishSnapshot", m)
        bad += line("«Redraw the sample» asked by the player: the pin goes with the old sample",
                    [got, "MPN_TriggerPin" in st, [r for r in picture(st) if r[0] == "Fetch"]], [True, False, [["Fetch", "hidden", ""]]])
    else:
        print("=== 0.37.2: a pinned event in the list build: MISSING in this build   FAIL")
        bad += 1

    print("=== 0.38.0: the switch of the court visit (MPN_CourtAlways) over the real MPN_Blocks - is the court row outside the sample ===")

    def court_world(store=None, last=False):
        """the world with the laws on and court business here, as the bridge asks the hold's court (ppc_customEvent09): the pet stands
        in a hold capital, nothing is due there, the pet is not registered. store - what the player's store holds; last - the lottery
        always takes the last of the rest (Utility.RandomInt answers its upper bound), so the court row - the last of the pool - is drawn"""
        st, sim, m, calls, traces = world(store=store or {})
        sim.stubs.update({"self.JarlSlot": lambda self_: "J9", "self.HoldHere": lambda self_: 0, "self.CrownPending": lambda self_, ch: False,
                          "self.IsRegistered": lambda self_, ch: False, "self.HoldName": lambda self_, ch: "Whiterun", "MPN_State.LawsOn": lambda: True})
        if last:
            sim.stubs["Utility.RandomInt"] = lambda a, b: b
        inner = sim.stubs["MPN_Blocks.AddKind"]
        def add_kind(kind, rows, sampled=True, key="", source="", old_kind="", old_name=""):
            calls.append("sampled %s" % sampled)      # what the bridge asked of this source: False = outside the sample
            return inner(kind, rows, sampled, key, source, old_kind, old_name)
        sim.stubs["MPN_Blocks.AddKind"] = add_kind
        return st, sim, m, calls, traces

    def asked(calls):
        """for each source in turn: is it outside the sample?"""
        return [c == "sampled False" for c in calls if c.startswith("sampled ")]

    def court_row(st):
        return [r for r in picture(st) if r[0] == "Meeting with the Jarl"]

    def names(st, k):
        """the events of the prompt menu of a kind, by name"""
        return [l.split(" - ")[0] for l in shown(st)[k][2].split(NL)] if shown(st)[k][2] else []

    six = [False] * 6
    st, sim, m, calls, traces = court_world()
    m["light"] = False
    got = sim.call("PublishSnapshot", m)
    bad += line("no key - the switch is on, as the lists behaved before it: the court row alone is outside the sample",
                [got, asked(calls), court_row(st)], [True, six + [True], [["Meeting with the Jarl", "scope", ""]]])
    bad += line("   it stands in the owner's scenes and takes one of the three seats: only two are drawn, the court row is not among them",
                [shown(st)[0][:2], shown(st)[1][:2], names(st, 0), names(st, 1), st["MPN_SampleAll"], owner_sees(traces)[-1][:46]],
                [[1, 2], [2, 3], ["Gag"], ["A night on display", "Meeting with the Jarl"], ["scene|A night on display", "rule|Gag"],
                 "rules 1/2, scenes 2/3, errands 0/1, tricks 0/1"])
    st, sim, m, calls, traces = court_world(store={"MPN_CourtAlways": 0})
    m["light"] = False
    got = sim.call("PublishSnapshot", m)
    bad += line("the switch off: the court row goes into the lottery like any other scene - no source is outside the sample",
                [got, asked(calls), court_row(st), st["MPN_SampleAll"]],
                [True, six + [False], [["Meeting with the Jarl", "hidden", ""]], ["scene|A night on display", "rule|Gag", "rule|Naked in town"]])
    bad += line("   not drawn this time: it is not in the owner's lists; the three seats are the lottery's",
                [shown(st)[0][:2], shown(st)[1][:2], names(st, 1), owner_sees(traces)[-1][:46]],
                [[2, 2], [1, 3], ["A night on display"], "rules 2/2, scenes 1/3, errands 0/1, tricks 0/1"])
    st, sim, m, calls, traces = court_world(store={"MPN_CourtAlways": 0}, last=True)
    m["light"] = False
    got = sim.call("PublishSnapshot", m)
    bad += line("the switch off, drawn by the lottery: the court row is in the owner's scenes as one of the three seats, and in the sample",
                [got, asked(calls), court_row(st), st["MPN_SampleAll"], shown(st)[1][:2], names(st, 1), owner_sees(traces)[-1][:46]],
                [True, six + [False], [["Meeting with the Jarl", "scope", ""]], ["scene|Meeting with the Jarl", "scene|A night on display", "rule|Gag"],
                 [2, 3], ["A night on display", "Meeting with the Jarl"], "rules 1/2, scenes 2/3, errands 0/1, tricks 0/1"])

    if "ServePanel" not in funcs:
        print("=== MPN_Bridge, the lists at once without timers (0.36.2): MISSING in this build   FAIL")
        return bad + 1
    print("=== the tick (0.36.2): the open panel's request is served in the tick itself; a build that ran when the panel opened is followed by the service ===")
    for label, kw, want in (
        ("open and paused, nothing asked: no build", {"is_open": True, "menu": True}, [None, [], "wake 10.0", False]),
        ("open, the panel asks: served by ServePanel here, the mark of an order is lifted", {"is_open": True, "menu": True, "wants": True, "served": True, "stale": True},
         [None, ["serve"], "wake 10.0", False]),
        ("open, the panel asks; another build is running: the mark stays, again in a second", {"is_open": True, "menu": True, "wants": True, "served": False, "stale": True},
         [None, ["serve"], "wake 1.0", True]),
        ("closed: the world runs - a full build", {"built": True}, ["False", [], "wake 10.0", False]),
        ("open without a pause, nothing asked: the world runs - a full build", {"is_open": True, "built": True}, ["False", [], "wake 10.0", False]),
        ("open, a trigger waits for the world: the short tick, no build", {"is_open": True, "menu": True, "pending": True}, [None, [], "wake 1.0", False]),
        ("open and paused, an order of the owner came and the panel's counter did not move: a light build, nothing to serve",
         {"is_open": True, "menu": True, "stale": True, "built": True}, ["True", [], "wake 10.0", False]),
        ("the panel opened while a build ran, and the panel asks meanwhile: served right after that build",
         {"opens_mid_build": True, "wants": True, "served": True, "built": True}, ["False", ["serve"], "wake 10.0", False]),
    ):
        calls = []
        state = {"open": kw.get("is_open", False), "wants": kw.get("wants", False)}

        def build(self_, light=False):
            calls.append("build light=%s" % light)
            if kw.get("opens_mid_build"):
                state["open"] = True
            return kw.get("built", False)

        def serve(self_):
            calls.append("serve")
            if kw.get("served"):
                state["wants"] = False
            return kw.get("served", False)
        stubs = {"self.IsOpen": lambda self_: state["open"], "self.WantsList": lambda self_: state["wants"],
                 "Utility.IsInMenuMode": lambda: kw.get("menu", False),
                 "self.PublishSnapshot": build, "self.ServePanel": serve,
                 "self.RegisterForSingleUpdate": lambda self_, t: calls.append("wake %s" % t),
                 "self.DeliverTrigger": lambda self_, early: calls.append("trigger %s" % early)}
        for idle in ("DeliverStartWord", "DeliverEndWord", "OwnerSync", "MPN_MarkGuards", "MPN_StuckEventWatch", "CheckRuleViolations", "CheckOwnerInitiative"):
            stubs["self." + idle] = lambda self_, *a: None
        for idle in ("SN_Rules.Tick", "MPN_Blocks.RulesOffWatch"):
            stubs[idle] = lambda *a: None
        # 0.37.0: the last registration of the tick goes through the bridge's own NextTick - it runs for real (the wake of a violation: violWake);
        # it is a method, and what it writes to the member comes back to the tick's frame
        stubs["Utility.GetCurrentRealTime"] = lambda: 100.0          # NextTick asks the clock
        def tick(wake):
            env = {"aiActive": True, "ownerNext": None, "ownerEndPending": False, "collarPending": False, "triggerPending": kw.get("pending", False),
                   "listsDirty": kw.get("stale", False), "nudgePending": False, "snapParts": "", "violWake": wake, "triggerPinned": False, "::PlayerRef_var": "PL", "Self": "QUEST"}
            Sim(funcs, with_defaults(funcs, "OnUpdate", stubs, real=("MPN_Blocks", "MPN_Bridge")), members=("violWake",)).call("OnUpdate", env)
            return env
        m = tick(0.0)
        builds = [c[12:] for c in calls if c.startswith("build")]
        bad += line(label, [builds[0] if builds else None, [c for c in calls if c == "serve"], [c for c in calls if c.startswith("wake")][-1], m["listsDirty"]], want)
    if "NextTick" in funcs:      # 0.37.0: a violation waits for its mark - the tick wakes when the five seconds are over, not in ten seconds
        for label, wake, want in (("a violation was just seen: the tick wakes when its five seconds are over", 105.0, "wake 5.0"),
                                  ("the five seconds are nearly over: the shortest wake", 101.5, "wake 1.5")):
            calls = []
            m = tick(wake)
            bad += line("the tick, " + label, [calls[-1], m["violWake"]], [want, 0.0])
    else:
        print("=== the tick's wake of a violation (0.37.0): MISSING in this build   FAIL")
        bad += 1

    print("=== ListsTouched / ListsStale / CatalogsStale (0.36.2): an order of the owner is served at once while the panel is open; the tick is woken while it is closed ===")
    for label, is_open, want in (("the panel is open: asked and served here, no wake", True, [True, False, ["ask", "serve"]]),
                                 ("the panel is closed: the tick wakes in half a second", False, [True, False, ["wake 0.5"]])):
        calls = []
        stubs = with_defaults(funcs, "ListsTouched", {"self.IsOpen": lambda self_: is_open, "self.RegisterForSingleUpdate": lambda self_, t: calls.append("wake %s" % t),
                                                      "self.PanelAsk": lambda self_: calls.append("ask"), "self.ServePanel": lambda self_: calls.append("serve")})
        m = run_members(funcs, stubs, "ListsTouched", {"listsDirty": False, "catValid": True, "Self": "QUEST"})
        bad += line("ListsTouched, " + label, [m["listsDirty"], m["catValid"], calls], want)
    m = run_members(funcs, {}, "ListsStale", {"listsDirty": False, "catValid": True})
    bad += line("ListsStale: the flags only, no wake", [m["listsDirty"], m["catValid"]], [True, False])
    m = run_members(funcs, {}, "CatalogsStale", {"listsDirty": False, "catValid": True})
    bad += line("CatalogsStale: the catalogs only", [m["listsDirty"], m["catValid"]], [False, False])
    calls = []
    Sim(funcs, {"self.RegisterForSingleUpdate": lambda self_, t: calls.append("wake %s" % t)}).call("MPN_Wake", {"delay": 1.0, "Self": "QUEST"})
    bad += line("MPN_Wake: the bridge sets its own tick (what MPN_UI calls once the panel is closed)", calls, ["wake 1.0"])

    print("=== ServePanel (0.36.2): (asked?, built?, an ask that came during the build, the busy mark of a living or a dead build) -> the answer, the builds, what the panel gets ===")
    for label, kw, want in (
        ("nothing is asked: no build, False", {"wants": False}, [False, [], [], [], True]),
        ("asked, built: one light build, the panel gets it, the mark of an order is lifted", {}, [True, [True], [1], [], False]),
        ("an ask came during the build (the player clicked meanwhile): one more build, the newer ask is what the panel gets", {"during": [1]}, [True, [True, True], [2], [], False]),
        ("not built, another build runs: False, nothing given, the mark stays - that build will serve", {"built": [False], "age": 3.0}, [False, [True], [], [], True]),
        ("not built, the busy mark is half a minute old (that build died): the mark is dropped, built here", {"built": [False, True], "age": 40.0}, [True, [True, True], [1], [""], False]),
        ("not built, the source is not ready: False, the mark stays for the tick", {"built": [False]}, [False, [True], [], [], True]),
        ("asks keep coming: four builds in a row, then the newest ask is marked served", {"during": [1, 1, 1, 1, 1, 1]}, [True, [True] * 4, [5], [], False]),
        ("the panel is closed meanwhile: nothing", {"open": False}, [False, [], [], [], True]),
    ):
        state, builds, served, committed = {"ask": 1}, [], [], []

        def build(self_, light=False):
            builds.append(light)
            results = kw.get("built", [True])
            if results[min(len(builds) - 1, len(results) - 1)]:
                state["ask"] += ((kw.get("during") or []) + [0] * 8)[min(len(builds) - 1, 7)]
            return results[min(len(builds) - 1, len(results) - 1)]
        stubs = {"self.IsOpen": lambda self_: kw.get("open", True), "self.WantsList": lambda self_: kw.get("wants", True),
                 "self.ListAsk": lambda self_: state["ask"], "self.PublishSnapshot": build,
                 "MPN_Blocks.BusyAge": lambda: kw.get("age", -1.0), "MPN_Blocks.Commit": lambda work, id=0: committed.append(work),
                 "self.ListsServed": lambda self_, ask: served.append(ask)}
        env = {"listsDirty": True, "Self": "QUEST"}
        got = Sim(funcs, with_defaults(funcs, "ServePanel", stubs)).call("ServePanel", env)
        bad += line(label, [got, builds, served, committed, env["listsDirty"]], want)
    loaded = calls_in(funcs, "OnGameLoaded")
    bad += line("a load resets the catalogs with EMPTY arrays, never with None (the engine wrote an error on None)",
                ["Utility.CreateStringArray" in loaded,
                 not any(op == "assign" and val(a[0])[1] in ("catRuleCore", "catRuleMP", "catSceneMP", "catErrandMP", "catTrickMP") and "none" in str(val(a[1])).lower()
                         for op, a in funcs["OnGameLoaded"])], [True, True])
    return bad

def ui_now(path):
    """MPN_UI (0.36.0; 0.36.2 without timers): the panel counts its requests (PanelAsk / PanelOpened, WantsList, ListAsk) and gets the
    lists built for them (ListsServed). A change clicked here is rebuilt by the mod INSIDE the command (ServePanel) - the mod's timers
    do not run under the panel's pause; a typed number is asked for by the page itself ("rebuild"), two seconds after the last digit.
    The push goes in batches by count and by characters, with the plugin's settings only when they changed, and falls back to the
    small batches when the page asks."""
    funcs = load(path)
    if "ListsServed" not in funcs or "PanelAsk" not in funcs or "Sig" not in funcs or "SigChunks" not in funcs or "SigSame" not in funcs:
        print("=== MPN_UI, the lists at once (0.36.0; 0.36.4: the signature in short pieces): MISSING in this build   FAIL")
        return 1
    bad = 0
    SEP2 = chr(2)
    print("=== IsOpen / WantsList / ListAsk (0.36.2: the requests are counted) ===")
    bad += line("IsOpen", [Sim(funcs, {}).call("IsOpen", {"uiOpen": x}) for x in (True, False)], [True, False])
    for ask, done in ((0, 0), (1, 0), (3, 3), (5, 3)):
        bad += line("WantsList: asked %d, the last build served %d" % (ask, done), Sim(funcs, {}).call("WantsList", {"uiAsk": ask, "uiDone": done}), ask != done)
    bad += line("ListAsk: the number of the last request", Sim(funcs, {}).call("ListAsk", {"uiAsk": 7}), 7)
    for name, was_open, want in (("PanelAsk", True, (5, False)), ("PanelOpened", False, (5, True))):
        m = run_members(funcs, {}, name, {"uiAsk": 4, "uiFromOpen": was_open})
        bad += line("%s: the counter grows; the request is remembered as %s" % (name, "the opening" if want[1] else "a change"), (m["uiAsk"], m["uiFromOpen"]), want)

    print("=== ListsServed: (what the request was, open?) -> the request is marked served, what goes to the page ===")
    for label, from_open, is_open, want in (
        ("after a change: the new lists always go", False, True, ["push", 3]),
        ("after the opening: only if the data changed", True, True, ["push if changed", 3]),
        ("the panel is closed meanwhile: nothing goes, the request is served all the same", False, False, ["", 3]),
    ):
        calls = []
        stubs = {"self.PushState": lambda self_: calls.append("push"), "self.PushIfChanged": lambda self_: calls.append("push if changed")}
        m = run_members(funcs, stubs, "ListsServed", {"uiFromOpen": from_open, "uiOpen": is_open, "uiDone": 2}, {"ask": 3})
        bad += line(label, [calls[0] if calls else "", m["uiDone"]], want)

    print("=== RowsPerCall / CallBudget: a large batch, and the small one the page can ask for ===")
    bad += line("large / small", [[Sim(funcs, {}).call("RowsPerCall", {"uiSmall": s}), Sim(funcs, {}).call("CallBudget", {"uiSmall": s})] for s in (False, True)], [[15, 4000], [6, 1000000]])

    def push(rows, sets=(), small=False, sets_dirty=True, sig="SIG"):
        calls = []
        stubs = dict(memory({"W": list(rows)}))
        stubs.update(strings())
        stubs.update(arrays())
        stubs.update({"MPN_Blocks.LiveKey": lambda: "W", "MPN_State.MPSettingsCatalog": lambda: list(sets),
                      "Magelight.Call": lambda view, fn, arg="": calls.append((fn, arg)),
                      "self.CoreRecord": lambda self_, sep: "CORE", "self.SeenRecord": lambda self_, a, b: "SEEN", "self.OnPetRecord": lambda self_, a, b: "PET",
                      "self.NearRecord": lambda self_, a, b: "NEAR", "self.CollarNames": lambda self_, sep2: "COLLAR",
                      "self.Sig": lambda self_, sep2: sig if sig is not None else "CORE|SEEN|PET|NEAR|COLLAR|" + "|".join(rows),   # the push up to 0.36.5 read the lists again at its end
                      "self.EventRecord": lambda self_, r, sep: r, "self.Tenths": lambda self_, s: "0.0"})
        if sig is not None:
            stubs["self.SigOf"] = lambda *a: sig      # 0.36.6: the push signs what it sent through SigOf; sig None - no stand-in, the real SigOf runs
        m = {"uiView": 7, "uiSmall": small, "setsDirty": sets_dirty, "pushHost": 0.0, "pushCalls": 0, "sigParts": [], "sentRows": 0, "pushParts": ""}
        m = run_members(funcs, with_defaults(funcs, "PushOnce", stubs), "PushOnce", m)
        batches = lambda fn: [arg.count(SEP2) + 1 for name, arg in calls if name == fn]
        return [calls[0][1], batches("mpnSet"), batches("mpnRows"), max(len(arg) for name, arg in calls if name == "mpnRows"),
                str([arg for name, arg in calls if name == "mpnEnd"][0]), m["sentRows"], m["sigParts"], m["setsDirty"]]
    long = 13 * ["x" * 300] + ["z" * 5000] + 13 * ["x" * 300]
    print("=== PushOnce: (the settings changed?, the batches, the records) -> what the page is called with ===")
    bad += line("52 records, the settings go with them: flags, batches of settings, of records, the longest call, the end, the members (the signature kept as short pieces)",
                push(["x" * 300] * 52, sets=["s" * 100] * 20), ["", [15, 5], [13, 13, 13, 13], 3912, "52", 52, ["SIG"], False])
    signed = push(["x" * 300] * 52, sets_dirty=False, sig=None)
    bad += line("0.36.6: what is kept as the signature is the text of the records that went to the page (the real SigOf)",
                "".join(signed[6]), "CORE|SEEN|PET|NEAR|COLLAR|" + "|".join(["x" * 300] * 52))
    bad += line("the settings did not change: the page keeps theirs (flag 's'), no call with settings",
                push(["x" * 300] * 52, sets=["s" * 100] * 20, sets_dirty=False), ["s", [], [13, 13, 13, 13], 3912, "52", 52, ["SIG"], False])
    bad += line("small batches (flag 'm'): six records a call, as before 0.36.0",
                push(["x" * 300] * 52, sets_dirty=False, small=True), ["sm", [], [6] * 8 + [4], 1805, "52", 52, ["SIG"], False])
    bad += line("a record longer than the budget goes alone, whole", push(long, sets_dirty=False)[2], [13, 1, 13])
    bad += line("a small batch has no budget: still by six, a long record among them", push(long, sets_dirty=False, small=True)[2], [6, 6, 6, 6, 3])

    print("=== 0.36.4: the signature of the push is kept in short pieces - a string of the save must stay under the engine's 4096 ===")
    def chunks(s):
        return Sim(funcs, dict(strings(), **arrays())).call("SigChunks", {"s": s})

    text = "ab" * 7000
    for n in (0, 1, 399, 400, 401, 800, 11969, 11985):
        c = chunks(text[:n])
        bad += line("a signature of %5d signs -> pieces %2d, the longest %3d, joined back the same" % (n, len(c), max([len(x) for x in c] or [0])),
                    ["".join(c) == text[:n], all(0 < len(x) <= 400 for x in c)], [True, True])

    class Arr(list):
        """An array that exists: in the game even an empty array is an object (only None is 'not there'); a plain [] reads as None here."""
        __bool__ = lambda self: True

    def same(s, kept):
        return Sim(funcs, dict(strings(), **arrays())).call("SigSame", {"s": s, "sigParts": kept})

    big = "q" * 11969
    for label, s, kept, want in (
        ("the same data as went last time", big, chunks(big), True),
        ("one sign different at the end", big + "!", chunks(big), False),
        ("one sign different in the middle", big[:5000] + "!" + big[5001:], chunks(big), False),
        ("no array at all (before the first load)", big, None, False),
        ("nothing sent and nothing kept (an empty array)", "", Arr([]), True),
        ("nothing sent, something kept", "", chunks(big), False),
    ):
        bad += line("SigSame: " + label, same(s, kept), want)
    kept = push(["x" * 300] * 52, sig=big)[6]
    bad += line("PushOnce with the signature of the broken save (11969 signs): what is kept -> 30 pieces, the longest 400, the whole text kept",
                [len(kept), max(len(x) for x in kept), "".join(kept) == big], [30, 400, True])

    print("=== 0.36.6: the push reads the live list as ONE copy, taken before the first call of the page, and signs exactly what it sent ===")
    # A build that ends while a push is running takes at once the buffer that has just stopped being live (MPN_Blocks.Begin) and
    # clears it. The push of 0.36.0-0.36.5 read its rows between its calls of the page - for seconds - and so read that buffer
    # while a new list was being written into it: the page got 29 and 17 rows of 52 (his logs of 20.12, 23:15 and 23:45), and
    # the signature taken at the end came from the NEW list - the page could stay short until something else changed.
    old = ["r%d" % i for i in range(52)]
    new = ["R%d" % i for i in range(52)]
    text_of = lambda rows: "CORE|SEEN|PET|NEAR|COLLAR|" + "|".join(rows)      # what the real SigOf makes of these records and rows

    def under_build(flip_at_call=0, flip_at_read=None):
        """W is live. On the page's call number flip_at_call a build commits X as the live list and begins a new one on W
        (Begin: W is cleared - here it holds the new build's first 29 rows at once). flip_at_read: the same at the read
        number n of a row - the build ends DURING the copy. -> the rows the page was called with, sentRows, the kept signature."""
        st = {"W": list(old), "X": list(new), "MPN_StatusLive": "W"}
        calls, reads, page = [], [0], [0]

        def flip():
            st["MPN_StatusLive"] = "X"
            st["W"] = new[:29]

        def call(view, fn, arg=""):
            page[0] += 1
            if page[0] == flip_at_call:
                flip()
            calls.append((fn, arg))

        def get(who, key, i):
            reads[0] += 1
            if flip_at_read is not None and reads[0] == flip_at_read:
                flip()
            return st[key][i] if i < len(st[key]) else ""

        stubs = dict(memory(st))
        stubs.update(strings())
        stubs.update(arrays())
        stubs.update({"StorageUtil.StringListGet": get, "MPN_Blocks.LiveKey": lambda: st["MPN_StatusLive"],
                      "MPN_State.MPSettingsCatalog": lambda: [], "Magelight.Call": call,
                      "self.CoreRecord": lambda self_, sep: "CORE", "self.SeenRecord": lambda self_, a, b: "SEEN", "self.OnPetRecord": lambda self_, a, b: "PET",
                      "self.NearRecord": lambda self_, a, b: "NEAR", "self.CollarNames": lambda self_, sep2: "COLLAR",
                      "self.Sig": lambda self_, sep2: text_of(new),      # the push of 0.36.5: the signature read from the lists at its end
                      "self.EventRecord": lambda self_, r, sep: r, "self.Tenths": lambda self_, s: "0.0"})   # SigOf has no stand-in: the real one runs
        m = {"uiView": 7, "uiSmall": False, "setsDirty": False, "pushHost": 0.0, "pushCalls": 0, "sigParts": [], "sentRows": 0, "pushParts": ""}
        m = run_members(funcs, with_defaults(funcs, "PushOnce", stubs), "PushOnce", m)
        return [r for name, arg in calls if name == "mpnRows" for r in (arg.split(SEP2) if arg else [])], m["sentRows"], "".join(m["sigParts"])

    def sig_now(rows):
        """Sig() over the live lists as they are now."""
        stubs = dict(memory({"W": list(rows)}))
        stubs.update(strings())
        stubs.update(arrays())
        stubs.update({"MPN_Blocks.LiveKey": lambda: "W", "self.LiveRows": lambda self_: list(rows),
                      "self.CoreRecord": lambda self_, sep: "CORE", "self.SeenRecord": lambda self_, a, b: "SEEN", "self.OnPetRecord": lambda self_, a, b: "PET",
                      "self.NearRecord": lambda self_, a, b: "NEAR", "self.CollarNames": lambda self_, sep2: "COLLAR"})
        return Sim(funcs, stubs).call("Sig", {"sep2": SEP2})

    plain = under_build()
    during = under_build(flip_at_call=2)
    in_copy = under_build(flip_at_read=6)
    bad += line("no build: the page gets the live list whole; the kept signature is built from the same rows",
                [plain[0] == old, plain[1], plain[2] == text_of(old), sig_now(old) == plain[2]], [True, 52, True, True])
    bad += line("a build commits on the 2nd call of the page and takes the old buffer: the page still gets the list that was live at the start, whole",
                [during[0] == old, during[1], during[2] == text_of(old)], [True, 52, True])
    bad += line("the build ends DURING the copy (at the 6th row read): the copy is taken anew from the new live list - whole",
                [in_copy[0] == new, in_copy[1], in_copy[2] == text_of(new)], [True, 52, True])
    bad += line("so the page converges: after that build the live lists sign differently from what the page holds - PushIfChanged sends them",
                [during[2] != sig_now(new), in_copy[2] == sig_now(new)], [True, True])
    seq = calls_in(funcs, "PushOnce")

    def first(name):
        return next((i for i, c in enumerate(seq) if c == name), -1)
    bad += line("in the compiled push the copy (LiveRows) stands before the first call of the page and before the records are built",
                [first("self.LiveRows") >= 0, 0 <= first("self.LiveRows") < first("self.Host"), 0 <= first("self.LiveRows") < first("self.CoreRecord")],
                [True, True, True])
    bad += line("...the push itself no longer reads the store's list, and signs through SigOf - not through Sig (a second reading)",
                ["self.SigOf" in seq, "self.Sig" not in seq, "StorageUtil.StringListGet" not in seq, "StorageUtil.StringListCount" not in seq],
                [True, True, True, True])
    bad += line("...and the comparison (Sig) builds its text by the same SigOf", calls_in(funcs, "Sig").count("self.SigOf") == 1 and "StorageUtil.StringListGet" not in calls_in(funcs, "Sig"), True)

    def command(payload, ai=True, **members):
        calls = []
        p = json.loads(payload)
        stubs = {"SkyrimNetApi.GetJsonString": lambda s, k, d="": p.get(k, d), "SkyrimNetApi.GetJsonBool": lambda s, k, d=True: p.get(k, d),
                 "SkyrimNetApi.GetJsonFloat": lambda s, k, d=0.0: float(p.get(k, d)), "SkyrimNetApi.GetJsonInt": lambda s, k, d=0: int(p.get(k, d)),
                 "self.PushState": lambda self_: calls.append("push"), "self.PushSetRows": lambda self_, rows: calls.append("settings rows %d" % len(rows)),
                 "self.RegisterForSingleUpdate": lambda self_, t: calls.append("wake %s" % t), "self.ClosePanel": lambda self_: calls.append("close"),
                 "self.ApplySetting": lambda self_, k, v: calls.append("setting %s" % k), "self.ClampInt": lambda self_, v, lo, hi: max(lo, min(hi, v)),
                 "MPN_Blocks.SetOff": lambda k, n, on: calls.append("off %s" % on), "MPN_Blocks.SetCdDays": lambda k, n, d: calls.append("cd %s" % d),
                 "MPN_Blocks.ClearFailed": lambda: 1, "MPN_Blocks.ReenableFailed": lambda n: True, "MPN_Blocks.StatusHas": lambda k, n: True,
                 "SN_Rules.SetHours": lambda n, h: calls.append("hours %s" % h), "SN_Rules.MinHours": lambda: 1, "SN_Rules.MaxHours": lambda: 48,
                 "MPN_State.SetMPSetting": lambda sid, v: [], "MPN_State.IsOn": lambda: ai, "MPN_State.Owner": lambda: None,
                 "self.ActivateAIMode": lambda self_, reassert: calls.append("activate %s" % reassert),      # 0.38.0: «Fix other MP settings»
                 "self.SetAI": lambda self_, on: calls.append("ai %s" % on), "self.SetSuspend": lambda self_, on, quiet: calls.append("suspend %s" % on),
                 "self.SetLawsOn": lambda self_, on: calls.append("laws %s" % on), "self.MPN_CollarChoose": lambda self_, idx: True,
                 "self.MPN_MarkResample": lambda self_: calls.append("resample"), "self.CatalogsStale": lambda self_: calls.append("catalogs stale"),
                 "self.PanelAsk": lambda self_: m.__setitem__("uiAsk", m["uiAsk"] + 1), "self.ServePanel": lambda self_: calls.append("serve") or True,
                 "Debug.Trace": lambda *a: None}
        m = {"uiView": 7, "uiOpen": True, "uiAsk": 0, "uiDone": 0, "uiFromOpen": False, "setsDirty": False, "uiSmall": False, "nearIdx": None, "nearScan": None, "Self": "QUEST"}
        m.update(members)
        m.update({"asEventName": "Magelight_JS_mpnCmd", "asPayload": payload, "afView": 7.0, "akSender": None})
        Sim(funcs, with_defaults(funcs, "OnMlCmd", stubs)).call("OnMlCmd", m)
        return calls, m
    print("=== OnMlCmd (0.36.2): the command -> what it does; the lists are rebuilt INSIDE the command (ServePanel, no timer); the members it leaves ===")
    for label, payload, want in (
        ("a switch of an event: rebuilt here (ServePanel) - no timer, no push of the old state", '{"cmd":"off","kind":"rule","name":"Gag","on":false}',
         [["off False", "serve"], 1, False, False]),
        ("a typed cooldown: nothing goes into the typing; the page will ask (rebuild)", '{"cmd":"cd","kind":"rule","name":"Gag","value":3}', [["cd 3"], 1, False, False]),
        ("a typed number of the core: the catalogs stay", '{"cmd":"set","key":"MPN_OfferCount","value":5}', [["setting MPN_OfferCount"], 1, False, False]),
        ("the repeat window (0.42.0: the lists are rebuilt, but the catalogs of the sources are not asked again - the window is the core's own check)",
         '{"cmd":"set","key":"MPN_NoRepeat","value":2}', [["setting MPN_NoRepeat"], 1, False, False]),
        ("the heavy bondage switch: rebuilt here", '{"cmd":"set","key":"MPN_Rule|heavy","value":0}', [["setting MPN_Rule|heavy", "catalogs stale", "serve"], 1, False, False]),
        ("the initiative hours: no list changes, no request", '{"cmd":"set","key":"MPN_Initiative","value":2}', [["setting MPN_Initiative"], 0, False, False]),
        ("0.39.2: the owner's pause before a punishment (set MPN_ViolRepeat): like the initiative - no list changes, no request",
         '{"cmd":"set","key":"MPN_ViolRepeat","value":4}', [["setting MPN_ViolRepeat"], 0, False, False]),
        ("AI mode on: rebuilt here; the settings of the plugin go with the lists", '{"cmd":"ai","on":true}', [["ai True", "catalogs stale", "serve"], 1, True, False]),
        ("the mod suspended: the same", '{"cmd":"suspend","on":true}', [["suspend True", "serve"], 1, True, False]),
        ("a setting of the plugin: typed for the mod - the page asks", '{"cmd":"mpset","id":"chanceHome","value":0}', [["catalogs stale"], 1, False, False]),
        ("the hours of a rule of the core", '{"cmd":"hours","kind":"rule","name":"Gag","value":8}', [["hours 8", "catalogs stale"], 1, False, False]),
        ("the page asks after a typed number (rebuild): rebuilt here, no push of the old state", '{"cmd":"rebuild"}', [["serve"], 1, False, False]),
        ("redraw the sample", '{"cmd":"redraw"}', [["resample", "serve"], 1, False, False]),
        ("0.38.0: the switch of the court visit (set MPN_CourtAlways): the lists are rebuilt here - the row changes its place",
         '{"cmd":"set","key":"MPN_CourtAlways","value":0}', [["setting MPN_CourtAlways", "serve"], 1, False, False]),
        ("0.41.0: the limit of device rules (set MPN_MaxDeviceRules): like the limit of rules - rebuilt here (the routing is the old one's: ApplySetting is a stand-in here)",
         '{"cmd":"set","key":"MPN_MaxDeviceRules","value":2}', [["setting MPN_MaxDeviceRules", "serve"], 1, False, False]),
        ("0.41.0: a switch of content (set MPN_Content|creature): rebuilt here - the lists change with it (the routing is the old one's)",
         '{"cmd":"set","key":"MPN_Content|creature","value":1}', [["setting MPN_Content|creature", "serve"], 1, False, False]),
        ("0.38.0: «Fix other MP settings» with AI mode on: what the MCM's button does (ActivateAIMode(True)); the catalogs are asked again, the lists and the plugin's settings go with the answer",
         '{"cmd":"fixsettings"}', [["activate True", "catalogs stale", "serve"], 1, True, False]),
        ("ask the mod again (the empty panel): the last push repeated", '{"cmd":"refresh"}', [["push"], 0, False, False]),
        ("the page lost records: small batches from now on", '{"cmd":"refresh","small":true}', [["push"], 0, False, True]),
    ):
        calls, m = command(payload)
        bad += line(label, [calls, m["uiAsk"], m["setsDirty"], m["uiSmall"]], want)
    calls, m = command('{"cmd":"fixsettings"}', ai=False)
    bad += line("0.38.0: «Fix other MP settings» with AI mode off (the page keeps its button disabled then): nothing is done, the old answer goes",
                [calls, m["uiAsk"], m["setsDirty"]], [["push"], 0, False])
    calls, m = command('{"cmd":"off","kind":"rule","name":"Gag","on":false}', uiOpen=False)
    bad += line("a change with the panel closed (the page cannot do it): the old answer, a push", [calls, m["uiAsk"]], [["off False", "push"], 1])
    for label, dirty_fresh, is_open, sets_dirty, same, want in (
        ("new data", "NEW", True, False, "OLD", ["push"]), ("the same data, the settings sent", "SAME", True, False, "SAME", []),
        ("the same data, settings to send", "SAME", True, True, "SAME", ["push"]), ("new data, the panel is closed", "NEW", False, True, "OLD", [])):
        calls = []
        stubs = dict(strings(), **arrays())
        stubs.update({"self.Sig": lambda self_, sep2, s=dirty_fresh: s, "self.PushState": lambda self_: calls.append("push")})
        Sim(funcs, stubs).call("PushIfChanged", {"uiView": 7, "uiOpen": is_open, "setsDirty": sets_dirty, "sigParts": [same]})
        bad += line("PushIfChanged: " + label, calls, want)

    def assigned(name, var):
        return any(op == "assign" and val(a[0])[1] == var for op, a in funcs[name])

    def written_true(name, var):
        return any(op == "assign" and val(a[0])[1] == var and val(a[1]) == ("boolean", "01") for op, a in funcs[name])
    bad += line("the opening: the first push, then the request of the opening and its service in the same stack - no timer (0.36.2)",
                [c for c in calls_in(funcs, "OpenPanel") if c in ("self.PushState", "self.PanelOpened", "self.ServePanel", "self.RegisterForSingleUpdate")],
                ["self.PushState", "self.PanelOpened", "self.ServePanel"])
    bad += line("...and the settings go with that first push", written_true("OpenPanel", "setsDirty"), True)
    bad += line("closing the panel: the catalogs are dropped; a request that stayed is handed to the tick, and the bridge's own wake is set - unless a build is already running",
                ["self.CatalogsStale" in calls_in(funcs, "ClosePanel"), "self.WantsList" in calls_in(funcs, "ClosePanel"), "self.ListsStale" in calls_in(funcs, "ClosePanel"),
                 "self.MPN_Wake" in calls_in(funcs, "ClosePanel"), "MPN_Blocks.BusyAge" in calls_in(funcs, "ClosePanel"), "self.RegisterForSingleUpdate" in calls_in(funcs, "ClosePanel")],
                [True, True, True, True, True, False])
    for label, age, ask, done, want in (("nothing asked: the catalogs only", -1.0, 3, 3, [3, 3, []]),
                                        ("a request stays and no build runs (the player changed something and closed at once): dropped, the lists marked, the bridge woken in a second",
                                         -1.0, 7, 3, [7, 7, ["stale", "wake 1.0"]]),
                                        ("a request stays and a build is running (the opening started it): dropped, nothing handed over - that build finishes the lists",
                                         2.0, 7, 3, [7, 7, []])):
        calls = []
        stubs = {"Magelight.ReleaseUIMode": lambda mod: None, "self.ModId": lambda self_: "ServitudeNet", "Magelight.ShowView": lambda view, show: None,
                 "self.CatalogsStale": lambda self_: calls.append("catalogs"), "self.WantsList": lambda self_: ask != done, "MPN_Blocks.BusyAge": lambda: age,
                 "self.ListsStale": lambda self_: calls.append("stale"), "self.MPN_Wake": lambda self_, d: calls.append("wake %s" % d), "Debug.Trace": lambda *a: None}
        m = run_members(funcs, with_defaults(funcs, "ClosePanel", stubs), "ClosePanel", {"uiOpen": True, "uiView": 7, "uiAsk": ask, "uiDone": done, "Self": "QUEST"})
        bad += line("ClosePanel, " + label, [m["uiAsk"], m["uiDone"], [c for c in calls if c != "catalogs"]], want)
    bad += line("a page loaded anew gets the settings; a new session starts with no request and the settings to send",
                [written_true("OnMlReady", "setsDirty"), written_true("SetupSession", "setsDirty"), assigned("SetupSession", "uiAsk"), assigned("SetupSession", "uiDone"),
                 assigned("SetupSession", "uiFromOpen")], [True] * 5)
    return bad

def record_380(path, blocks_path):
    """0.38.0: the Core record carries 22 fields - the 22nd is the switch of the court visit (MPN_CourtAlways; no key = on, as the lists
    behaved before the switch); the panel's whitelist of its own settings takes the key, as a switch (1 or 0)."""
    funcs = load(path)
    if not any("MPN_CourtAlways" in str(val(a)) for op, a in funcs["CoreRecord"] for a in a):
        print("=== 0.38.0: the Core record's 22nd field (the switch of the court visit): MISSING in this build   FAIL")
        return 1
    print("=== 0.38.0: the Core record (22 fields) and the settings the panel may write ===")
    bad = 0
    blocks = own_tables(load(blocks_path))

    def core(store):
        st = dict(store)
        stubs = dict(memory(st))
        stubs.update({"self.OwnerName": lambda self_: "Lydia", "self.MPReady": lambda self_: True, "MPN_State.IsOn": lambda: True,
                      "MPN_State.IsSuspended": lambda: False, "MPN_State.OwnerBondText": lambda: "40", "MPN_State.Owner": lambda: "OWNER",
                      "SN_Collar.Choice": lambda: 1, "MPN_State.LawsOn": lambda: True, "MPN_Blocks.Generation": lambda: 7,
                      "MPN_Blocks.CdGlobal": lambda: 24, "MPN_Blocks.MaxRules": lambda: 3, "::PlayerRef_var": "PL"})     # 0.41.0: MaxDeviceRules runs for real - read from the store
        # Self is the quest (MPN_Quest): the record asks it as the bridge (Self as MPN_Bridge) whether Mothra's Petplay works
        return Sim(funcs, with_defaults(funcs, "CoreRecord", stubs, real=("MPN_Blocks",)), "MPN_UI", {"MPN_Blocks": blocks}).call("CoreRecord", {"sep": "|", "Self": "QUEST"})

    # The first 22 fields: up to the court switch. 0.39.2: the 23rd - the owner's pause before a punishment, 3 minutes by default.
    # 0.41.0: the 24th - the limit of device rules (10 until chosen), the 25th and the 26th - the content switches (off until allowed).
    head = "1|Lydia|1|a town, a home or an ordinary interior|12|0|1|1|4|0|0|7|24|3|1|0|40|1|1|1|1|1"
    tail = "|3|10|0|0"
    whole = head + tail
    bad += line("a new player's store: the 21 fields as before, then the court switch - on, then the owner's pause - 3 minutes (0.39.2), then the limit of device rules and the content switches (0.41.0)",
                core({}), whole)
    bad += line("the court switch off and five seats: both are read from the store",
                core({"MPN_CourtAlways": 0, "MPN_OfferCount": 5}), head.replace("|12|", "|5|")[:-1] + "0" + tail)
    bad += line("0.39.2: the owner's pause read from the store - 5 chosen; a number out of the range reads as the nearest allowed one (9 -> 5, 0 -> 1)",
                [core({"MPN_ViolRepeat": 5}), core({"MPN_ViolRepeat": 9}), core({"MPN_ViolRepeat": 0})],
                [head + "|5" + tail[2:], head + "|5" + tail[2:], head + "|1" + tail[2:]])
    bad += line("0.41.0: the limit of device rules and the content switches read from the store (2; creature allowed, adultery not)",
                core({"MPN_MaxDeviceRules": 2, "MPN_Content|creature": 1}), head + "|3|2|1|0")

    def apply(key, value):
        st = {}
        Sim(funcs, with_defaults(funcs, "ApplySetting", dict(memory(st)), real=("MPN_Blocks",)), "MPN_UI", {"MPN_Blocks": blocks}).call("ApplySetting", {"key": key, "value": value, "Self": "QUEST"})
        return st

    for label, key, value, want in (("the court switch off", "MPN_CourtAlways", 0.0, 0), ("on", "MPN_CourtAlways", 1.0, 1),
                                    ("any other number is a switch too: on", "MPN_CourtAlways", 5.0, 1),
                                    ("a key that is not the panel's own is not written (the laws go through the bridge)", "MPN_LawsOn", 1.0, None),
                                    ("0.39.2: the owner's pause, minutes", "MPN_ViolRepeat", 4.0, 4), ("0.39.2: the pause above the range is 5", "MPN_ViolRepeat", 9.0, 5),
                                    ("0.39.2: the pause at 0 or below is 1 - the field takes no 0", "MPN_ViolRepeat", 0.0, 1),
                                    ("0.41.0: the limit of device rules", "MPN_MaxDeviceRules", 2.0, 2), ("0.41.0: above its range is 10", "MPN_MaxDeviceRules", 12.0, 10),
                                    ("0.41.0: below its range is 0 - no device rules", "MPN_MaxDeviceRules", -1.0, 0),
                                    ("0.41.0: creature content allowed", "MPN_Content|creature", 1.0, 1), ("0.41.0: not allowed", "MPN_Content|creature", 0.0, 0),
                                    ("0.41.0: adultery content allowed (any other number is a switch too)", "MPN_Content|adultery", 5.0, 1)):
        st = apply(key, value)
        bad += line("ApplySetting, " + label, st.get(key), want)
    return bad


def pause_392(ui_path, blocks_path, bridge_path):
    """0.39.2 (his word of 2026-12-24: «На core странице нужна настройка сколько времени проходит от первого тика нарушения правила
    владельцу до наказания от владельца. Сейчас у нас это 3 минуты ровно без возможности изменить»; the label and the hint of the field
    are his texts): the pause between the owner's words about one broken rule is the player's number - REAL minutes, 1..5, 3 unless
    chosen (the hard 180 s of 0.20.0). The first word still goes at once; every next one goes when the pause has passed since the
    previous word; the same pause between any two words about one rule (his «да, так и есть»). The page's field is in test_panel.js."""
    ui, blocks, bridge = load(ui_path), own_tables(load(blocks_path)), load(bridge_path)
    gap_call = any(op == "callstatic" and "ViolationMinutes" in str(val(a[1])) for op, a in bridge["CheckRuleViolations"] if op == "callstatic")
    if "ViolationMinutes" not in blocks or not gap_call:
        print("=== 0.39.2: the owner's pause before a punishment is the player's number: MISSING in this build   FAIL")
        return 1
    bad = 0
    print("=== 0.39.2: the owner's pause before a punishment (MPN_ViolRepeat - real minutes 1..5, 3 unless chosen) ===")
    for label, store, want in (("no key: 3 - as the hard 180 s of the builds before", {}, 3), ("1 chosen", {"MPN_ViolRepeat": 1}, 1), ("5 chosen", {"MPN_ViolRepeat": 5}, 5),
                               ("9 in the store reads 5", {"MPN_ViolRepeat": 9}, 5), ("0 in the store reads 1", {"MPN_ViolRepeat": 0}, 1)):
        bad += line("ViolationMinutes, " + label, Sim(blocks, dict(memory(store))).call("ViolationMinutes", {}), want)
    st = {"MPN_ViolRepeat": 9}
    Sim(blocks, dict(memory(st))).call("SetViolationMinutes", {"m": 0})
    nine = dict(st)
    Sim(blocks, dict(memory(st))).call("SetViolationMinutes", {"m": 9})
    bad += line("SetViolationMinutes: 0 is written as 1, 9 as 5", [nine.get("MPN_ViolRepeat"), st.get("MPN_ViolRepeat")], [1, 5])

    said = []
    clock = {"t": 0.0}

    def world(minutes, told_at):
        st = {"MPN_RulesViolated": ["Naked"], "MPN_ViolN|Naked": 0 if told_at is None else 1}      # how many words the owner had about it
        if told_at is not None:
            st["MPN_ViolNames"] = ["Naked"]
            st["MPN_ViolAt|Naked"] = told_at
        stubs = dict(memory(st))
        stubs.update({"self.NarrationReady": lambda self_, owner: True, "MPN_Blocks.OnPetRow": lambda name: "row",
                      "MPN_State.PetName": lambda: "Alex", "SN_Rules.KeyHow": lambda name: "", "SN_Rules.KeyWarn": lambda name: "MPN_WarnAt|" + name,
                      "MPN_Blocks.ViolationMinutes": lambda: minutes, "Utility.GetCurrentRealTime": lambda: clock["t"],
                      "SkyrimNetApi.DirectNarration": lambda text, who, pet: said.append(text),
                      "Debug.Trace": lambda *a: None, "Debug.Notification": lambda *a: None})
        return Sim(bridge, with_defaults(bridge, "CheckRuleViolations", stubs))

    def speaks(minutes, told_at, now):
        del said[:]
        clock["t"] = now
        world(minutes, told_at).call("CheckRuleViolations", {"owner": "OWNER", "PlayerRef": "PL", "Self": "QUEST"})
        return [t for t in said]

    again = "Your pet Alex is breaking the rule 'Naked' again - reprimand them and punish them (ServitudeNetPunishPet)."
    first = "Your pet Alex is breaking the rule 'Naked' right now - give them a verbal remark."
    for label, minutes, told_at, now, want in (
            ("the first word goes at once, whatever the pause", 5, None, 10.0, [first]),
            ("1 minute: half a minute after the first word - silence", 1, 100.0, 130.0, []),
            ("1 minute: a minute after it - the call to punish", 1, 100.0, 160.0, [again]),
            ("3 minutes: two minutes after it - silence", 3, 100.0, 220.0, []),
            ("3 minutes: three minutes after it - the call to punish", 3, 100.0, 280.0, [again]),
            ("5 minutes: three minutes after it - silence (the old hard pause would have spoken)", 5, 100.0, 280.0, []),
            ("5 minutes: five minutes after it - the call to punish", 5, 100.0, 400.0, [again])):
        bad += line(label, speaks(minutes, told_at, now), want)
    bad += line("the compiled check holds the pause of the setting, not a hard number",
                ["ViolationMinutes" in " ".join(str(val(a)) for op, a in bridge["CheckRuleViolations"] for a in a),
                 "180.0" in " ".join(str(val(a)) for op, a in bridge["CheckRuleViolations"] for a in a)], [True, False])
    seq = [c for c in calls_in(ui, "CoreRecord")]
    bad += line("the Core record ends with the pause (the last thing it asks of MPN_Blocks is ViolationMinutes)", "MPN_Blocks.ViolationMinutes" in seq, True)
    return bad


def mcm_380(path):
    """0.38.0: the MCM's service button is named as the panel's («Fix other MP settings»), its help says what it does and names the
    plugin's MCM in full, the answer on the screen says the settings are fixed."""
    funcs = load(path)

    def has(name, text):
        return any(text in str(val(a)) for op, a in funcs[name] for a in a)

    print("=== 0.38.0: the MCM's service button ===")
    bad = 0
    bad += line("named as on the panel; the old name is gone", [has("RenderPage", "Fix other MP settings"), has("RenderPage", "Re-apply")], [True, False])
    bad += line("the answer on the screen", has("OnOptionSelect", "Settings fixed."), True)
    bad += line("the help: what it does, and the plugin's MCM by its full name",
                [has("OnOptionHighlight", "Puts Mothra's Petplay's settings back"), has("OnOptionHighlight", "Mothra's Petplay's MCM while AI mode is on")],   # 0.42.2: the button does more than weights, chances and talks
                [True, True])
    return bad


def fast_fields(blocks_path, ui_path, deals_path):
    """0.39.0 (the speed of the panel - his log of 0.38.0: an opening's push took 4-6.5 s and the rebuilt list came to the page 7-12 s
    after the opening; a regular build of the lists 2.5-4 s). The seconds went into small calls of the game: every field of a row
    looked its bar up from the start of the line - about sixty calls per row - in the panel's records (EventRecord), in the status
    list (Unpack) and in the catalogs (AddKind). Now a row is parsed by ONE call (StringUtil.Split - MPN_Blocks.SplitFields), and
    the engine's answer is taken only when it holds exactly as many fields as the row must have. 0.39.1 (his run of 0.39.0: ONE row
    of 22 took that road - his engine leaves EMPTY fields out of the answer, and every available row has an empty code): when the
    answer does not hold, the line is parsed by a pass of our own - one search of the game per field instead of a search per field
    PER FIELD; only a line of another format goes down the old road (Field). Every case runs on both answers of the engine. The
    settings catalog asks Petplay's quests once, not once per row; the settings go to the page AFTER its records; the opening
    writes two more lines into the log - what the push was made of and how long the rebuilding took. Reports MISSING on an older build."""
    blocks = own_tables(load(blocks_path))
    ui, deals = load(ui_path), load(deals_path)
    if "SplitFields" not in blocks or "MPN_SetRowFor" not in deals or not any(
            op == "assign" and val(a[0])[1] == "pushRest" for op, a in ui["PushOnce"]):
        print("=== 0.39.0: a row parsed by one call of the game; the settings catalog asks once; the settings go last: MISSING in this build   FAIL")
        return 1
    if not any("StringUtil.Find" == val(a[0])[1] + "." + val(a[1])[1] for op, a in blocks["SplitFields"] if op == "callstatic"):
        print("=== 0.39.1: a line the engine's answer does not hold is parsed by a pass of our own (MPN_Blocks.SplitFields): MISSING in this build   FAIL")
        return 1
    bad = 0
    keep = lambda s, delim: str(s).split(delim)                        # the empty fields stay
    drop = lambda s, delim: [x for x in str(s).split(delim) if x]      # the engine as his is: it leaves the empty fields out

    def counted(stubs, how):
        """StringUtil over `stubs`, counting the calls of Split and of Find."""
        asked = {"split": 0, "find": 0}
        stubs["StringUtil.Split"] = lambda s, d: asked.__setitem__("split", asked["split"] + 1) or how(s, d)
        stubs["StringUtil.Find"] = lambda s, sub, start=0: asked.__setitem__("find", asked["find"] + 1) or str(s).lower().find(str(sub).lower(), start)
        stubs["StringUtil.GetLength"] = lambda s: len(str(s))
        stubs["StringUtil.Substring"] = lambda s, start, length: str(s)[start:start + length] if length > 0 else str(s)[start:]
        return asked

    print("=== SplitFields (0.39.1): (the line, how many fields it must have) -> the fields, or no array; calls of the game - Split, Find ===")
    for label, s, want, how, res, calls in (
        ("five fields, two of them empty; the engine keeps them: ONE call of the game", "a|b||d|", 5, keep, ["a", "b", "", "d", ""], [1, 0]),
        ("the same line; an engine that leaves the empty fields out: asked once, then a pass of our own - one search per field",
         "a|b||d|", 5, drop, ["a", "b", "", "d", ""], [1, 5]),
        ("the last field empty, the engine keeps it", "a|b|c|", 4, keep, ["a", "b", "c", ""], [1, 0]),
        ("the last field empty, the engine leaves it out: a pass of our own", "a|b|c|", 4, drop, ["a", "b", "c", ""], [1, 4]),
        ("the empty line is not asked of the game", "", 5, keep, [], [0, 0]),
        ("a line of the old format (fewer fields than wanted): no array", "a|b", 4, keep, [], [1, 2]),
        ("a bar inside a text (more fields than wanted): no array", "a|b|c|d|e", 4, keep, [], [1, 4]),
        ("no array from the game: a pass of our own all the same", "a|b", 2, (lambda s, d: None), ["a", "b"], [1, 2]),
        ("no bar at all, one field", "abc", 1, drop, ["abc"], [1, 0]),
    ):
        stubs = dict(arrays())
        asked = counted(stubs, how)
        got = Sim(blocks, stubs, objname(blocks_path)).call("SplitFields", {"s": s, "want": want}) or []
        bad += line(label, [got, [asked["split"], asked["find"]]], [res, calls])

    print("=== Unpack / AddKind / EventRecord: the same fields on both answers of the engine; calls of the game per row ===")
    status = ["rule|Gag|avail||Gag - line|about Gag|heavy,town|core", "rule|Yoke|blocked|limit|Yoke - line|about Yoke|heavy|core",
              "scene|X|scope||t|d|town|mp"]
    want_f = [["rule", "Gag", "avail", "", "Gag - line"], ["rule", "Yoke", "blocked", "limit", "Yoke - line"], ["scene", "X", "scope", "", "t"]]
    for label, how, want_calls in (("the engine keeps the empty fields", keep, [3, 0]),
                                   ("an engine that leaves them out: asked once per row, then one search per field", drop, [3, 16])):
        st = {"MPN_StatusLive": "MPN_Status", "MPN_Status": list(status)}
        stubs = dict(memory(st))
        stubs.update(arrays())
        asked = counted(stubs, how)
        f = Sim(blocks, stubs, objname(blocks_path)).call("Unpack", {"key": ""})
        bad += line("Unpack, %s: kind, name, state, code, text of three rows; calls - Split, Find" % label,
                    [[[f[a + k] for k in range(5)] for a in (0, 6, 12)], [asked["split"], asked["find"]]], [want_f, want_calls])

    cat = ["Gag|||silence your pet|silence your pet", "Yoke|heavy|limit|the limit of rules is reached (2 of 2)|strap your pet"]
    want_rows = ["rule|Gag|avail||silence your pet|silence your pet||core",
                 "rule|Yoke|blocked|limit|the limit of rules is reached (2 of 2)|strap your pet|heavy|core"]
    four = ["Gag|||silence your pet|silence your pet", "Yoke|heavy|limit|the limit of rules is reached (2 of 2)"]
    want_four = ["rule|Gag|avail||silence your pet|silence your pet||core",
                 "rule|Yoke|blocked|limit|the limit of rules is reached (2 of 2)|the limit of rules is reached (2 of 2)|heavy|core"]
    for label, how, lines, want, calls in (
            ("the engine keeps the empty fields", keep, cat, want_rows, [2, 0]),
            ("an engine that leaves them out", drop, cat, want_rows, [2, 5]),
            ("a blocked row as Row writes it (four fields, no description): its text stands in as the description", keep, four, want_four, [3, 4]),
            ("the same four-field row, an engine that leaves the empty fields out", drop, four, want_four, [3, 9])):
        st = {"MPN_StatusLive": "W", "W": [], "WKeys": []}
        stubs = dict(memory(st))
        stubs.update(arrays())
        asked = counted(stubs, how)
        stubs["Debug.Trace"] = lambda text, sev=0: st.setdefault("traces", []).append(text)
        stubs["MPN_Blocks.CoreBlock"] = lambda kind, name, tags: ""
        Sim(blocks, stubs, objname(blocks_path)).run("AddKind", {"kind": "rule", "rows": lines, "sampled": True, "key": "W", "source": "core", "oldKind": "", "oldName": ""})
        bad += line("AddKind, %s" % label, [st["W"], [asked["split"], asked["find"]]], [want, calls])

    SEP = chr(1)
    join = SEP.join
    for label, how, road, splits in (("the engine keeps the empty fields", keep, "recFast", 4), ("an engine that leaves them out", drop, "recPass", 5)):
        stubs = dict(memory({}))
        stubs.update(arrays())
        asked = counted(stubs, how)
        stubs.update({"SN_Rules.Owns": lambda name: name == "Gag", "SN_Rules.Hours": lambda name: 12, "MPN_Blocks.ReasonOf": lambda k, n, c: "R:" + c})
        sim = Sim(ui, stubs, "MPN_UI", linked={"MPN_Blocks": blocks})
        members = {"recFast": 0, "recPass": 0, "recSlow": 0}       # the push resets the three counters; a record adds to one of them
        got = [sim.call("EventRecord", dict({"r": status[0], "sep": SEP}, **members)), sim.call("EventRecord", dict({"r": "rule||avail", "sep": SEP}, **members)),
               sim.call("EventRecord", dict({"r": status[1], "sep": SEP}, **members))]
        bad += line("EventRecord, %s: a rule of the core, a line without a name (no record), a blocked row; calls of Split - one per row the game answers whole, two per other row"
                    % label,
                    [got, asked["split"]],
                    [[join(["rule", "Gag", "avail", "", "r", "R:", "Gag - line", "about Gag", "A town or a home", "0", "0", "core", "12", "heavy,town"]), "",
                      join(["rule", "Yoke", "blocked", "limit", "r", "R:limit", "Yoke - line", "about Yoke", "Anywhere", "0", "0", "core", "", "heavy"])], splits])   # 0.41.0: the 14th field - the tags of the row
        env = dict({"r": status[0], "sep": SEP}, **members)      # the run writes the counters into the same variables
        sim.call("EventRecord", env)
        bad += line("EventRecord, %s: the row is counted on the road it took (one call of the game / a pass of our own / the old way)" % label,
                    [env["recFast"], env["recPass"], env["recSlow"]], [1 if k == road else 0 for k in ("recFast", "recPass", "recSlow")])
    old = "rule|Gag|avail|limit|Gag - line|about Gag|heavy|core|mp"        # nine fields: a bar inside a text - the old road, as before
    env = {"r": old, "sep": SEP, "recFast": 0, "recPass": 0, "recSlow": 0}
    stubs = dict(memory({}))
    stubs.update(arrays())
    stubs.update(strings())               # 0.39.1: the record asks the game first, then reads the line field by field
    stubs.update({"SN_Rules.Owns": lambda name: name == "Gag", "SN_Rules.Hours": lambda name: 12, "MPN_Blocks.ReasonOf": lambda k, n, c: "R:" + c})
    Sim(ui, stubs, "MPN_UI", linked={"MPN_Blocks": blocks}).call("EventRecord", env)
    bad += line("EventRecord: a line of nine fields (a bar inside a text) is read the old way, as before, and counted so",
                [env["recFast"], env["recPass"], env["recSlow"]], [0, 0, 1])

    print("=== MPN_SettingsCatalog (0.39.0): Petplay's quests are asked once for the whole catalog, not once per row ===")
    for label, susp, want in (("the mod runs", 0, ["Waiting|waitmode|x", "Laws|petlaw0|x", "Registration|observe|x", "Laws|petlaw3|x", "Laws|lawwarn|x"]),
                              ("the mod is suspended: the rows of Laws are left out", 1, ["Waiting|waitmode|x", "Registration|observe|x"])):
        log = []
        stubs = dict(memory({"MPN_Suspend": susp}))
        stubs.update(strings())
        stubs.update({"self.Setup": lambda self_: None, "self.SetupLaws": lambda self_: None,
                      "self.PillorySlot": lambda self_: log.append("pillory") or "PE", "self.WalkSlot": lambda self_: log.append("walk") or "WK",
                      "self.JarlSlot": lambda self_: log.append("jarl") or "JR", "pc_PNO.Installed": lambda: log.append("pno") or True,
                      "self.PQ": lambda self_: log.append("pq") or "PQ",                 # 0.42.2: the errands - the rows of the category Errands
                      "get:lib.config": lambda: "CFG",
                      "self.MPN_SettingIds": lambda self_: ["waitmode", "petlaw0", "observe", "petlaw3", "lawwarn"],
                      "self.MPN_SetAdd": lambda self_, out, r: out + [r], "Utility.CreateStringArray": lambda n, fill=None: []})
        stubs["self.MPN_SetRowFor"] = lambda self_, id, *rest: log.append(id) or (
            "Laws|%s|x" % id if id.startswith(("petlaw", "lawwarn")) else ("Waiting|waitmode|x" if id == "waitmode" else "Registration|observe|x"))
        rows = Sim(deals, stubs).run("MPN_SettingsCatalog") or []
        bad += line(label, [rows, [log.count(x) for x in ("pillory", "walk", "jarl", "pno", "pq")], log[:6]], [want, [1, 1, 1, 1, 1], ["pillory", "walk", "jarl", "pno", "pq", "waitmode"]])

    print("=== PushOnce (0.39.0): the records go first, the plugin's settings after them ===")
    order = []
    stubs = dict(memory({"W": ["r1", "r2"]}))
    stubs.update(strings())
    stubs.update(arrays())
    stubs.update({"MPN_Blocks.LiveKey": lambda: "W", "MPN_State.MPSettingsCatalog": lambda: order.append("catalog") or ["Waiting|a|num"],
                  "Magelight.Call": lambda view, fn, arg="": order.append(fn),
                  "self.CoreRecord": lambda self_, sep: "CORE", "self.SeenRecord": lambda self_, a, b: "SEEN", "self.OnPetRecord": lambda self_, a, b: "PET",
                  "self.NearRecord": lambda self_, a, b: "NEAR", "self.CollarNames": lambda self_, sep2: "COLLAR", "self.SigOf": lambda *a: "SIG",
                  "self.EventRecord": lambda self_, r, sep: r, "self.Tenths": lambda self_, s: "0.0"})
    m = {"uiView": 7, "uiSmall": False, "setsDirty": True, "pushHost": 0.0, "pushCalls": 0, "sigParts": [], "sentRows": 0, "pushParts": "",
         "pushRest": "", "recFast": 0, "recPass": 0, "recSlow": 0}
    m = run_members(ui, with_defaults(ui, "PushOnce", stubs), "PushOnce", m)
    at = order.index("catalog")
    bad += line("what is asked and sent: begin, the head, the records, THEN the catalog and its rows, the end; the settings are no longer owed",
                [at > max(i for i, x in enumerate(order) if x == "mpnRows"), order[at + 1] == "mpnSet", order[-1] == "mpnEnd", m["setsDirty"]],
                [True, True, True, False])

    def has(name, text):
        return any(text in str(val(a)) for op, a in ui[name] for a in a)

    bad += line("the opening writes two more lines into the log: what the push was made of, and how long the rebuilding took",
                [has("OpenPanel", "of the rest"), has("OpenPanel", "rebuilt")], [True, True])
    return bad


def scene_out(path):
    """0.39.1 (his order of 2026-12-24: «Убрать marital duties сцену из нашего покрытия MP. Она излишняя - повторяет просто секс
    trick»): pp_eventManager - the scene «Marital duties» is not in our catalog any more, as "Deals" and "Meeting with the Jarl"
    are not, and a row by its name is not given either - so the owner's call of it by memory gets the usual honest refusal
    ("You know no scene called …"). The plugin's own code is untouched: outside AI mode Mothra's Petplay plays it as before."""
    funcs = load(path)
    bad = 0
    print("=== 0.39.1: the scene «Marital duties» is out of our coverage ===")
    held = {}

    def event_name():
        return held["sim"].frames[-1]["e"].name          # the scene the compiled function holds in its variable `e` just now

    def world():
        stubs = {"get:e.eventName": event_name, "self.MPN_EventRowOf": lambda self_, e: "ROW " + e.name}
        stubs.update(arrays())
        held["sim"] = sim = Sim(funcs, stubs)
        return sim

    names = ["Walkies", "Marital duties", "A stop at an inn"]
    rows = world().call("MPN_EventCatalog", {"::eventList_var": [Scene("pp_baseEvent", n) for n in names]})
    bad += line("the catalog: the other scenes stay, «Marital duties» is gone", rows, ["ROW Walkies", "ROW A stop at an inn"])
    for name, want in (("Marital duties", ""), ("Walkies", "ROW Walkies"), ("Deals", ""), ("Meeting with the Jarl", "")):
        sim = world()
        sim.stubs["self.MPN_EventByName"] = lambda self_, n: Scene("pp_baseEvent", n)
        bad += line("MPN_EventRow(%r)" % name, sim.call("MPN_EventRow", {"name": name}), want)
    bad += line("MPN_EventDesc no longer describes it", Sim(funcs, dict(arrays(), **strings())).call("MPN_EventDesc", {"name": "Marital duties"}), "")
    return bad


def collar_quiet(path):
    """0.39.1 (his order of 2026-12-24: «Убрать уведомление The collar is back on. Сейчас оно ни к чему, игрок и так видит что ошейник
    возвращается»): SN_Collar.Watch puts the collar back without a line on the screen; the line of the log stays."""
    funcs = load(path)
    if "Watch" not in funcs:
        print("=== 0.39.1: SN_Collar.Watch: MISSING in this build   FAIL")
        return 1
    print("=== 0.39.1: the collar comes back silently ===")
    calls = calls_in(funcs, "Watch")
    return line("no message on the screen when the collar is put back; the line of the log stays",
                ["Debug.Notification" in calls, "Debug.Trace" in calls], [False, True])


class Stubs(dict):
    """0.40.0: a stand-in table that also answers every read of `eventName` of ANY object - by the object the run holds
    in its innermost frame under the operand's own name (the compiled code fetches list[i] into a temporary first).
    0.41.0: the same for a read of `adultery` - the property of that object (a Scene carries it)."""
    def __init__(self, held, *a, **kw):
        dict.__init__(self, *a, **kw)
        self.held = held

    def __getitem__(self, key):
        if key.startswith("get:") and key.endswith(".eventName"):
            return lambda: self.held["sim"].frames[-1][key[4:-10]].name
        if key.startswith("get:") and key.endswith(".adultery"):
            return lambda: getattr(self.held["sim"].frames[-1][key[4:-9]], "adultery", False)
        return dict.__getitem__(self, key)

    def __contains__(self, key):
        return (key.startswith("get:") and (key.endswith(".eventName") or key.endswith(".adultery"))) or dict.__contains__(self, key)


def texts_400(rules, scenes, blocks, bridge, actions, eventmanager, deals):
    """0.40.0 (his order of 2026-12-24: the texts the owner reads must say what the code does, each one standing on its own):
    the three core rules (cuffs that restrain nothing, a pet suit that locks); the core's scene renamed «A time on display» (it
    runs until 8:00, eight hours at most - so nothing calls it a night or a morning); the plugin's scenes - four with adultery
    in their names, «Breakfast» and «A Long Day in the City» out of our lists, the descriptions by the code; the trick shown as
    «Sex»; the rule texts by the code and what the owner is told when a rule of the plugin is set or ends (no devices - the core
    keeps every device rule); the AI mode on by default; an old save carried over a rename (the switch, the cooldowns, the
    history). Every case reports MISSING on an older build."""
    bad = 0

    def texts_in(funcs, name):
        return [val(a)[1][1:-1] for op, a in funcs[name] for a in a
                if val(a)[0] == "string" and not val(a)[1][1:-1].startswith("[ServitudeNet]")]

    def has(funcs, name, text):
        return any(text in s for s in texts_in(funcs, name))

    def missing(what):
        print("=== 0.40.0: %s: MISSING in this build   FAIL" % what)
        return 1

    def both(label, funcs, name, yes, no):
        return line(label, [has(funcs, name, yes), has(funcs, name, no)], [True, False])

    def row(name, tags, code, text):
        return name + "|" + tags + "|" + code + "|" + text

    print("=== 0.40.0: the core's rules - cuffs that restrain nothing, a pet suit that locks ===")
    f = load(rules) if rules else {}
    if "OneLiner" not in f:
        bad += missing("SN_Rules.OneLiner")
    else:
        sim = Sim(f, {"SN_Rules.Hours": lambda name: 12, "SN_Rules.HoursText": lambda h: str(h) + " hours"})
        for name, want in (("Arm cuffs", "Put non-restrictive cuffs on your pet's wrists for 12 hours"),
                           ("Leg cuffs", "Put non-restrictive cuffs on your pet's ankles for 12 hours"),
                           ("Pet suit", "Lock a pet suit on your pet for 12 hours"),
                           ("Gag", "Silence your pet with a gag for 12 hours")):
            bad += line("OneLiner(%r)" % name, sim.run("OneLiner", {"name": name}), want)

    print("=== 0.40.0: the core's scene is «A time on display» - until 8:00, eight hours at most ===")
    f = load(scenes) if scenes else {}
    if "SceneNightOldName" not in f:
        bad += missing("MPN_Scenes (the renamed scene)")
    else:
        sim = Sim(f, {})
        bad += line("the name the owner sees", sim.run("SceneNightName"), "A time on display")
        bad += line("its name before 0.40.0 (the carrying-over of an old save)", sim.run("SceneNightOldName"), "A night on display")
        bad += line("the description - his words, the hall the scene wants, and since 0.40.2 the stripping", sim.run("SceneNightDesc"),
                    "Have a contraption set up in the inn's common room and leave your pet stripped and locked on it")

        def block(running, pending):
            return Sim(f, {"self.NightRunning": lambda s: running, "self.StartPending": lambda s: pending,
                           "self.SceneBarred": lambda s, n: False, "self.InInnCommonRoom": lambda s: False}).run("SceneBlockReason")
        bad += line("busy while it runs - neither 'for the night' nor 'morning'", block(True, False), "busy|Your pet is already on display - let it end first")
        bad += line("busy while it waits for the talk to end", block(False, True), "busy|The time on display is already set to begin - let it start first")
        bad += line("the place it wants", block(False, False),
                    "place|The time on display wants an inn's common room - say where you two are staying, and call it again once you are there")
        old = [n for n in ("ExecuteNight", "OnUpdate", "MorningCleanup") if n in f
               and any(w in s for s in texts_in(f, n) for w in ("night on display", "for the night", "spend the night", "Morning:"))]
        bad += line("no text of the scene calls it a night or a morning any more (the lines of the log may)", old, [])
        bad += line("what the owner is told when it has begun", has(f, "ExecuteNight", "will stay on display before the whole room"), True)

    print("=== 0.40.0: a renamed event keeps what the old save remembers under its old name ===")
    f = load(blocks) if blocks else {}
    if "MigrateHistory" not in f:
        bad += missing("MPN_Blocks.MigrateHistory")
    else:
        args = {"histKind": "event", "oldName": "A night on display", "newName": "A time on display"}

        def store():
            return {"MPN_Hist": ["deal|No food|1.5", "event|A night on display|2.0", "trick|Sex with your spouse|2.5", "event|Walkies|3.0"],
                    "MPN_Off|scene|A night on display": 1, "MPN_CD|scene|A night on display": 2, "MPN_CDAt|scene|A night on display": 5.0}
        st = store()
        moved = Sim(f, dict(memory(st), **strings(), **{"Debug.Trace": lambda *a: None}), obj="MPN_Blocks").run("MigrateHistory", args)
        bad += line("the history: only the entries of that kind and name move", [moved, st["MPN_Hist"]],
                    [1, ["deal|No food|1.5", "event|A time on display|2.0", "trick|Sex with your spouse|2.5", "event|Walkies|3.0"]])
        st["MPN_Hist"].append("event|A night on display|9.0")
        moved = Sim(f, dict(memory(st), **strings(), **{"Debug.Trace": lambda *a: None}), obj="MPN_Blocks").run("MigrateHistory", args)
        bad += line("an entry written under the old name since (a stack saved by the old build) moves too", [moved, st["MPN_Hist"][-1]],
                    [1, "event|A time on display|9.0"])
        st = store()
        Sim(f, dict(memory(st), **strings(), **{"Debug.Trace": lambda *a: None}), obj="MPN_Blocks").run("RenameEvent", dict(args, kind="scene", pair="A night on display|A time on display"))
        bad += line("RenameEvent: the switch 'off', the cooldowns and the history together",
                    [st.get("MPN_Off|scene|A time on display"), "MPN_Off|scene|A night on display" in st, st.get("MPN_CD|scene|A time on display"),
                     "MPN_CD|scene|A night on display" in st, st.get("MPN_CDAt|scene|A time on display"), st["MPN_Hist"][1]],
                    [1, False, 2, False, 5.0, "event|A time on display|2.0"])
        kept = store()
        sim2 = Sim(f, dict(memory(kept), **strings(), **{"Debug.Trace": lambda *a: None}), obj="MPN_Blocks")
        sim2.run("RenameEvent", dict(args, kind="scene", pair="A night on display|A time on display"))
        after = (list(kept["MPN_Hist"]), kept.get("MPN_CD|scene|A time on display"), kept.get("MPN_Off|scene|A time on display"))
        Sim(f, dict(memory(kept), **strings(), **{"Debug.Trace": lambda *a: None}), obj="MPN_Blocks").run("RenameEvent", dict(args, kind="scene", pair="A night on display|A time on display"))
        bad += line("a second time changes nothing",
                    (list(kept["MPN_Hist"]), kept.get("MPN_CD|scene|A time on display"), kept.get("MPN_Off|scene|A time on display")) == after
                    and "MPN_CD|scene|A night on display" not in kept, True)

    print("=== 0.40.0: the AI mode is on by default - unless the player switched it off ===")
    f = load(bridge) if bridge else {}
    if "AIModeByDefault" not in f:
        bad += missing("MPN_Bridge.AIModeByDefault")
    else:
        def world(store_, compatible):
            calls = []
            stubs = dict(memory(store_), **strings())
            stubs.update({"MPN_State.KeyAI": lambda: "MPN_AI", "StorageUtil.HasIntValue": lambda who, key: key in store_,
                          "MPN_Compat.IsSkyrimNetCompatible": lambda: compatible, "Debug.Trace": lambda *a: None,
                          "self.ActivateAIMode": lambda s, reassert: calls.append(reassert)})
            return Sim(f, stubs), calls
        for label, st_, compatible, want, calls_want in (
                ("a save where the key was never written - it is switched on", {}, True, True, [True]),
                ("the player switched it off in the MCM - an explicit 0 stays off", {"MPN_AI": 0}, True, False, []),
                ("it is on already", {"MPN_AI": 1}, True, False, []),
                ("no compatible SkyrimNet - nothing is switched on", {}, False, False, [])):
            sim, calls = world(st_, compatible)
            bad += line(label, [sim.run("AIModeByDefault"), calls], [want, calls_want])
        order = calls_in(f, "OnGameLoaded")
        bad += line("asked at every load, before the usual re-asserting of the mode (so it is not switched on twice)",
                    "self.AIModeByDefault" in order and "self.ActivateAIMode" in order
                    and order.index("self.AIModeByDefault") < order.index("self.ActivateAIMode"), True)
        bad += line("not in the quest's OnInit - the load that follows a new game does it", "self.AIModeByDefault" in calls_in(f, "OnInit"), False)
        bad += both("OnMPNDealPhase: a rule ran out - it waits for the owner's word, no devices", f, "OnMPNDealPhase",
                    "the rule ran out; it waits for your word", "devices stay on")
        bad += both("NarrateDealWord: the same, in the owner's ear", f, "NarrateDealWord", "Close it with ServitudeNetCompleteRule.", "The devices stay on")
        bad += both("OnMPNBowl: the bowl is eaten kneeling", f, "OnMPNBowl", "knelt and ate from their bowl like a pet", "on all fours")
        wired = calls_in(f, "PublishSnapshot")
        bad += line("the one-time carryings-over are wired into the building of the lists: the core's scene, the plugin's scenes, the trick - and since 0.40.2 its two rules",
                    ["self.SceneNightOldName" in wired, "MPN_Blocks.MigrateHistory" in wired, "self.MPN_SceneRenames" in wired,
                     "self.MPN_TrickRenames" in wired, "self.MPN_RuleRenames" in wired, wired.count("MPN_Blocks.RenameEvent")],
                    [True, True, True, True, True, 3])      # 0.41.0: still three call sites - the plugin's scenes moved from the old flag's block to their own (renames3)

    print("=== 0.40.0: MPN_Actions - the owner's names travel, no devices on the plugin's rules ===")
    f = load(actions) if actions else {}
    if "PutRule" not in f:
        bad += missing("MPN_Actions")
    else:
        bad += line("PutRule: the event of a rule set - its time by the rule (MPN_RuleSetLine), not 'locked on the pet'",
                    ["self.MPN_RuleSetLine" in calls_in(f, "PutRule"), has(f, "PutRule", "locked on the pet")], [True, False])
        bad += both("CompleteRule: 'the rule is closed and the pet rewarded'", f, "CompleteRule", "the rule is closed and the pet rewarded", "devices unlocked")
        bad += line("DoTrick works with the trick's name as the owner sees it", "self.MPN_TrickName" in calls_in(f, "DoTrick"), True)
        bad += line("the plugin starts its scene by its OWN name (StartSceneByName, SlotDead)",
                    ["self.MPN_ScenePlainName" in calls_in(f, n) for n in ("StartSceneByName", "OnUpdate")], [True, True])
        # 0.41.2: the name is read with RowName (field 0 of the CATALOG row) - until 0.41.1 this case asserted StName, the helper of the
        # STATUS row (its field 1 is the name; in the catalog row it is the tags), and so enshrined the defect of 0.40.0
        bad += line("StartEvent takes the scene's name from its catalog row with RowName, never with StName (the status row's helper - the tags there)",
                    ["MPN_Blocks.RowName" in calls_in(f, "StartEvent"), "MPN_Blocks.StName" in calls_in(f, "StartEvent")], [True, False])
        bad += line("the running scene is named as the owner knows it", "self.MPN_RunningEventShown" in calls_in(f, "StartEvent")
                    and "self.MPN_RunningEventShown" in calls_in(f, "VisitCourt"), True)
        bad += line("the core's scene in the refusals and in the start of the others - 'the time on display', never 'the night'",
                    [has(f, "StartEvent", "The time on display is already set to begin"), has(f, "StartEvent", "already on display - let it end first"),
                     has(f, "OnUpdate", "The time on display began while you talk"), has(f, "VisitCourt", "on display - the court can wait"),
                     any("night on display" in s or "until morning" in s or "for the night -" in s for n in f for s in texts_in(f, n))],
                    [True, True, True, True, False])

    pairs = [("Extra Helping hand (adultery)", "Extra Helping hand"), ("Shop display (adultery)", "Shop display"),      # 0.41.0: former name | current name
             ("A night out with friends (adultery)", "A night out with friends"), ("A stop at an inn with company (adultery)", "A stop at an inn with company")]
    desc = {"Walkies": "Walk your pet around town on the leash, showing them off (walled city, daytime)",
            "Helping hand": "Have your pet bound on a cross at home and let a follower whip them",
            "Extra Helping hand": "Have your pet bound on a cross at home, let a follower whip them, then have sex with the helper",
            "A stop at an inn with company": "Tie your pet up for the night in the inn's common room and find yourself company for your own bed",
            "A night out": "Tie your pet up at home for the night and go out on your own; use them as you like when you return, then sleep till morning",
            "A night out with friends": "Tie your pet up at home for the night, go out and bring a partner back to share your bed while your pet watches",
            "A stop at an inn": "Tie your pet up for the night in the inn's common room - late visitors may help themselves while you rest",
            "Lunch break": "Tie your pet up at a post outside the inn and go in for lunch; an old friend may spot you and join",
            "Shop assistant": "Have your pet bound on display in a shop as its advertisement while you run your errands in town - the customers get a good look",
            "Shop display": "Have your pet bound on display in a shop to draw in the customers while you have fun with others in the back room",
            "A Day in the City": "Put your pet on display in the city streets while you do your business",
            "I Need a Drink": "Lock your pet up by the inn door while you drink; offer them to the innkeeper after",
            "Time in the Pillory": "Leave your pet locked in a town contraption while you go shopping, until you return",
            "Time in the Kennel": "Leave your pet locked in the city kennel for 2 hours while you run errands"}
    print("=== 0.40.0: the plugin's scenes - every description its own, two out of the lists (0.41.0: no «(adultery)» in the names - the tag says it) ===")
    f = load(eventmanager) if eventmanager else {}
    if "MPN_SceneShownName" not in f:
        bad += missing("pp_eventManager.MPN_SceneShownName")
    else:
        sim = Sim(f, dict(arrays(), **strings()))
        for former, now in pairs:       # 0.41.0: the owner sees the plugin's own name; a call by the former name still leads to the scene
            bad += line("the owner sees %r, as the plugin names it; its former name %r leads to it" % (now, former),
                        [sim.run("MPN_SceneShownName", {"name": now}), sim.run("MPN_ScenePlainName", {"shown": former})], [now, now])
        bad += line("the other names stay as they are", [sim.run("MPN_SceneShownName", {"name": "Walkies"}), sim.run("MPN_ScenePlainName", {"shown": "Walkies"})],
                    ["Walkies", "Walkies"])
        bad += line("the pairs the bridge carries over: former|current", sim.run("MPN_SceneRenames"), [p + "|" + s for p, s in pairs])
        for name, want in (("Breakfast", False), ("A Long Day in the City", False), ("Marital duties", False), ("Deals", False),
                           ("Meeting with the Jarl", False), ("Walkies", True), ("Shop display", True)):
            bad += line("in our lists: %r -> %s" % (name, want), sim.run("MPN_SceneCovered", {"name": name}), want)
        for name, want in sorted(desc.items()):
            got = sim.run("MPN_EventDesc", {"name": name})
            bad += line("MPN_EventDesc(%r)" % name, got, want)
        bad += line("Breakfast is not described any more", sim.run("MPN_EventDesc", {"name": "Breakfast"}), "")
        leaning = [(n, w) for n in desc for w in (" more ", "unlike", "instead", "rather than", "also ", "extra ")
                   if w in desc[n].lower() and not (n == "Extra Helping hand" and w == "extra ")]
        bad += line("no description leans on another scene (more / unlike / instead / also)", leaning, [])
        bad += line("the owner is not promised a counter he never tends, nor 'on the floor'", [w for w in ("tend the counter", "on the floor") if any(w in d for d in desc.values())], [])

        held = {}
        s = Sim(f, Stubs(held))
        held["sim"] = s
        s.stubs.update(arrays())
        s.stubs.update(strings())
        s.stubs["MPN_Blocks.Row"] = row
        s.stubs["MPN_Blocks.Field"] = field()                                 # 0.41.1: a row hands the card the scene's conditions (its place and hours)
        s.stubs["MPN_Blocks.Conditions"] = lambda kind, name, text: None
        s.stubs["MPN_Blocks.Requires"] = lambda kind, name, plugin: None      # 0.41.1: ...and names the mod a scene needs
        s.stubs["self.MPN_EventBlockReason"] = lambda self_, e: ""
        listed = [Scene("pp_baseEvent", n, n in ("Shop display", "Extra Helping hand")) for n in ("Walkies", "Breakfast", "Shop display", "A Long Day in the City", "Extra Helping hand", "A night out")]   # 0.41.0: the adultery property of the event itself
        rows = s.call("MPN_EventCatalog", {"::eventList_var": listed})
        bad += line("the catalog: the plugin's own names, without the two that left", [r.split("|")[0] for r in rows],
                    ["Walkies", "Shop display", "Extra Helping hand", "A night out"])
        bad += line("a row carries its tags (0.41.0) and its name in its text", rows[1],
                    "Shop display|town,adultery,long||Shop display - " + desc["Shop display"])
        for asked, want in (("Shop display (adultery)", "Shop display"), ("Shop display", "Shop display"), ("A stop at an inn with company", "A stop at an inn with company"),
                            ("Breakfast", "Breakfast"), ("No such scene", None)):
            got = s.call("MPN_EventByName", {"name": asked, "::eventList_var": listed + [Scene("pp_baseEvent", "A stop at an inn with company")]})
            bad += line("MPN_EventByName(%r) - finds the event (by its former name too since 0.41.0); what is in our lists decides MPN_EventRow" % asked, got.name if got else None, want)
        for asked, want in (("Shop display", "Shop display|town,adultery,long||Shop display - " + desc["Shop display"]),
                            ("Shop display (adultery)", "Shop display|town,adultery,long||Shop display - " + desc["Shop display"]),
                            ("Breakfast", ""), ("A Long Day in the City", "")):
            bad += line("MPN_EventRow(%r)" % asked, s.call("MPN_EventRow", {"name": asked, "::eventList_var": listed}), want)
        asked = {}
        s2 = Sim(f, Stubs(held))
        held["sim"] = s2
        # 0.41.1: the scene's own check says no; the game hour stands inside the scene's hours (8:30 - 16:00), so the reason is the place
        # 0.42.0: the repeat window is not the scene's own check any more - it is the core's block (MPN_Blocks.CoreBlock; cut_420 runs it for real);
        # the stand-in of MPN_EventBarred stays for a build before 0.42.0 only
        s2.stubs.update({"self.MPN_EventBarred": lambda self_, n: asked.setdefault("barred", n) and False,
                         "self.MPN_EventStartsHere": lambda self_, e: False, "self.MPN_CanStartAI": lambda self_, e: True,
                         "get:self.GameHour": lambda: "GV", "self.GetValue": lambda obj: 12.0, "MPN_Blocks.Field": field()})
        got = s2.call("MPN_EventBlockReason", {"e": Scene("pp_baseEvent", "Shop display")})
        bad += line("the refusal names the scene as the owner knows it (the plugin's own name since 0.41.0), and since 0.41.1 the words name the exact conditions; 0.42.0: no look into the repeat window here",
                    [got, "self.MPN_EventBarred" in calls_in(f, "MPN_EventBlockReason")],
                    ["place|The 'Shop display' scene does not begin here - it begins in a shop, from 8:30 to 16:00. Say where you two are going, and call it again once you are there",
                     False])

    print("=== 0.40.0: the plugin's rules and the trick - by the code ===")
    f = load(deals) if deals else {}
    if "MPN_TrickName" not in f:
        bad += missing("pc_DealsQuest.MPN_TrickName")
    else:
        names = {23: "Carry your weight (sell yourself)", 28: "Sex with your spouse", 29: "Solo show", 31: "No food", 32: "Only from my hand", 33: "Finish your meal"}
        base = {"self.DealName": lambda s, i: names.get(i, "deal %d" % i), "self.DealKind": lambda s, i: 11 if i == 31 else 1,
                "self.DealInstant": lambda s, i: i in (28, 29), "get:self.NUM_DEALS": lambda: 33,
                "self.RunningEventName": lambda s: "Shop display"}
        sim = Sim(f, dict(strings(), **base))
        bad += line("the trick is shown as «Sex», the other one as before", [sim.call("MPN_TrickName", {"id": 28}), sim.call("MPN_TrickName", {"id": 29})], ["Sex", "Solo show"])
        bad += line("…and found again by that name and by its old one", [sim.call("DealIdByName", {"nm": n}) for n in ("Sex", "Sex with your spouse", "No food", "Finish")],
                    [28, 28, 31, 33])
        bad += line("what the owner is told when a rule is set - the time by the rule, in digits (0.40.1)",
                    [sim.call("MPN_RuleSetLine", {"id": i}) for i in (31, 33, 23)],
                    ["set on the pet for 24 hours", "set on the pet for 12 hours", "set on the pet for 12 hours"])
        for i, sell, want in ((23, 3, "Have your pet have sex with 3 new partners within 12 hours"), (23, 1, "Have your pet have sex with 1 new partner within 12 hours"),
                              (23, 10, "Have your pet have sex with 10 new partners within 12 hours"),
                              (31, 3, "Put your pet on a fast - nothing but pet food for 24 hours"),
                              (32, 3, "Let your pet eat nothing but pet food for 12 hours"),
                              (33, 3, "Make your pet eat 3 bowls of pet food on all fours in the next 12 hours"),
                              (28, 3, "Take your pet right here and now")):
            bad += line("MPN_DealOneLiner(%d)%s" % (i, ", %d clients chosen" % sell if i == 23 else ""), sim.call("MPN_DealOneLiner", {"id": i, "::SellTarget_var": sell}), want)
        s3 = Sim(f, dict(arrays(), **strings(), **base))
        s3.stubs["self.Setup"] = lambda s: None
        s3.stubs["self.MPN_DealBlockReason"] = lambda s, i: ""
        s3.stubs["MPN_Blocks.Row"] = row
        bad += line("the trick catalog names the trick as the owner sees it", s3.call("MPN_TrickCatalog", {}),
                    ["Sex|||Sex - Take your pet right here and now", "Solo show|||Solo show - Watch your pet play with themselves for you"])
        def plugin_block(i, barred, weight=1):
            """pc_DealsQuest.MPN_DealBlockReason over a rule / a trick whose name stands in the repeat window: everything but the window is answered by stand-ins."""
            sim = Sim(f, dict(memory({"MPN_Barred": barred}), **base))
            sim.stubs.update({"self.MPN_RuleName": lambda s, i_: names.get(i_, "deal %d" % i_), "self.DealUsable": lambda s, i_: True,
                              "self.MPN_DealBlocked": lambda s, i_: "", "self.InCityOrHome": lambda s: True})
            return sim.call("MPN_DealBlockReason", {"id": i, "::DealWeight_var": [weight] * 40})
        bad += line("0.42.0: the trick's own block says nothing of the repeat window any more - by its name for the owner and by its old one (the window is the core's block, cut_420)",
                    [plugin_block(28, ["trick|Sex"]), plugin_block(28, ["trick|Sex with your spouse"])], ["", ""])
        bad += line("the pairs the bridge carries over", Sim(f, dict(arrays(), **base)).call("MPN_TrickRenames", {}), ["Sex with your spouse|Sex"])
        sim = Sim(f, dict(base, **{"self.RunningEventName": lambda s: "Shop display",
                                   "self.MPN_SceneShownName": lambda obj, n: n + " (adultery)" if obj == "::em_var" else n}))
        bad += line("the running scene is named as the owner knows it", sim.call("MPN_RunningEventShown", {"::em_var": "EM"}), "Shop display (adultery)")
        bad += line("…and by its own name when the event manager is absent", Sim(f, base).call("MPN_RunningEventShown", {}), "Shop display")
        bad += line("the three texts of the deal quest that name the running scene ask for the owner's name",
                    calls_in(f, "WhyNoMoodTalk").count("self.MPN_RunningEventShown") + calls_in(f, "WhyNoDeal").count("self.MPN_RunningEventShown")
                    + calls_in(f, "DebugOffer").count("self.MPN_RunningEventShown"), 3)
        bad += line("the texts of a rule carry no device any more", [w for w in ("locked on the pet", "devices", "only from your hand", "sell themselves") if any(w in s for n in ("MPN_DealOneLiner", "MPN_RuleSetLine") for s in texts_in(f, n))], [])
    return bad


def texts_401(rules, blocks, bridge, actions, eventmanager, deals, petquests):
    """0.40.1 (his words of 2026-12-25): every hint starts with a capital letter and writes a number as digits ("twelve" -> 12);
    the rule «No food» leaves our lists - the plugin's code lets the pet eat from the pet bowl while that rule runs
    (AteSomething deals with the bowl BEFORE the food rules; any other food breaks the rule), and he said: then delete
    the event. The catalog and the call by name are checked from the compiled code; a rule already running on an old
    save lives out its term (the plugin's own code is untouched). The style of the NAMES is made by the page
    (build/test_panel.js, section 26): Papyrus keeps one spelling of a word per session, whichever the game met first."""
    print("=== 0.40.1: hints - a capital first letter, numbers as digits; «No food» out of the lists ===")
    bad = 0
    spelled = re.compile(r"\b(one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|twenty|thirty|forty|fifty)\b", re.I)

    def missing(what):
        print("=== 0.40.1: %s: MISSING in this build   FAIL" % what)
        return 1

    def style(label, texts_):
        """Every hint starts with a capital letter and spells no number out."""
        wrong = [t for t in texts_ if not t[:1].isupper() or spelled.search(t)]
        return line(label, [len(texts_), wrong], [len(texts_), []])

    def row(name, tags, code, text):
        return name + "|" + tags + "|" + code + "|" + text

    core = ["Gag", "Blindfold", "Hood", "Arm cuffs", "Leg cuffs", "Bondage gloves", "Bondage mittens", "Bondage boots", "Harness", "Corset",
            "Nipple piercings", "Vaginal piercings", "Anal plug", "Hobble skirt", "Ankle shackles", "Armbinder", "Elbowbinder", "Yoke",
            "Pet suit", "Straitjacket", "Naked"]
    print("--- the rules of the core (SN_Rules.OneLiner)")
    f = load(rules) if rules else {}
    if "OneLiner" not in f:
        bad += missing("SN_Rules.OneLiner")
    else:
        sim = Sim(f, {"SN_Rules.Hours": lambda name: 12, "SN_Rules.HoursText": lambda h: str(h) + " hours"})
        got = [sim.run("OneLiner", {"name": n}) for n in core]
        bad += style("all 21: a capital first letter, no number spelled out", got)
        bad += line("...and worded as built", got,
                    ["Silence your pet with a gag for 12 hours", "Blindfold your pet for 12 hours", "Hood your pet for 12 hours",
                     "Put non-restrictive cuffs on your pet's wrists for 12 hours", "Put non-restrictive cuffs on your pet's ankles for 12 hours",
                     "Lock gloves on your pet's hands for 12 hours", "Lock mittens on your pet's hands for 12 hours",
                     "Lock bondage boots on your pet's feet for 12 hours", "Strap a harness on your pet for 12 hours",
                     "Lace a corset on your pet for 12 hours", "Lock piercings on your pet's nipples for 12 hours",
                     "Lock piercings between your pet's legs for 12 hours", "Put an anal plug in your pet for 12 hours",
                     "Hobble your pet with a tight skirt for 12 hours", "Shackle your pet's ankles for 12 hours",
                     "Bind your pet's arms in an armbinder for 12 hours", "Bind your pet's elbows together for 12 hours",
                     "Lock a yoke on your pet for 12 hours", "Lock a pet suit on your pet for 12 hours",
                     "Strap your pet into a straitjacket for 12 hours", "Keep your pet naked for 12 hours"])

    print("--- the scenes of the plugin (pp_eventManager.MPN_EventDesc)")
    f = load(eventmanager) if eventmanager else {}
    if "MPN_EventDesc" not in f:
        bad += missing("pp_eventManager.MPN_EventDesc")
    else:
        sim = Sim(f, {})
        got = [sim.run("MPN_EventDesc", {"name": n}) for n in
               ("Walkies", "Helping hand", "Extra Helping hand", "A stop at an inn with company", "A night out", "A night out with friends",
                "A stop at an inn", "Lunch break", "Shop assistant", "Shop display", "A Day in the City", "I Need a Drink",
                "Time in the Pillory", "Time in the Kennel")]
        bad += style("all 14: a capital first letter, no number spelled out", got)
        bad += line("the kennel: 2 hours as digits", got[-1], "Leave your pet locked in the city kennel for 2 hours while you run errands")

    print("--- the rules and tricks of the plugin (pc_DealsQuest), and «No food» out of the lists")
    f = load(deals) if deals else {}
    if "MPN_DealOneLiner" not in f or "MPN_DealOffered" not in f:
        bad += missing("pc_DealsQuest.MPN_DealOneLiner / MPN_DealOffered")
    else:
        names = {23: "Carry your weight (sell yourself)", 24: "Skooma", 25: "Lactacid", 26: "Alcohol", 28: "Sex with your spouse", 29: "Solo show",
                 30: "Humiliate yourself (towns)", 31: "No food", 32: "Only from my hand", 33: "Finish your meal"}
        base = {"self.DealName": lambda s, i: names.get(i, "deal %d" % i), "self.DealKind": lambda s, i: 11 if i == 31 else 1,
                "get:self.NUM_DEALS": lambda: 33}
        sim = Sim(f, dict(strings(), **base))
        live = tuple(range(1, 34))            # every deal the function knows (27, the strip fallback, has no text)
        got = [t for t in (sim.run("MPN_DealOneLiner", {"id": i, "::SellTarget_var": 3}) for i in live) if t]
        bad += style("all 32 hints of the plugin's deals (the device ones included - the core keeps them now): a capital first letter, no number spelled out", got)
        by_id = dict(zip([i for i in live if i != 27], got))
        bad += line("...the rules of food as built", [by_id[32], by_id[33]],
                    ["Let your pet eat nothing but pet food for 12 hours", "Make your pet eat 3 bowls of pet food on all fours in the next 12 hours"])
        bad += line("what the owner is told when a rule is set - the time in digits",
                    [sim.call("MPN_RuleSetLine", {"id": i}) for i in (31, 33, 23)],
                    ["set on the pet for 24 hours", "set on the pet for 12 hours", "set on the pet for 12 hours"])
        offered = Sim(f, {"self.MissingRequirement": lambda s, i: ""})
        if "MPN_DealCovered" not in f:
            bad += missing("pc_DealsQuest.MPN_DealCovered")
        else:
            bad += line("«No food» is covered no more; the other rules are", [offered.run("MPN_DealCovered", {"id": i}) for i in (31, 32, 30, 33)],
                        [False, True, True, True])
        bad += line("...so it is not offered, even where the plugin itself would allow it", [offered.run("MPN_DealOffered", {"id": i}) for i in (31, 32, 30, 33)],
                    [False, True, True, True])
        cat = Sim(f, dict(arrays(), **strings(), **base, **{
            "self.Setup": lambda s: None, "get:self.STRIP_DEAL": lambda: 27, "self.DealInstant": lambda s, i: i in (28, 29),
            "self.MPN_DealOurs": lambda s, i: i < 23, "self.MissingRequirement": lambda s, i: "", "self.MPN_DealTags": lambda s, i: "",
            # 0.41.1: the catalog declares the mod a deal needs (MPN_DealMissing / MPN_Blocks.Requires) - nothing here
            "self.MPN_DealMissing": lambda s, i: "", "MPN_Blocks.Requires": lambda kind, name, plugin: None,
            "self.MPN_DealBlockReason": lambda s, i: "", "self.OfferText": lambda s, i: "offer", "MPN_Blocks.Row": row}))
        bad += line("the rule catalog of the plugin names no «No food»; two rules stand under their short names since 0.40.2",
                    [r.split("|")[0] for r in cat.run("MPN_DealCatalog")],
                    ["Sell yourself", "Skooma", "Lactacid", "Alcohol", "Humiliate yourself", "Only from my hand", "Finish your meal"])
        bad += line("...and every line of it starts its hint with a capital",
                    [r.split("|")[3].split(" - ", 1)[1][:1].isupper() for r in cat.run("MPN_DealCatalog")], [True] * 7)

    print("--- a call by the name «No food»")
    fb = []
    f = load(bridge) if bridge else {}
    if "RouteResolve" not in f:
        bad += missing("MPN_Bridge.RouteResolve")
    else:
        sim = Sim(f, with_defaults(f, "RouteResolve", {"MPN_Blocks.FindRow": lambda kind, name, default="": "",
                                                        "MPN_Events.SendFeedback": lambda text, who, pet: fb.append(text)}))
        bad += line("the route finds no row and answers as to an unknown rule",
                    [sim.run("RouteResolve", {"akSpeaker": "Lydia", "kind": "rule", "asName": "No food"}), fb],
                    ["", ["You know no rule called 'No food'. Pick from your current list."]])

    print("--- the errands of the plugin (pc_PetQuests.MPN_ErrandRow)")
    f = load(petquests) if petquests else {}
    if "MPN_ErrandRow" not in f:
        bad += missing("pc_PetQuests.MPN_ErrandRow")
    else:
        sim = Sim(f, {"self.MPN_ErrandBlockReason": lambda s, k: "", "MPN_Blocks.Row": row})
        bad += line("the hint of each errand starts with a capital after its name",
                    [sim.run("MPN_ErrandRow", {"kind": k}).split("|")[3] for k in (1, 2, 5)],
                    ["Delivery - Have your pet carry a package of yours to someone nearby",
                     "Fetch - Have your pet bring back a package someone nearby is holding for you",
                     "Breeding - You bring a tame animal for your pet"])
    return bad


def texts_402(rules, blocks, bridge, actions, eventmanager, deals, scenes):
    """0.40.2 (his words of 2026-12-25). (1) Two rules of the plugin are shown short - «Sell yourself», «Humiliate yourself» - by the scheme of
    0.40.0: the owner's name in the lists, the refusals, the history, the switch 'off', the cooldowns and the rule-phase messages; the plugin
    is asked by id; both names resolve; an old save is carried over under a NEW flag (the old one already stands in his save).
    (2) The core's scene is NOT blocked by heavy bondage (his second word of the same day): before the lock the devices of OUR heavy rules come
    off (SN_Rules.HideHeavy - the rule runs on and is not reported broken), a foreign one is given to Devious Devices' own list; after the scene
    UnhideHeavy puts ours back on if the rule still runs. Every scene of the PLUGIN still refuses in plain words under heavy bondage (its own
    canStartEvent; till now the lists said «it cannot start right now», and a call by memory was answered «is set and will begin» and failed).
    (3) The core's scene strips the pet BEFORE the lock - everything worn but Devious Devices, a torch included, spells in the hands not.
    A device Devious Devices hid for a furniture pose is no broken rule any more; the hide / unhide cases of the rules stand in core_rules,
    by the other violation cases. Every case fails on 0.40.1 first (the «not blocked» lines are guards: they pass there too)."""
    print("=== 0.40.2: two rules of the plugin shown short; heavy bondage - the plugin's scenes refuse in plain words, the core's scene takes it off; the pet is stripped before the lock ===")
    bad = 0
    HEAVY = "busy|Heavy bondage prevents this scene - free your pet of it first"

    def missing(what):
        print("=== 0.40.2: %s: MISSING in this build   FAIL" % what)
        return 1

    def texts_in(funcs, name):
        return [val(a)[1][1:-1] for op, a in funcs[name] for a in a
                if val(a)[0] == "string" and not val(a)[1][1:-1].startswith("[ServitudeNet]")]

    def has(funcs, name, text):
        return any(text in s for s in texts_in(funcs, name))

    print("--- the plugin's rules: «Sell yourself» and «Humiliate yourself»")
    f = load(deals) if deals else {}
    if "MPN_RuleName" not in f or "MPN_RuleRenames" not in f:
        bad += missing("pc_DealsQuest.MPN_RuleName / MPN_RuleRenames")
    else:
        own = {23: "Carry your weight (sell yourself)", 24: "Skooma", 28: "Sex with your spouse", 29: "Solo show", 30: "Humiliate yourself (towns)", 31: "No food"}
        base = {"self.DealName": lambda s, i: own.get(i, "deal %d" % i), "self.DealInstant": lambda s, i: i in (28, 29)}
        sim = Sim(f, base)
        bad += line("shown: the two short; the trick by its name; the rest as the plugin names them",
                    [sim.call("MPN_RuleName", {"id": i}) for i in (23, 30, 24, 28, 31)], ["Sell yourself", "Humiliate yourself", "Skooma", "Sex", "No food"])
        bad += line("the pairs the bridge carries over", Sim(f, dict(arrays(), **base)).call("MPN_RuleRenames", {}),
                    ["Carry your weight (sell yourself)|Sell yourself", "Humiliate yourself (towns)|Humiliate yourself"])
        real = Sim(f, dict(strings(), **{"get:self.NUM_DEALS": lambda: 33, "self.DealInstant": lambda s, i: i in (28, 29)}))   # over the plugin's REAL table of names
        bad += line("found by the short name and by the old one - no other rule matches a short one by the loose search",
                    [real.call("DealIdByName", {"nm": n}) for n in ("Sell yourself", "Humiliate yourself", "Carry your weight (sell yourself)",
                                                                   "Humiliate yourself (towns)", "Gag", "Sex", "No such rule")],
                    [23, 30, 23, 30, 1, 28, 0])
        def rule_block(i, barred, weight=1):
            """pc_DealsQuest.MPN_DealBlockReason over a rule whose name stands in the repeat window: everything but the window is answered by stand-ins."""
            shown = {23: "Sell yourself", 30: "Humiliate yourself"}
            sim = Sim(f, dict(memory({"MPN_Barred": barred}), **base))
            sim.stubs.update({"self.MPN_RuleName": lambda s, i_: shown.get(i_) or own.get(i_, "deal %d" % i_), "self.DealUsable": lambda s, i_: True,
                              "self.MPN_DealBlocked": lambda s, i_: "", "self.InCityOrHome": lambda s: True})
            return sim.call("MPN_DealBlockReason", {"id": i, "::DealWeight_var": [weight] * 40})
        bad += line("0.42.0: the rules' own block says nothing of the repeat window any more - a rule switched off in the plugin's MCM is still named as the owner knows it",
                    [rule_block(23, ["deal|Carry your weight (sell yourself)"]), rule_block(23, ["deal|Sell yourself"]), rule_block(30, ["deal|Humiliate yourself"]),
                     rule_block(23, ["deal|Sell yourself"], 0)],
                    ["", "", "", "off|'Sell yourself' cannot be used right now"])
        slots = Sim(f, dict(base, **{"get:self.MAX_SLOTS": lambda: 10, "self.SlotText": lambda s, i: "5 h left"}))
        bad += line("«Rules on the pet»: the owner's names",
                    slots.call("MPN_DealsText", {"slotDeal": [23, 30] + [0] * 8, "slotPhase": [1, 2] + [0] * 8}),
                    "Sell yourself - 5 h left; Humiliate yourself - no longer in effect, awaiting your word")
        bad += line("the rule-phase messages to the bridge (ran out / broke / closed by itself) carry the owner's name",
                    [calls_in(f, n).count("self.MPN_RuleName") for n in ("MPNNotifyDealPhase", "MPNNotifyDealClosed")]
                    + ["self.DealName" in calls_in(f, n) for n in ("MPNNotifyDealPhase", "MPNNotifyDealClosed")], [1, 1, False, False])
        bad += line("the core's table is still asked by the plugin's own names (the device rules it took over)", "self.DealName" in calls_in(f, "MPN_DealOurs"), True)
        bad += line("a rule switched off in the plugin's MCM is named as the owner knows it",
                    Sim(f, base).call("MPN_DealBlockReason", {"id": 23, "::DealWeight_var": [0] * 34}), "off|'Sell yourself' cannot be used right now")

    print("--- the owner's names travel: the actions and the lists of the bridge")
    f = load(actions) if actions else {}
    if "PutRule" not in f or "CompleteRule" not in f:
        bad += missing("MPN_Actions.PutRule / CompleteRule")
    else:
        for fn in ("PutRule", "CompleteRule"):
            bad += line("%s asks the plugin for the owner's name, never for its own" % fn,
                        ["self.MPN_RuleName" in calls_in(f, fn), "self.DealName" in calls_in(f, fn)], [True, False])
    f = load(bridge) if bridge else {}
    if "PublishRulesNow" not in f:
        bad += missing("MPN_Bridge.PublishRulesNow")
    else:
        bad += line("the rules on the pet are listed under the owner's names",
                    ["self.MPN_RuleName" in calls_in(f, "PublishRulesNow"), "self.DealName" in calls_in(f, "PublishRulesNow")], [True, False])
        bad += line("the carrying-over of an old save: under a NEW flag (the old one already stands in his save), fed by the plugin's pairs",
                    ["self.MPN_RuleRenames" in calls_in(f, "PublishSnapshot"), has(f, "PublishSnapshot", "MPN_KeysMigrated|renames2")], [True, True])
    f = load(blocks) if blocks else {}
    if "RenameEvent" in f:
        st = {"MPN_Hist": ["deal|Carry your weight (sell yourself)|1.5", "deal|Skooma|2.0"], "MPN_Off|rule|Carry your weight (sell yourself)": 1,
              "MPN_CD|rule|Humiliate yourself (towns)": 2, "MPN_CDAt|rule|Humiliate yourself (towns)": 5.0}
        sim = Sim(f, dict(memory(st), **strings(), **{"Debug.Trace": lambda *a: None}), obj="MPN_Blocks")
        sim.run("RenameEvent", {"kind": "rule", "histKind": "deal", "pair": "Carry your weight (sell yourself)|Sell yourself"})
        sim.run("RenameEvent", {"kind": "rule", "histKind": "deal", "pair": "Humiliate yourself (towns)|Humiliate yourself"})
        bad += line("RenameEvent as the bridge calls it for the rules: the switch, the cooldowns, the history",
                    [st.get("MPN_Off|rule|Sell yourself"), "MPN_Off|rule|Carry your weight (sell yourself)" in st, st.get("MPN_CD|rule|Humiliate yourself"),
                     st.get("MPN_CDAt|rule|Humiliate yourself"), st["MPN_Hist"]],
                    [1, False, 2, 5.0, ["deal|Sell yourself|1.5", "deal|Skooma|2.0"]])

    print("--- heavy bondage on the pet: the scenes refuse in plain words")
    f = load(blocks) if blocks else {}
    if "HeavySceneBlock" not in f:
        bad += missing("MPN_Blocks.HeavySceneBlock")
    else:
        bad += line("the one refusal for every scene", Sim(f, {}).run("HeavySceneBlock"), HEAVY)
        bad += line("...a temporary block (the code of 'busy'), said to the owner in the word of a scene", [HEAVY.split("|")[0], HEAVY.split("|", 1)[1][:1].isupper(), "player" in HEAVY],
                    ["busy", True, False])
    f = load(scenes) if scenes else {}
    if "SceneBlockReason" not in f:
        bad += missing("MPN_Scenes.SceneBlockReason")
    else:
        def scene_block():
            return Sim(f, {"self.NightRunning": lambda s: False, "self.StartPending": lambda s: False, "self.SceneBarred": lambda s, n: False,
                           "self.InInnCommonRoom": lambda s: True, "self.Zadc": lambda s: "ZC",
                           "StorageUtil.GetIntValue": lambda who, key, default=0: 0}).run("SceneBlockReason")
        asked = [c for n in ("SceneBlockReason", "Launch", "OnUpdate") for c in calls_in(f, n) if c in ("SN_Rules.HeavyWorn", "MPN_Blocks.HeavySceneBlock")]
        bad += line("the core's scene is NOT blocked by heavy bondage (his second word of 2026-12-25): neither in its lists nor after the talk - it is taken off instead",
                    [asked, scene_block()], [[], ""])
    f = load(eventmanager) if eventmanager else {}
    if "MPN_EventBlockReason" not in f:
        bad += missing("pp_eventManager.MPN_EventBlockReason")
    else:
        def why(heavy, can=True):
            return Sim(f, {"self.MPN_EventBarred": lambda s, n: False, "self.MPN_EventStartsHere": lambda s, e: True, "get:e.eventName": lambda: "Walkies",
                           "SN_Rules.HeavyWorn": lambda: heavy, "self.MPN_CanStartAI": lambda s, e: can, "MPN_Blocks.HeavySceneBlock": lambda: HEAVY}).call("MPN_EventBlockReason", {"e": "EV"})
        bad += line("a scene of the plugin under heavy bondage: the reason - the plugin starts none of its scenes then (its own canStartEvent)", why(True, False), HEAVY)
        bad += line("...without heavy bondage the scene may begin", why(False), "")
        bad += line("...any other reason of the plugin keeps its text", why(False, False), "busy|it cannot start right now")
    f = load(actions) if actions else {}
    if "StartEvent" not in f:
        bad += missing("MPN_Actions.StartEvent")
    else:
        real_blocks = own_tables(load(blocks)) if blocks else None      # 0.41.2: the row's fields are read by the REAL core - a stand-in for StName hid the defect of 0.40.0

        def start(heavy):
            said = []
            stubs = dict(strings(), **{"MPN_State.GuardOk": lambda who: True, "MPN_State.Em": lambda: "EM", "self.Pet": lambda s: "PET",
                     "self.MPN_EventRow": lambda s, n: "Walkies|town||Walkies - line|Walkies - line",
                     "MPN_Blocks.CoreBlock": lambda kind, name, tags: "",
                     "MPN_Blocks.RowTags": lambda row: "town", "MPN_Blocks.RowCode": lambda row: "", "self.NightRunning": lambda s: False,
                     "self.StartPending": lambda s: False,
                     "get:em.eventRunning": lambda: False, "SN_Rules.HeavyWorn": lambda: heavy, "MPN_Blocks.Trace": lambda *a: None,
                     "MPN_Blocks.BlockText": lambda block: block.split("|", 1)[1], "MPN_Blocks.HeavySceneBlock": lambda: HEAVY,
                     "MPN_Events.SendFeedback": lambda text, who, pet: said.append(text), "self.NoteActivity": lambda s, *a: None,
                     "self.RegisterForSingleUpdate": lambda s, t: said.append("ARMED")})
            env = {"akSpeaker": "OWNER", "asEventName": "Walkies", "mpnPendingEventName": "", "mpnPendingEventOwner": None, "mpnEventWaitTries": 0}
            Sim(f, stubs, linked={"MPN_Blocks": real_blocks} if real_blocks else None).call("StartEvent", env)
            return [said, env["mpnPendingEventName"]]
        bad += line("a call by memory under heavy bondage: refused at once, nothing is set to begin", start(True),
                    [[HEAVY.split("|", 1)[1] + "."], ""])
        bad += line("...without it the scene is set as before", start(False),
                    [["ARMED", "The scene 'Walkies' is set and will begin on its own the moment your talk is over. Lead into it with your own words now."], "Walkies"])

    print("--- the core's scene: heavy bondage off, then the pet stripped, then locked (everything worn but Devious Devices)")
    f = load(scenes) if scenes else {}
    if "StripPet" not in f:
        bad += missing("MPN_Scenes.StripPet")
    else:
        class Piece(object):
            """What the pet wears: an id, the script it carries (Armor / Weapon / Torch / Ammo / Spell), whether it is a Devious Device,
            the slot masks it is found by, the hand it is held in ('left' / 'right') or 'ammo'. Every piece inherits from Form (`parents`):
            the compiled code casts `as Armor`, `as Spell`, `as Form`."""
            def __init__(self, pid, script, isdev=False, masks=(), hand=None):
                self.pid, self.script, self.isdev, self.masks, self.hand = pid, script, isdev, masks, hand
                self.parents = ("Form",)
        def strip(state, dd="DD"):
            worn = {"slots": [p for p in state if p.masks], "ammo": next((p for p in state if p.hand == "ammo"), None)}
            worn.update({k: next((p for p in state if p.hand == k), None) for k in ("left", "right")})
            taken = []
            def unequip(self_, form, prevent, silent):
                taken.append(form.pid)
                worn["slots"] = [p for p in worn["slots"] if p is not form]
                for k in ("left", "right", "ammo"):            # a piece held in both hands leaves both
                    if worn[k] is not None and worn[k].pid == form.pid:
                        worn[k] = None
            stubs = {"SN_Collar.DD": lambda: dd, "Armor.GetMaskForSlot": lambda k: 1 << (k - 30),
                     "SN_Rules.Device": lambda a, lib: lib is not None and a is not None and a.isdev,
                     "self.GetWornForm": lambda self_, mask: next((p for p in worn["slots"] if mask in p.masks), None),
                     "self.UnequipItem": unequip,
                     "self.GetEquippedObject": lambda self_, loc: worn["left"] if loc == 0 else worn["right"],     # 0 - the left hand, 1 - the right (as DD reads them)
                     "PO3_SKSEFunctions.GetEquippedAmmo": lambda pet: worn["ammo"]}
            n = Sim(f, stubs).run("StripPet", {"pet": "PET"})
            return [n, taken, sorted(p.pid for p in worn["slots"]) + [worn[k].pid for k in ("left", "right", "ammo") if worn[k]]]
        A = Piece
        dressed = [A("H1", "Armor", masks=(0x1,)),             # a helmet, slot 30
                  A("A1", "Armor", masks=(0x4, 0x10)),        # a cuirass in two slots, 32 and 34
                  A("S2", "Armor", masks=(0x20,)),            # boots, slot 35
                  A("D1", "Armor", isdev=True, masks=(0x10000,)),   # a DD yoke, slot 46
                  A("D2", "Armor", isdev=True, masks=(0x80,)),      # DD cuffs on the ankles, slot 37
                  A("SH", "Armor", hand="left"), A("WR", "Weapon", hand="right"), A("AM", "Ammo", hand="ammo")]      # a shield, a sword, arrows
        bad += line("clothes, helmet, shield, weapon and arrows come off - the Devious Devices stay; a piece in two slots counts once",
                    strip(dressed), [6, ["H1", "A1", "S2", "SH", "WR", "AM"], ["D1", "D2"]])
        bad += line("a torch in the left hand comes off too (his word); a spell ready in the right hand stays",
                    strip([A("TO", "Torch", hand="left"), A("SP", "Spell", hand="right")]), [1, ["TO"], ["SP"]])
        bad += line("spells in both hands: nothing taken", strip([A("SP", "Spell", hand="left"), A("SP2", "Spell", hand="right")]), [0, [], ["SP", "SP2"]])
        bad += line("a two-handed weapon held in both hands counts once", strip([A("W2", "Weapon", hand="left"), A("W2", "Weapon", hand="right")]), [1, ["W2"], []])
        bad += line("nothing worn: nothing taken", strip([]), [0, [], []])
        bad += line("a Devious Device alone (the collar of the relationship, a gag, boots): it stays",
                    strip([A("D1", "Armor", isdev=True, masks=(0x10000,)), A("D3", "Armor", isdev=True, masks=(0x2,))]), [0, [], ["D1", "D3"]])
        bad += line("no Devious Devices in the game: nothing counts as a device (slot by slot: the cuffs at 37 come before the yoke at 46)",
                    strip(dressed, dd=None), [8, ["H1", "A1", "S2", "D2", "D1", "SH", "WR", "AM"], []])
        bad += line("no player to strip: nothing", Sim(f, {"SN_Collar.DD": lambda: "DD"}).run("StripPet", {"pet": None}), 0)
        order = calls_in(f, "ExecuteNight")
        at = order.index
        bad += line("in the scene, in this order: the devices of OUR heavy rules off, a foreign one given to Devious Devices, the pet stripped, THEN locked",
                    [at("SN_Rules.HideHeavy") < at("SN_Rules.HeavyWorn") < at("self.StoreBondage") < at("self.StripPet") < at("self.LockActor"),
                     [val(a[0])[1] for op, a in f["ExecuteNight"] if op == "propget"], "SN_Rules.UnhideHeavy" not in order[:at("self.LockActor")] and "self.RestoreBondage" not in order[:at("self.LockActor")]],
                    [True, ["zad_DeviousHeavyBondage"], True])
        after = order[at("self.LockActor"):]
        bad += line("...and when the lock fails everything taken off for the scene goes back at once",
                    [after.count("SN_Rules.UnhideHeavy"), after.count("self.RestoreBondage"),
                     after.index("SN_Rules.UnhideHeavy") < after.index("self.RestoreBondage") < after.index("MPN_Blocks.NoteFailed")], [1, 1, True])
        clean = calls_in(f, "MorningCleanup")
        bad += line("at the end of the scene our heavy rules go back on AFTER the unlock (Devious Devices puts its own hidden devices back inside it)",
                    ["SN_Rules.UnhideHeavy" in clean and clean.index("self.UnlockActor") < clean.index("SN_Rules.UnhideHeavy"), clean.count("SN_Rules.UnhideHeavy")], [True, 1])
        bad += line("the owner hears of the stripping in the lines of the scene",
                    [has(f, "ExecuteNight", "is stripped and locked on it, on display"),
                     has(f, "ExecuteNight", "your pet stripped and put on it"), has(f, "Launch", "your pet is stripped and locked on it. Lead into it"),
                     has(f, "SceneNightDesc", "leave your pet stripped and locked on it")], [True] * 4)
        log = [val(a)[1][1:-1] for op, a in f["ExecuteNight"] for a in a if val(a)[0] == "string" and val(a)[1][1:-1].startswith("[ServitudeNet]")]
        after_number = [val(a)[1][1:-1] for op, a in f["ExecuteNight"] for a in a if val(a)[0] == "string" and not val(a)[1][1:-1].startswith("[ServitudeNet]")]
        bad += line("...and the log says how many pieces came off and how many of our heavy devices (the pet's screen stays clean)",
                    [len([s for s in log if "the pet is stripped (" in s]), len([s for s in after_number if "heavy bondage of our rules taken off: " in s])], [1, 1])
    return bad


def tags_410(rules, scenes, blocks, bridge, eventmanager, petquests, ui):
    """0.41.0 (his order of 2026-12-25): tags of events. A tag is a mark of an event, shown on its card - never on its tile; an event
    carries several or none. They ride in the tags field every catalog row has had since 0.14.0: the core reads its own marks there
    ('town' - the sense rule and "Where it starts"; 'instant' - the limit of rules), and the page draws the rest from the 14th field
    of the record. Device - every rule of the core that puts a device on, Heavy besides for the heavy five; Adultery - the event's own
    property in the plugin; Long - HIS list of nine scenes of the plugin (the plugin's own flag «shortEvent = false» says «long» of the
    court visit alone - the bridge builds that row) and the core's scene; Creature - the errand Breeding. The blanket mark 'heavy' of
    every scene of the plugin is gone: nothing read it since 0.20.1, and on the card it would call every scene heavy.
    His second word of the same day: "(adultery)" leaves the names of the four scenes - the tag says it now. The names are the
    plugin's own again, a call by the former name still finds the scene, and an old save's switch, cooldowns and history move under
    the current names by a NEW flag (the old one already stands in his save). Every case reports MISSING on an older build; the
    guards - the core's own readers of the tags, RenameEvent itself - pass on an older build too and are named so."""
    print("=== 0.41.0: tags of events - in the catalog row, in the record of the card; the core's own readers; «(adultery)» leaves the names ===")
    bad = 0

    def missing(what):
        print("=== 0.41.0: %s: MISSING in this build   FAIL" % what)
        return 1

    def texts_in(funcs, name):
        return [val(a)[1][1:-1] for op, a in funcs[name] for a in a
                if val(a)[0] == "string" and not val(a)[1][1:-1].startswith("[ServitudeNet]")]

    def row(name, tags, code, text):
        return name + "|" + tags + "|" + code + "|" + text

    HEAVY5 = ["Armbinder", "Elbowbinder", "Yoke", "Pet suit", "Straitjacket"]
    LONG9 = ["A night out", "A night out with friends", "A stop at an inn", "A stop at an inn with company", "Helping hand",
             "Extra Helping hand", "A Day in the City", "Shop assistant", "Shop display"]      # his list of 2026-12-25; the court visit makes the tenth
    AD4 = ["Extra Helping hand", "Shop display", "A night out with friends", "A stop at an inn with company"]
    SHORT5 = ["Walkies", "Lunch break", "I Need a Drink", "Time in the Pillory", "Time in the Kennel"]

    print("--- the rules of the core: Device, and Heavy for the heavy five")
    f = load(rules) if rules else {}
    if "Tags" not in f:
        bad += missing("SN_Rules.Tags")
    else:
        sim = Sim(f, {}, objname(rules))
        names = [sim.run("Name", {"i": i}) for i in range(sim.run("Count"))]
        bad += line("every rule of the table: device; the heavy five device,heavy; the task rule none",
                    [[sim.run("Tags", {"name": n}) for n in names], len(names)],
                    [["" if n == "Naked" else ("device,heavy" if n in HEAVY5 else "device") for n in names], 21])
        bad += line("a guard: Heavy is the tag of exactly the rules SN_Rules.Heavy names - the five Petplay itself kept for towns",
                    [n for n in names if sim.run("Heavy", {"name": n})], HEAVY5)

    print("--- the core's scene: Long")
    f = load(scenes) if scenes else {}
    if "SceneTags" not in f:
        bad += missing("MPN_Scenes.SceneTags")
    else:
        bad += line("A time on display: the core's mark and long - no 'heavy' any more", Sim(f, {}).run("SceneTags"), "town,long")

    print("--- the scenes of the plugin: Adultery by the event's own property, Long by his list")
    f = load(eventmanager) if eventmanager else {}
    if "MPN_SceneTags" not in f or "MPN_SceneLong" not in f:
        bad += missing("pp_eventManager.MPN_SceneTags / MPN_SceneLong")
    else:
        sim = Sim(f, dict(arrays(), **strings()))
        bad += line("MPN_SceneLong: his nine, and only they (the short five, the court visit, an unknown name - not)",
                    [n for n in LONG9 + SHORT5 + ["Meeting with the Jarl", "No such scene"] if sim.run("MPN_SceneLong", {"name": n})], LONG9)
        held = {}

        def world():
            s = Sim(f, Stubs(held))
            held["sim"] = s
            s.stubs.update(arrays())                 # 0.41.0: MPN_EventByName asks MPN_SceneRenames for the former names - a string array of the engine
            s.stubs.update(strings())
            s.stubs["MPN_Blocks.Row"] = row
            s.stubs["MPN_Blocks.Field"] = field()                             # 0.41.1: a row hands the card the scene's conditions
            s.stubs["MPN_Blocks.Conditions"] = lambda kind, name, text: None      # 0.41.1: a row hands the card the scene's conditions
            s.stubs["MPN_Blocks.Requires"] = lambda kind, name, plugin: None      # 0.41.1: ...and names the mod a scene needs
            s.stubs["PO3_SKSEFunctions.IsPluginFound"] = lambda plugin: True
            s.stubs["self.MPN_EventBlockReason"] = lambda self_, e: ""
            return s

        def tags_of(name, adultery):
            return world().call("MPN_EventRowOf", {"e": Scene("pp_baseEvent", name, adultery)}).split("|")[1]

        bad += line("the four with adultery in the plugin's data: town,adultery,long", [tags_of(n, True) for n in AD4], ["town,adultery,long"] * 4)
        bad += line("long by his list, no adultery: town,long", [tags_of(n, False) for n in LONG9 if n not in AD4], ["town,long"] * 5)
        bad += line("the short five: the core's mark alone - the card shows no tag", [tags_of(n, False) for n in SHORT5], ["town"] * 5)
        bad += line("adultery is asked of the event itself, long of the list: neither stands in for the other",
                    [tags_of("Shop display", False), tags_of("Walkies", True)], ["town,long", "town,adultery"])
        order = ["Walkies", "Shop display", "Extra Helping hand", "A night out", "Helping hand", "A Day in the City", "Shop assistant", "A stop at an inn"]
        rows = world().call("MPN_EventCatalog", {"::eventList_var": [Scene("pp_baseEvent", n, n in AD4) for n in order]})
        bad += line("the catalog: the plugin's own names, each row with its tags",
                    [r.split("|")[0] + "|" + r.split("|")[1] for r in rows],
                    ["Walkies|town", "Shop display|town,adultery,long", "Extra Helping hand|town,adultery,long", "A night out|town,long",
                     "Helping hand|town,long", "A Day in the City|town,long", "Shop assistant|town,long", "A stop at an inn|town,long"])
        bad += line("no scene carries the old blanket mark 'heavy'", [r for r in rows if "heavy" in r.split("|")[1].split(",")], [])
        bad += line("the names are the plugin's own again: the owner sees exactly them",
                    [sim.run("MPN_SceneShownName", {"name": n}) for n in AD4 + ["Walkies"]], AD4 + ["Walkies"])
        bad += line("a former name still leads to the scene",
                    [sim.run("MPN_ScenePlainName", {"shown": n + " (adultery)"}) for n in AD4] + [sim.run("MPN_ScenePlainName", {"shown": "Walkies"})],
                    AD4 + ["Walkies"])
        bad += line("the pairs the bridge carries over: former|current", sim.run("MPN_SceneRenames"), [n + " (adultery)|" + n for n in AD4])
        found = []
        for asked in ("Shop display", "Shop display (adultery)", "Shop assistant"):
            ev = world().call("MPN_EventByName", {"name": asked, "::eventList_var": [Scene("pp_baseEvent", "Shop display", True)]})
            found.append(ev.name if ev else None)
        bad += line("MPN_EventByName: by its name and by its former one; another scene is not found", found, ["Shop display", "Shop display", None])
        bad += line("no text the owner reads says «(adultery)» any more (only the list of the former names keeps the words)",
                    [(n, s) for n in f if n != "MPN_SceneRenames" for s in texts_in(f, n) if "(adultery)" in s], [])

    print("--- the errand Breeding: Creature")
    f = load(petquests) if petquests else {}
    if "MPN_ErrandRow" not in f:
        bad += missing("pc_PetQuests.MPN_ErrandRow")
    else:
        sim = Sim(f, {"self.MPN_ErrandBlockReason": lambda s, k: "", "MPN_Blocks.Row": row})
        bad += line("(kind) -> name|tags of the row: Delivery and Fetch keep the core's mark alone",
                    ["|".join(sim.call("MPN_ErrandRow", {"kind": k}).split("|")[:2]) for k in (1, 2, 5)], ["Delivery|town", "Fetch|town", "Breeding|town,creature"])

    print("--- the court visit; the carrying-over of the four former names")
    f = load(bridge) if bridge else {}
    if "PublishSnapshot" not in f:
        bad += missing("MPN_Bridge.PublishSnapshot")
    else:
        court = None
        for op, a in f["PublishSnapshot"]:
            if op == "callstatic" and val(a[0])[1] + "." + val(a[1])[1] == "MPN_Blocks.Row":
                strs = [val(x)[1][1:-1] for x in a[4:] if val(x)[0] == "string"]
                if strs and strs[0] == "Meeting with the Jarl":
                    court = strs
        bad += line("the row of «Meeting with the Jarl» (the bridge builds it): the core's mark and long", court, ["Meeting with the Jarl", "town,long"])
        # The function as one sequence: every call it makes and, after it, the words it hands the game - so that a block can be read
        # from its flag's first word to its last (the question, then the setting).
        seq = []
        for op, a in f["PublishSnapshot"]:
            if op in ("callstatic", "callmethod"):
                seq.append(val(a[0])[1] + "." + val(a[1])[1] if op == "callstatic" else "self." + val(a[0])[1])
            seq += [val(x)[1][1:-1] for x in a if val(x)[0] == "string"]

        def block(flag):
            if flag not in seq:
                return []
            first = seq.index(flag)
            return seq[first:len(seq) - seq[::-1].index(flag)]
        new = block("MPN_KeysMigrated|renames3")
        old = block("MPN_KeysMigrated|renames")
        scene_call = [i for i in range(len(new)) if new[i:i + 3] == ["MPN_Blocks.RenameEvent", "scene", "event"]]
        bad += line("the carrying-over of the four former names is a block of its own: asked by a NEW flag (the old one already stands in his save), fed by the plugin's pairs, "
                    "the call for scenes after them, and closed by setting the flag",
                    [len(new) > 0, "self.MPN_SceneRenames" in new, len(scene_call) == 1 and new.index("self.MPN_SceneRenames") < scene_call[0] if scene_call else False,
                     new[-2:] == ["StorageUtil.SetIntValue", "MPN_KeysMigrated|renames3"] if new else False],
                    [True, True, True, True])
        bad += line("the old flag's block no longer carries scenes - the trick alone (its pairs, its call)",
                    ["self.MPN_SceneRenames" in old, "scene" in old, "self.MPN_TrickRenames" in old, ["MPN_Blocks.RenameEvent", "trick", "trick"] in [old[i:i + 3] for i in range(len(old))]],
                    [False, False, True, True])

    print("--- the core's own readers of the tags (guards: they passed before and must not change)")
    fb = load(blocks) if blocks else {}
    if "CoreBlock" not in fb:
        bad += missing("MPN_Blocks.CoreBlock")
    else:
        def core(kind, name, tags, st=None):
            stubs = dict(memory(st or {}))
            stubs.update(strings())
            stubs["Debug.Trace"] = lambda *a: None
            stubs["MPN_Blocks.FailedHere"] = lambda n: False
            return Sim(fb, stubs, objname(blocks)).run("CoreBlock", {"kind": kind, "name": name, "tags": tags})
        wild = {"MPN_LocClass": 2, "MPN_Rule|sense": 1}
        full = dict(wild, **{"MPN_MaxRules": 3, "MPN_RulesNow": ["Gag|on|5 h left", "Hood|on|5 h left", "Yoke|on|5 h left"]})
        bad += line("a device rule is no town event: nothing holds it back in the wild", core("rule", "Gag", "device", wild), "")
        bad += line("a scene with the core's mark is still held back in the wild by the sense rule; the rule off - nothing (0.41.0: with the adultery content allowed, or the content switch would hold it first)",
                    [core("scene", "A night out", "town,long", wild),
                     core("scene", "A night out", "town,adultery,long", dict(wild, **{"MPN_Rule|sense": 0, "MPN_Content|adultery": 1}))],
                    ["sense", ""])
        bad += line("a device rule takes a slot of the limit like any rule; only the core's mark 'instant' is free of it",
                    [core("rule", "Blindfold", "device", full), core("trick", "Sex", "instant", full)], ["limit", ""])
        bad += line("'Where it starts' still reads the core's mark alone",
                    [Sim(fb, strings(), objname(blocks)).run("WhereText", {"tags": t}) for t in ("town,adultery,long", "device,heavy", "")],
                    ["A town or a home", "Anywhere", "Anywhere"])
        bad += line("HasTag: a whole word between the commas",
                    [Sim(fb, strings(), objname(blocks)).run("HasTag", {"tags": t, "tag": g}) for t, g in (("device,heavy", "heavy"), ("device,heavy", "device"),
                                                                                                 ("town,long", "adultery"), ("town,long", "long"), ("town", "towns"))],
                    [True, True, False, True, False])

    print("--- the record of the card: the tags as the 14th field, on both answers of the engine")
    f = load(ui) if ui else {}
    b = own_tables(load(blocks)) if blocks else None
    if "EventRecord" not in f or not b or "SplitFields" not in b:
        bad += missing("MPN_UI.EventRecord")
    else:
        SEP = chr(1)

        def record(r, how):
            stubs = dict(memory({}))
            stubs.update(arrays())
            stubs.update(strings(how))
            stubs.update({"SN_Rules.Owns": lambda name: name == "Gag", "SN_Rules.Hours": lambda name: 12, "MPN_Blocks.ReasonOf": lambda k, n, c: "R:" + c})
            return Sim(f, stubs, "MPN_UI", linked={"MPN_Blocks": b}).call("EventRecord", {"r": r, "sep": SEP, "recFast": 0, "recPass": 0, "recSlow": 0})
        for label, how in (("the engine keeps the empty fields", lambda s, delim: str(s).split(delim)),
                           ("an engine that leaves them out", lambda s, delim: [x for x in str(s).split(delim) if x])):
            bad += line("a rule of the core: ... core, its hours, then its tags   (%s)" % label,
                        record("rule|Gag|avail||Gag - line|about Gag|device,heavy|core", how),
                        SEP.join(["rule", "Gag", "avail", "", "r", "R:", "Gag - line", "about Gag", "Anywhere", "0", "0", "core", "12", "device,heavy"]))
            bad += line("an event of the plugin: empty hours, then its tags", record("scene|A night out|scope||t|d|town,long|mp", how),
                        SEP.join(["scene", "A night out", "scope", "", "g", "R:", "t", "d", "A town or a home", "0", "0", "mp", "", "town,long"]))
            bad += line("no tags: the 14th field stands empty", record("errand|Fetch|scope||t|d|town|mp", how),
                        SEP.join(["errand", "Fetch", "scope", "", "g", "R:", "t", "d", "A town or a home", "0", "0", "mp", "", "town"]))

    print("--- what an old save keeps under the four former names moves to the current ones (RenameEvent itself is unchanged - a guard)")
    if "RenameEvent" in fb:
        st = {"MPN_Hist": ["event|Shop display (adultery)|2.0", "event|Walkies|3.0"], "MPN_Off|scene|Shop display (adultery)": 1,
              "MPN_CD|scene|A night out with friends (adultery)": 2, "MPN_CDAt|scene|A night out with friends (adultery)": 5.0}
        sim = Sim(fb, dict(memory(st), **strings(), **{"Debug.Trace": lambda *a: None}), obj="MPN_Blocks")
        pairs = [n + " (adultery)|" + n for n in AD4]
        def kept():
            return [st.get("MPN_Off|scene|Shop display"), "MPN_Off|scene|Shop display (adultery)" in st, st.get("MPN_CD|scene|A night out with friends"),
                    st.get("MPN_CDAt|scene|A night out with friends"), list(st["MPN_Hist"])]
        for p in pairs:
            sim.run("RenameEvent", {"kind": "scene", "histKind": "event", "pair": p})
        got = kept()
        for p in pairs:
            sim.run("RenameEvent", {"kind": "scene", "histKind": "event", "pair": p})
        bad += line("the switch, the cooldowns and the history move; a second time changes nothing", [got, kept()],
                    [[1, False, 2, 5.0, ["event|Shop display|2.0", "event|Walkies|3.0"]]] * 2)
    return bad


def limits_content_410(rules, blocks, bridge, ui):
    """0.41.0, its second part (his order of 2026-12-25): the tags begin to work in the core.
    (1) «Maximum device rules» (Blocks): when as many rules carrying the tag 'device' stand on the pet as this allows, every other
    rule with the tag is blocked (code devlimit) and rules without the tag stay free - the player may want more rules that are not
    mere devices, and there are fewer of those, so they reach the owner's sample more often. The lines of the on-pet list carry
    no tags, so every source hands the tags of its rule to RulesNowAdd and the core keeps the count beside the list; the general
    limit is asked first; the key is MPN_MaxDeviceRules, 0..10, 10 until the player chooses.
    (2) The sub-tab Content of Core: «Allow creature content» and «Allow adultery content», both off until the player allows
    (MPN_Content|creature / MPN_Content|adultery, 1 = allowed, no key = off). The block is the core's - by the tag, for an event
    of any source and kind (MPN_Blocks.ContentBlock inside CoreBlock): grey like «switched off by you», the reason names the
    switch, and the owner hears the refusal of a switched-off event. Mothra's Petplay's own «Allow adultery» is not written by
    us (his word). Every case reports MISSING on an older build or fails by its value there; what passes there too is named so."""
    print("=== 0.41.0: «Maximum device rules» and the Content switches - CoreBlock, the count beside the on-pet list, the texts, the sources, the record ===")
    bad = 0

    def missing(what):
        print("=== 0.41.0: %s: MISSING in this build   FAIL" % what)
        return 1

    f = load(blocks) if blocks else {}
    counted = bool(f) and "DeviceRulesOn" in f and "ContentBlock" in f and len(f.params.get("RulesNowAdd", [])) == 4
    if not counted:
        bad += missing("MPN_Blocks.ContentBlock / DeviceRulesOn / RulesNowAdd with the tags of the rule")
    else:
        def core(kind, name, tags, onpet=(), devon=0, **keys):
            st = {"MPN_RulesNow": list(onpet), "MPN_DeviceRulesOn": devon, "MPN_LocClass": 0}
            st.update(keys)
            stubs = dict(memory(st))
            stubs.update(strings())
            stubs["Debug.Trace"] = lambda *a: None
            stubs["MPN_Blocks.FailedHere"] = lambda n: False
            return Sim(f, stubs, objname(blocks)).run("CoreBlock", {"kind": kind, "name": name, "tags": tags})

        two = dict(onpet=["Gag|Active - 12 h left|active, gagged", "Yoke|Active - 4 h left|active, yoked", "Sell yourself|Active - 3 h left|active, selling yourself"],
                   devon=2)
        held = dict(two, **{"MPN_MaxDeviceRules": 2})
        bad += line("two device rules on the pet and the limit 2: a third device rule is held (devlimit); the rule of the core without the tag and a rule of the plugin are free",
                    [core("rule", "Armbinder", "device,heavy", **held), core("rule", "Naked", "", **held), core("rule", "Humiliate yourself", "", **held)],
                    ["devlimit", "", ""])
        bad += line("the limit 3, or no key (10): nothing is held",
                    [core("rule", "Armbinder", "device,heavy", **dict(two, **{"MPN_MaxDeviceRules": 3})), core("rule", "Armbinder", "device,heavy", **two)],
                    ["", ""])
        bad += line("the limit 0: every device rule is held, the rule without the tag is not",
                    [core("rule", "Gag", "device", **{"MPN_MaxDeviceRules": 0}), core("rule", "Naked", "", **{"MPN_MaxDeviceRules": 0})],
                    ["devlimit", ""])
        bad += line("only rules are held by it: a scene, an errand and a trick are not asked about the device limit, even with the tag",
                    [core("scene", "A time on display", "device", **{"MPN_MaxDeviceRules": 0}), core("errand", "Fetch", "device", **{"MPN_MaxDeviceRules": 0}),
                     core("trick", "Sex", "device", **{"MPN_MaxDeviceRules": 0})],
                    ["", "", ""])
        three = dict(onpet=["Gag|a|b", "Yoke|a|b", "Hood|a|b"], devon=3)
        bad += line("the general limit is asked first: both reached - the card names the general one; the general one not reached - the device limit",
                    [core("rule", "Armbinder", "device,heavy", **dict(three, **{"MPN_MaxRules": 3, "MPN_MaxDeviceRules": 2})),
                     core("rule", "Armbinder", "device,heavy", **dict(three, **{"MPN_MaxRules": 10, "MPN_MaxDeviceRules": 2}))],
                    ["limit", "devlimit"])
        bad += line("a device rule already on the pet is 'active' - held by no limit (a guard of 0.19.0 beside the new one)",
                    core("rule", "Yoke", "device,heavy", **dict(two, **{"MPN_MaxDeviceRules": 1})), "active")

        st = {}
        sim = Sim(f, dict(memory(st), **strings()), objname(blocks))
        sim.run("RulesNowBegin")
        sim.run("RulesNowAdd", {"name": "Gag", "toPlayer": "Active - gagged", "toOwner": "active, gagged", "tags": "device"})
        sim.run("RulesNowAdd", {"name": "Yoke", "toPlayer": "Active - yoked", "toOwner": "active, yoked", "tags": "device,heavy"})
        sim.run("RulesNowAdd", {"name": "Naked", "toPlayer": "Active - naked", "toOwner": "active, naked", "tags": ""})
        sim.run("RulesNowAdd", {"name": "", "toPlayer": "x", "toOwner": "y", "tags": "device"})       # no name: nothing is added (a guard)
        got = [sim.run("DeviceRulesOn"), sim.run("RulesOn"), list(st["MPN_RulesNow"])]
        sim.run("RulesNowBegin")
        bad += line("the count beside the list: zeroed with the list; every rule published with the tag 'device' counts, one without it does not; the lines of the list stay three fields",
                    [got, sim.run("DeviceRulesOn"), sim.run("RulesOn")],
                    [[2, 3, ["Gag|Active - gagged|active, gagged", "Yoke|Active - yoked|active, yoked", "Naked|Active - naked|active, naked"]], 0, 0])

        def at(devon, mx):
            return Sim(f, dict(memory({"MPN_DeviceRulesOn": devon, "MPN_MaxDeviceRules": mx}), **strings()), objname(blocks))

        bad += line("the card: the device limit with its numbers; at 0 its own sentence; the tile is red - a block that clears by itself",
                    [at(2, 2).run("ReasonText", {"code": "devlimit"}), at(0, 0).run("ReasonText", {"code": "devlimit"}),
                     at(2, 2).run("UiClass", {"st": "blocked", "code": "devlimit"})],
                    ["the limit of device rules is reached (2 of 2)", "no device rules are allowed (the limit is 0)", "r"])
        bad += line("the owner: the refusal names the device limit",
                    at(2, 2).run("Refusal", {"kind": "rule", "name": "Armbinder", "code": "devlimit"}),
                    "No new device rule now - your pet already carries all the device rules you allow at once (2 of 2).")

        def chosen(n):
            s = Sim(f, dict(memory({}), **strings()), objname(blocks))
            s.run("SetMaxDeviceRules", {"n": n})
            return s.run("MaxDeviceRules")

        bad += line("the limit of device rules: 10 until chosen; kept inside 0-10 (12 -> 10, -1 -> 0)",
                    [Sim(f, dict(memory({}), **strings()), objname(blocks)).run("MaxDeviceRules"), chosen(12), chosen(-1), chosen(2)],
                    [10, 10, 0, 2])

        both = {"MPN_Content|creature": 1, "MPN_Content|adultery": 1}
        bad += line("content off until allowed (no key): the errand with 'creature' and the scene with 'adultery' are held, each by the tag's own code",
                    [core("errand", "Breeding", "town,creature"), core("scene", "Shop display", "town,adultery,long")], ["creature", "adultery"])
        bad += line("allowed by its switch: free; the switches are separate",
                    [core("errand", "Breeding", "town,creature", **both), core("scene", "Shop display", "town,adultery,long", **both),
                     core("errand", "Breeding", "town,creature", **{"MPN_Content|creature": 1, "MPN_Content|adultery": 0}),
                     core("scene", "Shop display", "town,adultery,long", **{"MPN_Content|creature": 0, "MPN_Content|adultery": 1})],
                    ["", "", "", ""])
        bad += line("one switch on does not open the other tag",
                    [core("scene", "Shop display", "town,adultery,long", **{"MPN_Content|creature": 1}),
                     core("errand", "Breeding", "town,creature", **{"MPN_Content|adultery": 1})],
                    ["adultery", "creature"])
        bad += line("any kind, any source: a trick and a rule of the core with the tag are held too; events without these tags are never asked",
                    [core("trick", "Sex", "creature"), core("rule", "Armbinder", "creature,device,heavy"), core("rule", "Gag", "device,heavy"),
                     core("scene", "A night out", "town,long"), core("trick", "Solo show", "")],
                    ["creature", "creature", "", "", ""])
        bad += line("both tags in one row and both off: creature is named; the tag is found in any case (the game keeps one spelling of a word)",
                    [core("errand", "Both", "adultery,creature"), core("errand", "Breeding", "town,CREATURE")], ["creature", "creature"])
        bad += line("the player's own switch of the event comes first (a guard: code off since the first versions)",
                    core("errand", "Breeding", "town,creature", **{"MPN_Off|errand|Breeding": 1}), "off")
        bad += line("ContentBlock: the code of the switch that is off, or \"\"",
                    [Sim(f, dict(memory({}), **strings()), objname(blocks)).run("ContentBlock", {"tags": t})
                     for t in ("town,creature", "town,adultery,long", "creature,adultery", "device", "")],
                    ["creature", "adultery", "creature", "", ""])
        plain = Sim(f, dict(memory({}), **strings()), objname(blocks))
        bad += line("the card: grey like «switched off by you» (x), and the reason names the switch",
                    [plain.run("ReasonText", {"code": "creature"}), plain.run("ReasonText", {"code": "adultery"}),
                     plain.run("UiClass", {"st": "blocked", "code": "creature"}), plain.run("UiClass", {"st": "blocked", "code": "adultery"}),
                     plain.run("UiClass", {"st": "scope", "code": ""})],
                    ["creature content is off", "adultery content is off", "x", "x", "g"])
        bad += line("the owner hears the refusal of a switched-off event - nothing new goes into the prompt",
                    [plain.run("Refusal", {"kind": "errand", "name": "Breeding", "code": "creature"}),
                     plain.run("Refusal", {"kind": "scene", "name": "Shop display", "code": "adultery"}),
                     plain.run("Refusal", {"kind": "rule", "name": "X", "code": "creature"})],
                    ["The 'Breeding' errand is closed to you - it is not yours to give. Reach for something else this time.",
                     "The 'Shop display' scene is closed to you - it is not yours to call. Reach for something else this time.",
                     "The rule 'X' is closed to you - it is not yours to set. Reach for something else this time."])

    print("--- the sources hand the tags of their rules to the list of the rules on the pet")
    fr = load(rules) if rules else {}
    if "PublishOnPet" not in fr:
        bad += missing("SN_Rules.PublishOnPet")
    else:
        calls = []
        stubs = {"MPN_Blocks.RulesNowAdd": lambda *a: calls.append(a),                # every argument as the compiled call hands it
                 "SN_Rules.Phase": lambda nm: 1 if nm == "Gag" else 0,                # the compiled table runs for real: its names and Tags
                 "SN_Rules.LeftText": lambda nm: "gagged", "StorageUtil.StringListFind": lambda who, key, v: -1}
        Sim(fr, dict(memory({}), **strings(), **stubs), objname(rules)).run("PublishOnPet")
        bad += line("SN_Rules.PublishOnPet: a rule of the core goes into the list with its tags (\"device\")",
                    calls, [("Gag", "Active - gagged", "active, gagged", "device")])

    fb = load(bridge) if bridge else {}
    if "PublishRulesNow" not in fb:
        bad += missing("MPN_Bridge.PublishRulesNow")
    else:
        calls = []
        stubs = {"MPN_Blocks.RulesNowBegin": lambda: None, "MPN_Blocks.RulesViolatedBegin": lambda: None, "SN_Rules.CheckBroken": lambda: False,
                 "SN_Rules.PublishOnPet": lambda: None, "self.Setup": lambda self_: None, "get:d.MAX_SLOTS": lambda: 2,
                 "self.SlotDeal": lambda self_, i: 23 if i == 0 else 0, "self.MPN_RuleName": lambda self_, id: "Sell yourself",
                 "self.MPN_SlotPhase": lambda self_, i: 1, "self.MPN_SlotViolated": lambda self_, i: False, "self.SlotText": lambda self_, i: "selling yourself",
                 "self.MPN_DealTags": lambda self_, id: "heavy", "MPN_Blocks.RulesNowAdd": lambda *a: calls.append(a)}
        Sim(fb, stubs, objname(bridge)).run("PublishRulesNow", {"d": "D"})
        bad += line("the bridge: a rule of the plugin goes into the list with the tags the plugin names (MPN_DealTags), not with the core's",
                    calls, [("Sell yourself", "Active - selling yourself", "active, selling yourself", "heavy")])
        # The reason of an EMPTY list of rules, as one sequence of the calls and the words the function hands the game.
        seq = []
        for op, a in fb["PublishSnapshot"]:
            if op in ("callstatic", "callmethod"):
                seq.append(val(a[0])[1] + "." + val(a[1])[1] if op == "callstatic" else "self." + val(a[0])[1])
            seq += [val(x)[1][1:-1] for x in a if val(x)[0] == "string"]

        def pos(what):
            return next((i for i, s in enumerate(seq) if s.startswith(what)), -1)
        bad += line("an empty list of rules: its reason names the device limit when that holds the rules - asked after the general limit and the dungeon",
                    [pos("device rule limit reached (") >= 0, "MPN_Blocks.DeviceRulesOn" in seq and "MPN_Blocks.MaxDeviceRules" in seq,
                     0 <= pos("rule limit reached (") < pos("you are in a dungeon") < pos("device rule limit reached (")],
                    [True, True, True])

    print("--- the panel's side (MPN_UI): the record of a held event")
    fu = load(ui) if ui else {}
    b = own_tables(load(blocks)) if blocks else None
    if "ReasonLine" not in fu or not b or not counted:
        bad += missing("MPN_UI.ReasonLine over the new codes of MPN_Blocks")
    else:
        SEP = chr(1)

        def record(r, store=None):
            stubs = dict(memory(store or {}))
            stubs.update(arrays())
            stubs.update(strings())
            stubs.update({"SN_Rules.Owns": lambda name: False, "SN_Rules.Hours": lambda name: 12})
            return Sim(fu, stubs, "MPN_UI", linked={"MPN_Blocks": b}).call("EventRecord", {"r": r, "sep": SEP, "recFast": 0, "recPass": 0, "recSlow": 0})

        # A status row has exactly eight fields: kind|name|state|code|text|desc|tags|source - the text is the catalog line, of a blocked event too.
        bad += line("an errand held by a content switch: grey (x), the reason names the switch, its own switch stays on (field 10 = 0), its tags ride as before",
                    record("errand|Breeding|blocked|creature|Breeding - bring a tame animal|about|town,creature|mp"),
                    SEP.join(["errand", "Breeding", "blocked", "creature", "x", "creature content is off", "Breeding - bring a tame animal", "about",
                              "A town or a home", "0", "0", "mp", "", "town,creature"]))
        bad += line("a device rule held by the device limit: red (r) with its numbers",
                    record("rule|Armbinder|blocked|devlimit|Armbinder - bind|about|device,heavy|core", {"MPN_DeviceRulesOn": 2, "MPN_MaxDeviceRules": 2}),
                    SEP.join(["rule", "Armbinder", "blocked", "devlimit", "r", "the limit of device rules is reached (2 of 2)", "Armbinder - bind", "about",
                              "Anywhere", "0", "0", "core", "", "device,heavy"]))
    return bad


def requires_411(rules, scenes, blocks, ui, deals, petquests):
    """0.41.1 (his word of 2026-12-25): «вот у нас есть некоторые ивенты которые скрываются если не установлены доп требования.
    Например breeding, lactacid и т.д. Можно ли вместо скрытия их тоже делать серыми с комментарием вроде "Requires *pluginname*"?
    Если получится без проблем, то сделай так». An event that needs a mod this load order lacks is no longer hidden: it stands
    in the lists grey with «Requires <the mod>». The source declares the requirement while it builds its catalog
    (MPN_Blocks.Requires; the key MPN_Req|<kind>|<name> holds the name of the mod, an empty name clears it); the core reads
    the key in CoreBlock right after the content switches (code missing): grey like «switched off by you», the reason names
    the mod in its own letters, the owner hears the refusal of a closed event - nothing about mods goes into the prompt.
    Sources: the errand Breeding (More Nasty Critters), the rule Lactacid (Milk Mod Economy), the twenty device rules of
    the core (Devious Devices; their cases are in core_rules) and the core's scene (Devious Devices: Contraptions). What
    hides for another reason stays hidden: a deal the author removed, a device with no list in this build of Devious
    Devices. Every case reports MISSING on an older build or fails by its value there."""
    print("=== 0.41.1: «Requires …» instead of hiding - the core's block, the texts, the sources, the record ===")
    bad = 0

    def missing(what):
        print("=== 0.41.1: %s: MISSING in this build   FAIL" % what)
        return 1

    f = load(blocks) if blocks else {}
    real = own_tables(load(blocks)) if blocks and f else None       # MPN_Blocks.Row runs for real under the sources
    if not f or "Requires" not in f or "Required" not in f:
        bad += missing("MPN_Blocks.Requires / Required")
    else:
        def core(kind, name, tags, failed=False, **keys):
            st = {"MPN_LocClass": 0}
            st.update(keys)
            stubs = dict(memory(st))
            stubs.update(strings())
            stubs["Debug.Trace"] = lambda *a: None
            stubs["MPN_Blocks.FailedHere"] = lambda n: failed
            return Sim(f, stubs, objname(blocks)).run("CoreBlock", {"kind": kind, "name": name, "tags": tags})

        def at(store=None):
            return Sim(f, dict(memory({} if store is None else store), **strings()), objname(blocks))     # not `store or {}`: an empty dict is a store too

        need = {"MPN_Req|errand|Breeding": "More Nasty Critters"}
        both = {"MPN_Content|creature": 1, "MPN_Content|adultery": 1}
        gag = {"MPN_Req|rule|Gag": "Devious Devices"}
        night = {"MPN_Req|scene|A time on display": "Devious Devices: Contraptions"}
        bad += line("the errand that needs More Nasty Critters: held (missing) while the mod is away; free without the key; an event without a key is never held",
                    [core("errand", "Breeding", "town,creature", **dict(both, **need)), core("errand", "Breeding", "town,creature", **both),
                     core("errand", "Fetch", "town"), core("rule", "Gag", "device")],
                    ["missing", "", "", ""])
        bad += line("any kind, any source - each by its own key: a rule of the core, a rule of the plugin, the core's scene, a trick",
                    [core("rule", "Gag", "device", **gag), core("rule", "Lactacid", "", **{"MPN_Req|rule|Lactacid": "Milk Mod Economy"}),
                     core("scene", "A time on display", "town,long", **night), core("trick", "Sex with your spouse", "", **{"MPN_Req|trick|Sex with your spouse": "X"})],
                    ["missing"] * 4)
        bad += line("the key is of ONE event: the same name under another kind is free",
                    [core("scene", "Breeding", "town", **need), core("rule", "Breeding", "town", **need)], ["", ""])
        bad += line("the player's own switch comes first; the missing mod - BEFORE the content switches (the mod cannot be replaced by a switch: Breeding without its mod says «Requires …» even while creature content is off)",
                    [core("errand", "Breeding", "town,creature", **dict(need, **{"MPN_Off|errand|Breeding": 1})),
                     core("errand", "Breeding", "town,creature", **need), core("errand", "Breeding", "town,creature", **dict(need, **both)),
                     core("errand", "Breeding", "town,creature"), core("errand", "Breeding", "town,creature", **both)],
                    ["off", "missing", "missing", "creature", ""])
        bad += line("before every block that clears by itself: a scene failed here, a rule on the pet, the pause, the general limit, the device limit, a scene going on",
                    [core("scene", "A time on display", "town,long", failed=True, **night),
                     core("rule", "Gag", "device", **dict(gag, **{"MPN_RulesNow": ["Gag|Active - 12 h left|active, gagged"], "MPN_DeviceRulesOn": 1})),
                     core("rule", "Gag", "device", **dict(gag, **{"MPN_Suspend": 1})),
                     core("rule", "Gag", "device", **dict(gag, **{"MPN_MaxRules": 0})),
                     core("rule", "Gag", "device", **dict(gag, **{"MPN_MaxDeviceRules": 0})),
                     core("errand", "Breeding", "town,creature", **dict(need, **both, **{"MPN_SceneOn": 1})),
                     core("scene", "A time on display", "town,long", **dict(night, **{"MPN_Rule|sense": 1, "MPN_LocClass": 2}))],
                    ["missing"] * 7)

        st = {}
        sim = at(st)
        sim.run("Requires", {"kind": "errand", "name": "Breeding", "plugin": "More Nasty Critters"})
        got = [st.get("MPN_Req|errand|Breeding"), sim.run("Required", {"kind": "errand", "name": "Breeding"}), sim.run("Required", {"kind": "errand", "name": "Fetch"})]
        sim.run("Requires", {"kind": "errand", "name": "Breeding", "plugin": ""})
        bad += line("Requires / Required: the key holds the name of the mod by kind and name; an empty name clears it",
                    [got, sim.run("Required", {"kind": "errand", "name": "Breeding"}), "MPN_Req|errand|Breeding" in st],
                    [["More Nasty Critters", "More Nasty Critters", ""], "", False])

        held = dict(need, **night)
        bad += line("the card: grey like «switched off by you» (x); the reason names the mod in its own letters; without a key - a general sentence",
                    [at(held).run("ReasonOf", {"kind": "errand", "name": "Breeding", "code": "missing"}),
                     at(held).run("ReasonOf", {"kind": "scene", "name": "A time on display", "code": "missing"}),
                     at(held).run("ReasonText", {"code": "missing"}),
                     at(held).run("UiClass", {"st": "blocked", "code": "missing"}), at(held).run("UiClass", {"st": "hidden", "code": "missing"}),
                     at(held).run("UiClass", {"st": "scope", "code": ""})],
                    ["requires More Nasty Critters", "requires Devious Devices: Contraptions", "requires a mod that is not installed", "x", "y", "g"])
        said = [at(held).run("Refusal", {"kind": k, "name": n, "code": "missing"})
                for k, n in (("errand", "Breeding"), ("rule", "Lactacid"), ("scene", "A time on display"), ("trick", "Sex with your spouse"))]
        bad += line("the owner hears the refusal of a closed event - the four kinds",
                    said,
                    ["The 'Breeding' errand is closed to you - it is not yours to give. Reach for something else this time.",
                     "The rule 'Lactacid' is closed to you - it is not yours to set. Reach for something else this time.",
                     "The 'A time on display' scene is closed to you - it is not yours to call. Reach for something else this time.",
                     "The 'Sex with your spouse' trick is closed to you - it is not yours to have. Reach for something else this time."])
        bad += line("...nothing about mods or the game reaches the prompt",
                    [w for w in said if any(x in w.lower() for x in ("mod", "install", "plugin", "load order", "player"))], [])

    print("--- the sources name the mod while they build their catalogs")
    fs = load(scenes) if scenes else {}
    if not fs or "MPN_Blocks.Requires" not in calls_in(fs, "SceneCatalog"):
        bad += missing("MPN_Scenes.SceneCatalog declaring the mod of the core's scene")
    elif real:
        LINE = "A time on display - Have a contraption set up in the inn's common room and leave your pet stripped and locked on it"

        def scene_cat(contraptions):
            reqs = []
            stubs = dict(arrays(), **strings())
            stubs.update({"self.NightRunning": lambda s: False, "self.StartPending": lambda s: False, "self.SceneBarred": lambda s, n: False,
                          "self.InInnCommonRoom": lambda s: True, "self.Zadc": lambda s: "ZC" if contraptions else None,
                          "StorageUtil.GetIntValue": lambda who, key, default=0: 0,
                          "MPN_Blocks.Requires": lambda kind, name, plugin: reqs.append((kind, name, plugin)),
                          "MPN_Blocks.Conditions": lambda kind, name, text: None})      # 0.41.1: the scene's conditions for the card (conditions_411)
            return [Sim(fs, stubs, objname(scenes), linked={"MPN_Blocks": real}).run("SceneCatalog"), reqs]

        bad += line("the core's scene without Devious Devices: Contraptions: its own refusal stands as before, and the mod it needs is declared to the core",
                    scene_cat(False), [["A time on display|town,long|place|You have no contraption of your own to set up here|" + LINE],
                                       [("scene", "A time on display", "Devious Devices: Contraptions")]])
        bad += line("...with the mod: free, and nothing is required", scene_cat(True), [["A time on display|town,long||" + LINE + "|" + LINE], [("scene", "A time on display", "")]])

    fp = load(petquests) if petquests else {}
    if not fp or "MPN_Blocks.Requires" not in calls_in(fp, "MPN_ErrandCatalog"):
        bad += missing("pc_PetQuests.MPN_ErrandCatalog declaring the mod of Breeding")
    elif real:
        def errand_cat(mnc):
            reqs = []
            stubs = dict(arrays(), **strings())
            stubs.update({"self.MPN_ErrandBlockReason": lambda s, k: "",          # the errand's own mechanics are not what this is about
                          "Game.GetModByName": lambda n: 255 if not mnc else 0, "Game.GetLightModByName": lambda n: 65535,   # MoreNastyCritters.esp
                          "MPN_Blocks.Requires": lambda kind, name, plugin: reqs.append((kind, name, plugin))})
            rows = Sim(fp, stubs, objname(petquests), linked={"MPN_Blocks": real}).run("MPN_ErrandCatalog")
            return [tuple(r.split("|")[:4]) for r in rows], reqs

        without = errand_cat(False)
        dl = "Delivery - Have your pet carry a package of yours to someone nearby"
        bad += line("without More Nasty Critters: Breeding is no longer left out - three rows as with the mod, each free by the errand's own mechanics - and the requirement of the third is declared to the core",
                    [without[0][:2], without[0][2], without[1]],
                    [[("Delivery", "town", "", dl), ("Fetch", "town", "", "Fetch - Have your pet bring back a package someone nearby is holding for you")],
                     ("Breeding", "town,creature", "", "Breeding - You bring a tame animal for your pet"),
                     [("errand", "Delivery", ""), ("errand", "Fetch", ""), ("errand", "Breeding", "More Nasty Critters")]])
        with_mod = errand_cat(True)
        bad += line("...with the mod: the same rows, and nothing is required",
                    [[r[:2] for r in with_mod[0]], with_mod[1]],
                    [[("Delivery", "town"), ("Fetch", "town"), ("Breeding", "town,creature")], [("errand", "Delivery", ""), ("errand", "Fetch", ""), ("errand", "Breeding", "")]])

    fd = load(deals) if deals else {}
    if not fd or "MPN_DealMissing" not in fd or "MPN_Blocks.Requires" not in calls_in(fd, "MPN_DealCatalog"):
        bad += missing("pc_DealsQuest.MPN_DealMissing and its catalog declaring the mod of Lactacid")
    elif real:
        names = {23: "Carry your weight (sell yourself)", 24: "Skooma", 25: "Lactacid", 26: "Alcohol", 28: "Sex with your spouse", 29: "Solo show",
                 30: "Humiliate yourself (towns)", 31: "No food", 32: "Only from my hand", 33: "Finish your meal"}

        def dworld(mme, lst="LIST", real_block=False):
            reqs = []
            stubs = dict(arrays(), **strings())
            stubs.update({"self.DealName": lambda s, i: names.get(i, "deal %d" % i), "self.DealKind": lambda s, i: 11 if i == 31 else 1, "get:self.NUM_DEALS": lambda: 33,
                          "Game.GetModByName": lambda n: 255 if not mme else 0,       # MilkModNEW.esp: away / there
                          "self.DealList": lambda s, i: lst, "self.Setup": lambda s: None, "get:self.STRIP_DEAL": lambda: 27,
                          "self.DealInstant": lambda s, i: i in (28, 29), "self.MPN_DealOurs": lambda s, i: i < 23,
                          "self.MPN_DealTags": lambda s, i: "", "self.OfferText": lambda s, i: "offer",
                          "self.HasDeal": lambda s, i: False,
                          "MPN_Blocks.Requires": lambda kind, name, plugin: reqs.append((kind, name, plugin))})
            if not real_block:
                stubs["self.MPN_DealBlockReason"] = lambda s, i: ""
            return Sim(fd, stubs, objname(deals), linked={"MPN_Blocks": real}), reqs

        bad += line("Lactacid without Milk Mod Economy is offered again - it stands grey «Requires …»; with the mod too",
                    [dworld(False)[0].run("MPN_DealOffered", {"id": 25}), dworld(True)[0].run("MPN_DealOffered", {"id": 25})], [True, True])
        bad += line("what hides for another reason still hides: the deal the author removed, «No food», a device with no list in Devious Devices",
                    [dworld(True)[0].run("MPN_DealOffered", {"id": 21}), dworld(True)[0].run("MPN_DealOffered", {"id": 31}),
                     dworld(True, lst=None)[0].run("MPN_DealOffered", {"id": 1}), dworld(True)[0].run("MPN_DealOffered", {"id": 32})],
                    [False, False, False, True])
        bad += line("MPN_DealMissing: the one deal, and only while the mod is away",
                    [[dworld(False)[0].run("MPN_DealMissing", {"id": i}) for i in (25, 24, 26, 21, 1, 32)], dworld(True)[0].run("MPN_DealMissing", {"id": 25})],
                    [["Milk Mod Economy", "", "", "", "", ""], ""])
        bad += line("the plugin's own guard stands as it was: Mothra's Petplay still knows the rule cannot be used, and its own block names the rule - nothing of Milk Mod Economy is asked",
                    [dworld(False)[0].run("MissingRequirement", {"id": 25}),
                     dworld(False, real_block=True)[0].run("MPN_DealBlockReason", {"id": 25, "::DealWeight_var": [10] * 34})],   # the deal's weight: a member variable of the quest
                    ["needs Milk Mod Economy", "busy|'Lactacid' cannot be used right now"])
        sim, reqs = dworld(False)
        got = [[[r.split("|")[0] for r in sim.run("MPN_DealCatalog")], reqs]]
        sim, reqs = dworld(True)
        sim.run("MPN_DealCatalog")
        got.append(reqs)
        bad += line("the rule catalog of the plugin without the mod: Lactacid stands among the rules, its requirement declared, the other rules need nothing; with the mod nothing is required",
                    got,
                    [[["Sell yourself", "Skooma", "Lactacid", "Alcohol", "Humiliate yourself", "Only from my hand", "Finish your meal"],
                      [("rule", "Sell yourself", ""), ("rule", "Skooma", ""), ("rule", "Lactacid", "Milk Mod Economy"), ("rule", "Alcohol", ""),
                       ("rule", "Humiliate yourself", ""), ("rule", "Only from my hand", ""), ("rule", "Finish your meal", "")]],
                     [("rule", "Sell yourself", ""), ("rule", "Skooma", ""), ("rule", "Lactacid", ""), ("rule", "Alcohol", ""),
                      ("rule", "Humiliate yourself", ""), ("rule", "Only from my hand", ""), ("rule", "Finish your meal", "")]])

    print("--- the panel's side (MPN_UI): the record of an event that needs a mod")
    fu = load(ui) if ui else {}
    if "ReasonLine" not in fu or not real or "Required" not in f:
        bad += missing("MPN_UI.ReasonLine over the new code of MPN_Blocks")
    else:
        SEP = chr(1)

        def record(r, store=None):
            stubs = dict(memory({} if store is None else store))
            stubs.update(arrays())
            stubs.update(strings())
            stubs.update({"SN_Rules.Owns": lambda name: False, "SN_Rules.Hours": lambda name: 12})
            return Sim(fu, stubs, "MPN_UI", linked={"MPN_Blocks": real}).call("EventRecord", {"r": r, "sep": SEP, "recFast": 0, "recPass": 0, "recSlow": 0})

        # A status row has exactly eight fields: kind|name|state|code|text|desc|tags|source.
        need = {"MPN_Req|errand|Breeding": "More Nasty Critters", "MPN_Req|rule|Gag": "Devious Devices"}
        bad += line("an errand that needs a mod: grey (x), the reason names the mod in its own letters, its own switch stays on (field 10 = 0), its tags ride as before",
                    record("errand|Breeding|blocked|missing|Breeding - You bring a tame animal for your pet|Breeding - You bring a tame animal for your pet|town,creature|mp", need),
                    SEP.join(["errand", "Breeding", "blocked", "missing", "x", "requires More Nasty Critters", "Breeding - You bring a tame animal for your pet",
                              "Breeding - You bring a tame animal for your pet", "A town or a home", "0", "0", "mp", "", "town,creature"]))
        bad += line("a device rule of the core without Devious Devices: the same; no hours on its card - the rule is not owned while the mod is away (RuleHours)",
                    record("rule|Gag|blocked|missing|Gag - Silence your pet with a gag for 12 hours|Gag - Silence your pet with a gag for 12 hours|device|core", need),
                    SEP.join(["rule", "Gag", "blocked", "missing", "x", "requires Devious Devices", "Gag - Silence your pet with a gag for 12 hours",
                              "Gag - Silence your pet with a gag for 12 hours", "Anywhere", "0", "0", "core", "", "device"]))
    return bad


def conditions_411(blocks, bridge, ui, scenes, eventmanager):
    """0.41.1, his task of 2026-12-25 given before the build: «Нам нужно разделить подсказку блокировки сцен "it does not
    begin here" на "it does not begin here" и "it does not begin at this hour" - в зависимости от конкретной причины.
    Переименовать в карточке ивента "Where it starts" в "Conditions" и помимо места (уже выводится) также выводить точный
    временной промежуток (если его есть). Если его нет (вроде в A time on display нет ограничения по времени), то не
    выводить. Убрать this scene requires specific time and place». The scenes of the plugin carry their place and their
    hours in ONE table of its event manager (read from the plugin's own code: five scenes from the sources, the rest from
    the disassembly of the shipped .pex); the catalog still asks the scene's own check whether it can start, and when it
    cannot the reason is named by the table - outside its hours → code `hour`, otherwise `place` - with the exact
    conditions in the words the owner hears (the vague «it wants its proper place and hour» is gone). The same string is
    handed to the core for the card (MPN_Blocks.Conditions; the record's place field), and «Where it starts» became
    «Conditions». Every case reports MISSING on an older build or fails by its value there."""
    print("=== 0.41.1: the block of a scene - the place or the hour; «Conditions» on the card; no vague hint ===")
    bad = 0

    def missing(what):
        print("=== 0.41.1: %s: MISSING in this build   FAIL" % what)
        return 1

    f = load(blocks) if blocks else {}
    real = own_tables(load(blocks)) if blocks and f else None
    if not f or "Conditions" not in f or "ConditionsOf" not in f:
        bad += missing("MPN_Blocks.Conditions / ConditionsOf")
    else:
        plain = Sim(f, dict(memory({}), **strings()), objname(blocks))
        bad += line("the card: the block of an hour reads «it does not begin at this hour», the block of a place as before; both red - blocks that clear by themselves",
                    [plain.run("ReasonText", {"code": "hour"}), plain.run("ReasonText", {"code": "place"}),
                     plain.run("UiClass", {"st": "blocked", "code": "hour"}), plain.run("UiClass", {"st": "blocked", "code": "place"})],
                    ["it does not begin at this hour", "it does not begin here", "r", "r"])
        st = {}
        sim = Sim(f, dict(memory(st), **strings()), objname(blocks))
        sim.run("Conditions", {"kind": "scene", "name": "Walkies", "text": "outdoors in a walled city, from 8:00 to 20:00"})
        got = [st.get("MPN_Cond|scene|Walkies"), sim.run("ConditionsOf", {"kind": "scene", "name": "Walkies"}), sim.run("ConditionsOf", {"kind": "rule", "name": "Walkies"})]
        sim.run("Conditions", {"kind": "scene", "name": "Walkies", "text": ""})
        bad += line("Conditions / ConditionsOf: the key holds the text by kind and name; an empty text clears it",
                    [got, sim.run("ConditionsOf", {"kind": "scene", "name": "Walkies"}), "MPN_Cond|scene|Walkies" in st],
                    [["outdoors in a walled city, from 8:00 to 20:00", "outdoors in a walled city, from 8:00 to 20:00", ""], "", False])

    # (the scene as the owner names it, where it begins, its hours, an hour inside, an hour outside - None = any hour)
    TABLE = [
        ("Walkies", "outdoors in a walled city", "from 8:00 to 20:00", 12.0, 22.0),
        ("I Need a Drink", "in an inn", "from 20:00 to 4:00", 22.0, 12.0),
        ("Time in the Pillory", "outdoors in a hold capital", "from 8:00 to 18:00", 12.0, 20.0),
        ("Time in the Kennel", "outdoors in Whiterun, Solitude, Markarth, Windhelm or Riften", "", 3.0, None),
        ("A Day in the City", "in a city", "from 9:00 to 16:00", 12.0, 8.0),
        ("Helping hand", "at home", "from 11:30 to 20:00", 15.0, 10.0),
        ("Extra Helping hand", "at home", "from 11:30 to 20:00", 15.0, 10.0),
        ("Lunch break", "outdoors in a city", "from 11:00 to 17:00", 12.0, 18.0),
        ("A night out", "at home", "from 16:15 to 22:00", 18.0, 10.0),
        ("A night out with friends", "at home", "from 16:15 to 22:00", 18.0, 10.0),
        ("Shop assistant", "in a shop", "from 8:30 to 16:00", 12.0, 18.0),
        ("Shop display", "in a shop", "from 8:30 to 16:00", 12.0, 18.0),
        ("A stop at an inn", "in an inn", "from 14:30 to 22:30", 18.0, 10.0),
        ("A stop at an inn with company", "in an inn", "from 14:30 to 22:30", 18.0, 10.0),
    ]
    print("--- the scenes of the plugin: one table of place and hours, read by the refusal and by the card")
    fe = load(eventmanager) if eventmanager else {}
    if not fe or not real or "MPN_SceneRule" not in fe or "MPN_SceneHourWrong" not in fe:
        bad += missing("pp_eventManager.MPN_SceneRule / MPN_SceneConditions / MPN_SceneHourWrong")
    else:
        def em(name, hour, here=False, contraptions=True):
            st = {}
            stubs = dict(memory(st), **strings())
            stubs.update({"get:e.eventName": lambda: name, "get:self.GameHour": lambda: "GV", "self.GetValue": lambda obj: hour,
                          "self.MPN_EventBarred": lambda s, n: False, "self.MPN_EventStartsHere": lambda s, e: here,
                          "self.MPN_CanStartAI": lambda s, e: True, "SN_Rules.HeavyWorn": lambda: False,
                          "self.MPN_EventDesc": lambda s, n: "about " + n.lower(), "self.MPN_SceneTags": lambda s, e: "town",
                          "PO3_SKSEFunctions.IsPluginFound": lambda fn: contraptions})
            return Sim(fe, stubs, objname(eventmanager), linked={"MPN_Blocks": real}), st

        sim = em("Walkies", 12.0)[0]
        bad += line("every scene: its place, and its hours when it has them - the minutes as the clock writes them; a scene the table does not know says nothing",
                    [[sim.call("MPN_SceneConditions", {"name": n}) for n, place, hours, _i, _o in TABLE],
                     [sim.call("MPN_SceneConditions", {"name": n}) for n in ("Breakfast", "No such scene", "")]],
                    [[place + (", " + hours if hours else "") for n, place, hours, _i, _o in TABLE], ["", "", ""]])

        def reason(n, hour, here=False):
            return em(n, hour, here)[0].call("MPN_EventBlockReason", {"e": "EV"})

        timed = [t for t in TABLE if t[4] is not None]
        bad += line("outside its hours: code hour",
                    [reason(n, out).split("|")[0] for n, _p, _h, _i, out in timed], ["hour"] * len(timed))
        bad += line("...the owner hears the exact conditions, and when to call again",
                    [reason("A stop at an inn", 10.0), reason("I Need a Drink", 12.0)],
                    ["hour|The 'A stop at an inn' scene does not begin at this hour - it begins in an inn, from 14:30 to 22:30. Call it again then",
                     "hour|The 'I Need a Drink' scene does not begin at this hour - it begins in an inn, from 20:00 to 4:00. Call it again then"])
        bad += line("inside its hours but not in its place - and a scene of any hour: code place",
                    [reason(n, inside).split("|")[0] for n, _p, _h, inside, _o in timed] + [reason("Time in the Kennel", 3.0).split("|")[0]],
                    ["place"] * (len(timed) + 1))
        bad += line("...the owner hears where to go, the hours too when there are any - no «proper place and hour» any more",
                    [reason("Walkies", 12.0), reason("Time in the Kennel", 3.0)],
                    ["place|The 'Walkies' scene does not begin here - it begins outdoors in a walled city, from 8:00 to 20:00. Say where you two are going, and call it again once you are there",
                     "place|The 'Time in the Kennel' scene does not begin here - it begins outdoors in Whiterun, Solitude, Markarth, Windhelm or Riften. Say where you two are going, and call it again once you are there"])
        bad += line("a scene the table does not know keeps the former general refusal; a scene that starts here has no block",
                    [reason("Breakfast", 12.0), reason("Walkies", 22.0, here=True)],
                    ["place|The 'Breakfast' scene does not begin here - it wants its proper place and hour. Say where you two are going, and call it again once you are there", ""])

        def row_of(n, contraptions=True):
            sim, st = em(n, 12.0, contraptions=contraptions)
            r = sim.call("MPN_EventRowOf", {"e": "EV"})
            return r.split("|")[0], st.get("MPN_Cond|scene|" + n), st.get("MPN_Req|scene|" + n, "")

        bad += line("the catalog row hands the card its conditions; the two scenes that lock a Devious Devices contraption declare the mod they need (asked silently), the rest need nothing",
                    [row_of(n) for n in ("Walkies", "A stop at an inn", "Breakfast", "I Need a Drink", "Time in the Pillory")] +
                    [row_of("I Need a Drink", contraptions=False), row_of("Time in the Pillory", contraptions=False)],
                    [("Walkies", "outdoors in a walled city, from 8:00 to 20:00", ""), ("A stop at an inn", "in an inn, from 14:30 to 22:30", ""),
                     ("Breakfast", None, ""), ("I Need a Drink", "in an inn, from 20:00 to 4:00", ""), ("Time in the Pillory", "outdoors in a hold capital, from 8:00 to 18:00", ""),
                     ("I Need a Drink", "in an inn, from 20:00 to 4:00", "Devious Devices: Contraptions"), ("Time in the Pillory", "outdoors in a hold capital, from 8:00 to 18:00", "Devious Devices: Contraptions")])

    fs = load(scenes) if scenes else {}
    if not fs or "MPN_Blocks.Conditions" not in calls_in(fs, "SceneCatalog"):
        bad += missing("MPN_Scenes.SceneCatalog declaring the conditions of the core's scene")
    elif real:
        said = []
        stubs = dict(arrays(), **strings())
        stubs.update({"self.NightRunning": lambda s: False, "self.StartPending": lambda s: False, "self.SceneBarred": lambda s, n: False,
                      "self.InInnCommonRoom": lambda s: True, "self.Zadc": lambda s: "ZC", "StorageUtil.GetIntValue": lambda who, key, default=0: 0,
                      "MPN_Blocks.Requires": lambda kind, name, plugin: None,
                      "MPN_Blocks.Conditions": lambda kind, name, text: said.append((kind, name, text))})
        Sim(fs, stubs, objname(scenes), linked={"MPN_Blocks": real}).run("SceneCatalog")
        bad += line("the core's scene: in an inn's common room, any hour (its conditions are not derived from its tag)",
                    said, [("scene", "A time on display", "in an inn's common room")])

    fb = load(bridge) if bridge else {}
    if "PublishSnapshot" not in fb:
        bad += missing("MPN_Bridge.PublishSnapshot - the court row")
    else:
        seq = []
        for op, a in fb["PublishSnapshot"]:
            if op in ("callstatic", "callmethod"):
                seq.append(val(a[0])[1] + "." + val(a[1])[1] if op == "callstatic" else "self." + val(a[0])[1])
            seq += [val(x)[1][1:-1] for x in a if val(x)[0] == "string"]
        at = seq.index("MPN_Blocks.Conditions") if "MPN_Blocks.Conditions" in seq else -1
        bad += line("the bridge: the court row hands the card its conditions - inside the walls of a hold capital, any hour",
                    [at >= 0, seq[at + 1:at + 4] if at >= 0 else None],
                    [True, ["scene", "Meeting with the Jarl", "inside the walls of a hold capital"]])

    print("--- the panel's side (MPN_UI): the record of a scene carries its conditions in the place field")
    fu = load(ui) if ui else {}
    if "EventRecord" not in fu or not real or "ConditionsOf" not in f:
        bad += missing("MPN_UI.EventRecord over MPN_Blocks.ConditionsOf")
    else:
        SEP = chr(1)

        def record(r, store=None):
            stubs = dict(memory({} if store is None else store))
            stubs.update(arrays())
            stubs.update(strings())
            stubs.update({"SN_Rules.Owns": lambda name: False, "SN_Rules.Hours": lambda name: 12})
            return Sim(fu, stubs, "MPN_UI", linked={"MPN_Blocks": real}).call("EventRecord", {"r": r, "sep": SEP, "recFast": 0, "recPass": 0, "recSlow": 0})

        # A status row has exactly eight fields: kind|name|state|code|text|desc|tags|source.
        bad += line("a scene that declared its conditions: they stand in the place field, as the source wrote them; a scene that declared none - the tag's place as before; a rule is never asked",
                    [record("scene|A stop at an inn|blocked|hour|A stop at an inn - d|about|town,long|mp", {"MPN_Cond|scene|A stop at an inn": "in an inn, from 14:30 to 22:30"}),
                     record("scene|Walkies|blocked|place|Walkies - d|about|town|mp"), record("rule|Gag|blocked|place|Gag - d|about|town|mp")],
                    [SEP.join(["scene", "A stop at an inn", "blocked", "hour", "r", "it does not begin at this hour", "A stop at an inn - d", "about",
                               "in an inn, from 14:30 to 22:30", "0", "0", "mp", "", "town,long"]),
                     SEP.join(["scene", "Walkies", "blocked", "place", "r", "it does not begin here", "Walkies - d", "about", "A town or a home", "0", "0", "mp", "", "town"]),
                     SEP.join(["rule", "Gag", "blocked", "place", "r", "it does not begin here", "Gag - d", "about", "A town or a home", "0", "0", "mp", "", "town"])])
    return bad


def scene_name_412(blocks, actions):
    """0.41.2 (his run of 0.41.1, 2026-12-25 evening: «проблема у меня сейчас только со сценами MP … сцена не начинается»): since 0.40.0
    MPN_Actions.StartEvent took the scene's name from its CATALOG row with StName - the helper of the STATUS row, whose field 1 is the
    tags there - so every scene of the plugin was queued under its tags («The scene 'town,long' is set…», then «could not start after all»)
    and none has started by the owner's word since 0.40.0. The name is RowName's (field 0). And a scene outside its hours (the source's
    code `hour` since 0.41.1) is refused at once with its exact hours, as place is - not set and failed after the talk.
    0.42.0: `repeat` is not a code of the source any more (the repeat window is the core's block - cut_420 runs it for real).
    Every case runs the REAL MPN_Blocks over a real catalog row: the stand-ins for StName hid the defect for five releases."""
    print("=== 0.41.2: a scene of the plugin is set under its NAME, never under its tags; a scene outside its hours is refused at once ===")
    bad = 0
    fa = load(actions) if actions else {}
    real = own_tables(load(blocks)) if blocks else None
    if not fa or "StartEvent" not in fa or not real:
        print("=== 0.41.2: MPN_Actions.StartEvent over the real MPN_Blocks: MISSING in this build   FAIL")
        return 1
    SET = "The scene '%s' is set and will begin on its own the moment your talk is over. Lead into it with your own words now."
    HOUR = "The 'A stop at an inn' scene does not begin at this hour - it begins in an inn, from 14:30 to 22:30. Call it again then"

    def start(row, code, asked="A Day in the City"):
        said = []
        stubs = dict(arrays(), **strings())
        stubs.update({"MPN_State.GuardOk": lambda who: True, "MPN_State.Em": lambda: "EM", "self.Pet": lambda s: "PET",
                      "self.MPN_EventRow": lambda s, n: row,
                      "MPN_Blocks.CoreBlock": lambda kind, name, tags: said.append("core asks about %s|%s|%s" % (kind, name, tags)) or "",
                      "MPN_Blocks.RowTags": lambda r: "town,long", "MPN_Blocks.RowCode": lambda r: code, "self.NightRunning": lambda s: False,
                      "self.StartPending": lambda s: False, "get:em.eventRunning": lambda: False, "SN_Rules.HeavyWorn": lambda: False,
                      "MPN_Blocks.Trace": lambda *a: None, "MPN_Events.SendFeedback": lambda text, who, pet: said.append(text),
                      "self.NoteActivity": lambda s, what, name: said.append("noted %s %s" % (what, name)),
                      "self.RegisterForSingleUpdate": lambda s, t: said.append("ARMED")})
        env = {"akSpeaker": "OWNER", "asEventName": asked, "mpnPendingEventName": "", "mpnPendingEventOwner": None, "mpnEventWaitTries": 0}
        Sim(fa, stubs, linked={"MPN_Blocks": real}).call("StartEvent", env)
        return [said, env["mpnPendingEventName"]]

    DAY = "A Day in the City|town,long||A Day in the City - a day about town|A Day in the City - a day about town"
    bad += line("a free scene: the core is asked about its NAME, it is noted, armed and announced under its name - never under 'town,long'",
                start(DAY, ""),
                [["core asks about scene|A Day in the City|town,long", "noted event A Day in the City", "ARMED", SET % "A Day in the City"], "A Day in the City"])
    bad += line("the owner may call a scene by a former name - what is set is the name of its row",
                start("Shop display|town,adultery,long||Shop display - line|Shop display - line", "", asked="Shop display (adultery)"),
                [["core asks about scene|Shop display|town,long", "noted event Shop display", "ARMED", SET % "Shop display"], "Shop display"])
    INN = "A stop at an inn|town,long|%s|%s|A stop at an inn - line"
    for code, text in (("hour", HOUR),
                       ("place", "The 'A stop at an inn' scene does not begin here - it begins in an inn, from 14:30 to 22:30. Say where you two are going, and call it again once you are there")):
        bad += line("the row's code %s: refused at once with the row's words - nothing is armed" % code,
                    start(INN % (code, text), code),
                    [["core asks about scene|A stop at an inn|town,long", text + "."], ""])
    bad += line("0.42.0: the code `repeat` in a row is not the source's word any more - the core's block is asked first (its stand-in says yes here), and the scene is set",
                start(INN % ("repeat", "You made this scene not long ago - reach for something else this time"), "repeat"),
                [["core asks about scene|A stop at an inn|town,long", "noted event A stop at an inn", "ARMED", SET % "A stop at an inn"], "A stop at an inn"])
    return bad


def scene_foundered_421(blocks, actions, eventmanager):
    """0.42.1 (his run of 0.42.0, 2026-12-26: «Shop assistant - бот дважды вызвал custom action и ни один из них не начал сцену», and his word
    «нам по идее надо понять не почему он падал, а почему он не отметился в нашем фреймворке как упавший и исправить именно это»).
    A scene that cannot stand up in this place is noted as failed HERE - whichever of our two steps caught it: a scene that was started
    by name and closed at once (the «kick», since 0.12.1), and a scene whose QUEST did not start before the start by name (since 0.41.1 it
    only answered «could not start after all - conditions changed» and stayed in the lists). Changed conditions and the manager's refusal
    are not a failure of the place: the old answer, nothing marked.
    Every case runs the REAL OnUpdate of MPN_Actions → the real StartSceneByName → the real MPN_StartSceneQuest of pp_eventManager (its
    conditions asked for real) → the real SceneFoundered → the REAL MPN_Blocks.NoteFailed over a store."""
    print("=== 0.42.1: a scene that could not stand up is noted as failed HERE by either of the two steps; a changed condition is not ===")
    fa = load(actions) if actions else {}
    real = own_tables(load(blocks)) if blocks else None
    fe = own_tables(load(eventmanager)) if eventmanager else None
    if not (fa and "OnUpdate" in fa and "SceneFoundered" in fa and real and "NoteFailed" in real
            and fe and "MPN_StartSceneQuest" in fe and "MPN_ShopAssistantStartsHere" in fe):
        print("=== 0.42.1: MPN_Actions.OnUpdate / SceneFoundered over the real MPN_StartSceneQuest and MPN_Blocks.NoteFailed: MISSING in this build   FAIL")
        return 1
    bad = 0
    FOUNDERED = "The '%s' scene began but could not find its footing here - this hall lacks what it needs. Try another scene, or have your way with your pet."
    CHANGED = "The scene '%s' could not start after all - conditions changed. Pick from your current scene list."
    TRACE = "scene '%s' failed here (Belethor's General Goods) - blocked until re-enabled"
    EVENTS = {"Shop assistant": Scene("pp_eventShopAssistant", "Shop assistant"), "A Day in the City": Scene("pp_eventADayInTheCity", "A Day in the City")}

    def run(scene="Shop assistant", pending=True, quest_running=False, by_name=True, store=True, hour=12.0, near=True,
            plugin_answer=False, manager="EM", spouse="OWNER", owner="OWNER"):
        """pending: the deferred start of `scene` (the owner's talk is over); not pending: the first «kick» after a start by name.
        quest_running: is the shop's quest running after its start. by_name: does the manager start the scene by name.
        plugin_answer: what A Day in the City's own check answers. store / hour / near: the scene's conditions now.
        manager: the event manager (None - lost). spouse / owner: the manager's owner and the one who gave the word (None - gone)."""
        said, log, trace, st, state = [], [], [], {}, {"running": False}
        stubs = dict(memory(st))
        stubs.update({
            "StorageUtil.FormListHas": lambda w, key, form: form in st.get(key, []),
            "StorageUtil.FormListAdd": lambda w, key, form, allow=True: (st.setdefault(key, []).append(form) if (allow or form not in st.get(key, [])) else -1),
            "Game.GetPlayer": lambda: "PLAYER",
            "self.GetCurrentLocation": lambda obj: "LOC",                 # the player's place - the store, where the scene is noted
            "self.GetName": lambda obj: "Belethor's General Goods",
            "Debug.Trace": lambda text, *a: trace.append(text),
            "Utility.GetCurrentGameTime": lambda: 100.5,
            "Utility.Wait": lambda t: log.append("wait %s" % t),
            "MPN_State.Em": lambda: manager, "MPN_State.IsOn": lambda: True, "MPN_State.IsSuspended": lambda: False,
            "get:em.spouse": lambda: spouse, "get:em.eventRunning": lambda: state["running"], "get:em.lib": lambda: "LOGLIB",
            "self.log": lambda obj, text, *a: log.append("log " + text),
            "self.IsInDialogueWithPlayer": lambda obj: False, "self.NightRunning": lambda obj: False, "self.Pet": lambda obj: "PET",
            "self.ListsStale": lambda obj: log.append("lists stale"),
            "self.RegisterForSingleUpdate": lambda obj, t: log.append("armed %s" % t),
            "MPN_Events.SendFeedback": lambda text, w, pet: said.append(text),
            "MPN_Events.SendEventFoundered": lambda name, w, pet: said.append("event: foundered " + name),
            "MPN_Events.SendEventStarted": lambda name, w, pet: said.append("event: started " + name),
            "MPN_Events.SlotDead": lambda em, name: False,
            "MPN_Blocks.SceneBegan": lambda key, name: log.append("began " + key),
            "MPN_Blocks.SceneEnded": lambda happened: log.append("ended %s" % happened),
            # the plugin's event manager (its real MPN_StartSceneQuest runs) and the scene's quest
            "self.MPN_EventByName": lambda self_, n: EVENTS.get(n),
            "get:::lib_var.player": lambda: "PLAYER", "get:::lib_var.lib": lambda: "LOGLIB",
            "get:shop.pp_storeLocation": lambda: "LRT shop", "self.HasRefType": lambda obj, rt: rt == "LRT shop" and store,
            "self.HasKeyword": lambda obj, kw: kw == "KW city", "self.GetValue": lambda obj: hour, "self.isSpouseNearby": lambda self_: near,
            "get:day.extended": lambda: False, "self.shouldTriggerEnterCity": lambda obj, l: plugin_answer,
            "get:shop.esaq": lambda: "ESQ", "self.start": lambda obj: log.append("quest start"),
            "self.isStarting": lambda obj: False, "self.isRunning": lambda obj: quest_running, "self.warn": lambda obj, msg: log.append("warn"),
            # the start by name
            "self.MPN_ScenePlainName": lambda self_, n: n,
        })

        def start_by_name(self_, n, ignore):
            log.append("startEventByName " + n)
            state["running"] = by_name
            return by_name
        stubs["self.startEventByName"] = start_by_name
        stubs["self.MPN_StartSceneQuest"] = lambda self_, n: Sim(fe, stubs).run(
            "MPN_StartSceneQuest", {"name": n, "::lib_var": "LIB", "::GameHour_var": "GV", "::locTypeCity_var": "KW city"})
        stubs = with_defaults(fa, "OnUpdate", stubs, real=("MPN_Blocks",))
        env = {"mpnPendingCourt": False, "mpnPendingEventName": scene if pending else "", "mpnPendingEventOwner": owner if pending else None,
               "mpnEventWaitTries": 0, "mpnEventKickLeft": 0 if pending else 3,
               "mpnEventAnnounceName": "" if pending else scene, "mpnEventAnnounceOwner": None if pending else owner}
        Sim(fa, stubs, linked={"MPN_Blocks": real}).call("OnUpdate", env)
        return {"said": said, "log": log, "trace": trace, "st": st, "env": env}

    def marks(r, scene):
        # NoteFailed's line to our log, as the compiled code writes it: one string with the marker in front
        return [r["st"].get("MPN_Failed|" + scene), r["st"].get("MPN_FailedKeys"), r["st"].get("MPN_FailedLog"),
                "[ServitudeNet] " + TRACE % scene in r["trace"]]
    NO_MARKS = [None, None, None, False]

    r = run()
    bad += line("Shop assistant, its quest does not run (his run of 0.42.0): noted as failed HERE - the place, the key, the journal, our line",
                marks(r, "Shop assistant"), [["LOC"], ["Shop assistant"], ["Shop assistant|Belethor's General Goods|100"], True])
    bad += line("   the owner hears the foundered report (the event and the text of 0.12.1) - never «conditions changed»",
                [r["said"], any("conditions changed" in s for s in r["said"])], [["event: foundered Shop assistant", FOUNDERED % "Shop assistant"], False])
    bad += line("   the quest was tried, its failure went to the plugin's log, the lists are marked stale, the pending name is cleared",
                [r["log"], r["env"]["mpnPendingEventName"]], [["quest start", "wait 0.1", "warn", "lists stale"], ""])
    r = run(quest_running=True)
    bad += line("Shop assistant, its quest runs and the manager starts it: nothing is marked, the scene is announced on the first kick",
                [r["said"], marks(r, "Shop assistant"), r["env"]["mpnEventAnnounceName"], r["env"]["mpnEventKickLeft"]],
                [[], NO_MARKS, "Shop assistant", 3])
    bad += line("   the quest's 15 s clean-up is armed, the scene is begun for the core, the lists are marked stale",
                r["log"], ["quest start", "wait 0.1", "armed 15.0", "startEventByName Shop assistant", "began scene|Shop assistant", "armed 5.0", "lists stale"])
    for label, kw in (("the player left the store while the owner talked", dict(store=False)),
                      ("16 h came", dict(hour=16.0)),
                      ("the owner walked away", dict(near=False))):
        r = run(**kw)
        bad += line("0.42.1: Shop assistant, %s - the conditions changed: the old answer, no quest is started, nothing is marked" % label,
                    [r["said"], r["log"], marks(r, "Shop assistant")], [[CHANGED % "Shop assistant"], [], NO_MARKS])
    r = run(quest_running=True, by_name=False)
    bad += line("the manager itself refuses the start by name: the old answer, nothing is marked",
                [r["said"], marks(r, "Shop assistant")], [[CHANGED % "Shop assistant"], NO_MARKS])
    r = run(scene="A Day in the City")
    bad += line("A Day in the City, its own check says no while its conditions still hold - its quest did not start: noted as failed HERE",
                [r["said"], marks(r, "A Day in the City")],
                [["event: foundered A Day in the City", FOUNDERED % "A Day in the City"],
                 [["LOC"], ["A Day in the City"], ["A Day in the City|Belethor's General Goods|100"], True]])
    r = run(scene="A Day in the City", near=False)
    bad += line("A Day in the City, its own check says no because the owner walked away: the old answer, nothing is marked",
                [r["said"], marks(r, "A Day in the City")], [[CHANGED % "A Day in the City"], NO_MARKS])
    r = run(owner=None, spouse=None)
    bad += line("no owner left to tell: nothing is said and nothing is marked (the rule of the kick since 0.12.1)",
                [r["said"], r["st"].get("MPN_FailedKeys")], [[], None])
    # the other step: the scene was started by name and closed at once - the first «kick» (0.12.1 / 0.14.0), now through SceneFoundered
    r = run(pending=False)
    bad += line("a scene that closed at once after its start (the first kick): noted as failed HERE, as before",
                [r["said"], marks(r, "Shop assistant"), "log [ServitudeNet] scene 'Shop assistant' closed itself at once" in r["log"], "ended False" in r["log"],
                 r["env"]["mpnEventAnnounceName"], r["env"]["mpnEventKickLeft"]],
                [["event: foundered Shop assistant", FOUNDERED % "Shop assistant"],
                 [["LOC"], ["Shop assistant"], ["Shop assistant|Belethor's General Goods|100"], True], True, True, "", 0])
    r = run(pending=False, manager=None)
    bad += line("   the same, the event manager lost: the owner is told, the scene is not blamed (as before)",
                [r["said"], marks(r, "Shop assistant"), r["st"].get("MPN_FailedKeys")],
                [["event: foundered Shop assistant", FOUNDERED % "Shop assistant"], NO_MARKS, None])
    return bad


def cut_423(actions, eventmanager):
    """0.42.3 (his word of 2026-12-27 after his test of the scene starts: «Поправить нужно только Shop display как мы уже обсуждали»).
    The intro of the shop scenes («Shop assistant» and «Shop display» - one quest) is the owner's vanilla force greet at stage 10;
    only its line calls startShopkeeperGreet (stage 20, the scene). In his run (Markarth, 27.12) the greet never came - the owner
    stood in SkyrimNet's dialogue package - and the quest waited at 10 until he opened dialogue himself. Since 0.42.3 the second
    and the third «kick» ask MPN_ShopIntroStalled: the running scene is one of the two and its quest runs at stage 10 - the quest's
    own startShopkeeperGreet is called, the kicks end, one line to our log. The first kick, another scene, a quest past 10 or not
    running - nothing. While the owner talks with the player the kick waits, as before."""
    print("=== 0.42.3: the intro of the shop scenes did not come by the second kick - the scene is started without it ===")
    fa = load(actions) if actions else {}
    fe = own_tables(load(eventmanager)) if eventmanager else None
    if not (fa and "OnUpdate" in fa and "MPN_ShopIntroStalled" in fa):
        print("=== 0.42.3: MPN_Actions.MPN_ShopIntroStalled: MISSING in this build   FAIL")
        return 1
    bad = 0
    LINE = "log [ServitudeNet] %s: the owner's intro did not come - the scene is started without it"
    ARMED = lambda log: any(l.startswith("armed") for l in log)       # noqa: E731 - a timer armed for a next kick

    def run(scene="Shop display", left=2, stage=10, running=True, found=True, dialogue=False, alive=True, pending=False):
        """left: kicks left BEFORE this one (3 = the first kick, 2 = the second, 1 = the third). pending: the deferred start
        of the scene runs instead of a kick (the owner's talk is over). stage / running: the scene's quest. found: the
        manager knows the scene. dialogue: the owner is in dialogue with the player. alive: the scene runs."""
        said, log, greet, asked, st = [], [], [], [], {"running": alive and not pending}

        def start_by_name(self_, n, ignore):
            log.append("startEventByName " + n)
            st["running"] = alive
            return True
        stubs = {
            "Game.GetPlayer": lambda: "PLAYER",
            "self.GetCurrentLocation": lambda obj: "LOC", "self.GetName": lambda obj: "Belethor's General Goods",
            "Debug.Trace": lambda text, *a: None,
            "Utility.GetCurrentGameTime": lambda: 100.5, "Utility.Wait": lambda t: None,
            "MPN_State.Em": lambda: "EM", "MPN_State.IsOn": lambda: True, "MPN_State.IsSuspended": lambda: False,
            "get:em.spouse": lambda: "OWNER", "get:em.eventRunning": lambda: st["running"], "get:em.lib": lambda: "LOGLIB",
            "get:::lib_var.player": lambda: "PLAYER", "get:::lib_var.lib": lambda: "LOGLIB",
            "self.log": lambda obj, text, *a: log.append("log " + text),
            "self.IsInDialogueWithPlayer": lambda obj: dialogue, "self.NightRunning": lambda obj: False, "self.Pet": lambda obj: "PET",
            "self.RegisterForSingleUpdate": lambda obj, t: log.append("armed %s" % t),
            "self.ListsStale": lambda obj: log.append("lists stale"),
            "MPN_Events.SendEventStarted": lambda name, w, pet: said.append("event: started " + name),
            "MPN_Events.SlotDead": lambda em, name: False,
            "MPN_Blocks.SceneBegan": lambda key, name: log.append("began " + key),
            "self.MPN_ScenePlainName": lambda self_, n: n,
            "self.GetDistance": lambda obj, other: 100.0,
            "self.EvaluatePackage": lambda obj: log.append("kick"),
            "self.startEventByName": start_by_name,
            # the scene and its quest (the stubs are keyed as the compiled code names the calls - with the case of the source)
            "self.MPN_EventByName": lambda self_, n: (asked.append(n), "SHOP:" + n if found else None)[1],
            "get:shop.esaq": lambda: "ESQ",
            "self.IsRunning": lambda obj: running, "self.GetStage": lambda obj: stage,
            "self.startShopkeeperGreet": lambda obj: greet.append(obj),
        }
        if fe:
            stubs["self.MPN_StartSceneQuest"] = lambda self_, n: Sim(fe, stubs).run(
                "MPN_StartSceneQuest", {"name": n, "::lib_var": "LIB", "::GameHour_var": "GV", "::locTypeCity_var": "KW city"})
        else:
            stubs["self.MPN_StartSceneQuest"] = lambda self_, n: 1
        stubs = with_defaults(fa, "OnUpdate", stubs)
        env = {"mpnPendingCourt": False, "mpnPendingEventName": scene if pending else "", "mpnPendingEventOwner": "OWNER" if pending else None,
               "mpnEventWaitTries": 0, "mpnEventKickLeft": 0 if pending else left, "mpnEventKickName": "" if pending else scene,
               "mpnEventAnnounceName": "" if pending else (scene if left == 3 else ""),
               "mpnEventAnnounceOwner": None if pending or left != 3 else "OWNER"}
        Sim(fa, stubs).call("OnUpdate", env)
        return {"said": said, "log": log, "greet": greet, "asked": asked, "env": env}

    r = run(left=3)
    bad += line("the first kick (~5 s): the scene is announced, one kick, the name is kept for the next kicks, the second is armed",
                [r["said"], r["log"], len(r["greet"]), r["env"]["mpnEventKickLeft"], r["env"]["mpnEventKickName"]],
                [["event: started Shop display"], ["kick", "armed 8.0"], 0, 2, "Shop display"])
    r = run()
    bad += line("the second kick (~13 s), the quest still at 10 (his run of 27.12): the quest's startShopkeeperGreet is called once, the kicks end",
                [len(r["greet"]), r["env"]["mpnEventKickLeft"], r["env"]["mpnEventKickName"], ARMED(r["log"])], [1, 0, "", False])
    bad += line("   one line to our log; nothing new to the owner - he has announced the scene in his own words",
                [r["log"], r["said"]], [["kick", LINE % "Shop display"], []])
    r = run(stage=20)
    bad += line("the second kick, the quest already at 20 (the intro played): nothing is called, the third kick is armed",
                [len(r["greet"]), r["log"], r["env"]["mpnEventKickLeft"], r["env"]["mpnEventKickName"]], [0, ["kick", "armed 8.0"], 1, "Shop display"])
    r = run(running=False)
    bad += line("   the quest does not run: nothing is called", [len(r["greet"]), r["env"]["mpnEventKickLeft"]], [0, 1])
    r = run(found=False)
    bad += line("   the manager does not know the scene: nothing is called", len(r["greet"]), 0)
    r = run(scene="Lunch break")
    bad += line("another scene (Lunch break) at its second kick: the scene is not looked up, nothing is called, the third kick is armed",
                [r["asked"], len(r["greet"]), r["env"]["mpnEventKickLeft"], r["env"]["mpnEventKickName"]], [[], 0, 1, "Lunch break"])
    r = run(scene="Shop assistant")
    bad += line("«Shop assistant» - the same quest: called once, the line names it",
                [len(r["greet"]), LINE % "Shop assistant" in r["log"]], [1, True])
    r = run(left=1)
    bad += line("the third kick (~21 s), the quest still at 10: called once, the kicks end",
                [len(r["greet"]), r["env"]["mpnEventKickLeft"], r["env"]["mpnEventKickName"], ARMED(r["log"])], [1, 0, "", False])
    r = run(left=1, stage=20)
    bad += line("   the quest already at 20: nothing is called, the last kick ends as before - no timer, the name is cleared",
                [len(r["greet"]), r["log"], r["env"]["mpnEventKickLeft"], r["env"]["mpnEventKickName"], ARMED(r["log"])], [0, ["kick"], 0, "", False])
    r = run(dialogue=True)
    bad += line("the owner is in dialogue with the player (the intro may be playing): the kick waits 4 s, nothing is called, the kicks stay",
                [r["log"], len(r["greet"]), r["env"]["mpnEventKickLeft"], r["env"]["mpnEventWaitTries"], r["env"]["mpnEventKickName"]],
                [["armed 4.0"], 0, 2, 1, "Shop display"])
    r = run(alive=False)
    bad += line("a scene that died before the second kick: the kicks and the name are cleared, nothing is called",
                [r["env"]["mpnEventKickLeft"], r["env"]["mpnEventKickName"], len(r["greet"])], [0, "", 0])
    r = run(pending=True)
    bad += line("the start by name keeps the scene's name for the kicks (three armed, the first in 5 s)",
                [r["log"], r["env"]["mpnEventKickLeft"], r["env"]["mpnEventKickName"], r["env"]["mpnEventAnnounceName"]],
                [["startEventByName Shop display", "began scene|Shop display", "armed 5.0", "lists stale"], 3, "Shop display", "Shop display"])
    # the shape of the compiled code
    order = [c for c in calls_in(fa, "OnUpdate") if c in ("self.EvaluatePackage", "self.MPN_ShopIntroStalled")]
    bad += line("in OnUpdate the owner's kick comes first, then the fallback", order, ["self.EvaluatePackage", "self.MPN_ShopIntroStalled"])
    body = calls_in(fa, "MPN_ShopIntroStalled")
    bad += line("the fallback: the scene looked up, the quest asked, its start called, then our line; no waits, no teleports",
                [body[-2:], [c for c in body if c.startswith("Utility.") or c in ("self.MoveTo", "self.EvaluatePackage", "self.setStage")]],
                [["self.startShopkeeperGreet", "self.log"], []])
    return bad


def cut_420(blocks, bridge, actions, deals, owner, events, mcm, rules, scenes, eventmanager, petquests, ui, state):
    """0.42.0 (his word of 2026-12-25, the plan approved through plan mode).
    1. The pending offense («has offended you», PENDING OFFENSE, the action Forgive) is a remnant of the time the mod was only an
       integration: it must not exist anywhere in ServitudeNet. Static: its functions and every channel / key / word of it are gone
       from our scripts and the layer. Executed: pc_Owner.Offense under our AI mode writes nothing; ActivateAIMode drops the two old
       keys; CheckOwnerInitiative is not held by them. A rule Petplay itself fails (its task rules: a count or a deadline, the two
       food rules at the first bite) used to sit «Broken» for three game hours after its end and then raise the offense; now
       pc_DealsQuest.MPNFailClose closes it AT ONCE under AI mode - one event to the owner, one line to the player - and the bridge
       tells the owner the rule FAILED (no verdict word, nothing to forgive), also when the word had to wait for the world.
    2. The repeat window is ONE check of the core: MPN_Blocks.CoreBlock answers `repeat` for a rule, a scene, an errand and a trick
       whose history word is among the last orders; the five copies (SN_Rules, MPN_Scenes, pc_DealsQuest, pc_PetQuests,
       pp_eventManager) are gone. MPN_NoRepeat no longer marks the catalogs stale (the code is computed from the cached rows).
    Every case runs the REAL functions; the reports say MISSING on a build before 0.42.0, and the value cases FAIL on 0.41.2."""
    print("=== 0.42.0: no pending offense anywhere; a rule Petplay fails closes at once; the repeat window is one check of the core ===")
    bad = 0

    def missing(what):
        print("=== 0.42.0: %s: MISSING in this build   FAIL" % what)
        return 1

    def literals(funcs):
        out = []
        for ins in funcs.values():
            for op, args in ins:
                out += [val(a)[1][1:-1] for a in args if val(a)[0] == "string"]
        return out

    fbl = own_tables(load(blocks)) if blocks else None       # MPN_Blocks runs for real under the bridge's and the actions' tests
    fb, fa, fe, fm, fo = (load(p) if p else {} for p in (bridge, actions, events, mcm, owner))
    fd, fr, fsc, fem, fp = (load(p) if p else {} for p in (deals, rules, scenes, eventmanager, petquests))
    fui, fst = load(ui) if ui else {}, load(state) if state else {}

    # ---------------------------------------------------------------- 1. the pending offense is gone
    print("--- the pending offense: nowhere in ServitudeNet")
    gone = [(fb, ["OnMPNOffense", "NotifyOffense", "TestOffense", "WhyNoUrge"]), (fa, ["ForgiveOffense"]),
            (fe, ["SendOffenseEvent", "SendForgivenEvent", "OffenseText", "OffensePhrase", "TypeOffense"])]
    bad += line("its functions are gone: the bridge's handler, pipe, MCM test and the dead WhyNoUrge; ForgiveOffense; the events' senders and dictionaries",
                [[n in f for n in names] for f, names in gone], [[False] * len(names) for f, names in gone])
    ours = {"MPN_Bridge": fb, "MPN_Actions": fa, "MPN_Events": fe, "MPN_MCM": fm, "pc_Owner": fo, "MPN_Blocks": fbl or {}, "MPN_UI": fui, "MPN_State": fst}
    words = ("MPN_Offense", "ServitudeNet_offense", "offended", "forgav", "ForgiveOffense", "offense (debug)", "pending offense", "Pending offense")
    KEYS = ("MPN_OffensePending", "MPN_LastOffense")          # the two keys of the builds before: they may stay in ONE place - the calls that drop them
    left = sorted((s, l) for s, f in ours.items() for l in literals(f) if l not in KEYS and any(w.lower() in l.lower() for w in words))
    bad += line("no channel, event type or word of it is left in our scripts - the MCM's two debug buttons included", left, [])
    key_uses = sorted(set((val(a)[1][1:-1], val(args[0])[1] + "." + val(args[1])[1]) for f in ours.values() for ins in f.values() for op, args in ins
                          if op in ("callstatic", "callmethod") for a in args[4:] if val(a)[0] == "string" and val(a)[1][1:-1] in KEYS))
    bad += line("the two keys of the builds before are handed to nothing but the calls that drop them (0.41.2: the channel name, the publish, four gates, the dictionaries)",
                key_uses, [("MPN_LastOffense", "StorageUtil.UnSetStringValue"), ("MPN_OffensePending", "StorageUtil.UnSetIntValue")])
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

    def read(*parts):
        p = os.path.join(root, *parts)
        return open(p, encoding="utf-8", errors="replace").read() if os.path.isfile(p) else ""
    act_dir = os.path.join(root, "layer", "loyt.servitudenet", "actions")
    yamls = {fn: read("layer", "loyt.servitudenet", "actions", fn) for fn in os.listdir(act_dir)} if os.path.isdir(act_dir) else {}
    bio = read("layer", "loyt.servitudenet", "prompts", "submodules", "character_bio", "0350_petplay_owner.prompt")
    instr = read("layer", "loyt.servitudenet", "prompts", "submodules", "user_final_instructions", "0665_petplay_owner_instructions.prompt")
    manifest = read("layer", "loyt.servitudenet", "manifest.json")
    bad += line("the layer (its files - it is not compiled): no ServitudeNetForgive action and no action calls ForgiveOffense; no PENDING OFFENSE in the owner's bio; "
                "no Forgive in his instructions; the manifest does not offer forgiving",
                ["ServitudeNetForgive.yaml" in yamls, [fn for fn, t in yamls.items() if "ForgiveOffense" in t], "PENDING OFFENSE" in bio or "MPN_OffensePending" in bio,
                 "ServitudeNetForgive" in instr, "forgiv" in manifest.lower()], [False, [], False, False, False])

    print("--- executed: the owner patch, the bridge")
    if "Offense" not in fo:
        bad += missing("pc_Owner.Offense")
    else:
        def offense(ai, has_owner, what="broken deal", weight=3):
            calls, st = [], {"MPN_AI": 1 if ai else 0}
            stubs = dict(memory(st))
            stubs.update({"self.HasOwner": lambda s: has_owner, "self.Lib": lambda s: "LIB", "self.log": lambda lib, text, *a: calls.append("log " + text),
                          "self.Deals": lambda s: "DEALS", "self.QueuePunish": lambda d, w: calls.append("queue " + w),
                          "ModEvent.Create": lambda name: calls.append("event " + name) or 7, "ModEvent.PushString": lambda h, s: None,
                          "ModEvent.PushFloat": lambda h, f: None, "ModEvent.Send": lambda h: calls.append("sent")})
            env = {"what": what, "weight": weight, "::Debt_var": 5}
            Sim(fo, stubs).run("Offense", env)
            return [calls, env["::Debt_var"], st.get("pc_lastOffense"), st.get("pc_offenses")]
        bad += line("AI mode: a failed rule writes nothing - no debt, no punishment queue, no event (it used to send MPN_Offense)", offense(True, True), [[], 5, None, None])
        bad += line("AI mode: an arrest tells the owner nothing either (my call in the plan he approved on 2026-12-25 - pure removal)", offense(True, True, "arrested", 5), [[], 5, None, None])
        bad += line("not in AI mode: Petplay's own punishment stands as it was",
                    offense(False, True), [["log [punish] offense: broken deal (+3, debt 8)", "queue broken deal"], 8, "broken deal", 1])
        bad += line("not in AI mode, no owner: nothing, as before", offense(False, False), [[], 5, None, None])
    if "ActivateAIMode" not in fb or "CheckOwnerInitiative" not in fb:
        bad += missing("MPN_Bridge.ActivateAIMode / CheckOwnerInitiative")
    else:
        def activate(mp):
            st = {"MPN_OffensePending": 1, "MPN_LastOffense": "broken rule"}
            stubs = dict(memory(st))
            stubs.update({"self.OwnerSync": lambda s: None, "MPN_State.HasBond": lambda: False, "MPN_State.Owner": lambda: "OWNER", "MPN_State.BondAdopt": lambda has: None,
                          "self.MPReady": lambda s: mp, "MPN_State.Deals": lambda: "D", "MPN_State.Em": lambda: "EM", "self.SaveChances": lambda s, d, em: None,
                          "self.MPN_FixSave": lambda s, em: None, "self.MPN_FixApply": lambda s, em: None,       # 0.42.2: the button's own writes (cut_422)
                          "MPN_State.PQ": lambda: "PQ", "self.MPWeightsToOne": lambda s, d, em, pq: None, "self.MirrorSuspend": lambda s, who: None,
                          "self.ApplyLaws": lambda s: None, "MPN_State.KeyAI": lambda: "MPN_AI", "self.PublishPetplayFlag": lambda s: None,
                          "MPN_Blocks.KeyRulesSeen": lambda: "MPN_RulesSeen", "self.RegisterForSingleUpdate": lambda s, t: None,
                          "MPN_Events.SendAIEvent": lambda *a: None, "Debug.Notification": lambda *a: None})
            Sim(fb, stubs).run("ActivateAIMode", {"reassert": True})
            return st

        def urge(mp):
            st = {"MPN_Initiative": 4.0, "MPN_DealMenu": "No food - line", "MPN_OffensePending": 1}
            nudged = []
            stubs = dict(memory(st), **strings())
            stubs.update({"MPN_State.IsSuspended": lambda: False, "MPN_State.Owner": lambda: "OWNER", "self.NarrationReady": lambda s, who: True,
                          "self.IsInCombat": lambda obj: False, "self.IsInDialogueWithPlayer": lambda obj: False, "Utility.GetCurrentGameTime": lambda: 100.0,
                          "self.RulesOnPetText": lambda s, d: "", "self.MPReady": lambda s: mp, "self.OwnerNearby": lambda s, who: True,
                          "MPN_State.Deals": lambda: "D", "MPN_State.Em": lambda: "EM", "get:em.eventRunning": lambda: False, "self.isSpouseNearby": lambda obj: True,
                          "self.SendInitiativeNudge": lambda s, who: nudged.append(who)})
            Sim(fb, stubs).run("CheckOwnerInitiative", {"aiActive": True, "::PlayerRef_var": "PET"})
            return nudged
        for mp in (False, True):
            st = activate(mp)
            bad += line("the two keys of the builds before are dropped when the AI mode is (re)applied - at every load%s" % (" (Petplay there)" if mp else ""),
                        [st.get("MPN_OffensePending"), st.get("MPN_LastOffense")], [None, None])
            bad += line("the owner's initiative is not held by a leftover 'MPN_OffensePending' any more%s" % (" (Petplay there)" if mp else ""), urge(mp), ["OWNER"])

    # ---------------------------------------------------------------- a rule Petplay itself fails
    print("--- a rule Petplay itself fails: closed at once, the owner is told it FAILED")
    if "SendDealEvent" not in fe:
        bad += missing("MPN_Events.SendDealEvent")
    else:
        reg = []
        Sim(fe, {"self.GetDisplayName": lambda obj: {"akOwner": "Lydia", "akPet": "Alex"}[obj], "SkyrimNetApi.RegisterEvent": lambda type_, text, who, pet: reg.append((type_, text))},
            "MPN_Events").run("SendDealEvent", {"action": "failed", "deal": "No food", "details": "", "akOwner": "OWNER", "akPet": "PET"})
        bad += line("the history of SkyrimNet gets a fact, not a verdict (0.41.2: the phase's event read «Lydia declared the rule broken: No food (…)»)",
                    reg, [("ServitudeNet_rule", "The rule 'No food' on Alex failed and is closed.")])
    if "OnMPNDealPhase" not in fb or "NarrateDealWord" not in fb or not fe:
        bad += missing("MPN_Bridge.OnMPNDealPhase / NarrateDealWord")
    else:
        def phase(msg, ready=True, ai=True, suspended=False):
            said, reg = [], []
            stubs = dict(strings())
            stubs.update({"MPN_State.IsSuspended": lambda: suspended, "MPN_State.Owner": lambda: "OWNER", "self.NarrationReady": lambda s, who: ready,
                          "MPN_State.PetName": lambda: "Alex", "SkyrimNetApi.DirectNarration": lambda text, who, pet: said.append(text),
                          "self.GetDisplayName": lambda obj: {"akOwner": "Lydia", "akPet": "Alex"}[obj], "SkyrimNetApi.RegisterEvent": lambda type_, text, who, pet: reg.append(text)})
            env = {"strArg": msg, "numArg": 0.0, "aiActive": ai, "wordDuePhase": "", "wordDueDeal": "", "::PlayerRef_var": "PET"}
            Sim(fb, stubs, objname(bridge), linked={"MPN_Events": own_tables(fe)}).run("OnMPNDealPhase", env)
            return [reg, said, [env["wordDuePhase"], env["wordDueDeal"]]]
        FAILED = "Your pet Alex failed the rule 'No food' - it is closed. Reprimand them and punish them (ServitudeNetPunishPet), or let it go."
        bad += line("the phase 'broken': the event and the word of the owner at once - FAILED and closed, nothing about an offense or a decision to make",
                    phase("broken|No food"), [["The rule 'No food' on Alex failed and is closed."], [FAILED], ["", ""]])
        bad += line("the world not ready (a menu): the event now, the word kept for the tick that may speak", phase("broken|No food", ready=False),
                    [["The rule 'No food' on Alex failed and is closed."], [], ["broken", "No food"]])
        bad += line("a rule that ran out: as before - it waits for the owner's word",
                    phase("done|No food"), [["The rule 'No food' on Alex is no longer in effect - it waits for Lydia's word."],
                                            ["The rule 'No food' on your pet Alex is no longer in effect. Close it with ServitudeNetCompleteRule."], ["", ""]])
        bad += line("a rule that closed by itself: the event only", phase("closed|No food"),
                    [["The rule 'No food' ran out of time waiting for Lydia's word and ended on its own."], [], ["", ""]])
        bad += line("the mod suspended / AI mode off: nothing at all", [phase("broken|No food", suspended=True), phase("broken|No food", ai=False)], [[[], [], ["", ""]]] * 2)
    if "DeliverDealWord" not in fb or "DealWordStillDue" not in fb:
        bad += missing("MPN_Bridge.DeliverDealWord / DealWordStillDue")
    else:
        def due(p, listed, name):
            return Sim(fb, strings()).run("DealWordStillDue", {"phase": p, "dealsText": listed, "dueDeal": name})
        bad += line("DealWordStillDue: a failed rule - always (it is closed, it is in no list); a rule that ran out - while it still waits for the word",
                    [due("broken", "", "No food"), due("broken", "No food - 5 h left", "No food"), due("done", "No food - 5 h left", "No food"), due("done", "", "No food"), due("done", "Skooma - 3 h left", "No food")],
                    [True, True, True, False, False])

        def deliver(p, listed, ready=True, suspended=False, owner="OWNER"):
            said = []
            stubs = dict(strings())
            stubs.update({"self.NarrationReady": lambda s, who: ready, "MPN_State.IsSuspended": lambda: suspended, "MPN_State.PetName": lambda: "Alex",
                          "SkyrimNetApi.DirectNarration": lambda text, who, pet: said.append(text), "self.MPN_DealsText": lambda obj: listed})
            env = {"d": "DEALS", "owner": owner, "wordDuePhase": p, "wordDueDeal": "No food", "::PlayerRef_var": "PET"}
            Sim(fb, stubs).run("DeliverDealWord", env)
            return [said, [env["wordDuePhase"], env["wordDueDeal"]]]
        FAILED = "Your pet Alex failed the rule 'No food' - it is closed. Reprimand them and punish them (ServitudeNetPunishPet), or let it go."
        RAN_OUT = "The rule 'No food' on your pet Alex is no longer in effect. Close it with ServitudeNetCompleteRule."
        bad += line("the kept word about a FAILED rule is delivered though the rule is no longer on the pet (0.41.2 dropped it: it was in no list any more)",
                    deliver("broken", ""), [[FAILED], ["", ""]])
        bad += line("...and about a rule that ran out - only while it is still listed", [deliver("done", "No food - 5 h left"), deliver("done", "")],
                    [[[RAN_OUT], ["", ""]], [[], ["", ""]]])
        bad += line("the world not ready, the mod suspended, no owner: the word keeps waiting",
                    [deliver("broken", "", ready=False), deliver("broken", "", suspended=True), deliver("broken", "", owner=None)], [[[], ["broken", "No food"]]] * 3)
        bad += line("wired: the tick hands the kept word to DeliverDealWord", "self.DeliverDealWord" in calls_in(fb, "PublishSnapshot"), True)
    if not all(n in fd for n in ("Tick", "AteSomething", "MPNNotifyDealPhase", "ClearSlot")):
        bad += missing("pc_DealsQuest (Tick / AteSomething / MPNNotifyDealPhase / ClearSlot)")
    else:
        NAMES = {31: "No food", 33: "Finish your meal", 23: "Sell yourself"}
        LINE = "[ServitudeNet] The rule '%s' is failed%s - the rule is closed."
        CLOSED = [[0, 0, 0], [0, 0, 0], [0, 0, 0]]        # a slot closed at once: no deal, no phase, no mark of the phase
        HELD = [[31, 0, 0], [3, 0, 0], [0, 0, 0]]          # a failed rule left to the mod's own talk: the deal, phase 3, no mark

        def deals_world(ai=True, slots=((31, 3, 110.0),), now=100.0, spouse_free=True, mode=0, talk=-1):
            """pc_DealsQuest as Tick and AteSomething see it: three slots of (deal, phase, end); what they do is written to `calls`.
            MPNFailClose, MPNNotifyDealPhase and ClearSlot run for real."""
            calls = []
            st = {"MPN_AI": 1 if ai else 0}
            stubs = dict(memory(st))
            stubs.update({"Utility.GetCurrentGameTime": lambda: now, "Utility.CreateIntArray": lambda n: [0] * n,
                          "self.Setup": lambda s: None, "self.CheckSlot": lambda s, i: None, "self.HasKind": lambda s, k: False,
                          "self.DealKind": lambda s, i: {31: 11, 32: 12, 33: 13}.get(i, 1),
                          "get:::em_var.spouse": lambda: None, "get:::em_var.eventRunning": lambda: False, "get:self.MAX_SLOTS": lambda: 3,
                          "self.SetValue": lambda obj, v: None, "self.GetValueInt": lambda obj: mode, "self.TalkWatch": lambda s, m: None,
                          "self.SpouseFree": lambda s: spouse_free, "self.MPN_RuleName": lambda s, i: NAMES.get(i, "deal %d" % i),
                          "self.DealName": lambda s, i: "vanilla %d" % i, "self.StartTalk": lambda s, ph: calls.append("talk(%d)" % ph),
                          "self.Offense": lambda s, what: calls.append("Offense(%s)" % what), "self.MPNNotifyDealClosed": lambda s, i: calls.append("closed(%d)" % i),
                          "Debug.Notification": lambda t: calls.append("note " + t), "self.log": lambda lib, text, *a: calls.append("log " + text),
                          "StorageUtil.FormListClear": lambda *a: None, "self.CheckFollowLeash": lambda s: None, "self.PunishTick": lambda s: None,
                          "self.CheckMoodTalks": lambda s: False, "self.MaybeOfferPoll": lambda s: None, "self.LeashFrameworkOn": lambda s: False,
                          "self.RegisterForSingleUpdate": lambda s, t: calls.append("every %g" % t),
                          "ModEvent.Create": lambda name: 7, "ModEvent.PushString": lambda h, text: calls.append("push " + text),
                          "ModEvent.PushFloat": lambda h, f: None, "ModEvent.Send": lambda h: calls.append("sent")})
            sd, sp, se = [0, 0, 0], [0, 0, 0], [0.0, 0.0, 0.0]
            for i, (deal, ph, end) in enumerate(slots):
                sd[i], sp[i], se[i] = deal, ph, end
            env = {"::Paused_var": False, "::PunishPending_var": False, "followChain": False, "talkSlot": talk, "::em_var": "EM", "::pc_DealBarter_var": "GV",
                   "::pc_DealTalkMode_var": "MODE", "::lib_var": "LIB", "slotDeal": sd, "slotPhase": sp, "slotEnd": se, "slotLeft": [0] * 3, "slotStrikes": [0] * 3,
                   "slotItem": [None] * 3, "slotItem2": [None] * 3, "slotRend": [None] * 3, "slotRend2": [None] * 3, "mpnNotifiedPhase": [0] * 3}
            return Sim(fd, stubs), env, calls

        def state(env):
            return [env["slotDeal"], env["slotPhase"], env["mpnNotifiedPhase"]]          # the three slot arrays as the tick left them
        FAILED_A = ["push broken|No food", "sent", "note " + LINE % ("No food", ": you ate Apple"), "log [deals] failed, closed at once: vanilla 31: you ate Apple"]
        FAILED_B = ["push broken|No food", "sent", "note " + LINE % ("No food", ""), "log [deals] failed, closed at once: vanilla 31"]

        def tick(**how):
            how = dict(how)
            talk_ends = how.pop("talk_ends", False)
            sim, env, calls = deals_world(**how)
            if talk_ends:               # the mod's own talk ends inside this tick (TalkWatch) - the slot it held is free again
                sim.stubs["self.TalkWatch"] = lambda s, m: sim.frames[-1].__setitem__("talkSlot", -1)
            sim.run("Tick", env)
            return [[c for c in calls if not c.startswith("every ")], state(env)]       # the timer of the next tick is not a case

        bad += line("Tick, AI mode, a rule already failed (phase 3) while its time still runs: ONE event to the owner, the player's line, the slot closed at once (the cause in the line is AteSomething's - below)",
                    tick(), [FAILED_B, CLOSED])
        bad += line("Tick, AI mode, a rule failed at its deadline ten hours ago: the same - no offense, the three game hours of the mod are not waited for",
                    tick(slots=((33, 3, 90.0),)),
                    [["push broken|Finish your meal", "sent", "note " + LINE % ("Finish your meal", ""), "log [deals] failed, closed at once: vanilla 33"], CLOSED])
        bad += line("...the owner far away (the mod's own talk could not run): the owner learns all the same", tick(spouse_free=False), [FAILED_B, CLOSED])
        bad += line("a rule that ran out (phase 2) is untouched: the event, the slot waits for the owner's word as before",
                    tick(slots=((33, 2, 110.0),)), [["push done|Finish your meal", "sent"], [[33, 0, 0], [2, 0, 0], [2, 0, 0]]])
        bad += line("a rule that ran out and whose three hours passed closes by itself as before",
                    tick(slots=((33, 2, 90.0),)), [["push done|Finish your meal", "sent", "closed(0)"], CLOSED])
        bad += line("a failed rule in the slot of a talk that is running is left to the talk", tick(slots=((31, 3, 110.0),), talk=0), [[], HELD])
        bad += line("the odd path - the talk ends inside this tick and the three hours are over: closed as failed, never as an offense",
                    tick(slots=((31, 3, 90.0),), talk=0, mode=3, talk_ends=True), [FAILED_B, CLOSED])
        bad += line("not in AI mode: Petplay's own way - the offense is raised and the slot cleared; no event and no line of ours",
                    tick(ai=False, slots=((31, 3, 90.0),), spouse_free=False), [["Offense(broken deal)"], CLOSED])
        bad += line("not in AI mode, the owner free: the mod's own talk takes the slot, as before",
                    tick(ai=False, slots=((31, 3, 90.0),)), [["talk(3)"], HELD])

        def ate(ai):
            sim, env, calls = deals_world(ai=ai, slots=((31, 1, 110.0),))
            stubs = dict(sim.stubs)
            stubs.update({"self.PetBowl": lambda s: "BOWL", "self.IsFood": lambda p: True, "self.GetName": lambda o: "Apple", "self.IsAlcoholName": lambda s, n: False})
            Sim(fd, stubs).run("AteSomething", dict(env, item="Apple"))
            return [[c for c in calls if not c.startswith("every ")], state(env)]
        bad += line("AteSomething, AI mode: the first bite closes the food rule at once - one event, the line with what was eaten; no «your deal is broken»",
                    ate(True), [FAILED_A, CLOSED])
        bad += line("AteSomething, not in AI mode: the mod's toast and log, the slot stays broken (phase 3), as before",
                    ate(False), [["note You ate Apple - your deal is broken.", "log [deals] broken by eating: vanilla 31"], HELD])

    # ---------------------------------------------------------------- 2. the repeat window is the core's
    print("--- the repeat window: one check of the core (MPN_Blocks.CoreBlock)")
    handed = {"blocks.txt": fbl or {}, "bridge.txt": fb, "deals.txt": fd, "rules.txt": fr, "scenes.txt": fsc, "eventmanager.txt": fem, "petquests.txt": fp,
              "actions.txt": fa, "ui.txt": fui, "owner.txt": fo, "events.txt": fe, "state.txt": fst, "mcm.txt": fm}
    barred_files = sorted(fn for fn, f in handed.items() if "MPN_Barred" in literals(f))
    copies = [("MPN_DealBarred", fd), ("MPN_ErrandBarred", fp), ("MPN_ErrandBarName", fp), ("MPN_EventBarred", fem), ("SceneBarred", fsc)]
    finders = [("StorageUtil.StringListFind" in calls_in(f, fn)) for f, fn in ((fr, "BlockReason"), (fsc, "SceneBlockReason"), (fd, "MPN_DealBlockReason"),
                                                                               (fp, "MPN_ErrandBlockReason"), (fem, "MPN_EventBlockReason")) if fn in f]
    bad += line("static: the list MPN_Barred is read by the core's block and by the bridge that builds it - by nobody else (0.41.2: five more scripts)",
                barred_files, ["blocks.txt", "bridge.txt"])
    bad += line("static: the five copies of the check are gone - their functions and their look into the list",
                [[n in f for n, f in copies], finders], [[False] * 5, [False] * 5])
    bad += line("static: MPN_Actions.StartEvent no longer treats `repeat` as a code of the source", "repeat" in literals({"StartEvent": fa["StartEvent"]}) if "StartEvent" in fa else None, False)
    if not fbl or not all(n in fbl for n in ("HistWord", "CoreBlock", "Refusal", "AddKind")):
        bad += missing("MPN_Blocks.HistWord / CoreBlock / Refusal / AddKind")
    else:
        LAST = {"MPN_NoRepeat": 3, "MPN_Barred": ["deal|No food", "event|Walkies", "errand|Fetch", "trick|Sex", "event|Meeting with the Jarl"]}

        def core(kind, name, tags="", asked=None, **keys):
            st = dict(LAST, **keys)
            stubs = dict(memory(st), **strings())
            stubs["Debug.Trace"] = lambda *a: None
            stubs["MPN_Blocks.FailedHere"] = lambda n: False
            stubs["Utility.GetCurrentGameTime"] = lambda: 100.5
            if asked is not None:
                real_find = stubs["StorageUtil.StringListFind"]
                stubs["StorageUtil.StringListFind"] = lambda who, key, v: asked.append(key) or real_find(who, key, v)
            return Sim(fbl, stubs, objname(blocks)).run("CoreBlock", {"kind": kind, "name": name, "tags": tags})
        bad += line("HistWord: the word of the history for each kind (the bridge builds the list from 'kind|what|time')",
                    [Sim(fbl, {}).run("HistWord", {"kind": k}) for k in ("rule", "scene", "errand", "trick")], ["deal", "event", "errand", "trick"])
        bad += line("the window on and the name among the last orders: repeat - a rule, a scene, an errand and a trick",
                    [core("rule", "No food"), core("scene", "Walkies", "town"), core("errand", "Fetch"), core("trick", "Sex")], ["repeat"] * 4)
        bad += line("looked up by the name the owner knows, never by a former one",
                    [core("trick", "Sex with your spouse"), core("rule", "Sell yourself", MPN_Barred=["deal|Carry your weight (sell yourself)"])], ["", ""])
        bad += line("a rule is looked up as deal|name - not as rule|name (its history word is the deal's)", core("rule", "No food", MPN_Barred=["rule|No food"]), "")
        asked = []
        bad += line("the window switched off (0): the list is not even asked", [core("rule", "No food", MPN_NoRepeat=0, MPN_Barred=["deal|No food"], asked=asked), asked], ["", []])
        asked = []
        bad += line("the window on: one look into the list", [core("rule", "No food", asked=asked), asked], ["repeat", ["MPN_Barred"]])
        bad += line("the core's own reasons come first: the cooldown, the dungeon, a scene that runs, a rule already on the pet",
                    [core("rule", "No food", **{"MPN_CD|rule|No food": 1, "MPN_CDAt|rule|No food": 100.0}), core("rule", "No food", MPN_LocClass=1),
                     core("rule", "No food", MPN_SceneOn=1), core("rule", "No food", MPN_RulesNow=["No food|Active - 5 h left|active"])],
                    ["cooldown", "dungeon", "busy", "active"])
        bad += line("the player's reason on the panel: the words that stood before", Sim(fbl, {}).run("ReasonText", {"code": "repeat"}), "happened recently")

        def refuse(kind, name):
            return Sim(fbl, dict(memory({"MPN_Barred": ["x"]}), **strings())).run("Refusal", {"kind": kind, "name": name, "code": "repeat"})
        bad += line("what the owner is told - a rule / an errand / a trick / a scene / the court visit (the texts approved with the plan)",
                    [refuse("rule", "No food"), refuse("errand", "Fetch"), refuse("trick", "Sex"), refuse("scene", "Walkies"), refuse("scene", "Meeting with the Jarl")],
                    ["The rule 'No food' was set not long ago - reach for something else this time.",
                     "The 'Fetch' errand was given not long ago - reach for something else this time.",
                     "The 'Sex' trick was had not long ago - reach for something else this time.",
                     "The 'Walkies' scene was held not long ago - reach for something else this time.",
                     "The 'Meeting with the Jarl' scene was held not long ago - reach for something else this time."])

        def add(kind, row, source="mp", **keys):
            st = dict(LAST, MPN_StatusLive="MPN_Status", **keys)
            stubs = dict(memory(st), **strings(), **arrays())          # AddKind parses its row by one Split (0.39.0) - the array natives too
            stubs["Debug.Trace"] = lambda *a: None
            stubs["MPN_Blocks.FailedHere"] = lambda n: False
            stubs["Utility.GetCurrentGameTime"] = lambda: 100.5
            Sim(fbl, stubs, objname(blocks)).run("AddKind", {"kind": kind, "rows": [row], "sampled": True, "key": "K", "source": source})
            r = st["K"][0].split("|")
            return r[2] + "|" + r[3]              # the state and the code of the status row
        bad += line("the list: the code of the core's block stands in the row - rule / scene / errand / trick",
                    [add("rule", "No food|||No food - line|No food - line"), add("scene", "Walkies|town||Walkies - line|Walkies - line"),
                     add("errand", "Fetch|town||Fetch - line|Fetch - line"), add("trick", "Sex|||Sex - line|Sex - line")], ["blocked|repeat"] * 4)
        bad += line("the court visit is under the window like every scene (its history entry is written at the order)",
                    add("scene", "Meeting with the Jarl|town,long||Meeting with the Jarl - line|Meeting with the Jarl - line"), "blocked|repeat")
        bad += line("two reasons: the core's repeat comes before the source's own place", add("scene", "Walkies|town|place|it does not begin here|Walkies - line"), "blocked|repeat")
        bad += line("the window off: the source's own reason stands, a free row is available",
                    [add("scene", "Walkies|town|place|it does not begin here|Walkies - line", MPN_NoRepeat=0), add("rule", "No food|||No food - line|No food - line", MPN_NoRepeat=0)],
                    ["blocked|place", "avail|"])
        bad += line("the core's own rules are looked up the same way", add("rule", "Gag|device||Gag - line|Gag - line", source="core", MPN_Barred=["deal|Gag"]), "blocked|repeat")

        if not all(n in fb for n in ("RouteResolve", "StartScene", "StartRule", "StartErrand", "StartTrick")) or "VisitCourt" not in fa:
            bad += missing("MPN_Bridge.RouteResolve / StartScene / StartRule / StartErrand / StartTrick, MPN_Actions.VisitCourt")
        else:
            def route(fn, arg, row, name, store=LAST):
                said = []
                stubs = dict(memory(dict(store)), **strings())
                stubs.update({"MPN_State.GuardOk": lambda who: True, "MPN_Blocks.FindRow": lambda kinds, n, key="": row, "Debug.Trace": lambda *a: None,
                              "MPN_Blocks.FailedHere": lambda n: False,        # the core's block runs for real (linked); this one asks the game for the player's cell
                              "Utility.GetCurrentGameTime": lambda: 100.5,
                              "MPN_Events.SendFeedback": lambda text, who, pet: said.append(text), "self.StartEvent": lambda s, who, n: said.append("StartEvent " + n),
                              "self.PutRule": lambda s, who, n: said.append("PutRule " + n), "self.PutCoreRule": lambda s, who, n: said.append("PutCoreRule " + n),
                              "self.AssignErrand": lambda s, who, n: said.append("AssignErrand " + n), "self.DoTrick": lambda s, who, n: said.append("DoTrick " + n),
                              "self.Launch": lambda s, who, n: said.append("Launch " + n)})
                Sim(fb, stubs, objname(bridge), linked={"MPN_Blocks": fbl}).run(fn, {"akSpeaker": "OWNER", arg: name, "::PlayerRef_var": "PET", "Self": "QUEST"})
                return said

            def row_of(kind, name, tags="", source="mp"):
                return kind + "|" + name + "|avail||" + name + " - line|" + name + " - line|" + tags + "|" + source
            bad += line("the owner's order of a rule / a scene / an errand / a trick that is in the window: refused with the core's words - the source is not asked to start",
                        [route("StartRule", "asRuleName", row_of("rule", "No food"), "No food"), route("StartScene", "asSceneName", row_of("scene", "Walkies", "town"), "Walkies"),
                         route("StartErrand", "asErrandName", row_of("errand", "Fetch", "town"), "Fetch"), route("StartTrick", "asTrickName", row_of("trick", "Sex"), "Sex")],
                        [["The rule 'No food' was set not long ago - reach for something else this time."],
                         ["The 'Walkies' scene was held not long ago - reach for something else this time."],
                         ["The 'Fetch' errand was given not long ago - reach for something else this time."],
                         ["The 'Sex' trick was had not long ago - reach for something else this time."]])
            bad += line("the court visit ordered right after the last one: refused the same way",
                        route("StartScene", "asSceneName", row_of("scene", "Meeting with the Jarl", "town,long"), "Meeting with the Jarl"),
                        ["The 'Meeting with the Jarl' scene was held not long ago - reach for something else this time."])
            bad += line("a name outside the window goes on to its source as before - Petplay's rule, the core's rule, the core's scene, Petplay's scene",
                        [route("StartRule", "asRuleName", row_of("rule", "Skooma"), "Skooma"), route("StartRule", "asRuleName", row_of("rule", "Gag", "device", "core"), "Gag"),
                         route("StartScene", "asSceneName", row_of("scene", "A time on display", "town", "core"), "A time on display"),
                         route("StartScene", "asSceneName", row_of("scene", "Walkies", "town"), "Walkies", dict(LAST, MPN_Barred=["deal|No food"]))],
                        [["PutRule Skooma"], ["PutCoreRule Gag"], ["Launch A time on display"], ["StartEvent Walkies"]])
            said = []
            stubs = dict(memory(dict(LAST)), **strings())
            stubs.update({"MPN_State.GuardOk": lambda who: True, "MPN_State.Deals": lambda: "DEALS", "self.JarlSlot": lambda d: "J9", "self.HoldHere": lambda j: said.append("HoldHere"),
                          "Game.GetPlayer": lambda: "PET", "Debug.Trace": lambda *a: None, "MPN_Events.SendFeedback": lambda text, who, pet: said.append(text),
                          "MPN_Blocks.FailedHere": lambda n: False, "Utility.GetCurrentGameTime": lambda: 100.5})
            Sim(fa, stubs, objname(actions), linked={"MPN_Blocks": fbl}).run("VisitCourt", {"akSpeaker": "OWNER", "::PlayerRef_var": "PET"})
            bad += line("the body of the court visit asks the core too - nothing of the court is touched",
                        said, ["The 'Meeting with the Jarl' scene was held not long ago - reach for something else this time."])
    return bad


class Reads(dict):
    """0.42.2: a stand-in table that also answers a read of a property of ANOTHER object by the member's name, whatever
    variable the compiled code holds the object in (`get:<variable>.<member>` -> readers[member](variable))."""
    def __init__(self, readers, *a, **kw):
        dict.__init__(self, *a, **kw)
        self.readers = readers

    def __getitem__(self, key):
        if key.startswith("get:") and key.rsplit(".", 1)[-1] in self.readers:
            return lambda *a: self.readers[key.rsplit(".", 1)[-1]](key[4:].rsplit(".", 1)[0])
        return dict.__getitem__(self, key)

    def __contains__(self, key):
        return (key.startswith("get:") and key.rsplit(".", 1)[-1] in self.readers) or dict.__contains__(self, key)


def cut_422(deals, bridge, mcm):
    """0.42.2 (his audit of Mothra's Petplay's MCM of 2026-12-26 and his decisions the same day).
    1. «Fix other MP settings» (= MPN_Bridge.ActivateAIMode - also every load with the AI mode and «Re-apply AI mode») closes the six
       settings of Petplay's own MCM that stood outside our panel and our button and interfered with our events: Allow adultery on
       (our start gate MPN_CanStartAI reads it); the per-scene arousal limits neutral (0 / 100 / 0); Petplay's own pause lifted the
       way its MCM lifts it; Default Pet Gear (cuffs / belt / plug) off; potty breaks off; the hangover talk off. The player's values
       are kept once (MPN_CH_*) and returned when the AI mode goes off; the pause is not returned. A suspension another mod holds
       is left alone. Ears and tail are not touched (his word).
    2. Settings that shape our events and sat only in Petplay's MCM are rows of our Settings tab: «No fast travel on the leash /
       errands» (Walkies), the category Rules («Sell yourself: clients»), the category Errands (three heads, eight rows).
    Every case runs the compiled functions; the reports FAIL on 0.42.1 and older (the three functions are missing there).
    How the disassembly names things: the script's properties are «::Name_var», its plain members keep their names (pausedAt,
    slotEnd), a read-only property (MAX_SLOTS) and a property of another object are reads by member name (the table Reads)."""
    print("=== 0.42.2: the button closes the six leaks of Petplay's MCM; Rules and Errands on our Settings tab ===")
    bad = 0
    fd, fb, fm = load(deals) if deals else {}, load(bridge) if bridge else {}, load(mcm) if mcm else {}
    FIX = ("MPN_FixSave", "MPN_FixApply", "MPN_FixRestore")
    EVENTS = [type("E", (object,), {"name": n}) for n in ("Walkies", "Court", "Night")]
    PQD = {"DeviceChance": 40, "MaxDevices": 2, "KeepDevices": False, "GoldMin": 50, "GoldMax": 100, "BookChance": 5, "JewelChance": 2, "PairChance": 25}
    LIMITS = {"pc_arousal_minPet_Walkies": 40, "pc_arousal_maxPet_Walkies": 60, "pc_arousal_minSpouse_Court": 30}
    LIMITS_NOW = {"pc_arousal_minPet_Walkies": 0, "pc_arousal_maxPet_Walkies": 100, "pc_arousal_minSpouse_Court": 0}
    KEPT = {"MPN_CH_allowCheating": 0, "MPN_CH_cuffs": 0, "MPN_CH_belt": 1, "MPN_CH_plug": 1, "MPN_CH_peeWalks": 1, "MPN_CH_hangover": 1,      # as MPN_FixSave keeps them in the cases below
            "MPN_CH_ar|pc_arousal_minPet_Walkies": 40, "MPN_CH_ar|pc_arousal_maxPet_Walkies": 60, "MPN_CH_ar|pc_arousal_minSpouse_Court": 30}
    SWITCHES = ("::PetCuffs_var", "::ChastityBelt_var", "::PetPlug_var", "::PeeWalks_var", "::HangoverTalk_var")
    FIVE = sorted((k, v) for k, v in KEPT.items() if not k.startswith("MPN_CH_ar|"))

    def flags(**over):
        """The script's own variables before a run: every switch the button turns off is ON, nothing is paused, two deals run."""
        m = {k: True for k in SWITCHES}
        m.update({"::Paused_var": False, "pausedAt": 10.0, "gearLocked": False, "::lib_var": "LIB", "slotDeal": [3, 0, 5], "slotEnd": [10.0, 0.0, 20.0]})
        m.update(over)
        return m

    def fix(st, events=EVENTS, pqv=None):
        """The deals script over one StorageUtil dict (`st`): the event manager's flags over the same dict («pp_suspended»,
        «suspender»), Allow adultery over «pp_allowCheating», the marriage over «marriage» (absent or 1 = it runs); the errands
        (pc_PetQuests) over PQD - a property written to them is what the next read of it gives, as in the game.
        calls: what the script asked of the game (a tick, the ticker)."""
        calls, held, PQV = [], {}, dict(PQD if pqv is None else pqv)
        readers = {"config": lambda var: "CFG", "marriage": lambda var: "MAR", "ticker": lambda var: "TICK", "MAX_SLOTS": lambda var: 3,
                   "suspended": lambda var: st["pp_suspended"] > 0, "suspender": lambda var: st.get("suspender"),
                   "allowCheating": lambda var: st["pp_allowCheating"] > 0, "eventList": lambda var: list(events),
                   "eventName": lambda var: held["sim"].frames[-1][var].name, "selectedWaitMode": lambda var: 0}
        for member in PQD:
            readers[member] = (lambda name: lambda var: ([x[2] for x in held["sim"].log if x[:2] == ("propset", name)] or [PQV.get(name)])[-1])(member)
        stubs = Reads(readers, memory(st))
        stubs.update(strings())
        stubs.update(arrays())
        stubs["StorageUtil.HasIntValue"] = lambda who, key: key in st
        stubs.update({"self.EndTalk": lambda s: calls.append("talk closed"), "self.GearUnlock": lambda s: calls.append("gear unlocked"),
                      "self.Tick": lambda s: calls.append("tick"), "self.IsRunning": lambda obj: st.get("marriage", 1) == 1,
                      "self.startTicker": lambda obj: calls.append("ticker started"), "Utility.GetCurrentGameTime": lambda: 10.5,
                      "self.PQ": lambda s: "PQ", "self.MPN_SetRowById": lambda s, id: "ROW", "self.Setup": lambda s: None,
                      "self.SetupLaws": lambda s: None, "self.PillorySlot": lambda s: "PE", "self.WalkSlot": lambda s: "WK",
                      "self.JarlSlot": lambda s: "JR", "self.Hrs": lambda obj: 2, "pc_PNO.Installed": lambda: True,
                      "MPN_Blocks.Flag": lambda v: 1 if v else 0, "PapyrusUtil.ClampInt": lambda x, lo, hi: int(max(lo, min(hi, x))),
                      "Utility.CreateStringArray": lambda n, fill="": [fill] * n})
        held["sim"] = Sim(fd, stubs, members=("::Paused_var",))      # what SetPaused writes to the script's own Paused is the object's
        return held["sim"], calls, st

    def run(fn, st, events=EVENTS, pqv=None, **over):
        """Runs `fn` with the event manager «EM» over the world `st`; the variables it was given are the dict it wrote."""
        sim, calls, st = fix(st, events, pqv)
        env = flags(**over)
        env["em"] = over.pop("em", "EM")
        sim.run(fn, env)
        return sim, calls, env, st

    def written(sim, member):
        return [x for x in sim.log if x[0] == "propset" and x[1] == member]

    def kept(st, what="MPN_CH_"):
        return sorted((k, v) for k, v in st.items() if k.startswith(what))

    print("--- MPN_FixApply: what the button writes under the AI mode")
    if not all(n in fd for n in FIX):
        bad += line("pc_DealsQuest keeps the player's values, puts the interfering settings of Petplay right and returns them (MPN_FixSave / MPN_FixApply / MPN_FixRestore)",
                    [n in fd for n in FIX], [True, True, True])
    else:
        sim, calls, env, st = run("MPN_FixApply", {"pp_suspended": 1, "pp_allowCheating": 0}, **{"::Paused_var": True})
        bad += line("Petplay paused by its own toggle: lifted the way its MCM lifts it - the running deals keep their time (their ends "
                    "move by the length of the pause), a tick, the marriage ticker started again, the suspended flag cleared",
                    [env["::Paused_var"], env["slotEnd"], calls, written(sim, "suspended")], [False, [10.5, 0.0, 20.5], ["tick", "ticker started"], [("propset", "suspended", False)]])
        sim, calls, env, st = run("MPN_FixApply", {"pp_suspended": 0, "pp_allowCheating": 1})
        bad += line("neither paused nor suspended: the pause is not touched - no tick, no ticker, no flag written", [calls, written(sim, "suspended")], [[], []])
        sim, calls, env, st = run("MPN_FixApply", {"pp_suspended": 1, "suspender": "ANOTHER MOD", "pp_allowCheating": 1})
        bad += line("suspended by ANOTHER mod (it holds the flag): left alone", [calls, written(sim, "suspended")], [[], []])
        sim, calls, env, st = run("MPN_FixApply", {"pp_suspended": 1, "pp_allowCheating": 1})
        bad += line("suspended by Petplay's own Debug toggle (no other mod): the flag cleared, the ticker not asked",
                    [calls, written(sim, "suspended")], [[], [("propset", "suspended", False)]])
        sim, calls, env, st = run("MPN_FixApply", {"pp_suspended": 1, "pp_allowCheating": 1, "marriage": 0}, **{"::Paused_var": True})
        bad += line("paused, but the marriage is not running: the pause lifted, the ticker not started",
                    [env["::Paused_var"], calls, written(sim, "suspended")], [False, ["tick"], [("propset", "suspended", False)]])
        sim, calls, env, st = run("MPN_FixApply", {"pp_suspended": 0, "pp_allowCheating": 0})
        bad += line("every time: Allow adultery on; the default gear off (cuffs / belt / plug), potty breaks off, the hangover talk off",
                    [written(sim, "allowCheating"), [env[k] for k in SWITCHES]], [[("propset", "allowCheating", True)], [False] * 5])
        sim, calls, env, st = run("MPN_FixApply", dict(LIMITS, pp_suspended=0, pp_allowCheating=1))
        bad += line("arousal limits: a limit that stands is neutralised (at least 0 / at most 100 / the spouse at least 0); a scene without one gets no key",
                    kept(st, "pc_arousal_"), sorted(LIMITS_NOW.items()))
        sim, calls, env, st = run("MPN_FixApply", dict(LIMITS, pp_suspended=0, pp_allowCheating=1), em=None)
        bad += line("no event manager (its object is not there): the switches are still written, the limits are not asked",
                    [[env[k] for k in ("::PetCuffs_var", "::PeeWalks_var", "::HangoverTalk_var")], kept(st, "pc_arousal_")], [[False, False, False], sorted(LIMITS.items())])

        print("--- MPN_FixSave: the player's values are kept once")
        st = dict(LIMITS, pp_suspended=0, pp_allowCheating=0)
        sim, calls, env, st = run("MPN_FixSave", st, **{"::PetCuffs_var": False})
        bad += line("the first ask: Allow adultery and the five switches as the player had them", [x for x in kept(st) if not x[0].startswith("MPN_CH_ar|")], FIVE)
        bad += line("... and every limit that stands under its own key; a scene without a limit gets none",
                    kept(st, "MPN_CH_ar|"), sorted((k, v) for k, v in KEPT.items() if k.startswith("MPN_CH_ar|")))
        st.update(dict(LIMITS_NOW, pp_allowCheating=1))                     # the world now holds OUR values
        off = {k: False for k in SWITCHES}
        sim, calls, env, st = run("MPN_FixSave", st, **off)
        bad += line("the second ask (the world already holds ours): the kept values are not overwritten", kept(st), sorted(KEPT.items()))

        print("--- MPN_FixRestore: the AI mode off - the player's values are back, the pause is not returned")
        world = dict(KEPT, pp_suspended=0, pp_allowCheating=1)
        world.update(LIMITS_NOW)
        sim, calls, env, st = run("MPN_FixRestore", world, **{k: False for k in SWITCHES})
        bad += line("everything the button touched is back as the player had it and the kept values are gone; the pause is not returned (no tick, Paused untouched)",
                    [written(sim, "allowCheating"), [env[k] for k in SWITCHES], kept(st, "pc_arousal_"), kept(st), calls, env["::Paused_var"]],
                    [[("propset", "allowCheating", False)], [False, True, True, True, True], sorted(LIMITS.items()), [], [], False])      # cuffs, belt, plug, potty, hangover as kept
        sim, calls, env, st = run("MPN_FixRestore", {"pp_suspended": 0, "pp_allowCheating": 1})
        bad += line("nothing was ever kept: nothing is written", [sim.log, sorted(st)], [[], ["pp_allowCheating", "pp_suspended"]])

    print("--- the bridge: where the three stand in the AI mode's (re)application and its end")
    if "ActivateAIMode" not in fb or "DeactivateAIMode" not in fb:
        bad += line("MPN_Bridge.ActivateAIMode / DeactivateAIMode", [False, False], [True, True])
    else:
        names = ("SaveChances", "weights", "MPN_FixSave", "MPN_FixApply", "MirrorSuspend", "ApplyLaws")

        def modes(mp):
            calls = []                                     # the property writes AND the names of the calls the test stands in for
            stubs = dict(memory({}))
            stubs.update({"self.OwnerSync": lambda s: None, "MPN_State.HasBond": lambda: False, "MPN_State.Owner": lambda: "OWNER", "MPN_State.BondAdopt": lambda has: None,
                           "self.MPReady": lambda s: mp, "MPN_State.Deals": lambda: "D" if mp else None, "MPN_State.Em": lambda: "EM" if mp else None,
                           "self.SaveChances": lambda s, d, em: calls.append("SaveChances"), "MPN_State.PQ": lambda: "PQ",
                           "self.MPWeightsToOne": lambda s, d, em, pq: calls.append("weights"), "self.ApplyLaws": lambda s: calls.append("ApplyLaws"),
                           "self.MirrorSuspend": lambda s, who: calls.append("MirrorSuspend"),
                           "MPN_State.KeyAI": lambda: "MPN_AI", "self.PublishPetplayFlag": lambda s: None, "MPN_Blocks.KeyRulesSeen": lambda: "MPN_RulesSeen",
                           "self.RegisterForSingleUpdate": lambda s, t: None, "MPN_Events.SendAIEvent": lambda *a: None, "Debug.Notification": lambda *a: None})
            for name in FIX:
                stubs["self." + name] = (lambda n: lambda s, em: calls.append(n))(name)
            sim = Sim(fb, with_defaults(fb, "ActivateAIMode", stubs))
            sim.log = calls
            sim.run("ActivateAIMode", {"reassert": True})
            talks = [i for i, x in enumerate(calls) if x == ("propset", "ArousalTalks", False)]
            where_ = {n: next((i for i, x in enumerate(calls) if x == n), -1) for n in names}
            off = []
            stubs["self.MPN_FixRestore"] = lambda s, em: off.append("MPN_FixRestore")
            stubs["self.RestoreChances"] = lambda s, d, em: off.append("RestoreChances")
            Sim(fb, with_defaults(fb, "DeactivateAIMode", stubs)).run("DeactivateAIMode")
            return where_, talks, off
        for mp in (True, False):
            where_, talks, off = modes(mp)
            bad += line("ActivateAIMode, %s: the kept values and what the button writes stand after the talks are switched off, before the laws; none of it without Petplay"
                        % ("Petplay there" if mp else "no Petplay"),
                        [[where_[n] >= 0 for n in names], bool(talks) and talks[0] < where_["MPN_FixSave"] < where_["MPN_FixApply"] < where_["MirrorSuspend"]],
                        [[True] * 6, True] if mp else [[False, False, False, False, True, True], False])
            bad += line("DeactivateAIMode, %s: the chances, then the kept values of the button%s" % ("Petplay there" if mp else "no Petplay", "" if mp else " - neither"),
                        off, ["RestoreChances", "MPN_FixRestore"] if mp else [])

    print("--- the new rows of our Settings tab")
    IDS = ["waitmode", "timescale", "pillories", "lockmin", "lockmax", "reward", "goldmin", "goldmax", "walkmin", "walkmax", "travel", "observe", "clients",
           "pqdevhead", "pqdev", "pqdevmax", "pqkeep", "pqgoldhead", "pqgoldmin", "pqgoldmax", "pqtome", "pqjewel", "pqbreedhead", "pqpair", "lawson",
           "lawheadpet", "petlaw0", "petlaw1", "petlaw2", "petlaw3", "petlaw4", "petlaw5", "petlaw6", "peepet", "lawheadperson",
           "personlaw0", "personlaw1", "personlaw2", "personlaw3", "personlaw4", "personlaw5", "personlaw6", "peeperson", "lawinterval", "lawwarn"]
    NEW = {"travel": "Walkies|travel|toggle|No fast travel on the leash / errands|1|||||",
           "clients": "Rules|clients|num|Sell yourself: clients|3|1|10|||",
           "pqdevhead": "Errands|pqdevhead|head|Dressed for the job||||||",
           "pqdev": "Errands|pqdev|num|Chance of devices|40|0|100|%||",
           "pqdevmax": "Errands|pqdevmax|num|Devices at most|2|1|6|||",
           "pqkeep": "Errands|pqkeep|toggle|Devices stay on afterwards|0|||||",
           "pqgoldhead": "Errands|pqgoldhead|head|Reward||||||",
           "pqgoldmin": "Errands|pqgoldmin|num|Gold at least|50|0|1000|gold||",
           "pqgoldmax": "Errands|pqgoldmax|num|Gold at most|100|0|1000|gold||",
           "pqtome": "Errands|pqtome|num|Spell tome chance|5|0|100|%||",
           "pqjewel": "Errands|pqjewel|num|Jewelry chance|2|0|100|%||",
           "pqbreedhead": "Errands|pqbreedhead|head|Breeding||||||",
           "pqpair": "Errands|pqpair|num|Wolves / dogs as a pair|25|0|100|%||"}
    if "MPN_SettingIds" not in fd:
        bad += line("pc_DealsQuest.MPN_SettingIds", False, True)
    else:
        got = Sim(fd, {"Utility.CreateStringArray": lambda n, fill="": [fill] * n}).run("MPN_SettingIds")
        bad += line("the order of the settings: 45 - «travel» after the hours of Walkies, Rules after Registration, Errands before Laws", got, IDS)
        sim, calls, st = fix({"pp_suspended": 0, "pp_allowCheating": 1})
        base = {"c": "CFG", "pe": "PE", "wk": "WK", "jr": "JR", "pno": True, "::LeashBlocksTravel_var": True, "::SellTarget_var": 3}
        rows = {i: sim.call("MPN_SetRowFor", dict(base, id=i, pq="PQ")) for i in NEW}
        bad += line("the row of each new setting: the label word for word as in Petplay's MCM, the live value, the MCM's range", rows, NEW)
        rows = {i: sim.call("MPN_SetRowFor", dict(base, id=i, pq=None)) for i in NEW if i.startswith("pq")}
        bad += line("without the errands of Petplay: their rows (the captions too) are not offered", rows, {i: "" for i in NEW if i.startswith("pq")})
        log = []
        stubs = sim.stubs                                   # the same table (its reads by member name stay)
        stubs.update({"self.PQ": lambda s: log.append("pq") or "PQ", "self.PillorySlot": lambda s: log.append("pillory") or "PE", "self.WalkSlot": lambda s: log.append("walk") or "WK",
                      "self.JarlSlot": lambda s: log.append("jarl") or "JR", "pc_PNO.Installed": lambda: log.append("pno") or True,
                      "self.MPN_SettingIds": lambda s: list(NEW) + ["observe", "waitmode"], "self.MPN_SetAdd": lambda s, out, r: out + [r]})
        out = Sim(fd, stubs).run("MPN_SettingsCatalog", {"::lib_var": "LIB"}) or []
        bad += line("the catalog asks for the errands ONCE (as the other quests since 0.39.0) and hands them to every row",
                    [[r.split("|")[0] for r in out], log.count("pq"), [log.count(x) for x in ("pillory", "walk", "jarl", "pno")]],
                    [["Walkies", "Rules"] + ["Errands"] * 11 + ["Registration", "Waiting"], 1, [1, 1, 1, 1]])

        print("--- MPN_SetSetting: the new rows write the same values as Petplay's MCM, with its limits")
        for label, sid, v, want, rows_out in (
                ("«No fast travel» switched off", "travel", 0.0, {"::LeashBlocksTravel_var": False}, 1),
                ("«No fast travel» switched on", "travel", 1.0, {"::LeashBlocksTravel_var": True}, 1),
                ("clients above the ceiling (25) -> 10", "clients", 25.0, {"::SellTarget_var": 10}, 1),
                ("clients below the floor (-3) -> 1", "clients", -3.0, {"::SellTarget_var": 1}, 1),
                ("clients inside the range (7)", "clients", 7.0, {"::SellTarget_var": 7}, 1),
                ("chance of devices above 100 -> 100", "pqdev", 150.0, {"DeviceChance": 100}, 1),
                ("chance of devices below 0 -> 0", "pqdev", -5.0, {"DeviceChance": 0}, 1),
                ("devices at most above 6 -> 6", "pqdevmax", 9.0, {"MaxDevices": 6}, 1),
                ("devices at most below 1 -> 1", "pqdevmax", 0.0, {"MaxDevices": 1}, 1),
                ("the devices stay on afterwards", "pqkeep", 1.0, {"KeepDevices": True}, 1),
                ("gold at least over gold at most -> the maximum follows, its row comes back too", "pqgoldmin", 120.0, {"GoldMin": 120, "GoldMax": 120}, 2),
                ("gold at most under gold at least -> the minimum follows", "pqgoldmax", 30.0, {"GoldMax": 30, "GoldMin": 30}, 2),
                ("gold at least inside the range (80): the maximum stays", "pqgoldmin", 80.0, {"GoldMin": 80}, 1),
                ("spell tome chance above 100 -> 100", "pqtome", 101.0, {"BookChance": 100}, 1),
                ("jewelry chance below 0 -> 0", "pqjewel", -1.0, {"JewelChance": 0}, 1),
                ("wolves / dogs as a pair (60)", "pqpair", 60.0, {"PairChance": 60}, 1)):
            sim, calls, st = fix({"pp_suspended": 0, "pp_allowCheating": 1})
            env = {"id": sid, "v": v, "::lib_var": "LIB", "::LeashBlocksTravel_var": True, "::SellTarget_var": 3}
            out = sim.run("MPN_SetSetting", env) or []
            got = dict((x[1], x[2]) for x in sim.log if x[0] == "propset")
            bad += line("%s" % label, [got, {k: env[k] for k in want if k.startswith("::")}, len(out)],
                        [{k: v for k, v in want.items() if not k.startswith("::")}, {k: v for k, v in want.items() if k.startswith("::")}, rows_out])
        sim, calls, st = fix({"pp_suspended": 0, "pp_allowCheating": 1})
        sim.stubs["self.PQ"] = lambda s: None
        out = sim.run("MPN_SetSetting", {"id": "pqdev", "v": 60.0, "::lib_var": "LIB", "::LeashBlocksTravel_var": True, "::SellTarget_var": 3}) or []
        bad += line("without the errands of Petplay: an errand row writes nothing", [out, sim.log], [[], []])

    print("--- where it is written")
    literals = lambda word: sorted(n for n, ins in fd.items() if any(val(a)[0] == "string" and word in val(a)[1] for op, a in ins for a in a))
    bad += line("the arousal limits of Petplay (their keys) are named by the three fix functions only", literals("pc_arousal_"), ["MPN_FixApply", "MPN_FixRestore", "MPN_FixSave"])
    bad += line("... and the keys that keep them by the two helpers only", literals("MPN_CH_ar|"), ["MPN_ArousalBack", "MPN_ArousalKeep"])
    adultery = sorted(set(n for n, ins in fd.items() for op, a in ins if op == "propset" and val(a[0])[1] == "allowCheating"))
    bad += line("Allow adultery is written by our code in the apply and the return only", adultery, ["MPN_FixApply", "MPN_FixRestore"])
    calls = {n: [val(a[0])[1] for op, a in ins if op == "callmethod" and val(a[0])[1].startswith("MPN_Fix")] for n, ins in fb.items()}
    bad += line("the bridge: the save and the apply in ActivateAIMode, the return in DeactivateAIMode - nowhere else",
                {n: c for n, c in calls.items() if c}, {"ActivateAIMode": ["MPN_FixSave", "MPN_FixApply"], "DeactivateAIMode": ["MPN_FixRestore"]})
    helps = [val(a)[1][1:-1] for ins in fm.values() for op, a in ins for a in a
             if val(a)[0] == "string" and val(a)[1][1:-1].startswith("Puts Mothra's Petplay's ")]
    bad += line("the help of «Fix other MP settings» in our MCM: the settings of Petplay as a whole - no longer weights, chances and talks alone",
                helps, ["Puts Mothra's Petplay's settings back so that they do not interfere with ServitudeNet (use if you changed them in Mothra's Petplay's MCM while AI mode is on)."])
    return bad

def no_none_to_array(paths):
    """0.36.5 (his log of 0.36.4: eighteen error lines of ours, an empty list published): a comparison of an ARRAY
    variable with None compiles to a cast of the None literal into an array-typed temporary. The engine writes
    «Cannot cast from None to String[]» there and the temporary stays unusable - every later assignment into it is
    «Mismatched types assigning to variable named "::temp…"». So the compiled code of our scripts must hold no such
    cast; «the array is there» is asked by a truth test (cast of the array into a Bool)."""
    total = 0
    for path in paths:
        funcs = load(path)
        hits = []
        for name, ins in funcs.items():
            for op, a in ins:
                if op == "cast" and len(a) == 2 and val(a[1])[0] == "none":
                    dest = val(a[0])[1]
                    kind = funcs.locals.get(name, {}).get(dest, "")
                    if kind.endswith("[]"):
                        hits.append("%s: %s (%s)" % (name, dest, kind))
        script = path.replace("\\", "/").split("/")[-1].replace(".txt", "")
        own = script.startswith(("MPN_", "SN_"))
        if hits:
            print("=== %s: casts of None into an array in the compiled code: %d  %s" % (
                script, len(hits), "  FAIL" if own else "  (Mothra's Petplay's own code - reported, not counted: his rule is not to change the plugin's behaviour)"))
            for h in hits[:6]:
                print("     " + h)
        elif own:
            print("=== %s: casts of None into an array in the compiled code: 0   OK" % script)
        if own:
            total += len(hits)
    return total

def global_frames(paths):
    """0.37.0 (caught in the bridge's NextTick before the build): the tutorial's compiler accepts a Global function of a
    script that has member variables and reads or writes one of them. The compiled function then names a variable its frame
    does not hold - the game would not read the member there. The disassembly lists a function's parameters and local
    variables, and never the members; so in a Global function every variable operand must be declared in its own table."""
    total = 0
    for path in paths:
        funcs = load(path)
        hits, count = [], 0
        for name, ins in funcs.items():
            if not funcs.gflags.get(name):
                continue
            count += 1
            declared = set(funcs.params.get(name, [])) | set(funcs.locals.get(name, {}))
            for op, a in ins:
                if op == "callstatic":                       # [script, function, destination, count, the arguments]
                    spots = [2] + list(range(4, len(a)))
                elif op == "callmethod":                     # [function, object, destination, count, the arguments]
                    spots = [1, 2] + list(range(4, len(a)))
                elif op in ("propget", "propset"):           # [member, object, destination or the value]
                    spots = [1, 2]
                else:
                    spots = range(len(a))
                for k in spots:
                    if k < len(a) and val(a[k])[0] == "ident":
                        x = val(a[k])[1]
                        if x != "self" and not x.startswith("::") and x not in declared:
                            hits.append("%s: %s (%s)" % (name, x, op))
        script = path.replace("\\", "/").split("/")[-1].replace(".txt", "")
        own = script.startswith(("MPN_", "SN_"))
        if hits:
            print("=== %s: Global functions that name a variable their frame does not hold: %d of %d functions  %s" % (
                script, len({h.split(":")[0] for h in hits}), count, "  FAIL" if own else "  (Mothra's Petplay's own code - reported, not counted)"))
            for h in hits[:8]:
                print("     " + h)
        elif own:
            print("=== %s: Global functions name only their own variables (%d functions)   OK" % (script, count))
        if own:
            total += len(hits)
    return total


def main(paths):
    total = 0
    total += no_none_to_array(paths)      # 0.36.5: every script that is handed in
    total += global_frames(paths)         # 0.37.0: every script that is handed in
    blocks = next((p for p in paths if "RulesOffWatch" in load(p)), None)   # 0.36.0: MPN_Blocks runs for real inside the bridge's test
    deals = next((p for p in paths if "MPN_DealOffered" in load(p)), None)   # 0.39.0: pc_DealsQuest's settings catalog
    bridge = next((p for p in paths if "PublishSnapshot" in load(p) and "CheckRuleViolations" in load(p)), None)   # 0.39.2: the pause before a punishment
    # 0.40.0: the texts rework - the core's scene, its rules, the actions, the plugin's event manager
    scenes = next((p for p in paths if "SceneNightName" in load(p)), None)
    rules = next((p for p in paths if "BlockReason" in load(p) and "Catalog" in load(p) and "OneLiner" in load(p)), None)   # SN_Rules alone (pc_PetQuests has a Catalog and a BlockReason too)
    actions = next((p for p in paths if "PutCoreRule" in load(p)), None)
    eventmanager = next((p for p in paths if "MPN_EventStartsHere" in load(p)), None)
    petquests = next((p for p in paths if "MPN_ErrandRow" in load(p)), None)   # 0.40.1: the errands' texts (pc_PetQuests)
    ui = next((p for p in paths if "NamedCandidate" in load(p)), None)   # 0.41.0: the tags in the record of the card (MPN_UI)
    # 0.42.0: the pending offense removed, the repeat window in the core - the owner patch, the events, the MCM, the state
    owner = next((p for p in paths if "OffenseWhy" in load(p)), None)
    events = next((p for p in paths if "SendFeedback" in load(p)), None)
    mcm = next((p for p in paths if "OnOptionHighlight" in load(p)), None)
    state = next((p for p in paths if "PatchOk" in load(p)), None)
    if deals and bridge:
        total += cut_422(deals, bridge, mcm)                                                 # 0.42.2: fails on 0.42.1 and older
    if blocks and bridge:
        total += cut_420(blocks, bridge, actions, deals, owner, events, mcm, rules, scenes, eventmanager, petquests, ui, state)   # reports MISSING on an older build, FAILS on 0.41.2
    if blocks and bridge:
        total += texts_400(rules, scenes, blocks, bridge, actions, eventmanager, deals)   # reports MISSING on an older build
    if blocks and bridge:
        total += texts_401(rules, blocks, bridge, actions, eventmanager, deals, petquests)   # reports MISSING on an older build
    if blocks and bridge:
        total += texts_402(rules, blocks, bridge, actions, eventmanager, deals, scenes)     # 0.40.2: reports MISSING on an older build
    if blocks and bridge:
        total += tags_410(rules, scenes, blocks, bridge, eventmanager, petquests, ui)       # 0.41.0: reports MISSING on an older build
    if blocks and bridge:
        total += limits_content_410(rules, blocks, bridge, ui)                             # 0.41.0: reports MISSING on an older build
    if blocks and bridge:
        total += requires_411(rules, scenes, blocks, ui, deals, petquests)                     # 0.41.1: reports MISSING on an older build
    if blocks and bridge:
        total += conditions_411(blocks, bridge, ui, scenes, eventmanager)                      # 0.41.1: reports MISSING on an older build
    if blocks and actions:
        total += scene_name_412(blocks, actions)                                               # 0.41.2: fails on 0.41.1 and older by its values
    if blocks and actions:
        total += scene_foundered_421(blocks, actions, eventmanager)                            # 0.42.1: fails on 0.42.0 and older by its values
    if actions:
        total += cut_423(actions, eventmanager)                                               # 0.42.3: reports MISSING on 0.42.2 and older
    for path in paths:
        names = load(path).keys()
        if "PatchOk" in names:
            total += gate(path)
        if "NamedCandidate" in names:
            total += named(path)
            total += ui_press(path)
        if "ApplyOwnerEnd" in names:
            total += end(path)
        if "DeliverStartWord" in names:
            total += words(path)
        if "RulesOffWatch" in names:
            total += cd(path)
        if "PutRule" in names:
            total += putrule(path)
        if "ApplyLaws" in names:
            total += laws(path)
        if "VisitCourt" in names:
            total += court(path)
        if "MPN_LawsCopied" in names:
            total += lawcopy(path)
        if "BondChange" in names:
            total += bond_core(path)
        if "SetOwner" in names and "ActivateAIMode" in names:
            total += bond_bridge(path)
        if "AdjustBond" in names:
            total += bond_actions(path)
        if "NotifyBond" in names:
            total += bond_events(path)
        if "AddBond" in names or "CompleteDealAI" in names:
            total += bond_patch(path)
        if "Begin" in names and "MPN_CollarOn" in names:
            total += begin(path)
        if "BlockReason" in names and "Catalog" in names:
            total += core_rules(path)
        if "WithoutCoreRules" in names:          # the bridge (since 0.34.0); the 0.35.0 tests report MISSING on an older build
            total += bridge_rules(path)
            total += catch_up(path)
            total += trigger(path)
        if "PutCoreRule" in names:
            total += actions_rules(path)
            total += scene_start(path)
        if "MPN_EventStartsHere" in names:        # pp_eventManager; the 0.35.1 test reports MISSING on an older build
            total += day_scene(path)
            total += scene_out(path)              # 0.39.1: «Marital duties» out of our coverage (FAILs on the 0.39.0 pex)
        if "RulesOffWatch" in names:              # 0.36.0: MPN_Blocks; the new tests report MISSING on an older build
            total += single_pass(path)
        if "LiveKey" in names:                    # 0.36.3: MPN_Blocks - the door of the build (the races FAIL on an older build)
            total += door(path)
        if "PatchOk" in names:                    # MPN_State
            total += cached_form(path)
        if "NamedCandidate" in names:             # MPN_UI
            total += ui_now(path)
            total += record_380(path, blocks)     # 0.38.0: the Core record's 22nd field (and since 0.39.2 its 23rd); reports MISSING on an older build
            if blocks and bridge:
                total += pause_392(path, blocks, bridge)     # 0.39.2: the owner's pause before a punishment is the player's number
            if blocks and deals:
                total += fast_fields(blocks, path, deals)     # 0.39.0: a row parsed by one call; the catalog asks once; the settings go last
        if "BlockReason" in names and "Catalog" in names:   # SN_Rules
            total += table_line(path)
        if "WithoutCoreRules" in names:           # the bridge
            total += panel_now(path, blocks)
        if "MPN_DealOffered" in names:            # pc_DealsQuest
            total += deal_catalog(path)
        if "PutCoreRule" in names:                # MPN_Actions
            total += touched(path)
        if "SendDealEvent" in names or "RuleHours" in names:
            total += rule_events(path)
        if "OnOptionHighlight" in names:          # MPN_MCM (0.38.0: the service button's name, help and answer)
            total += mcm_380(path)
        if "Discard" in names and "Watch" in names:     # SN_Collar (handed in since 0.39.1)
            total += collar_quiet(path)
    print("RESULT:", "all cases OK" if not total else "%d FAILED" % total)
    return 1 if total else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
