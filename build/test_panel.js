// The events panel page (magelight/ServitudeNet/views/mpn_panel/index.html) on a fake DOM.
// Run from the project root:  node build/test_panel.js
// The page's own script is executed as it is; the mod's records are fed through the same functions Magelight
// calls (mpnBegin / mpnCore / mpnSeen / mpnOnPet / mpnRows / mpnSet / mpnEnd). Nothing is written: it only prints
// the checks.

var fs = require('fs');
var path = require('path');

var html = fs.readFileSync(path.join(__dirname, '..', 'magelight', 'ServitudeNet', 'views', 'mpn_panel', 'index.html'), 'utf8');
var script = html.split('<script>')[1].split('<' + '/script>')[0];
var SEP = String.fromCharCode(1);
var SEP2 = String.fromCharCode(2);

function El(tag) {
  this.tagName = tag.toUpperCase();
  this.children = [];
  this.className = '';
  this.style = {};
  this.attrs = {};
  this.disabled = false;
  this._text = '';
  this.listeners = {};
}
Object.defineProperty(El.prototype, 'textContent', {
  get: function () { return this._text + this.children.map(function (c) { return c.textContent; }).join(''); },
  set: function (v) { this._text = String(v); this.children = []; }
});
// As in a browser: an element that already has a parent is moved by appending it elsewhere (the page orders the tabs so).
El.prototype.appendChild = function (c) {
  if (c.parentNode) { c.parentNode.removeChild(c); }
  this.children.push(c);
  c.parentNode = this;
  return c;
};
El.prototype.removeChild = function (c) {
  var i = this.children.indexOf(c);
  if (i >= 0) { this.children.splice(i, 1); }
  c.parentNode = null;
  return c;
};
El.prototype.addEventListener = function (n, f) { (this.listeners[n] = this.listeners[n] || []).push(f); };
El.prototype.setAttribute = function (k, v) { this.attrs[k] = v; };
// As in a browser: a click gives the element the focus; the script can focus a field and leave it; both tell the field.
El.prototype.focus = function () {
  doc.activeElement = this;
  (this.listeners.focus || []).forEach(function (f) { f({ preventDefault: function () {} }); });
};
El.prototype.blur = function () {
  (this.listeners.blur || []).forEach(function (f) { f({ preventDefault: function () {} }); });
  if (doc.activeElement === this) { doc.activeElement = null; }
};
El.prototype.fire = function (n) {
  if (n === 'click') { doc.activeElement = this; }
  (this.listeners[n] || []).forEach(function (f) { f({ preventDefault: function () {} }); });
};

var byId = {};
['panel', 'legend', 'main', 'tabs', 'close', 'fontMinus', 'fontPlus'].forEach(function (id) {
  var e = new El('div');
  e.id = id;
  byId[id] = e;
});
// 0.38.0: the tabs are buttons inside the column "tabs", in the order of the page's HTML (the page puts them in its own
// order whenever it draws).
html.split('<div class="tabs" id="tabs">')[1].split('</div>')[0].replace(/id="(tab-[a-z]+)"/g, function (m, id) {
  var e = new El('button');
  e.id = id;
  byId[id] = e;
  byId.tabs.appendChild(e);
  return m;
});

var sent = [];
var logs = [];
var docKeys = {};
var timers = [];         // 0.36.2: the page's own timers (a typed number asks for the rebuilt lists 2 s after the last digit)
var doc = {
  createElement: function (t) { return new El(t); },
  getElementById: function (id) { return byId[id]; },
  addEventListener: function (n, f) { (docKeys[n] = docKeys[n] || []).push(f); },
  documentElement: { style: {} },
  activeElement: null
};
var sandbox = {
  document: doc,
  console: { warn: function (m) { logs.push(String(m)); } },
  JSON: JSON, Date: Date, String: String, parseInt: parseInt, Math: Math,
  setInterval: function () {},
  setTimeout: function (fn, ms) { timers.push({ fn: fn, ms: ms }); return timers.length; },
  clearTimeout: function (id) { if (id) { timers[id - 1] = null; } },
  getComputedStyle: function () { return { fontSize: '17px' }; },
  mpnCmd: function (j) { sent.push(JSON.parse(j)); },
  addEventListener: function () {}
};
sandbox.window = sandbox;

// The page's script runs once, as in the game. (It used to run twice here: the first copy never got data and its
// key handler answered every Escape with a "close" - an extra command a real page never sends.)
new Function('window', 'document', 'console', 'JSON', 'Date', 'String', 'parseInt', 'Math', 'setInterval', 'setTimeout', 'clearTimeout', 'getComputedStyle', script)(
  sandbox, sandbox.document, sandbox.console, JSON, Date, String, parseInt, Math, sandbox.setInterval, sandbox.setTimeout, sandbox.clearTimeout, sandbox.getComputedStyle);

// The page's timers: they do not run by themselves here - a test fires the ones still waiting when it wants the time to pass.
// (A one-shot timer is gone once it ran, as in the page.)
function pendingTimers() { return timers.filter(function (t) { return t !== null; }); }
function runTimers() {
  pendingTimers().forEach(function (t) { timers[timers.indexOf(t)] = null; t.fn(); });
}

function pressKey(key, keyCode) {
  (docKeys.keydown || []).forEach(function (f) { f({ key: key, keyCode: keyCode, preventDefault: function () {} }); });
}

// One push of data, as MPN_UI.PushOnce sends it. cdGlobal: the global cooldown in game hours (the 14th core field).
// maxRules: the limit of rules on the pet at once (3 unless given). onPet: the rules standing on the pet, each [name,
// status] (the mpnOnPet record). Both ride at the end of the core record (15 fields: 14th maxRules, 15th one-per-group).
// story: the 10th core field, the mod's story boxes (0 unless given). sets: the plugin's settings (SETS unless given).
// suspend: the 16th core field, the mod suspended (0.23.0; 0 unless given).
// bond: the 17th core field, the owner's bond (0.23.4; '' = no bond unless given).
// OWNER (0.25.0): the owner as the mod sends it - the 2nd core field (the name) and the 18th (1 = there is an owner).
// NEAR: the candidates for owner as the mpnNear record sends them - each [name, distance], in the mod's order.
// COLLAR (0.26.0): the collar chosen in the Devices category as the mod sends it - the 19th core field (the number of
// the choice, 0 = "No collar"). COLLARS: the names of the choices as the mpnCollar record sends them.
// PETPLAY (0.28.0): Mothra's Petplay working in this session - the 3rd core field (1 unless a test sets 0).
var OWNER = { name: 'Lydia', has: 1 };
var NEAR = [];
var COLLAR = 0;
var COLLARS = ['No collar', 'Black Leather', 'White Leather', 'Black Ebonite', 'White Ebonite', 'Iron', 'Steel (Padded)'];
// 0.30.0: the page draws the six collars first and "No collar" last; every choice keeps its number (0 = "No collar").
var COLLAR_DRAWN = COLLARS.slice(1).concat(COLLARS.slice(0, 1));
var PETPLAY = 1;
// LAWS (0.32.0): the plugin's laws and registration switched on - the 20th core field (1 unless a test sets 0).
var LAWS = 1;
// HEAVY (0.34.2): heavy bondage outside towns disabled - the 21st core field (1 unless a test sets 0).
var HEAVY = 1;
// COURT (0.38.0): the visit to the Jarl always in the owner's lists while there is court business - the 22nd core field
// (1 unless a test sets 0). failed: the 11th core field, how many scenes failed somewhere (0 unless given).
var COURT = 1;
// VIOL (0.39.2): minutes between the owner's first remark about a broken rule and his call to punish - the 23rd core field
// (3 unless a test sets another number; 3 too in a record of an older build). The label and the hint are the user's texts.
var VIOL = 3;
var VIOL_LABEL = 'Owner punishes the broken rule after';
var VIOL_HINT = 'How much time passes between first verbal remark and actual punishment if a rule is being broken.';
// DEVMAX (0.41.0): of the rules at once, at most this many device rules (tag Device) - the 24th core field (10 unless a test sets
// another number; 10 too in a record of an older build). CREATURE / ADULTERY (0.41.0): the content switches of the Content sub-tab
// of Core - the 25th and the 26th core fields, 1 = allowed (off unless a test allows; off in a record of an older build too).
var DEVMAX = 10;
var CREATURE = 0;
var ADULTERY = 0;
// One event record as MPN_UI.EventRecord writes it: 12 fields; 0.34.0: a 13th - the hours of a rule of the core; 0.41.0: a
// 14th - the tags as the source wrote them ("device,heavy"; empty when the event has none). A record that carries the tags has
// the hours too, empty if there are none - so every record of the mod has 14 fields since 0.41.0. Rows without "tg" stand for
// the records of older builds (12 or 13 fields).
function recFields(r) {
  var f = [r.k, r.n, r.s, r.c, r.cl, r.r, r.t, r.d, r.w, r.off, r.cd || '0', r.src];
  if (r.h !== undefined || r.tg !== undefined) { f.push(r.h === undefined ? '' : String(r.h)); }
  if (r.tg !== undefined) { f.push(r.tg); }
  return f;
}
function push(gen, rows, ai, cdGlobal, maxRules, onPet, story, sets, suspend, bond, failed) {
  sandbox.mpnBegin();
  sandbox.mpnCore([(ai === 0 ? '0' : '1'), OWNER.name, String(PETPLAY), 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4',
    String(story === undefined ? 0 : story), String(failed === undefined ? 0 : failed), String(gen),
    String(cdGlobal === undefined ? 0 : cdGlobal), String(maxRules === undefined ? 3 : maxRules), '1',
    String(suspend === undefined ? 0 : suspend), bond === undefined ? '' : String(bond), String(OWNER.has), String(COLLAR), String(LAWS),
    String(HEAVY), String(COURT), String(VIOL), String(DEVMAX), String(CREATURE), String(ADULTERY)].join(SEP));   // 0.41.0: three more fields (a page of an older build ignores them)
  sandbox.mpnSeen(['3', '3', ['Gag - a', 'Ask - b', 'Bondage - c'].join(SEP2), '', '2', '2', ['Walkies - a', 'A night on display - b'].join(SEP2),
    '1', '1', ['Delivery - a'], '', 'the Gag rule (1 h ago)', 'none', '1', '2', ['Solo show - a'].join(SEP2)].join(SEP));
  sandbox.mpnOnPet((onPet || []).map(function (r) { return r[0] + SEP + r[1]; }).join(SEP2));
  sandbox.mpnNear(NEAR.map(function (c) { return c[0] + SEP + c[1]; }).join(SEP2));
  sandbox.mpnCollar(COLLARS.join(SEP2));
  var all = sets === undefined ? SETS : sets;
  for (var i = 0; i < all.length; i += 6) { sandbox.mpnSet(all.slice(i, i + 6).join(SEP2)); }   // 6 records per call, as RowsPerCall
  var batch = rows.map(function (r) { return recFields(r).join(SEP); });   // 0.34.0: a 13th field - the hours of a rule of the core
  if (batch.length > 0) { sandbox.mpnRows(batch.slice(0, 3).join(SEP2)); }   // up to three records per call
  if (batch.length > 3) { sandbox.mpnRows(batch.slice(3).join(SEP2)); }     // (0.34.0: one to three rows are sent too - they used to be lost)
  sandbox.mpnEnd(String(rows.length));
}
function endLog() {
  for (var i = logs.length - 1; i >= 0; i--) {
    if (logs[i].indexOf('[ServitudeNet] page: end') === 0) { return logs[i]; }
  }
  return '';
}
function lastSent(cmd) {
  for (var i = sent.length - 1; i >= 0; i--) {
    if (sent[i].cmd === cmd) { return sent[i]; }
  }
  return null;
}

// The mod's records. Service tokens (k, s, c, cl) are exactly what MPN_Blocks produces.
var ROWS = [
  { k: 'rule', n: 'Gag', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'Gag - keep quiet', d: 'Gag - keep quiet', w: 'Anywhere', off: '0', src: 'mp' },
  { k: 'rule', n: 'Ask', s: 'hidden', c: '', cl: 'y', r: 'not available', t: 'Ask - something', d: 'Ask - something', w: 'Anywhere', off: '0', src: 'mp' },
  { k: 'scene', n: 'Walkies', s: 'blocked', c: 'sense', cl: 'r', r: 'needs a town or a home', t: "The 'Walkies' scene does not begin here", d: 'Walkies - a walk', w: 'A town or a home', off: '0', src: 'mp' },
  { k: 'scene', n: 'A night on display', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'A night on display - x', d: 'A night on display - x', w: 'Anywhere', off: '0', src: 'core' },
  { k: 'errand', n: 'Delivery', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'Delivery - carry', d: 'Delivery - carry', w: 'A town or a home', off: '0', src: 'mp' },
  { k: 'trick', n: 'Solo show', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'Solo show - x', d: 'Solo show - x', w: 'Anywhere', off: '0', src: 'mp' },
  { k: 'scene', n: 'Meeting with the Jarl', s: 'blocked', c: 'place', cl: 'r', r: 'it does not begin here', t: 'there is no court here', d: '', w: 'A town or a home', off: '0', src: 'mp' }
];
function copy(rows) {
  return rows.map(function (r) {
    var u = {};
    Object.keys(r).forEach(function (k) { u[k] = r[k]; });
    return u;
  });
}
// Papyrus keeps strings without regard to case: the game may hand the page "RULE" and "G" for "rule" and "g".
function upper(rows) {
  return copy(rows).map(function (r) { r.k = r.k.toUpperCase(); r.cl = r.cl.toUpperCase(); return r; });
}

// The plugin's settings (0.22.0) as its catalog writes them: 10 fields cut by "|" - category, id, type, label, value,
// minimum, maximum, unit, the choices ("~" between them), the condition ("id=value"). The values are MP's defaults.
function setRow(cat, id, type, label, value, lo, hi, unit, opts, cond) {
  return [cat, id, type, label, value, lo, hi, unit, opts, cond].join('|');
}
var SETS = [
  setRow('Waiting', 'waitmode', 'choice', 'Wait mode', '0', '', '', '', 'Jump forward~Adjust timescale~No fast forward', ''),
  setRow('Waiting', 'timescale', 'num', 'Adjusted timescale', '60', '21', '300', '', '', 'waitmode=1'),
  setRow('Time in the pillory', 'pillories', 'toggle', 'Pillories only', '0', '', '', '', '', ''),
  setRow('Time in the pillory', 'lockmin', 'num', 'Locked in for at least', '2', '1', '12', 'hours', '', ''),
  setRow('Time in the pillory', 'lockmax', 'num', 'Locked in for at most', '4', '1', '12', 'hours', '', ''),
  setRow('Reward after an event', 'reward', 'toggle', 'Reward the pet', '1', '', '', '', '', ''),
  setRow('Reward after an event', 'goldmin', 'num', 'Gold at least', '10', '0', '500', 'gold', '', 'reward=1'),
  setRow('Reward after an event', 'goldmax', 'num', 'Gold at most', '50', '0', '500', 'gold', '', 'reward=1'),
  // 0.22.1
  setRow('Walkies', 'walkmin', 'num', 'Walk at least', '1', '1', '6', 'hours', '', ''),
  setRow('Walkies', 'walkmax', 'num', 'Walk at most', '2', '1', '6', 'hours', '', ''),
  // 0.42.2: the settings of Mothra's Petplay that shape our events and sat only in its own MCM - "No fast travel" (its Pet
  // Life page), "Carry your weight: clients" (its Owner page; our rule's name is "Sell yourself"), the Pet Quests page
  setRow('Walkies', 'travel', 'toggle', 'No fast travel on the leash / errands', '1', '', '', '', '', ''),
  setRow('Registration', 'observe', 'num', 'Time on display at court', '4', '1', '12', 'hours', '', ''),
  setRow('Rules', 'clients', 'num', 'Sell yourself: clients', '3', '1', '10', '', '', ''),
  setRow('Errands', 'pqdevhead', 'head', 'Dressed for the job', '', '', '', '', '', ''),
  setRow('Errands', 'pqdev', 'num', 'Chance of devices', '40', '0', '100', '%', '', ''),
  setRow('Errands', 'pqdevmax', 'num', 'Devices at most', '2', '1', '6', '', '', ''),
  setRow('Errands', 'pqkeep', 'toggle', 'Devices stay on afterwards', '0', '', '', '', '', ''),
  setRow('Errands', 'pqgoldhead', 'head', 'Reward', '', '', '', '', '', ''),
  setRow('Errands', 'pqgoldmin', 'num', 'Gold at least', '50', '0', '1000', 'gold', '', ''),
  setRow('Errands', 'pqgoldmax', 'num', 'Gold at most', '100', '0', '1000', 'gold', '', ''),
  setRow('Errands', 'pqtome', 'num', 'Spell tome chance', '5', '0', '100', '%', '', ''),
  setRow('Errands', 'pqjewel', 'num', 'Jewelry chance', '2', '0', '100', '%', '', ''),
  setRow('Errands', 'pqbreedhead', 'head', 'Breeding', '', '', '', '', '', ''),
  setRow('Errands', 'pqpair', 'num', 'Wolves / dogs as a pair', '25', '0', '100', '%', '', ''),
  setRow('Laws', 'lawson', 'toggle', 'Laws enforced by guards', '1', '', '', '', '', ''),
  setRow('Laws', 'lawheadpet', 'head', 'Laws for a Pet', '', '', '', '', '', '')
];
// The laws (0.22.1): the crime names are the plugin's own (CrimeName), the seventh differs for a pet and for a person.
['Nudity', 'Sex in public', 'Carrying an equipped weapon', 'Casting magic', 'Shouting', 'Wearing body armor', 'Out of your collar']
  .forEach(function (n, i) { SETS.push(setRow('Laws', 'petlaw' + i, 'num', n, String([0, 0, 100, 100, 200, 100, 200][i]), '0', '1000', 'gold', '', '')); });
SETS.push(setRow('Laws', 'peepet', 'num', 'Relieving yourself in public', '0', '0', '1000', 'gold', '', ''));
SETS.push(setRow('Laws', 'lawheadperson', 'head', 'Laws for a Person', '', '', '', '', '', ''));
['Nudity', 'Sex in public', 'Carrying an equipped weapon', 'Casting magic', 'Shouting', 'Wearing body armor', 'Wearing a collar']
  .forEach(function (n, i) { SETS.push(setRow('Laws', 'personlaw' + i, 'num', n, String([50, 100, 0, 0, 0, 0, 0][i]), '0', '1000', 'gold', '', '')); });
SETS.push(setRow('Laws', 'peeperson', 'num', 'Relieving yourself in public', '40', '0', '1000', 'gold', '', ''));
SETS.push(setRow('Laws', 'lawinterval', 'num', 'Guards check every', '30', '4', '300', 'seconds', '', ''));
SETS.push(setRow('Laws', 'lawwarn', 'toggle', 'Warning before the bounty', '1', '', '', '', '', ''));
// The same catalog without Private Needs: the two "Relieving yourself in public" rows are not published at all.
var SETS_NO_PNO = SETS.filter(function (r) { return r.indexOf('|peepet|') < 0 && r.indexOf('|peeperson|') < 0; });
// All categories in the order of the catalog. 0.38.0: the first is the mod's own, "ServitudeNet" (until then "Narration",
// holding the narration switch alone; the laws switch stood above all the categories). 0.42.2: Rules and Errands between
// Registration and Laws (nine; the name of the variable is history).
var CATS8 = ['ServitudeNet', 'Waiting', 'Time in the pillory', 'Reward after an event', 'Walkies', 'Registration', 'Rules', 'Errands', 'Laws'];
var FOLDED9 = ['cat', 'cat', 'cat', 'cat', 'cat', 'cat', 'cat', 'cat', 'cat'];
// The switch "Laws and registration mechanic" (0.32.0) and its hint: the user's texts - the hint of 2026-12-19, its first
// sentence and the label changed by him on 2026-12-23. The hint stands inside the cell of the switch, under the label.
var LAWS_LABEL = 'Laws and registration mechanic';
var LAWS_HINT = 'Meeting with the Jarl scene disabled. Also disables prompts being sent regarding that mechanic.';
// 0.38.0: the switch of the court visit, in the mod's own category of Settings (the label is the user's text of 2026-12-23);
// the button "Fix other MP settings" - under all the categories, at the very bottom of the Settings page (his word of the
// same day), its hint in the same cell.
var COURT_LABEL = "Always put the visit to the Jarl into the owner's lists if it matters in this city (Registration, Crown Pet)";
var COURT_OFF = 'Off: the scene is drawn like any other.';
var FIX_LABEL = 'Fix other MP settings';
// 0.42.2: the button also puts right Allow adultery, the arousal limits, Petplay's own pause, its default gear, the potty
// breaks and the hangover talk - the hint no longer names weights, chances and talks alone (the text is my draft of the plan
// he approved on 2026-12-26).
var FIX_HINT = "Use if you changed Mothra's Petplay's MCM: its settings are put back so that they do not interfere with ServitudeNet.";
var NARRATION = 'Enable skyrimnet narration for MP events when possible';
// The answer of the plugin to a change: only the rows that changed, in one call.
function answer(rows) { sandbox.mpnSet(rows.join(SEP2)); }

var fails = 0;
function check(label, got, want) {
  var ok = JSON.stringify(got) === JSON.stringify(want);
  if (!ok) { fails++; }
  console.log((ok ? '  ok   ' : '  FAIL ') + label + (ok ? '' : '\n        got  ' + JSON.stringify(got) + '\n        want ' + JSON.stringify(want)));
}
function texts(e, cls) {
  var out = [];
  (function walk(x) {
    if (x.className.split(' ').indexOf(cls) >= 0) { out.push(x.textContent); }
    x.children.forEach(walk);
  })(e);
  return out;
}
function findIn(pred) {
  var found = null;
  (function walk(x) {
    if (!found && pred(x)) { found = x; }
    x.children.forEach(walk);
  })(byId.main);
  return found;
}
// The label of a row without the hint that stands inside its cell under the label (0.38.0).
function labelText(e) {
  return e._text + e.children.filter(function (c) { return c.className !== 'hint'; }).map(labelText).join('');
}
function tile(name) { return findIn(function (x) { return x.tagName === 'BUTTON' && x.children.length === 2 && x.children[0].textContent === name; }); }
// The headings of the content, in order: the names of the groups on a tab and of the sections of a screen. (They are
// looked up by tag: a heading made by el('h3', '', ...) carries no class.)
function heads() {
  var out = [];
  (function walk(x) {
    if (x.tagName === 'H3') { out.push(x.textContent); }
    x.children.forEach(walk);
  })(byId.main);
  return out;
}
function buttonByText(t) { return findIn(function (x) { return x.tagName === 'BUTTON' && x.textContent === t; }); }
// The section heading a button standing loose on a screen comes after ("" = above the first heading, null = no such button).
function sectionOfButton(e) {
  var head = '', found = null;
  byId.main.children.forEach(function (x) {
    if (found !== null) { return; }
    if (x.tagName === 'H3') { head = x.textContent; }
    else if (x === e || x.children.indexOf(e) >= 0) { found = head; }
  });
  return found;
}
// The section heading a settings row of the Core screen stands under ("" = above the first heading, null = no such row).
function sectionOfRow(label) {
  var head = '', found = null;
  byId.main.children.forEach(function (x) {
    if (x.tagName === 'H3') { head = x.textContent; }
    else if (found === null && x.className === 'row' && x.children[0] && x.children[0].className === 'lab' && labelText(x.children[0]) === label) { found = head; }
  });
  return found;
}
function switchOf(label) {
  var row = findIn(function (x) { return x.className === 'row' && x.children[0].className === 'lab' && labelText(x.children[0]) === label; });
  return row ? row.children[1] : null;
}
// The hints that stand inside the cell of a row, under its label (0.38.0): [] when the row has none, null = no such row.
function hintsOf(label) {
  var row = findIn(function (x) { return x.className === 'row' && x.children[0].className === 'lab' && labelText(x.children[0]) === label; });
  return row ? texts(row.children[0], 'hint') : null;
}
// Where the row of a label stands among the children of the screen (-1 = no such row). The fake DOM has no parentNode.
function rowIndexOf(label) {
  var k = -1;
  byId.main.children.forEach(function (x, i) { if (k < 0 && x.className === 'row' && x.children[0] && labelText(x.children[0]) === label) { k = i; } });
  return k;
}
// The labels of the setting rows inside one section of a screen, top to bottom (0.23.0).
function rowsInSection(title) {
  var out = [], head = '';
  byId.main.children.forEach(function (x) {
    if (x.tagName === 'H3') { head = x.textContent; }
    else if (head === title && x.className === 'row') { out.push(labelText(x.children[0])); }
  });
  return out;
}
// The number field of a row, and the unit standing to its right. Typing into it the way a keyboard does it: the click
// gives the focus (and empties the field), each key an "input" and a "keyup".
function numField(label) { var w = switchOf(label); return w && w.className === 'numwrap' ? w.children[0] : null; }
function unitOf(label) { return switchOf(label).children[1].textContent; }
// What the field says its 0 means (0.23.3): the faint words to the right of the unit, "" when it says nothing.
function zeroOf(label) {
  var w = switchOf(label);
  return w.children.length > 2 ? w.children[2].textContent : '';
}

// The lines of the info block on Core, top to bottom and left to right: [label, value] (0.23.4).
function infoKv() {
  var out = [];
  (function walk(x) {
    if (x.className === 'kv') { out.push([x.children[0].textContent, x.children[1].textContent]); }
    x.children.forEach(walk);
  })(byId.main);
  return out;
}
function typeInto(label, v) {
  var f = numField(label);
  f.fire('click');
  f.value = v;
  f.fire('input');
  f.fire('keyup');
  return f;
}
function key(label, v) {
  var f = numField(label);
  f.value = v;
  f.fire('input');
  f.fire('keyup');
  return f;
}
function sentCount(cmd) { return sent.filter(function (s) { return s.cmd === cmd; }).length; }
function numberRows() {
  var out = [];
  (function walk(x) {
    if (x.className === 'row' && x.children[1] && x.children[1].className === 'numwrap') {
      out.push([labelText(x.children[0]), x.children[1].children[0].value, x.children[1].children[1].textContent]);
    }
    x.children.forEach(walk);
  })(byId.main);
  return out;
}
function stepButtons() {
  var out = [];
  (function walk(x) {
    if (x.tagName === 'BUTTON' && /^[-+]\d*$/.test(x.textContent)) { out.push(x.textContent); }
    x.children.forEach(walk);
  })(byId.main);
  return out;
}
// Settings (0.22.0): the sub-tabs as [title, class]; the category headers drawn, in their order; the class of one.
function subtabs() { return (findIn(function (x) { return x.className === 'subtabs'; }) || { children: [] }).children.map(function (b) { return [b.textContent, b.className]; }); }
// 0.38.0: the Core tab has sub-tabs of its own. A click on one, by its title; the Core tab opened on one; the order of the tabs
// in their column; what the content holds from top to bottom (a row by its label, a heading by its text, the rest by its class).
function subTab(title) { return findIn(function (x) { return x.tagName === 'BUTTON' && x.className.split(' ').indexOf('subtab') >= 0 && x.textContent === title; }); }
function onCore(sub) { byId['tab-core'].fire('click'); subTab(sub).fire('click'); }
function tabOrder() { return byId.tabs.children.map(function (c) { return c.id; }); }
function topToBottom() {
  // A row by its label, a heading by its text, the rest by its class; the lines of the lists and the "label: value" lines
  // are left out - they would say nothing about the order.
  return byId.main.children.slice(1).filter(function (x) { return ['line', 'line faint', 'kv'].indexOf(x.className) < 0; }).map(function (x) {
    return x.tagName === 'H3' ? x.textContent : (x.className === 'row' ? labelText(x.children[0]) : x.className);
  });
}
// The row of "Fix other MP settings" as the page draws it now (0.38.0): the class of the last thing on the screen, the
// hints in its cell, the button's text, disabled. The row has no label of its own - its cell holds the hint alone.
function fixRow() {
  var last = byId.main.children[byId.main.children.length - 1];
  var b = last.children[1];
  return [last.className, hintsOf(''), b.textContent, b.disabled];
}
function standing(subs, title) { return subs.map(function (s) { return [s[0], s[0] === title ? 'subtab sel' : 'subtab']; }); }
var CORE_SUBS = [['Core', 'subtab'], ['View', 'subtab'], ['Blocks', 'subtab'], ['Content', 'subtab'], ['Devices', 'subtab']];      // 0.41.0: Content after Blocks
var CORE_SUBS_NO_DD = [['Core', 'subtab'], ['View', 'subtab'], ['Blocks', 'subtab'], ['Content', 'subtab']];     // no Devious Devices: no Devices sub-tab
function cats() { return texts(byId.main, 'cat'); }
function catClass(title) { var b = buttonByText(title); return b ? b.className : null; }
// A row with a choice: the names of its buttons and the index of the lit one (null = no such row here).
function choiceOf(label) {
  var w = switchOf(label);
  if (!w || w.className !== 'opts') { return null; }
  var lit = -1;
  w.children.forEach(function (b, i) { if (b.className === 'on') { lit = i; } });
  return { names: w.children.map(function (b) { return b.textContent; }), lit: lit };
}
// The rows of a category as the page draws them now: [label, what the control shows].
function catRows(title) {
  var out = [], inside = false;
  byId.main.children.forEach(function (x) {
    if (x.className === 'row' && labelText(x.children[0]) === '') { inside = false; }   // the fix row stands outside the categories (0.38.0)
    if (x.className.split(' ').indexOf('cat') >= 0) { inside = x.textContent === title; }
    else if (inside && x.className === 'row') {
      var w = x.children[1];
      var lab = labelText(x.children[0]);
      out.push([lab, w.className === 'numwrap' ? w.children[0].value + ' ' + w.children[1].textContent
        : w.className === 'opts' ? 'choice: ' + choiceOf(lab).names[choiceOf(lab).lit] : w.textContent]);
    }
  });
  return out;
}
// Everything a category shows, top to bottom (0.22.1): the label of each row and each caption line.
function catLines(title) {
  var out = [], inside = false;
  byId.main.children.forEach(function (x) {
    if (x.className === 'row' && labelText(x.children[0]) === '') { inside = false; }   // the fix row stands outside the categories (0.38.0)
    if (x.className.split(' ').indexOf('cat') >= 0) { inside = x.textContent === title; }
    else if (inside && x.className === 'row') { out.push(labelText(x.children[0])); }
    else if (inside && x.className === 'subhead') { out.push(x.textContent); }
  });
  return out;
}
// A number field by its id ("set-" + the setting's id): the way to a row whose label another row shares.
function fieldById(id) { return findIn(function (x) { return x.tagName === 'INPUT' && x.id === id; }); }
function typeIntoId(id, v) {
  var f = fieldById(id);
  f.fire('click');
  f.value = v;
  f.fire('input');
  f.fire('keyup');
  return f;
}
var LISTS = "In the owner's lists";
var DRAWN = 'Not drawn this time';
// 0.36.0: the note while the mod rebuilds its lists - right away, for the open panel (until 0.35.1: "The lists catch up when you
// close the panel.").
var STALE = 'Updating...';

console.log('0. no data yet: the frame only, and nothing next to the panel');
var body = html.split('<body>')[1].split('<' + 'script>')[0];
check('the page body holds ONE element (the panel) - a second visible one would push it off centre',
  [body.slice(0, body.indexOf('<div id="panel">')).trim(), body.slice(body.lastIndexOf('</div>') + 6).trim()], ['', '']);
check('no waiting screen left in the page', [html.indexOf('boot') >= 0, html.indexOf('Waiting for the mod') >= 0], [false, false]);
check('the header names the mod ServitudeNet, and the old mod name is gone from the page',
  [html.indexOf('<div class="title">ServitudeNet<span>Events panel</span></div>') >= 0, html.indexOf("Mothra's Petplay AI") >= 0], [true, false]);
check('the frame is shown as soon as the page has loaded', byId.panel.className, 'on');
check('without data: only "Ask the mod again" in the content', byId.main.textContent, 'Ask the mod again');
check('without data: the legend is hidden', byId.legend.style.display, 'none');
check('without data: no tab is selected', [byId['tab-core'].className, byId['tab-mp'].className, byId['tab-own'].className], ['tab', 'tab', 'tab']);
buttonByText('Ask the mod again').fire('click');
check('it asks the mod for the same data again', lastSent('refresh'), { cmd: 'refresh' });
pressKey('Escape', 27);
check('without data: Escape closes the panel', lastSent('close'), { cmd: 'close' });

console.log('1. service tokens arrive in another case - this left the tabs empty in 0.15.1');
push(1, upper(ROWS));
check('data arrived: the frame is complete', [byId.panel.className, byId.legend.style.display, byId['tab-mp'].className], ['on', 'none', 'tab']);
check('the other case is noted in the host log once', logs.filter(function (l) { return l.indexOf('a kind arrived as "RULE"') >= 0; }).length, 1);
byId['tab-core'].fire('click');
check('core (0.38.0): sub-tabs across the top, in their order - Core standing; no heading inside: the standing sub-tab says it',
  [subtabs(), findIn(function (x) { return x.tagName === 'H2'; })], [standing(CORE_SUBS, 'Core'), null]);
check('core: the old View row is gone - the lists became the View sub-tab, and its button is renamed and moved there',
  [!!buttonByText('What the owner sees'), !!buttonByText('Redraw the sample'), !!buttonByText('Re-enable all failed scenes')], [false, false, false]);
check('core: the loose buttons are the owner\'s alone - "Ask the mod again" left Core (0.36.1: it stands only in an empty panel)',
  byId.main.children.filter(function (x) { return x.className === 'btnrow'; })[0].children.map(function (c) { return c.textContent; }),
  ['Change owner…', 'End servitude…']);
check('with data: "Ask the mod again" is nowhere in the content', byId.main.textContent.indexOf('Ask the mod again') >= 0, false);
byId['tab-mp'].fire('click');
check('Mothra tab: by groups, in each group by state then name', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show']);
check('statuses in the same order', texts(byId.main, 'ev-s'), [LISTS, DRAWN, 'It does not begin here', 'Needs a town or a home', LISTS, LISTS]);
check('colour classes', texts(byId.main, 'ev').map(function () { return 0; }).length, 6);
check('group headers', heads(), ['Rules', 'Scenes', 'Errands', 'Tricks']);
check('no "Deals" on the tab', byId.main.textContent.indexOf('Deals') >= 0, false);
check('no "Nothing here"', byId.main.textContent.indexOf('Nothing here right now.') < 0, true);
byId['tab-own'].fire('click');
check('ServitudeNet Events tab (until 0.38.0 "Own Events")', texts(byId.main, 'ev-n'), ['A night on display']);
check('ServitudeNet Events: the group is called Scenes', heads(), ['Scenes']);
check('no stale note yet', texts(byId.main, 'stale').length, 0);

console.log('2. switch an event off from its card');
byId['tab-mp'].fire('click');
tile('Gag').fire('click');
check('card: heading and chip', findIn(function (x) { return x.tagName === 'H2'; }).textContent, 'Gag' + LISTS);
check('card: description without the name prefix', texts(byId.main, 'desc'), ['keep quiet']);
check('card: where it starts', byId.main.textContent.indexOf('Anywhere') >= 0, true);
var sw = switchOf('Enabled');
check('card: the switch starts On', sw.textContent, 'On');
sw.fire('click');
check('sent: off (kind in lower case, the name untouched)', lastSent('off'), { cmd: 'off', kind: 'rule', name: 'Gag', on: false });
check('card: the switch reads Off', switchOf('Enabled').textContent, 'Off');
check('card: chip text and colour', [findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).textContent,
  findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).className], ['Switched off by you', 'chip x']);
check('stale note', texts(byId.main, 'stale'), [STALE]);
buttonByText('Back').fire('click');
check('tab: the tile is dimmed', tile('Gag').className, 'ev x');
check('tab: switched-off tile sorts last in its group', texts(byId.main, 'ev-n').slice(0, 2), ['Ask', 'Gag']);
check('tab: the tile says so', texts(byId.main, 'ev-s')[1], 'Switched off by you');
check('the names were never touched', texts(byId.main, 'ev-n'), ['Ask', 'Gag', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show']);

console.log('3. the same build again - the switch stays; a newer build - the mod\'s state');
push(1, upper(ROWS));
byId['tab-mp'].fire('click');
check('same build: still switched off', texts(byId.main, 'ev-s')[1], 'Switched off by you');
check('same build: stale note stays', texts(byId.main, 'stale').length, 1);
push(2, upper(ROWS));
byId['tab-mp'].fire('click');
check('new build: the mod\'s state', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show']);
check('new build: stale note gone', texts(byId.main, 'stale').length, 0);

console.log('4. "Try again here" for a scene that failed here');
var failed = upper(ROWS);
failed[2].c = 'failed';
failed[2].cl = 'X';
failed[2].r = 'failed to start here - re-enable to try again';
push(3, failed);
byId['tab-mp'].fire('click');
tile('Walkies').fire('click');
check('card: the chip names the failure', findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).textContent, 'Failed to start here - re-enable to try again');
check('card: the chip is dimmed', findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).className, 'chip x');
check('card: the button is offered', !!buttonByText('Try again here'), true);
buttonByText('Try again here').fire('click');
check('sent: reenable', lastSent('reenable'), { cmd: 'reenable', name: 'Walkies' });
check('card: pending status and colour', [findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).textContent,
  findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).className], ['Refreshes when you close the panel', 'chip y']);
buttonByText('Back').fire('click');
check('tab: pending tile is amber', tile('Walkies').className, 'ev y');

console.log('5. the lists of the owner (the View sub-tab of Core since 0.38.0), AI off, no events, a bad record');
push(4, upper(ROWS));
byId['tab-core'].fire('click');
check('core: no stale note', texts(byId.main, 'stale').length, 0);
subTab('View').fire('click');
check('the View sub-tab stands; the legend stays away - these are lists, not tiles',
  [subtabs(), byId.legend.style.display], [standing(CORE_SUBS, 'View'), 'none']);
check('view: the lists', [byId.main.textContent.indexOf('Gag - a') >= 0, byId.main.textContent.indexOf('Delivery - a') >= 0], [true, true]);
check('view: the section names', heads(), ['Rules shown to the owner', 'Scenes shown to the owner', 'Errands shown to the owner', 'Tricks shown to the owner (1 of 2 - there may be more)', 'The rest of the owner\'s picture']);
check('view: the tricks, with "x of y"', byId.main.textContent.indexOf('Solo show - a') >= 0 && byId.main.textContent.indexOf('1 of 2') >= 0, true);
check('view: rules on the pet', byId.main.textContent.indexOf('Rules on the pet') >= 0, true);
check('view: no separate court row - the court visit stands inside the scene list', byId.main.textContent.indexOf('Court matters') < 0, true);
check('view: no "Deals" on the page', byId.main.textContent.indexOf('Deals') >= 0, false);
check('view: no "Back" button - it is a sub-tab now, not a screen', !!buttonByText('Back'), false);
check('view: lately', byId.main.textContent.indexOf('the Gag rule (1 h ago)') >= 0, true);
push(5, []);
byId['tab-mp'].fire('click');
check('no events: the note', byId.main.textContent.indexOf('Nothing here right now.') >= 0, true);
check('no events: the page log says so', [endLog().indexOf('rows 0 of 0') >= 0, endLog().indexOf('kinds {}') >= 0], [true, true]);
push(6, upper(ROWS), 0);
check('AI off: the tabs say so', byId.main.textContent.indexOf('AI mode is off') >= 0, true);
check('the page log names the kinds as they arrived (lower-cased)', endLog().indexOf('kinds {"rule":2,"scene":3,"errand":1,"trick":1}') >= 0, true);
sandbox.mpnBegin();
sandbox.mpnRows(['rule', 'Gag', 'scope'].join(SEP));
sandbox.mpnEnd('1');
// 0.36.0: a record that came broken counts as lost - the page asks for the same data in small batches (section 22)
check('a short record is dropped and logged', [lastSent('state').bad, logs.some(function (l) { return l.indexOf('3 fields instead of 12') >= 0; })], [1, true]);

console.log('6. the mod opens the panel again: start on the tabs, not on a card left open');
push(7, upper(ROWS));
byId['tab-mp'].fire('click');
tile('Gag').fire('click');
check('a card is open', !!findIn(function (x) { return x.className === 'card'; }), true);
sandbox.mpnOpen();
check('mpnOpen: back on the tab, every event there', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show']);
pressKey('Escape', 27);
check('on a tab: Escape asks the mod to close', lastSent('close'), { cmd: 'close' });

console.log('7. cooldowns: the global one on the Blocks sub-tab of Core (0-100 game hours), the event\'s own one on its card (0-30 game days)');
var cd = copy(ROWS);
cd[1].cd = '3';                                                     // Ask: its own cooldown is 3 days
cd[0].s = 'blocked'; cd[0].c = 'cooldown'; cd[0].cl = 'r'; cd[0].r = 'on cooldown - back in 3 days';   // Gag: on its cooldown
push(8, cd, 1, 24);
onCore('Blocks');
check('core: the global cooldown is a number field, with "hours" to its right',
  [!!numField('Global cooldown'), numField('Global cooldown').value, unitOf('Global cooldown')], [true, '24', 'hours']);
typeInto('Global cooldown', '36');
check('core: the typed number went to the mod', lastSent('set'), { cmd: 'set', key: 'MPN_CDGlobal', value: 36 });
check('core: the field shows what was typed, without waiting for the mod', numField('Global cooldown').value, '36');
push(8, cd, 1, 36);
check('core: the lists are marked to catch up when the page is drawn again', texts(byId.main, 'stale'), [STALE]);
byId['tab-mp'].fire('click');
check('tab: within its group an event on its cooldown sorts after the available ones and says how long is left',
  [texts(byId.main, 'ev-n'), texts(byId.main, 'ev-s')], [['Ask', 'Gag', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show'],
    [DRAWN, 'On cooldown - back in 3 days', 'It does not begin here', 'Needs a town or a home', LISTS, LISTS]]);
check('tab: it has the colour of a block that clears by itself', tile('Gag').className, 'ev r');
tile('Ask').fire('click');
check('card: the cooldown of the event is a number field, with "days" to its right',
  [!!numField('Cooldown'), numField('Cooldown').value, unitOf('Cooldown')], [true, '3', 'days']);
typeInto('Cooldown', '4');
check('card: the typed number went to the mod as command cd (kind in lower case, the name untouched)', lastSent('cd'), { cmd: 'cd', kind: 'rule', name: 'Ask', value: 4 });
check('card: the field shows what was typed', numField('Cooldown').value, '4');
check('card: the event\'s own state is still the mod\'s (only the cooldown was touched)',
  findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).textContent, DRAWN);
push(8, cd, 1, 36);
check('card: the lists are marked to catch up when the page is drawn again', texts(byId.main, 'stale'), [STALE]);
buttonByText('Back').fire('click');
check('tab: the tile keeps the mod\'s state - whether the cooldown blocks is the mod\'s to say', tile('Ask').className, 'ev y');
tile('Gag').fire('click');
check('card of an event on its cooldown: the status line carries the time', byId.main.textContent.indexOf('On cooldown - back in 3 days') >= 0, true);
check('card: no placeholder text is left', byId.main.textContent.indexOf('not in this version') < 0, true);
var one = copy(cd);
one[1].cd = '1';
push(9, one);
byId['tab-mp'].fire('click');
tile('Ask').fire('click');
check('a newer build brings the mod\'s values', numField('Cooldown').value, '1');
var zero = copy(cd);
zero[1].cd = '0';
push(10, zero);
byId['tab-mp'].fire('click');
tile('Ask').fire('click');
check('card: no cooldown is shown as 0', numField('Cooldown').value, '0');
check('card: no - or + buttons are left on the panel', stepButtons(), []);
check('no stepper styles are left in the page', html.indexOf('.stepper') >= 0, false);

console.log('8. a number field: typed on the keyboard, kept inside its range, never lost');
push(11, upper(ROWS), 1, 24);
onCore('Core');
check('core: the number settings of the Core sub-tab - the owner\'s initiative and his punishment pause (0.38.0: the lists and the blocks moved to sub-tabs of their own)',
  [numberRows(), heads()], [[['Owner initiative: an urge every', '4', 'hours'], [VIOL_LABEL, '3', 'minutes']], ['The owner', 'Active rules']]);
onCore('View');
check('view: "The owner sees at most" with its unit', numberRows(), [['The owner sees at most', '5', 'at a time']]);
onCore('Blocks');
check('blocks: the repeat window, the limit of rules ("at once" since 0.38.0 - not "on the pet at once"), the limit of device rules (0.41.0), the global cooldown, each with its unit; no heading inside',
  [numberRows(), heads()],
  [[["Don't repeat past", '0', 'events'], ['Maximum rules', '3', 'at once'], ['Maximum device rules', '10', 'at once'], ['Global cooldown', '24', 'hours']], []]);
// 0.22.0: the story boxes switch moved to Settings of the Petplay tab (under its new name); no section of the plugin
// is left on Core - on none of its sub-tabs.
onCore('Core');
check('core: the story boxes switch is gone from here, both names of it',
  [sectionOfRow("Show the mod's story boxes"), sectionOfRow(NARRATION), byId.main.textContent.indexOf('story box') >= 0], [null, null, false]);
check('core: no - or + buttons', stepButtons(), []);
onCore('Blocks');
// 0.20.1: one dungeon toggle, and it blocks every event there
check('blocks: one toggle about dungeons, named for what it blocks',
  [!!switchOf('Block all events in dungeons'), !!switchOf('Restricting events stay out of dungeons'), !!switchOf('Quiet in dungeons')], [true, false, false]);
switchOf('Block all events in dungeons').fire('click');
check('blocks: the dungeon toggle goes to the mod under the block rule key', lastSent('set'), { cmd: 'set', key: 'MPN_Rule|dungeon', value: 0 });
// 0.34.2: heavy bondage outside towns - on by default, in Blocks, under its own rule key
check('blocks: the heavy bondage toggle stands here, switched on by default',
  [switchOf('Disable heavy bondage outside towns') !== null, switchOf('Disable heavy bondage outside towns').textContent], [true, 'On']);
switchOf('Disable heavy bondage outside towns').fire('click');
check('blocks: the heavy bondage toggle goes to the mod under the block rule key', lastSent('set'), { cmd: 'set', key: 'MPN_Rule|heavy', value: 0 });
onCore('View');
// 0.20.2: the one-event-per-group toggle stands with the lists it shapes, right under the size of the lists
check('view: the one-event-per-group toggle stands under "The owner sees at most", before the lists, switched on by default',
  [switchOf('Show owner at least 1 event from each group if able') !== null,
   switchOf('Show owner at least 1 event from each group if able').textContent,
   rowIndexOf('Show owner at least 1 event from each group if able') - rowIndexOf('The owner sees at most'), heads()[0]],
  [true, 'On', 1, 'Rules shown to the owner']);
switchOf('Show owner at least 1 event from each group if able').fire('click');
check('view: the toggle goes to the mod under its own key', lastSent('set'), { cmd: 'set', key: 'MPN_OnePerGroup', value: 0 });
check('the page styles the field and the unit', [html.indexOf('input.num {') >= 0, html.indexOf('.unit {') >= 0], [true, true]);
// What every number field asks the host's keyboard for, on each sub-tab where one stands.
function asks() {
  var o = {};
  numberRows().forEach(function (r) { o[r[0]] = numField(r[0]).attrs.inputmode + '/' + numField(r[0]).attrs.enterkeyhint; });
  return o;
}
onCore('Blocks');
var askB = asks();
onCore('View');
var askV = asks();
onCore('Core');
check('every field asks the host\'s on-screen keyboard for the pad of digits, and "Done" for its Enter key',
  [askB, askV, asks()],
  [{ "Don't repeat past": 'numeric/done', 'Maximum rules': 'numeric/done', 'Maximum device rules': 'numeric/done', 'Global cooldown': 'numeric/done' },
   { 'The owner sees at most': 'numeric/done' }, { 'Owner initiative: an urge every': 'numeric/done', 'Owner punishes the broken rule after': 'numeric/done' }]);
onCore('Blocks');
var sets = sentCount('set');
var g = numField('Global cooldown');
g.fire('click');
check('a click empties the field and keeps the old value as its placeholder; the click itself sends nothing', [g.value, g.placeholder, sentCount('set') - sets], ['', '24', 0]);
g.fire('click');
check('a second click changes nothing', [g.value, g.placeholder, sentCount('set') - sets], ['', '24', 0]);
g.blur();
check('left without typing: the old value stands, nothing is sent', [g.value, g.placeholder, sentCount('set') - sets], ['24', '', 0]);
g.focus();
check('the focus alone (as from Tab) starts a new number too', [g.value, g.placeholder], ['', '24']);
key('Global cooldown', '1');
check('each key reaches the mod at once: "1"', lastSent('set'), { cmd: 'set', key: 'MPN_CDGlobal', value: 1 });
key('Global cooldown', '12');
check('..."12" (keyup repeats the input, but is not sent twice)', [lastSent('set').value, sentCount('set') - sets], [12, 2]);
key('Global cooldown', '1a2');
check('only digits count: "1a2" reads 12 - and is not sent again', [g.value, sentCount('set') - sets], ['12', 2]);
key('Global cooldown', '007');
check('leading zeros go: "007" reads 7', [g.value, lastSent('set').value], ['7', 7]);
key('Global cooldown', '150');
check('above the range it is cut to the top: "150" reads 100', [g.value, lastSent('set').value, g.maxLength], ['100', 100, 3]);
key('Global cooldown', '');
check('deleted to nothing means the bottom of the range: "" sends 0, and the field says so faintly', [g.value, lastSent('set').value, g.placeholder], ['', 0, '0']);
sets = sentCount('set');
pressKey('Enter', 13);
check('Enter leaves the field and sends nothing more; an emptied field shows the number it means', [doc.activeElement, g.value, g.placeholder, sentCount('set') - sets], [null, '0', '', 0]);
onCore('View');
typeInto('The owner sees at most', '0');
check('a range that starts at 1: "0" reads 1', [numField('The owner sees at most').value, lastSent('set')], ['1', { cmd: 'set', key: 'MPN_OfferCount', value: 1 }]);
onCore('Blocks');
typeInto("Don't repeat past", '3');
check('the repeat window is typed too', lastSent('set'), { cmd: 'set', key: 'MPN_NoRepeat', value: 3 });
onCore('Core');
typeInto('Owner initiative: an urge every', '8');
check('and the initiative', [lastSent('set'), numField('Owner initiative: an urge every').value], [{ cmd: 'set', key: 'MPN_Initiative', value: 8 }, '8']);
onCore('Blocks');
typeInto('Global cooldown', '3');
push(12, upper(ROWS), 1, 3);
check('data from the mod arriving while the field has the focus: the page is drawn again, the field keeps the focus and the typed number',
  [doc.activeElement && doc.activeElement.tagName, doc.activeElement && doc.activeElement.id, numField('Global cooldown').value], ['INPUT', 'num-cdglobal', '3']);
check('...the focus given back is not taken for a new click into the field (the number is not cleared), and nothing is left armed',
  [numField('Global cooldown').value, numField('Global cooldown').placeholder || '', numField('Global cooldown').mpnBack, sentCount('set') - sets], ['3', '', false, 4]);
key('Global cooldown', '36');
check('...and typing goes on from there', lastSent('set'), { cmd: 'set', key: 'MPN_CDGlobal', value: 36 });
byId['tab-mp'].fire('click');
tile('Ask').fire('click');
typeInto('Cooldown', '35');
check('days are cut at 30: "35" reads 30', [numField('Cooldown').value, lastSent('cd').value], ['30', 30]);
var closes = sentCount('close');
pressKey('Escape', 27);
check('Escape in a number field only leaves the field: the card stays, nothing is closed, the typed number is already with the mod',
  [doc.activeElement, !!tile('Ask'), !!numField('Cooldown'), sentCount('close') - closes, lastSent('cd').value], [null, false, true, 0, 30]);
pressKey('Escape', 27);
check('a second Escape steps back to the tab', [doc.activeElement, !!tile('Ask'), sentCount('close') - closes], [null, true, 0]);
pressKey('Escape', 27);
check('on the tab: Escape asks the mod to close', lastSent('close'), { cmd: 'close' });
onCore('View');
typeInto('The owner sees at most', '6');
pressKey('Escape', 27);
check('on a tab too: Escape in a field leaves the field and does not close the panel',
  [doc.activeElement, numField('The owner sees at most').value, sentCount('close') - closes], [null, '6', 1]);

console.log('9. "Trigger now": the card of every event can ask the owner to start it here and now (debug)');
push(20, upper(ROWS), 1, 0);
byId['tab-mp'].fire('click');
tile('Ask').fire('click');
var trig = buttonByText('Trigger now');
check('card: the button is there, whatever the state of the event', !!trig, true);
trig.fire('click');
check('sent: trigger (kind in lower case, the name untouched)', lastSent('trigger'), { cmd: 'trigger', kind: 'rule', name: 'Ask' });
check('the page changes nothing itself: the mod closes the panel, the owner\'s reaction is the answer',
  [!!numField('Cooldown'), !!buttonByText('Trigger now'), byId.main.textContent.indexOf('catch up') >= 0], [true, true, false]);
var trigCards = [];
['Walkies', 'Meeting with the Jarl', 'Delivery'].forEach(function (n) {
  buttonByText('Back').fire('click');
  tile(n).fire('click');
  buttonByText('Trigger now').fire('click');
  trigCards.push(lastSent('trigger'));
});
check('scenes of the plugin, the court visit and errands too', trigCards,
  [{ cmd: 'trigger', kind: 'scene', name: 'Walkies' }, { cmd: 'trigger', kind: 'scene', name: 'Meeting with the Jarl' }, { cmd: 'trigger', kind: 'errand', name: 'Delivery' }]);
byId['tab-own'].fire('click');
tile('A night on display').fire('click');
buttonByText('Trigger now').fire('click');
check('and the core\'s own scene', lastSent('trigger'), { cmd: 'trigger', kind: 'scene', name: 'A night on display' });
push(21, copy(ROWS), 0, 0);
check('AI off: nobody is sent anything to decide on - no button, and nothing more is asked',
  [!!buttonByText('Trigger now'), lastSent('trigger').name], [false, 'A night on display']);

console.log('10. the limit of rules and the rules on the pet (0.19.0)');
var ONPET = [['Gag', 'Active - 5 h left, 2 to drink'], ['Ask', "Over - waiting for your owner's word"], ['Bondage', 'Broken - report to your owner']];
var lim = copy(ROWS);
lim[0].s = 'blocked'; lim[0].c = 'active'; lim[0].cl = 'r'; lim[0].r = 'Active - 5 h left, 2 to drink';   // Gag: on the pet
lim[1].s = 'blocked'; lim[1].c = 'limit'; lim[1].cl = 'r'; lim[1].r = 'The limit of rules is reached (3 of 3)';   // Ask: the limit holds
push(30, lim, 1, 0, 3, ONPET);
onCore('Core');
check('core: the block "Active rules" stands under the owner\'s settings, last on the sub-tab',
  heads(), ['The owner', 'Active rules']);
check('core: the rules on the pet, each with the status as the mod words it (the page adds nothing)',
  [texts(byId.main, 'on-n'), texts(byId.main, 'on-s')],
  [['Gag', 'Ask', 'Bondage'], ['Active - 5 h left, 2 to drink', "Over - waiting for your owner's word", 'Broken - report to your owner']]);
onCore('Blocks');
check('blocks: the limit of rules is a number field, with "at once" to its right (0.38.0: not "on the pet at once")',
  [!!numField('Maximum rules'), numField('Maximum rules').value, unitOf('Maximum rules')], [true, '3', 'at once']);
typeInto('Maximum rules', '4');
check('blocks: the typed limit went to the mod', lastSent('set'), { cmd: 'set', key: 'MPN_MaxRules', value: 4 });
check('blocks: the field shows what was typed, without waiting for the mod', numField('Maximum rules').value, '4');
push(30, lim, 1, 0, 4, ONPET);
check('blocks: the lists are marked to catch up when the page is drawn again', texts(byId.main, 'stale'), [STALE]);
typeInto('Maximum rules', '12');
check('blocks: the limit stays inside 0-10', [numField('Maximum rules').value, lastSent('set').value], ['10', 10]);
push(31, lim, 1, 0, 10, ONPET);
check('blocks: a newer build brings the mod\'s limit, and the note is gone', [numField('Maximum rules').value, texts(byId.main, 'stale').length], ['10', 0]);
byId['tab-mp'].fire('click');
check('tab: a rule on the pet says so with the time left, in the colour of a block that clears by itself; a rule held by the limit names it',
  [texts(byId.main, 'ev-n').slice(0, 2), texts(byId.main, 'ev-s').slice(0, 2), tile('Gag').className],
  [['Ask', 'Gag'], ['The limit of rules is reached (3 of 3)', 'Active - 5 h left, 2 to drink'], 'ev r']);
tile('Gag').fire('click');
check('card of a rule on the pet: the chip carries its status',
  findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).textContent, 'Active - 5 h left, 2 to drink');
check('card: the status line of the card says the same', texts(byId.main, 'kv').filter(function (t) { return t.indexOf('Status') === 0; })[0], 'StatusActive - 5 h left, 2 to drink');
push(32, upper(ROWS), 1, 0, 3, []);
onCore('Core');
check('core: no rules on the pet - the block says so', texts(byId.main, 'faint'), ['(none right now)']);
push(33, upper(ROWS), 0, 0, 3, ONPET);
check('AI off: the rules on the pet are not shown (only the AI keeps that list current)', heads().indexOf('Active rules') >= 0, false);
onCore('Blocks');
check('AI off: the limit field stays - it is the player\'s own setting', !!numField('Maximum rules'), true);
push(34, upper(ROWS), 1, 0, 0, []);
check('blocks: the limit 0 is a number like any other', numField('Maximum rules').value, '0');

console.log('11. the Settings sub-tab of the Petplay tab (0.22.0)');
push(40, upper(ROWS), 1, 24);
byId['tab-mp'].fire('click');
check('the Petplay tab opens on its events, with the two sub-tabs across the top: Events standing',
  [subtabs(), texts(byId.main, 'ev-n')], [[['Events', 'subtab sel'], ['Settings', 'subtab']], ['Gag', 'Ask', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show']]);
check('the sub-tabs are the first thing on the tab, the legend stands under the events',
  [byId.main.children[0].className, byId.legend.style.display], ['subtabs', '']);
byId['tab-core'].fire('click');
check('Core has sub-tabs of its own (0.38.0; Content since 0.41.0)', subtabs().map(function (s) { return s[0]; }), ['Core', 'View', 'Blocks', 'Content', 'Devices']);
byId['tab-own'].fire('click');
check('ServitudeNet Events has no sub-tabs', subtabs(), []);
byId['tab-mp'].fire('click');
buttonByText('Settings').fire('click');
check('Settings: the standing sub-tab, the legend away (it explains the tiles)',
  [subtabs(), byId.legend.style.display], [[['Events', 'subtab'], ['Settings', 'subtab sel']], 'none']);
check('Settings: the categories as headers with an arrow, all folded - the first is the mod\'s own, "ServitudeNet" (0.38.0); nothing stands above them',
  [cats(), cats().map(catClass), byId.main.children[1].className],
  [CATS8, FOLDED9, 'cat']);
check('...and under all the categories, at the very bottom of the page, outside them, the row of "Fix other MP settings" - it is drawn whether they are folded or open (0.38.0)',
  fixRow(), ['row', [FIX_HINT], FIX_LABEL, false]);
check('the page log counted the settings of the push', endLog().indexOf(', sets 45,') >= 0, true);
buttonByText('ServitudeNet').fire('click');
check('a click opens the category: the arrow turns, its rows stand under it - the narration switch, "Laws and registration mechanic", the switch of the court visit',
  [catClass('ServitudeNet'), catRows('ServitudeNet')], ['cat open', [[NARRATION, 'On'], [LAWS_LABEL, 'On'], [COURT_LABEL, 'On']]]);
check('the laws switch carries its hint inside its own cell, under the label (the user\'s word of 2026-12-23); the court switch has no hint while on; nothing stands between the rows and the next category',
  (function () {
    var k = rowIndexOf(LAWS_LABEL);
    var k2 = rowIndexOf(COURT_LABEL);
    return [hintsOf(LAWS_LABEL), byId.main.children[k].className, k2, byId.main.children[k2 + 1].className.split(' ')[0], texts(byId.main, 'note')];
  })(),
  [[LAWS_HINT], 'row', rowIndexOf(LAWS_LABEL) + 1, 'cat', []]);
// The mod's 10th core field is its story boxes (0 = off): in AI mode their text goes to the owner as narration.
switchOf('Enable skyrimnet narration for MP events when possible').fire('click');
check('narration off: the mod is told under its story-box key, the other way round (boxes on)',
  [lastSent('set'), switchOf('Enable skyrimnet narration for MP events when possible').textContent],
  [{ cmd: 'set', key: 'MPN_StoryBoxes', value: 1 }, 'Off']);
switchOf('Enable skyrimnet narration for MP events when possible').fire('click');
check('narration on again', [lastSent('set'), switchOf('Enable skyrimnet narration for MP events when possible').textContent],
  [{ cmd: 'set', key: 'MPN_StoryBoxes', value: 0 }, 'On']);
push(41, upper(ROWS), 1, 24, undefined, undefined, 1);
check('...and the mod\'s value is the truth: boxes on with the mod - the switch reads Off',
  switchOf('Enable skyrimnet narration for MP events when possible').textContent, 'Off');
var WAIT = 'Jump forward~Adjust timescale~No fast forward';
buttonByText('Waiting').fire('click');
check('Waiting: the wait mode as three buttons, the standing one lit; the timescale stays away outside "Adjust timescale"',
  [catClass('Waiting'), choiceOf('Wait mode'), !!numField('Adjusted timescale')], ['cat open', { names: ['Jump forward', 'Adjust timescale', 'No fast forward'], lit: 0 }, false]);
switchOf('Wait mode').children[1].fire('click');
check('a choice goes to the plugin as "mpset" with the number of the choice', [lastSent('mpset'), choiceOf('Wait mode').lit],
  [{ cmd: 'mpset', id: 'waitmode', value: 1 }, 1]);
check('...and the row that waits for that choice is drawn at once, with the plugin\'s value',
  [numField('Adjusted timescale').value, numField('Adjusted timescale').maxLength, unitOf('Adjusted timescale')], ['60', 3, '']);
switchOf('Wait mode').children[1].fire('click');
check('the standing choice is not sent again', sentCount('mpset'), 1);
answer([setRow('Waiting', 'waitmode', 'choice', 'Wait mode', '1', '', '', '', WAIT, '')]);
check('the plugin\'s answer takes the place of its row, no bad record logged',
  [choiceOf('Wait mode'), logs.filter(function (l) { return l.indexOf('a setting came in') >= 0; }).length],
  [{ names: ['Jump forward', 'Adjust timescale', 'No fast forward'], lit: 1 }, 0]);
typeInto('Adjusted timescale', '45');
check('a number typed: to the plugin as "mpset", the field keeps what was typed',
  [lastSent('mpset'), numField('Adjusted timescale').value], [{ cmd: 'mpset', id: 'timescale', value: 45 }, '45']);
typeInto('Adjusted timescale', '999');
check('kept inside 21-300: "999" reads 300', [numField('Adjusted timescale').value, lastSent('mpset').value], ['300', 300]);
buttonByText('Time in the pillory').fire('click');
check('Time in the pillory: a switch and two numbers with "hours"', catRows('Time in the pillory'),
  [['Pillories only', 'Off'], ['Locked in for at least', '2 hours'], ['Locked in for at most', '4 hours']]);
switchOf('Pillories only').fire('click');
check('a switch of the plugin: "mpset" 1', [lastSent('mpset'), switchOf('Pillories only').textContent], [{ cmd: 'mpset', id: 'pillories', value: 1 }, 'On']);
typeInto('Locked in for at least', '6');
check('...typed above the maximum', [lastSent('mpset'), catRows('Time in the pillory').slice(1)],
  [{ cmd: 'mpset', id: 'lockmin', value: 6 }, [['Locked in for at least', '6 hours'], ['Locked in for at most', '4 hours']]]);
answer([setRow('Time in the pillory', 'lockmin', 'num', 'Locked in for at least', '6', '1', '12', 'hours', '', ''),
        setRow('Time in the pillory', 'lockmax', 'num', 'Locked in for at most', '6', '1', '12', 'hours', '', '')]);
check('the plugin pulls the maximum along, both fields show it, the one being typed keeps the focus',
  [catRows('Time in the pillory').slice(1), doc.activeElement && doc.activeElement.id],
  [[['Locked in for at least', '6 hours'], ['Locked in for at most', '6 hours']], 'set-lockmin']);
buttonByText('Reward after an event').fire('click');
check('Reward after an event: the switch, and the two gold numbers while it is on', catRows('Reward after an event'),
  [['Reward the pet', 'On'], ['Gold at least', '10 gold'], ['Gold at most', '50 gold']]);
typeInto('Gold at least', '60');
check('...the minimum typed above the maximum', [lastSent('mpset'), catRows('Reward after an event').slice(1)],
  [{ cmd: 'mpset', id: 'goldmin', value: 60 }, [['Gold at least', '60 gold'], ['Gold at most', '50 gold']]]);
answer([setRow('Reward after an event', 'goldmin', 'num', 'Gold at least', '60', '0', '500', 'gold', '', 'reward=1'),
        setRow('Reward after an event', 'goldmax', 'num', 'Gold at most', '60', '0', '500', 'gold', '', 'reward=1')]);
check('...the plugin pulls the maximum along', catRows('Reward after an event'),
  [['Reward the pet', 'On'], ['Gold at least', '60 gold'], ['Gold at most', '60 gold']]);
switchOf('Reward the pet').fire('click');
check('the reward switched off: "mpset" 0, and the gold rows are not drawn',
  [lastSent('mpset'), catRows('Reward after an event')], [{ cmd: 'mpset', id: 'reward', value: 0 }, [['Reward the pet', 'Off']]]);
answer([setRow('Reward after an event', 'reward', 'toggle', 'Reward the pet', '0', '', '', '', '', '')]);
check('...the plugin\'s answer changes nothing more', catRows('Reward after an event'), [['Reward the pet', 'Off']]);
buttonByText('Time in the pillory').fire('click');
check('a second click folds the category, its rows are gone', [catClass('Time in the pillory'), !!switchOf('Pillories only')], ['cat', false]);
buttonByText('Events').fire('click');
check('back on Events: the events, no category', [subtabs(), cats().length, texts(byId.main, 'ev-n').length],
  [[['Events', 'subtab sel'], ['Settings', 'subtab']], 0, 6]);
buttonByText('Settings').fire('click');
var OPEN = ['cat open', 'cat open', 'cat', 'cat open', 'cat', 'cat', 'cat', 'cat', 'cat'];   // ServitudeNet, Waiting, Reward opened by the checks
check('Settings again: the categories the player opened stay open, the folded one stays folded',
  [cats().map(catClass), catRows('Reward after an event')], [OPEN, [['Reward the pet', 'Off']]]);
var s2 = SETS.slice();
s2[0] = setRow('Waiting', 'waitmode', 'choice', 'Wait mode', '1', '', '', '', WAIT, '');
s2[1] = setRow('Waiting', 'timescale', 'num', 'Adjusted timescale', '90', '21', '300', '', '', 'waitmode=1');
push(42, upper(ROWS), 1, 24, undefined, undefined, 0, s2);
check('a newer build brings the plugin\'s values; the opened categories stay open',
  [choiceOf('Wait mode').lit, numField('Adjusted timescale').value, cats().map(catClass)], [1, '90', OPEN]);
push(43, upper(ROWS), 0, 24, undefined, undefined, 0, s2);
check('AI mode off: the settings stay (they are the plugin\'s own values, whatever the owner is told); "Fix other MP settings" needs AI mode - it is disabled',
  [cats().length, catRows('ServitudeNet'), buttonByText(FIX_LABEL).disabled],
  [9, [[NARRATION, 'On'], [LAWS_LABEL, 'On'], [COURT_LABEL, 'On']], true]);
var before = cats();
sandbox.mpnSet('Waiting|waitmode|choice');
check('a short setting is dropped and logged, the page stands',
  [cats(), logs[logs.length - 1].indexOf('a setting came in 3 fields instead of 10') >= 0], [before, true]);
push(44, upper(ROWS), 1, 24, undefined, undefined, 0, [setRow('Waiting', 'timescale', 'num', 'Adjusted timescale', '60', '21', '300', '', '', 'waitmode=1')]);
check('a category with nothing to show is not drawn at all', cats(), ['ServitudeNet']);
push(45, upper(ROWS), 1, 24, undefined, undefined, 0, []);
check('no settings from the plugin: the mod\'s own category alone', [cats(), catRows('ServitudeNet')],
  [['ServitudeNet'], [[NARRATION, 'On'], [LAWS_LABEL, 'On'], [COURT_LABEL, 'On']]]);
push(46, upper(ROWS), 1, 24);
var closes = sentCount('close');
pressKey('Escape', 27);
check('Escape on Settings steps back to the events, the panel stays open', [subtabs(), sentCount('close') - closes],
  [[['Events', 'subtab sel'], ['Settings', 'subtab']], 0]);
buttonByText('Settings').fire('click');
typeInto('Gold at least', '20');
pressKey('Escape', 27);
check('Escape in a settings field only leaves the field', [subtabs(), sentCount('close') - closes, !!numField('Gold at least')],
  [[['Events', 'subtab'], ['Settings', 'subtab sel']], 0, true]);
pressKey('Escape', 27);
check('a second Escape steps back to the events', subtabs(), [['Events', 'subtab sel'], ['Settings', 'subtab']]);
pressKey('Escape', 27);
check('then Escape asks the mod to close', lastSent('close'), { cmd: 'close' });
check('no - or + buttons on the Settings either', stepButtons(), []);
push(47, upper(ROWS), 1, 24);
byId['tab-mp'].fire('click');
tile('Gag').fire('click');
switchOf('Enabled').fire('click');
buttonByText('Back').fire('click');
check('the note about the lists catching up stands under the sub-tabs, not above them',
  [byId.main.children[0].className, byId.main.children[1].className], ['subtabs', 'note stale']);
buttonByText('Settings').fire('click');
check('on Settings the note stands under the sub-tabs too (0.38.0: "Fix other MP settings" is answered by the lists)',
  [texts(byId.main, 'stale'), byId.main.children[0].className, byId.main.children[1].className], [[STALE], 'subtabs', 'note stale']);

console.log('12. the categories Walkies, Registration, Laws (0.22.1)');
push(50, upper(ROWS), 1, 24);
check('nine categories now - the mod\'s own first, then the plugin\'s in the order of the catalog', cats(), CATS8);
buttonByText('Walkies').fire('click');
check('Walkies: whole hours 1-6 (the plugin keeps halves; the field shows the nearest whole number)', catRows('Walkies'),
  [['Walk at least', '1 hours'], ['Walk at most', '2 hours'], ['No fast travel on the leash / errands', 'On']]);
typeInto('Walk at least', '3');
check('...typed: "mpset", the minimum above the maximum', [lastSent('mpset'), catRows('Walkies')],
  [{ cmd: 'mpset', id: 'walkmin', value: 3 }, [['Walk at least', '3 hours'], ['Walk at most', '2 hours'], ['No fast travel on the leash / errands', 'On']]]);
answer([setRow('Walkies', 'walkmin', 'num', 'Walk at least', '3', '1', '6', 'hours', '', ''),
        setRow('Walkies', 'walkmax', 'num', 'Walk at most', '3', '1', '6', 'hours', '', '')]);
check('...the plugin pulls the maximum along', catRows('Walkies'), [['Walk at least', '3 hours'], ['Walk at most', '3 hours'], ['No fast travel on the leash / errands', 'On']]);
switchOf('No fast travel on the leash / errands').fire('click');
check('...the switch of 0.42.2: off, "mpset" by its id', [lastSent('mpset'), switchOf('No fast travel on the leash / errands').textContent], [{ cmd: 'mpset', id: 'travel', value: 0 }, 'Off']);
answer([setRow('Walkies', 'travel', 'toggle', 'No fast travel on the leash / errands', '0', '', '', '', '', '')]);
typeInto('Walk at most', '9');
check('kept inside 1-6: "9" reads 6', [numField('Walk at most').value, lastSent('mpset').value], ['6', 6]);
buttonByText('Registration').fire('click');
check('Registration: the time on display at court, 1-12 hours', catRows('Registration'), [['Time on display at court', '4 hours']]);
typeInto('Time on display at court', '8');
check('...typed: "mpset"', [lastSent('mpset'), numField('Time on display at court').value], [{ cmd: 'mpset', id: 'observe', value: 8 }, '8']);
buttonByText('Laws').fire('click');
check('Laws, top to bottom: the switch, the pet\'s laws under the plugin\'s own caption, the person\'s under theirs, the guards',
  catLines('Laws'),
  ['Laws enforced by guards', 'Laws for a Pet', 'Nudity', 'Sex in public', 'Carrying an equipped weapon', 'Casting magic', 'Shouting', 'Wearing body armor',
    'Out of your collar', 'Relieving yourself in public', 'Laws for a Person', 'Nudity', 'Sex in public', 'Carrying an equipped weapon', 'Casting magic',
    'Shouting', 'Wearing body armor', 'Wearing a collar', 'Relieving yourself in public', 'Guards check every', 'Warning before the bounty']);
check('...with their bounties and units', catRows('Laws').slice(1, 4).concat(catRows('Laws').slice(-3)),
  [['Nudity', '0 gold'], ['Sex in public', '0 gold'], ['Carrying an equipped weapon', '100 gold'], ['Relieving yourself in public', '40 gold'],
    ['Guards check every', '30 seconds'], ['Warning before the bounty', 'On']]);
var sh = findIn(function (x) { return x.className === 'subhead'; });
check('a caption is a plain line: no button, no field; the page styles it',
  [sh.tagName, sh.textContent, sh.children.length, html.indexOf('.subhead {') >= 0], ['DIV', 'Laws for a Pet', 0, true]);
typeIntoId('set-petlaw2', '150');
check('a law of the pet typed: "mpset" by the law\'s id', [lastSent('mpset'), numField('Carrying an equipped weapon').value],
  [{ cmd: 'mpset', id: 'petlaw2', value: 150 }, '150']);
answer([setRow('Laws', 'petlaw2', 'num', 'Carrying an equipped weapon', '150', '0', '1000', 'gold', '', '')]);
typeIntoId('set-personlaw2', '250');
check('the law of the person with the same name is another setting: both values stand', [lastSent('mpset'), fieldById('set-personlaw2').value, fieldById('set-petlaw2').value],
  [{ cmd: 'mpset', id: 'personlaw2', value: 250 }, '250', '150']);
typeIntoId('set-petlaw4', '5000');
check('a bounty is kept inside 0-1000: "5000" reads 1000', [fieldById('set-petlaw4').value, lastSent('mpset')], ['1000', { cmd: 'mpset', id: 'petlaw4', value: 1000 }]);
typeIntoId('set-lawinterval', '2');
check('Guards check every: kept inside 4-300 seconds', [fieldById('set-lawinterval').value, lastSent('mpset')], ['4', { cmd: 'mpset', id: 'lawinterval', value: 4 }]);
switchOf('Laws enforced by guards').fire('click');
check('the laws switched off: "mpset" 0', [lastSent('mpset'), switchOf('Laws enforced by guards').textContent], [{ cmd: 'mpset', id: 'lawson', value: 0 }, 'Off']);
switchOf('Warning before the bounty').fire('click');
check('...the warning too', [lastSent('mpset'), switchOf('Warning before the bounty').textContent], [{ cmd: 'mpset', id: 'lawwarn', value: 0 }, 'Off']);
answer([setRow('Laws', 'lawwarn', 'toggle', 'Warning before the bounty', '0', '', '', '', '', ''),
        setRow('Laws', 'lawson', 'toggle', 'Laws enforced by guards', '0', '', '', '', '', '')]);
check('...the plugin\'s answer changes nothing more', [switchOf('Warning before the bounty').textContent, switchOf('Laws enforced by guards').textContent], ['Off', 'Off']);
push(51, upper(ROWS), 1, 24, undefined, undefined, 0, SETS_NO_PNO);
check('without Private Needs the plugin publishes no "Relieving yourself in public" rows; the opened category stays open',
  [catLines('Laws').filter(function (l) { return l === 'Relieving yourself in public'; }).length, endLog().indexOf(', sets 43,') >= 0, catClass('Laws')], [0, true, 'cat open']);
check('no - or + buttons', stepButtons(), []);
console.log("12b. the categories Rules and Errands (0.42.2): the settings of Mothra's Petplay that shape our events and sat only in its own MCM");
buttonByText('Rules').fire('click');
check('Rules: one row - the clients of "Sell yourself" (Petplay: "Carry your weight: clients"), 1-10, no unit', catRows('Rules'), [['Sell yourself: clients', '3 ']]);
typeInto('Sell yourself: clients', '25');
check('...typed above the ceiling: the page keeps it inside 1-10 and tells the plugin', [numField('Sell yourself: clients').value, lastSent('mpset')], ['10', { cmd: 'mpset', id: 'clients', value: 10 }]);
buttonByText('Errands').fire('click');
check("Errands: the captions of Petplay's page (Dressed for the job, Reward, Breeding) and its eight rows top to bottom, in the order of the catalog", catLines('Errands'),
  ['Dressed for the job', 'Chance of devices', 'Devices at most', 'Devices stay on afterwards', 'Reward', 'Gold at least', 'Gold at most', 'Spell tome chance', 'Jewelry chance', 'Breeding', 'Wolves / dogs as a pair']);
check('...the values with their units - percents, gold - and the one switch off by default', catRows('Errands'),
  [['Chance of devices', '40 %'], ['Devices at most', '2 '], ['Devices stay on afterwards', 'Off'], ['Gold at least', '50 gold'], ['Gold at most', '100 gold'],
   ['Spell tome chance', '5 %'], ['Jewelry chance', '2 %'], ['Wolves / dogs as a pair', '25 %']]);
switchOf('Devices stay on afterwards').fire('click');
check('...the switch: "mpset" 1 by its id', [lastSent('mpset'), switchOf('Devices stay on afterwards').textContent], [{ cmd: 'mpset', id: 'pqkeep', value: 1 }, 'On']);
typeIntoId('set-pqgoldmin', '2000');
check('...the gold of an errand kept inside 0-1000: "2000" reads 1000 (the field is reached by its id - "Gold at least" is the label of another row too)',
  [fieldById('set-pqgoldmin').value, lastSent('mpset')], ['1000', { cmd: 'mpset', id: 'pqgoldmin', value: 1000 }]);
answer([setRow('Errands', 'pqgoldmin', 'num', 'Gold at least', '1000', '0', '1000', 'gold', '', ''),
        setRow('Errands', 'pqgoldmax', 'num', 'Gold at most', '1000', '0', '1000', 'gold', '', '')]);
check("...the plugin's answer pulls the maximum along", catRows('Errands').slice(3, 5), [['Gold at least', '1000 gold'], ['Gold at most', '1000 gold']]);
typeIntoId('set-pqdevmax', '9');
check('...devices at most kept inside 1-6: "9" reads 6', [fieldById('set-pqdevmax').value, lastSent('mpset').value], ['6', 6]);
typeIntoId('set-pqdev', '150');
check('...a percent kept inside 0-100: "150" reads 100', [fieldById('set-pqdev').value, lastSent('mpset')], ['100', { cmd: 'mpset', id: 'pqdev', value: 100 }]);
check('...the three captions are plain lines: no button, no field stands on them',
  [buttonByText('Dressed for the job'), buttonByText('Reward'), buttonByText('Breeding')], [null, null, null]);

console.log('13. "Suspend the mod" (0.23.0)');
// With the switch on, the lists of a new build block everything that is not switched off, failed or on the pet with
// the code "suspend" (MPN_Blocks.CoreBlock), and the plugin sends its settings without the Laws rows. The page draws
// what comes; the switch and the line under it change at once, as everywhere in the panel.
function suspended(rows) {
  return copy(rows).map(function (r) { r.s = 'blocked'; r.c = 'suspend'; r.cl = 'r'; r.r = 'the mod is suspended'; r.t = 'the mod is suspended'; return r; });
}
var SETS_SUSPENDED = SETS.filter(function (r) { return r.indexOf('Laws|') !== 0; });
var HELD = 'Nothing starts, the owner is told nothing.';
var HELD_TAB = 'The mod is suspended.';
var HELD_TILE = 'The mod is suspended';
push(60, upper(ROWS), 1, 24);
onCore('Core');
check('core: the switch stands in "The owner", first of all, off, and says nothing more (0.39.2: no switch "Owner decided by AI" above it any more)',
  [sectionOfRow('Suspend the mod'), rowsInSection('The owner'), switchOf('Suspend the mod').textContent, texts(byId.main, 'note')],
  ['The owner', ['Suspend the mod', 'Owner initiative: an urge every', VIOL_LABEL], 'Off', []]);
switchOf('Suspend the mod').fire('click');
check('switched on: "suspend" with on; the switch and the line under it change at once, the lists are marked to catch up',
  [lastSent('suspend'), switchOf('Suspend the mod').textContent, texts(byId.main, 'note')], [{ cmd: 'suspend', on: true }, 'On', [STALE, HELD]]);
push(60, upper(ROWS), 1, 24, undefined, undefined, 0, SETS_SUSPENDED, 1);   // the mod's answer to the command
check("the mod's answer: on from its data; the lists shown are the old ones yet, so the note stays",
  [switchOf('Suspend the mod').textContent, texts(byId.main, 'note')], ['On', [STALE, HELD]]);
byId['tab-mp'].fire('click');
check('Settings: the plugin sends no Laws while the mod is suspended - the category is gone, the other eight stand; the one note here is the note about the lists (the hints stand inside the cells of their rows, 0.38.0)',
  [cats(), endLog().indexOf(', sets ' + SETS_SUSPENDED.length + ',') >= 0, texts(byId.main, 'note')], [CATS8.slice(0, 8), true, [STALE]]);
buttonByText('Events').fire('click');
check('Petplay tab, Events: the line on top of the tiles, under the note about the lists',
  [byId.main.children[1].className, byId.main.children[2].textContent], ['note stale', HELD_TAB]);
push(61, upper(suspended(ROWS)), 1, 24, undefined, undefined, 0, SETS_SUSPENDED, 1);   // the lists after the mod's tick
check('a newer build: the note about the lists is gone; every tile is blocked by the suspend itself, what was blocked by its place before too',
  [texts(byId.main, 'note'), texts(byId.main, 'ev-n'), texts(byId.main, 'ev-s')],
  [[HELD_TAB], ['Ask', 'Gag', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show'],
    [HELD_TILE, HELD_TILE, HELD_TILE, HELD_TILE, HELD_TILE, HELD_TILE]]);
check('...in the colour of a block that clears by itself', tile('Gag').className, 'ev r');
tile('Gag').fire('click');
check('card: no "Trigger now" while the mod is suspended; the switch and the cooldown of the event stay (the player\'s settings)',
  [!!buttonByText('Trigger now'), !!switchOf('Enabled'), !!numField('Cooldown')], [false, true, true]);
buttonByText('Back').fire('click');
byId['tab-own'].fire('click');
check("ServitudeNet Events: the line, and the tile of the core's own scene says why it is blocked",
  [texts(byId.main, 'note'), tile('A night on display').children[1].textContent], [[HELD_TAB], HELD_TILE]);
onCore('View');
check('the View sub-tab: the line on top, the lists of the last build below',
  [subtabs(), texts(byId.main, 'note'), heads().slice(0, 2)], [standing(CORE_SUBS, 'View'), [HELD_TAB], ['Rules shown to the owner', 'Scenes shown to the owner']]);
onCore('Core');
switchOf('Suspend the mod').fire('click');
check('switched off: "suspend" with off; the switch changes at once and the line is gone',
  [lastSent('suspend'), switchOf('Suspend the mod').textContent, texts(byId.main, 'note')], [{ cmd: 'suspend', on: false }, 'Off', [STALE]]);
push(62, upper(ROWS), 1, 24);
byId['tab-mp'].fire('click');
check("Petplay tab, Events: the line is gone and the tiles show the mod's lists again",
  [texts(byId.main, 'note'), texts(byId.main, 'ev-s').slice(0, 2)], [[], [LISTS, DRAWN]]);
buttonByText('Settings').fire('click');
check("Settings: the plugin's settings come whole again - nine categories, the laws with their bounties",
  [cats(), endLog().indexOf(', sets ' + SETS.length + ',') >= 0, catRows('Laws').slice(1, 3)], [CATS8, true, [['Nudity', '0 gold'], ['Sex in public', '0 gold']]]);
buttonByText('Events').fire('click');
tile('Gag').fire('click');
check('"Trigger now" is back on the card', !!buttonByText('Trigger now'), true);
buttonByText('Back').fire('click');
byId['tab-core'].fire('click');
push(63, upper(ROWS), 0);
check('AI off: no suspend switch - it lives inside the owner\'s AI settings; and no switch of the AI mode itself (0.39.2) - the state is named',
  [!!switchOf('Suspend the mod'), !!switchOf('Owner decided by AI'), texts(byId.main, 'note')],
  [false, false, ['AI mode is off - the owner is not being sent any lists.']]);

console.log('14. what 0 means in a field that takes it (0.23.3)');
push(70, upper(ROWS), 1, 24);
onCore('Core');
check('core: where 0 switches the thing off the field says "0 to disable"', zeroOf('Owner initiative: an urge every'), '0 to disable');
onCore('View');
check('view: the field that cannot take 0 says nothing about it', zeroOf('The owner sees at most'), '');
onCore('Blocks');
check('blocks: "0 to disable" where 0 switches the thing off; the rules limit, where 0 is the number itself, says "0 = no rules"',
  [zeroOf("Don't repeat past"), zeroOf('Maximum rules'), zeroOf('Global cooldown')], ['0 to disable', '0 = no rules', '0 to disable']);
check('blocks: the words stand after the unit and the field itself is as before (0.41.0: the limit of device rules among them)', numberRows(),
  [["Don't repeat past", '0', 'events'], ['Maximum rules', '3', 'at once'], ['Maximum device rules', '10', 'at once'], ['Global cooldown', '24', 'hours']]);
typeInto('Global cooldown', '0');
check('core: 0 is typed like any other number and goes to the mod as 0',
  [numField('Global cooldown').value, lastSent('set'), zeroOf('Global cooldown')],
  ['0', { cmd: 'set', key: 'MPN_CDGlobal', value: 0 }, '0 to disable']);
check('the page styles the words about 0', html.indexOf('.zero {') >= 0, true);
byId['tab-mp'].fire('click');
buttonByText('Events').fire('click');
tile('Ask').fire('click');
check("card: the event's own cooldown takes 0 too and says so", [zeroOf('Cooldown'), unitOf('Cooldown')], ['0 to disable', 'days']);
check('card: nothing else on the page speaks about 0', texts(byId.main, 'zero'), ['0 to disable']);

console.log('15. the owner\'s bond beside the owner (0.23.4)');
push(80, upper(ROWS), 1, 24, undefined, undefined, undefined, undefined, undefined, 52);
onCore('Core');
check('core: the bond stands right after the owner, as the number the owner is told',
  infoKv(), [['Owner', 'Lydia'], ['Bond', '52'], ['Here', 'a town, a home or an ordinary interior']]);
push(81, upper(ROWS), 1, 24, undefined, undefined, undefined, undefined, undefined, -25);
check('core: a bond below zero is shown as it is', infoKv()[1], ['Bond', '-25']);
push(82, upper(ROWS), 1, 24);
check('core: no bond in the record - no bond on the page, and no empty line either', infoKv(),
  [['Owner', 'Lydia'], ['Here', 'a town, a home or an ordinary interior']]);

console.log('16. choosing the owner on Core (0.25.0)');
NEAR = [['Jenassa', 900], ["M'aiq the Liar", 300], ['Farengar', 2500]];
push(90, upper(ROWS), 1);
byId['tab-core'].fire('click');
check('core: with an owner the button says "Change owner…" and stands in the section "The owner"',
  [!!buttonByText('Change owner…'), !!buttonByText('Choose owner…'), sectionOfButton(buttonByText('Change owner…'))],
  [true, false, 'The owner']);
buttonByText('Change owner…').fire('click');
check('the Owner screen: the nearest first, each name a button; the tab is no longer lit',
  [findIn(function (x) { return x.tagName === 'H2'; }).textContent, texts(byId.main, 'pick'), byId['tab-core'].className, !!buttonByText('Back')],
  ['Owner', ["M'aiq the Liar", 'Jenassa', 'Farengar'], 'tab', true]);
buttonByText('Jenassa').fire('click');
check('a name asks in place: the question, what the plugin ends with the former owner, the yes - nothing is sent yet',
  [texts(byId.main, 'desc'), texts(byId.main, 'note'), !!buttonByText('Yes, make Jenassa my owner'), lastSent('owner')],
  [['Make Jenassa your owner?'],
   ["Mothra's Petplay ends its rules with Lydia first: the devices come off, and the bond starts anew."], true, null]);
buttonByText('Back').fire('click');
check('"Back" from the question returns to the list', [texts(byId.main, 'pick').length, texts(byId.main, 'desc')], [3, []]);
buttonByText('Farengar').fire('click');
buttonByText('Yes, make Farengar my owner').fire('click');
check('"Yes" sends the number of the candidate in the mod\'s list - once, however often it is clicked',
  [lastSent('owner'), sentCount('owner')], [{ cmd: 'owner', index: 2 }, 1]);
buttonByText('Yes, make Farengar my owner').fire('click');
check('a second click on the same yes sends nothing: the mod closes the panel', sentCount('owner'), 1);
push(91, upper(ROWS), 1);
byId['tab-core'].fire('click');
buttonByText('Change owner…').fire('click');
buttonByText("M'aiq the Liar").fire('click');
pressKey('Escape', 27);
check('Escape from the question goes back to the list', texts(byId.main, 'pick'), ["M'aiq the Liar", 'Jenassa', 'Farengar']);
pressKey('Escape', 27);
check('Escape from the list goes back to Core', [!!buttonByText('Change owner…'), byId['tab-core'].className], [true, 'tab on']);
OWNER = { name: 'nobody', has: 0 };
push(92, upper(ROWS), 1);
check('core: with no owner the button says "Choose owner…"', [!!buttonByText('Choose owner…'), !!buttonByText('Change owner…')], [true, false]);
buttonByText('Choose owner…').fire('click');
buttonByText('Jenassa').fire('click');
check('with no owner to change the question stands alone - nothing about the plugin',
  [texts(byId.main, 'desc'), texts(byId.main, 'note'), !!buttonByText('Yes, make Jenassa my owner')],
  [['Make Jenassa your owner?'], [], true]);
buttonByText('Back').fire('click');
NEAR = [];
push(93, upper(ROWS), 1);
byId['tab-core'].fire('click');
buttonByText('Choose owner…').fire('click');
check('nobody near: the screen says so and offers no name',
  [texts(byId.main, 'pick'), texts(byId.main, 'note')],
  [[], ['Nobody is close enough. Stand nearer the one you want, then open the panel again.']]);
check('the page styles the candidate buttons', html.indexOf('button.pick {') >= 0, true);
OWNER = { name: 'Lydia', has: 1 };

console.log('17. the collar on the Devices sub-tab of Core (0.26.0; a sub-tab of its own since 0.38.0)');
push(94, upper(ROWS), 1);
onCore('Core');
var collarElsewhere = [!!switchOf('Collar')];
onCore('View');
collarElsewhere.push(!!switchOf('Collar'));
onCore('Blocks');
collarElsewhere.push(!!switchOf('Collar'));
if (subTab('Content')) { onCore('Content'); collarElsewhere.push(!!switchOf('Collar')); } else { collarElsewhere.push('no Content sub-tab'); }
check('core: "Devices" is the last of the sub-tabs; the Collar row is not on Core, View, Blocks or Content', [subtabs()[4], collarElsewhere], [['Devices', 'subtab'], [false, false, false, false]]);
subTab('Devices').fire('click');
check('the Devices sub-tab: the Collar row alone; it shows the six collars first and "No collar" last, the last lit (0.30.0)',
  [subtabs(), topToBottom(), choiceOf('Collar')], [standing(CORE_SUBS, 'Devices'), ['Collar'], { names: COLLAR_DRAWN, lit: 6 }]);
switchOf('Collar').children[3].fire('click');
check('a pick lights its button and goes out as "set" with the key MPN_Collar and the NUMBER of its choice (the 4th button is choice 4)',
  [choiceOf('Collar').lit, lastSent('set')], [3, { cmd: 'set', key: 'MPN_Collar', value: 4 }]);
switchOf('Collar').children[3].fire('click');
check('a second click on the standing choice sends nothing',
  sent.filter(function (s) { return s.cmd === 'set' && s.key === 'MPN_Collar'; }).length, 1);
switchOf('Collar').children[6].fire('click');
check('"No collar" stands last and is choice 0',
  [choiceOf('Collar').names[6], choiceOf('Collar').lit, lastSent('set')], ['No collar', 6, { cmd: 'set', key: 'MPN_Collar', value: 0 }]);
COLLAR = 3;
push(95, upper(ROWS), 1);
check('the new data keeps the sub-tab standing and lights the choice the mod now reports (choice 3 stands third)',
  [subtabs(), choiceOf('Collar').lit, choiceOf('Collar').names[2]], [standing(CORE_SUBS, 'Devices'), 2, 'Black Ebonite']);
push(96, upper(ROWS), 0);
check('with AI mode off the Devices sub-tab is there too - the collar does not depend on the AI switch',
  [subtabs(), choiceOf('Collar').lit], [standing(CORE_SUBS, 'Devices'), 2]);
// A record of a build before 0.26.0: 18 core fields and no mpnCollar record.
sandbox.mpnBegin();
sandbox.mpnCore(['1', 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '0', '0', '7', '0', '3', '1', '0', '', '1'].join(SEP));
sandbox.mpnEnd('0');
check('a record of an older build: no collar choices came with it - there is no Devices sub-tab, and one standing on it is back on Core (0.28.0)',
  [subtabs(), !!switchOf('Collar')], [standing(CORE_SUBS_NO_DD, 'Core'), false]);
COLLAR = 0;

// 0.28.0: without Mothra's Petplay (the 3rd core field is 0) the mod works on its own. Core says nothing about
// Mothra's Petplay (0.28.1); the Petplay tab only says so - no sub-tabs, no events, no settings - and since 0.38.0 it is
// grey and stands last; ServitudeNet Events is as before; the collar choice ends with "No collar" (0.30.0); with fewer
// than two choices (no Devious Devices) there is no Devices sub-tab at all.
PETPLAY = 0;
COLLARS = ['No collar', 'Black Leather', 'White Leather', 'Black Ebonite', 'White Ebonite', 'Iron', 'Steel (Padded)'];
push(100, upper(ROWS), 1);
byId['tab-core'].fire('click');
check('without Petplay: Core has no line about Petplay', [infoKv().filter(function (k) { return k[0] === "Mothra's Petplay"; }), subtabs()], [[], standing(CORE_SUBS, 'Core')]);
onCore('Devices');
check('without Petplay: the six Devious Devices collars come first and the choice ends with "No collar"',
  choiceOf('Collar'), { names: COLLAR_DRAWN, lit: 6 });
byId['tab-core'].fire('click');
check('without Petplay: its tab is grey and stands LAST; the core and its events keep their order',
  [tabOrder(), [byId['tab-core'].className, byId['tab-own'].className, byId['tab-mp'].className]],
  [['tab-core', 'tab-own', 'tab-mp'], ['tab on', 'tab', 'tab absent']]);
// The order is made by the page at every drawing, whatever order the column is in.
[byId['tab-mp'], byId['tab-own'], byId['tab-core']].forEach(function (b) { byId.tabs.appendChild(b); });
byId['tab-own'].fire('click');
check('...the page puts the tabs in their order whenever it draws', tabOrder(), ['tab-core', 'tab-own', 'tab-mp']);
byId['tab-mp'].fire('click');
check('without Petplay: the Petplay tab opens all the same and says the plugin is not installed correctly - no sub-tabs, no events',
  [byId['tab-mp'].className, texts(byId.main, 'note'), subtabs(), texts(byId.main, 'ev-n').length],
  ['tab on', ["Mothra's Petplay plugin not installed correctly."], [], 0]);
byId['tab-own'].fire('click');
check('without Petplay: ServitudeNet Events shows the mod\'s own scene as before',
  [texts(byId.main, 'note'), texts(byId.main, 'ev-n')], [[], ['A night on display']]);
// Nothing to choose (no Devious Devices): there is no Devices sub-tab.
COLLARS = ['No collar'];
push(101, upper(ROWS), 1);
onCore('Core');
check('with a single collar choice there is nothing to pick - there is no Devices sub-tab, and one standing on it is back on Core',
  [subtabs(), !!switchOf('Collar')], [standing(CORE_SUBS_NO_DD, 'Core'), false]);
PETPLAY = 1;
COLLARS = ['No collar', 'Black Leather', 'White Leather', 'Black Ebonite', 'White Ebonite', 'Iron', 'Steel (Padded)'];

// 0.28.1: with Petplay working too the collar choice holds "No collar" as well - Core speaks of nothing that is the plugin's own.
push(102, upper(ROWS), 1);
onCore('Devices');
check('with Petplay: the collar choice is the same, and the Devices sub-tab says nothing of the plugin',
  [choiceOf('Collar'), /petplay/i.test(byId.main.textContent)], [{ names: COLLAR_DRAWN, lit: 6 }, false]);
onCore('Core');
check('...nor does the Core sub-tab', [infoKv().filter(function (k) { return k[0] === "Mothra's Petplay"; }), /petplay/i.test(byId.main.textContent)], [[], false]);

console.log('18. ending the relationship on Core (0.29.0)');
NEAR = [['Jenassa', 900]];
push(103, upper(ROWS), 1);
byId['tab-core'].fire('click');
check('core: with an owner "End servitude…" stands beside "Change owner…" in the section "The owner"',
  [!!buttonByText('End servitude…'), sectionOfButton(buttonByText('End servitude…'))], [true, 'The owner']);
buttonByText('End servitude…').fire('click');
check('it asks in place: the question, what happens, the yes and Back - no names, nothing is sent yet',
  [findIn(function (x) { return x.tagName === 'H2'; }).textContent, texts(byId.main, 'desc'), texts(byId.main, 'note'),
   !!buttonByText('Yes, end it'), !!buttonByText('Back'), texts(byId.main, 'pick'), lastSent('end')],
  ['Owner', ['End your servitude to Lydia?'], ['The devices come off, and Lydia is no longer your owner.'],
   true, true, [], null]);
buttonByText('Back').fire('click');
check('"Back" returns to Core', [!!buttonByText('Change owner…'), byId['tab-core'].className], [true, 'tab on']);
buttonByText('End servitude…').fire('click');
pressKey('Escape', 27);
check('Escape returns to Core', [!!buttonByText('Change owner…'), byId['tab-core'].className], [true, 'tab on']);
buttonByText('End servitude…').fire('click');
buttonByText('Yes, end it').fire('click');
check('"Yes, end it" sends the end - once, however often it is clicked', [lastSent('end'), sentCount('end')], [{ cmd: 'end' }, 1]);
buttonByText('Yes, end it').fire('click');
check('a second click sends nothing: the mod closes the panel', sentCount('end'), 1);
OWNER = { name: 'nobody', has: 0 };
push(104, upper(ROWS), 1);
byId['tab-core'].fire('click');
check('core: with no owner there is nothing to end - no "End servitude…" beside "Choose owner…"',
  [!!buttonByText('End servitude…'), !!buttonByText('Choose owner…')], [false, true]);
OWNER = { name: 'Lydia', has: 1 };
NEAR = [];

console.log('19. the switch "Laws and registration mechanic" on Settings (0.32.0)');
// Off: the visit to the court is blocked, every law is allowed, the owner and the guards are told nothing of laws (the
// mod's side); the plugin's categories stay on the page. The switch shows what the mod's data says; since 0.38.0 it stands
// in the mod's own category "ServitudeNet" (until then above the categories). A record of an older build has no 20th
// field: the switch is on.
push(110, upper(ROWS), 1, 24);
byId['tab-mp'].fire('click');
buttonByText('Settings').fire('click');
check('Settings: "Laws and registration mechanic" stands in the mod\'s own category, on, its hint in its cell',
  [catClass('ServitudeNet'), !!switchOf(LAWS_LABEL), switchOf(LAWS_LABEL).textContent, hintsOf(LAWS_LABEL),
   rowIndexOf(LAWS_LABEL) > byId.main.children.indexOf(buttonByText('ServitudeNet'))],
  ['cat open', true, 'On', [LAWS_HINT], true]);
switchOf(LAWS_LABEL).fire('click');
check('switched off: "set" with the key MPN_LawsOn and 0; the switch says Off at once',
  [lastSent('set'), switchOf(LAWS_LABEL).textContent], [{ cmd: 'set', key: 'MPN_LawsOn', value: 0 }, 'Off']);
LAWS = 0;
push(111, upper(ROWS), 1, 24);   // the mod's answer to the command
check("the mod's answer: off from its data; the plugin's categories all stay, Laws and Registration among them",
  [switchOf(LAWS_LABEL).textContent, cats(), endLog().indexOf(', sets ' + SETS.length + ',') >= 0],
  ['Off', CATS8, true]);
check('...and with the laws off there is no switch of the court visit - there is no court visit at all',
  [!!switchOf(COURT_LABEL), catRows('ServitudeNet')], [false, [[NARRATION, 'On'], [LAWS_LABEL, 'Off']]]);
switchOf(LAWS_LABEL).fire('click');
check('switched back on: "set" with the key MPN_LawsOn and 1', lastSent('set'), { cmd: 'set', key: 'MPN_LawsOn', value: 1 });
LAWS = 1;
// A record of a build before 0.32.0: 19 core fields and no settings.
sandbox.mpnBegin();
sandbox.mpnCore(['1', 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '0', '0', '7', '0', '3', '1', '0', '', '1', '1'].join(SEP));
sandbox.mpnEnd('0');
check('a record of an older build: the switch is on, and so is the court visit switch (no 22nd field: on, as by default)',
  [switchOf(LAWS_LABEL).textContent, switchOf(COURT_LABEL).textContent], ['On', 'On']);

console.log('20. a rule of the core itself (0.34.0)');
// The core's own rules stand under "Rules" on ServitudeNet Events (until 0.38.0 "Own Events"), beside its scenes. The card of such a rule carries "Lasts" - the
// game hours it stays on the pet (typed, 1..48; no 0). The hours are the 13th field of the event record; a record of 12
// fields (everything else) is still taken.
var CORE_ROWS = [
  { k: 'rule', n: 'Gag', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'Gag - silence your pet with a gag for 12 hours',
    d: 'Gag - silence your pet with a gag for 12 hours', w: 'Anywhere', off: '0', src: 'core', h: 12 },
  { k: 'scene', n: 'A night on display', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'A night on display - x', d: 'A night on display - x', w: 'Anywhere', off: '0', src: 'core' },
  // two of the plugin: the page must keep them off this tab
  ROWS[1], ROWS[4]
];
push(120, upper(CORE_ROWS), 1, 24);
byId['tab-own'].fire('click');
check('ServitudeNet Events: the core\'s rule stands under "Rules", before the scenes; nothing of the plugin is here',
  [heads(), texts(byId.main, 'ev-n')], [['Rules', 'Scenes'], ['Gag', 'A night on display']]);
tile('Gag').fire('click');
check('card of a core rule: the description without the name prefix', texts(byId.main, 'desc'), ['silence your pet with a gag for 12 hours']);
check('card: "Lasts" is a number field - 12, in hours, saying nothing about 0 (it takes none)',
  [!!numField('Lasts'), numField('Lasts').value, unitOf('Lasts'), zeroOf('Lasts'), numField('Lasts').attrs.inputmode], [true, '12', 'hours', '', 'numeric']);
check('card: the cooldown field is there too', unitOf('Cooldown'), 'days');
typeInto('Lasts', '6');
check('typed 6: "hours" with the kind, the name and the value', lastSent('hours'), { cmd: 'hours', kind: 'rule', name: 'Gag', value: 6 });
check('the card shows what was typed', numField('Lasts').value, '6');
buttonByText('Back').fire('click');
check('back on the tab: it says the lists catch up when the panel closes', texts(byId.main, 'stale'), [STALE]);
tile('Gag').fire('click');
check('the typed number stands on the card until the mod\'s data comes', numField('Lasts').value, '6');
var hoursSent = sentCount('hours');
typeInto('Lasts', '80');
check('kept inside 1..48: 80 becomes 48', [lastSent('hours').value, sentCount('hours') - hoursSent], [48, 1]);
typeInto('Lasts', '0');
check('0 becomes 1', lastSent('hours').value, 1);
// The mod's data of a newer build: the stand-in is gone, the field says what the mod says.
var CORE6 = copy(CORE_ROWS);
CORE6[0].h = 6;
push(121, upper(CORE6), 1, 24);
check('a newer build: the field shows the mod\'s number, the stale note is gone', [numField('Lasts').value, texts(byId.main, 'stale').length], ['6', 0]);
// A scene of the core and a rule of the plugin: no such field.
buttonByText('Back').fire('click');
tile('A night on display').fire('click');
check('card of a scene: no "Lasts"', numField('Lasts'), null);
buttonByText('Back').fire('click');
// 0.37.0: the task rule Naked - a rule of the core without a device. Its card is the same as a device rule's: "Lasts" in hours.
var CORE7 = copy(CORE_ROWS);
CORE7.push({ k: 'rule', n: 'Naked', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'Naked - keep your pet naked for 12 hours',
  d: 'Naked - keep your pet naked for 12 hours', w: 'Anywhere', off: '0', src: 'core', h: 12 });
push(121, upper(CORE7), 1, 24);
byId['tab-own'].fire('click');
check('ServitudeNet Events: the task rule Naked stands under "Rules", beside the device rules', texts(byId.main, 'ev-n'), ['Gag', 'Naked', 'A night on display']);
tile('Naked').fire('click');
check('card of Naked: the description without the name prefix; "Lasts" 12 hours; the cooldown field',
  [texts(byId.main, 'desc'), [!!numField('Lasts'), numField('Lasts').value, unitOf('Lasts')], unitOf('Cooldown')],
  [['keep your pet naked for 12 hours'], [true, '12', 'hours'], 'days']);
typeInto('Lasts', '24');
check('typed 24: "hours" with the kind, the name and the value', lastSent('hours'), { cmd: 'hours', kind: 'rule', name: 'Naked', value: 24 });
buttonByText('Back').fire('click');
push(122, upper(ROWS), 1, 24);
byId['tab-mp'].fire('click');
buttonByText('Events').fire('click');     // the plugin's tab kept its Settings sub-tab from the check before
tile('Gag').fire('click');
check('card of Petplay\'s rule: no "Lasts"', [numField('Lasts'), !!numField('Cooldown')], [null, true]);
// The record: 12 fields are still taken (every record above without hours), 13 are taken, and since 0.41.0 the 14th (the tags) - 15 are not.
sandbox.mpnBegin();
sandbox.mpnRows(['rule', 'Gag', 'scope', '', 'g', 'r', 't', 'd', 'w', '0', '0', 'core', '12', 'device', 'one too many'].join(SEP));
sandbox.mpnEnd('0');
check('a record of 15 fields is dropped and logged', [lastSent('state').bad, logs.slice(-3).join('\n').indexOf('15 fields instead of 12') >= 0], [1, true]);

console.log('21. heavy bondage outside towns (0.34.2)');
// A record of a build before 0.34.2: 20 core fields - the switch is on, as it is by default.
sandbox.mpnBegin();
sandbox.mpnCore(['1', 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '0', '0', '7', '0', '3', '1', '0', '', '1', '1', '1'].join(SEP));
sandbox.mpnEnd('0');
onCore('Blocks');     // the page kept the Petplay tab from the check before
check('a record of an older build: the switch is on', switchOf('Disable heavy bondage outside towns').textContent, 'On');
HEAVY = 0;
push(123, upper(ROWS), 1, 24);
check('the mod has it off: the switch is off', switchOf('Disable heavy bondage outside towns').textContent, 'Off');
switchOf('Disable heavy bondage outside towns').fire('click');
check('switched back on: "set" with the key MPN_Rule|heavy and 1', lastSent('set'), { cmd: 'set', key: 'MPN_Rule|heavy', value: 1 });
HEAVY = 1;

console.log('22. the lists at once (0.36.0): the note, the flags of mpnBegin, records the page did not get');
// Until 0.35.1 the lists were rebuilt by the tick after the panel closed; now the mod rebuilds them for the open panel and sends
// them: the note only says that it is being done.
check('the old sentence about catching up after the closing is gone from the page', html.indexOf('catch up') >= 0, false);
check('the note while the lists are rebuilt is "Updating..."', html.indexOf("'Updating...'") >= 0, true);
// mpnBegin gets letters (0.36.0): "s" - the settings of the plugin are not in this push (they did not change), keep the ones held.
function records(rows) {
  return rows.map(function (r) { return recFields(r).join(SEP); }).join(SEP2);
}
function coreOnly(gen) {
  sandbox.mpnCore(['1', 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '0', '0', String(gen), '0', '3', '1', '0', '', '1', '1', '1'].join(SEP));
}
push(124, upper(ROWS), 1, 24);
byId['tab-mp'].fire('click');
buttonByText('Settings').fire('click');
var catsHeld = cats();
sandbox.mpnBegin('s');
coreOnly(125);
sandbox.mpnEnd('0');
check('flag "s" (the settings did not change, none are sent): the page keeps the settings it has', cats(), catsHeld);
// 0.38.1 - his two screenshots of 2026-12-23: on Settings the plugin's own settings vanished and came back at the next opening.
// Papyrus keeps ONE spelling of a word per session (the first it meets), and 72 of his mods hold a lone "S" - Mothra's Petplay
// among them; so the mod's "s" reached the page as "S", the page's strict compare did not know it, and the second push of every
// opening emptied the settings (the page's own line in Magelight.log said "sets 0").
sandbox.mpnBegin('S');
coreOnly(126);
sandbox.mpnEnd('0');
check('flag "s" in another case ("S"): the page knows it and keeps the settings', cats(), catsHeld);
var asks0 = sentCount('refresh');
sandbox.mpnBegin('M');
coreOnly(126);
sandbox.mpnRows(records(upper(ROWS).slice(0, 2)));
sandbox.mpnEnd('5');
check('flag "m" in another case ("M"): the push counts as small - records missing from a small push are not asked for again', sentCount('refresh') - asks0, 0);
// And whatever the flag: a push that promises the settings and brings none never takes away the ones held.
sandbox.mpnBegin();
coreOnly(126);
sandbox.mpnEnd('0');
check('a push that promises the settings and brings none (no flag): the ones held stay - settings never leave with a push', cats(), catsHeld);
check('...and the page log says so', logs.slice(-2).join('\n').indexOf('no settings came with this push - the ones held stay') >= 0, true);
push(127, upper(ROWS), 1, 24);
buttonByText('Events').fire('click');
// A push that lost records (a large batch that did not arrive): the page asks for the same data again, in the small batches the
// mod used before 0.36.0 - once; a small push that lost records is not asked for again (the same answer would come).
var asks = sentCount('refresh');
sandbox.mpnBegin();
coreOnly(128);
sandbox.mpnRows(records(upper(ROWS).slice(0, 2)));
sandbox.mpnEnd('5');
check('records missing (2 of 5): asks the mod for the same data in small batches', lastSent('refresh'), { cmd: 'refresh', small: true });
check('...and says so in the page log', logs[logs.length - 1].indexOf('records missing (2 of 5, bad 0) - asking for small batches') >= 0, true);
check('...once', sentCount('refresh') - asks, 1);
sandbox.mpnBegin('sm');
coreOnly(129);
sandbox.mpnRows(records(upper(ROWS).slice(0, 2)));
sandbox.mpnEnd('5');
check('a small push with records missing does not ask again', sentCount('refresh') - asks, 1);
sandbox.mpnBegin();
coreOnly(130);
sandbox.mpnRows(['rule', 'Gag', 'scope'].join(SEP));
sandbox.mpnEnd('1');
check('a record that came broken counts as lost: asks for small batches', [lastSent('refresh'), sentCount('refresh') - asks], [{ cmd: 'refresh', small: true }, 2]);
push(131, upper(ROWS), 1, 24);
check('a complete push asks nothing', sentCount('refresh') - asks, 2);
check('after it all the events are all there', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show']);

console.log('23. the lists at once without the mod\'s timers (0.36.2): a typed number asks for the lists itself, 2 s after the last digit');
// His run of 2026-12-20: while the panel holds the pause the mod's timers do not fire, so a request made through them was never
// served - "Updating..." stood until the panel was closed. Now the mod rebuilds inside every command that is clicked, and a typed
// number (it arrives digit by digit) is asked for by the page's own timer.
var rebuilds0 = sentCount('rebuild');
timers.length = 0;
push(132, upper(ROWS), 1, 24);
onCore('Blocks');
typeIntoId('num-norepeat', '3');
check('a typed digit: the setting goes, no request yet - one timer of 2 seconds',
  [lastSent('set'), pendingTimers().map(function (t) { return t.ms; }), sentCount('rebuild') - rebuilds0],
  [{ cmd: 'set', key: 'MPN_NoRepeat', value: 3 }, [2000], 0]);
key("Don't repeat past", '5');
check('the next digit: the wait starts anew - still one timer, still no request', [pendingTimers().map(function (t) { return t.ms; }), sentCount('rebuild') - rebuilds0], [[2000], 0]);
runTimers();
check('when the wait is over the page asks once for the rebuilt lists', [sentCount('rebuild') - rebuilds0, lastSent('rebuild'), pendingTimers().length], [1, { cmd: 'rebuild' }, 0]);
var rebuilds1 = sentCount('rebuild');
switchOf('Block all events in dungeons').fire('click');
check('a switch: its setting goes and no request - the mod rebuilds inside the command itself',
  [lastSent('set').key, sentCount('rebuild') - rebuilds1, pendingTimers().length], ['MPN_Rule|dungeon', 0, 0]);
byId['tab-mp'].fire('click');
buttonByText('Settings').fire('click');
var rebuilds2 = sentCount('rebuild');
buttonByText('Time in the pillory').fire('click');
switchOf('Pillories only').fire('click');
check('a switch among the plugin\'s settings: "mpset", then the request at once (no timer)',
  [lastSent('mpset'), sentCount('rebuild') - rebuilds2, lastSent('rebuild'), pendingTimers().length],
  [{ cmd: 'mpset', id: 'pillories', value: 1 }, 1, { cmd: 'rebuild' }, 0]);

console.log('24. the reorganisation of the panel (0.38.0): the tabs, the sub-tabs of Core, the mod\'s category on Settings');
// His order of 2026-12-23: Core split into sub-tabs - Core, View (what the button "What the owner sees" showed, with
// "Redraw the sample", renamed), Blocks (with "Re-enable all failed scenes" under everything), Devices (the collar);
// the tab of the core's own events second and named "ServitudeNet Events"; the tab of a plugin that is not installed grey
// and last; "Maximum rules" without "on the pet"; on the Settings of the Petplay tab narrate text boxes and disable laws
// in one sub-tab (his choice: the first category, "ServitudeNet"), with the switch of the court visit; the button of the
// fix on the same page, under all the categories. His four corrections of the same day, after he looked at the page in
// the browser: the redraw button over the lists; a hint inside the cell of its switch; the fix button at the very bottom,
// outside the categories; his own text of the court switch.
var tabNames = html.split('<div class="tabs" id="tabs">')[1].split('</div>')[0].replace(/\s+/g, ' ').match(/<button[^>]*>[^<]*<\/button>/g)
  .map(function (b) { return b.replace(/<[^>]+>/g, ''); });
check('the tabs in the page, in their order: Core, ServitudeNet Events, Mothra\'s Petplay', tabNames, ['Core', 'ServitudeNet Events', "Mothra's Petplay"]);
check('the old names are gone from the page: "Own Events", "What the owner sees" as a button, "Redraw the sample", "on the pet at once"',
  [html.indexOf('Own Events') >= 0, html.indexOf("'What the owner sees'") >= 0, html.indexOf('Redraw the sample') >= 0, html.indexOf('on the pet at once') >= 0],
  [false, false, false, false]);
check('the page styles a grey tab for a plugin that is not installed', html.indexOf('button.tab.absent') >= 0, true);
push(140, upper(ROWS), 1);
onCore('Core');
check('the Core sub-tab, top to bottom: the owner\'s info, the suspend switch, the owner buttons, the two numbers of the owner, the active rules (none right now)',
  [topToBottom(), texts(byId.main, 'faint')], [['info', 'The owner', 'Suspend the mod', 'btnrow', 'Owner initiative: an urge every', VIOL_LABEL, 'Active rules'], ['(none right now)']]);
onCore('View');
check('the View sub-tab, top to bottom: the two settings that shape the lists, the redraw button over the lists (the user\'s word of 2026-12-23), the four lists, the rest of the picture',
  topToBottom(), ['The owner sees at most', 'Show owner at least 1 event from each group if able', 'btnrow', 'Rules shown to the owner', 'Scenes shown to the owner',
    'Errands shown to the owner', 'Tricks shown to the owner (1 of 2 - there may be more)', 'The rest of the owner\'s picture']);
check('...one button in that row: "Redraw what the owner sees", above the first list; nothing stands under the lists',
  [sectionOfButton(buttonByText('Redraw what the owner sees')), buttonByText('Redraw what the owner sees').textContent, byId.main.children[byId.main.children.length - 1].className],
  ['', 'Redraw what the owner sees', 'kv']);
buttonByText('Redraw what the owner sees').fire('click');
check('it asks the mod for a new sample ("redraw", as before) and marks the lists to catch up', [lastSent('redraw'), texts(byId.main, 'stale')], [{ cmd: 'redraw' }, [STALE]]);
push(140, upper(ROWS), 1);   // the same build: the note stays until a newer one
onCore('Blocks');
check('the Blocks sub-tab, top to bottom: the three switches, the repeat window, the two limits (0.41.0: of rules and of device rules), the global cooldown, and under everything "Re-enable all failed scenes"',
  topToBottom(), ['note stale', 'Block all events in dungeons', 'Town events need a town or a home', 'Disable heavy bondage outside towns', "Don't repeat past", 'Maximum rules',
    'Maximum device rules', 'Global cooldown', 'btnrow']);
check('...the button is alone in its row, and disabled while no scene failed anywhere',
  byId.main.children[byId.main.children.length - 1].children.map(function (c) { return [c.textContent, c.disabled]; }), [['Re-enable all failed scenes', true]]);
push(141, upper(ROWS), 1, 24, undefined, undefined, undefined, undefined, undefined, undefined, 2);   // two scenes failed somewhere
onCore('Blocks');
check('...enabled when scenes did fail, and it asks the mod as before',
  [buttonByText('Re-enable all failed scenes').disabled, (buttonByText('Re-enable all failed scenes').fire('click'), lastSent('reenableAll'))], [false, { cmd: 'reenableAll' }]);
check('changed on Blocks: the note stands under the sub-tabs, as on the Petplay tab', [byId.main.children[0].className, byId.main.children[1].className], ['subtabs', 'note stale']);
subTab('Devices').fire('click');
check('on Devices nothing waits for the lists - no note there', texts(byId.main, 'stale'), []);
subTab('View').fire('click');
check('...and on View it stands again', texts(byId.main, 'stale'), [STALE]);
var closes24 = sentCount('close');
subTab('Blocks').fire('click');
pressKey('Escape', 27);
check('Escape on Blocks steps back to the Core sub-tab, the panel stays open', [subtabs(), sentCount('close') - closes24], [standing(CORE_SUBS, 'Core'), 0]);
subTab('Devices').fire('click');
pressKey('Escape', 27);
check('...and on Devices too', [subtabs()[0], sentCount('close') - closes24], [['Core', 'subtab sel'], 0]);
pressKey('Escape', 27);
check('a second Escape, on Core, asks the mod to close', [lastSent('close'), sentCount('close') - closes24], [{ cmd: 'close' }, 1]);
subTab('View').fire('click');
sandbox.mpnOpen();
check('the mod opens the panel again: the tab and its sub-tab are kept, as on the Petplay tab', [byId['tab-core'].className, subtabs()], ['tab on', standing(CORE_SUBS, 'View')]);
push(142, upper(ROWS), 0);
check('AI off on View: the two settings and the line - no lists, no redraw button',
  [!!numField('The owner sees at most'), !!switchOf('Show owner at least 1 event from each group if able'), texts(byId.main, 'note'), heads(), !!buttonByText('Redraw what the owner sees')],
  [true, true, ['AI mode is off - the owner is not being sent any lists.'], [], false]);
push(143, upper(ROWS), 1);
var named = [];
['Core', 'View', 'Blocks', 'Content', 'Devices'].forEach(function (s) {     // 0.41.0: Content too
  var b = subTab(s);
  if (b) { b.fire('click'); named.push(/petplay/i.test(byId.main.textContent)); } else { named.push('no ' + s + ' sub-tab'); }
});
check('no sub-tab of Core names the plugin - a plugin\'s state lives on its own tab', named, [false, false, false, false, false]);
// The switch of the court visit (0.38.0): the mod's 22nd core field, 1 = the visit always stands in the owner's lists while
// there is court business (as before, when there was no switch).
COURT = 0;
push(144, upper(ROWS), 1);
byId['tab-mp'].fire('click');
check('the court switch, off from the mod: "Off", and its hint inside the cell of its row',
  [subtabs(), switchOf(COURT_LABEL).textContent, hintsOf(COURT_LABEL), byId.main.children[rowIndexOf(COURT_LABEL) + 1].className.split(' ')[0]],
  [[['Events', 'subtab'], ['Settings', 'subtab sel']], 'Off', [COURT_OFF], 'cat']);
switchOf(COURT_LABEL).fire('click');
check('switched on: "set" with the key MPN_CourtAlways and 1; the hint is gone; the lists are marked to catch up',
  [lastSent('set'), switchOf(COURT_LABEL).textContent, hintsOf(COURT_LABEL), texts(byId.main, 'stale')],
  [{ cmd: 'set', key: 'MPN_CourtAlways', value: 1 }, 'On', [], [STALE]]);
switchOf(COURT_LABEL).fire('click');
check('switched off: "set" with the key MPN_CourtAlways and 0', lastSent('set'), { cmd: 'set', key: 'MPN_CourtAlways', value: 0 });
COURT = 1;
push(145, upper(ROWS), 1);   // the mod's answer
check('the mod\'s answer: on from its data', switchOf(COURT_LABEL).textContent, 'On');
// The button "Fix other MP settings" (0.38.0): the same as the MCM's "Re-apply AI mode" - it needs AI mode on. It is the
// last thing on the page, outside the categories: its row comes after the last of them, open or folded.
var fixIndex = byId.main.children.length - 1;
var lastCat = byId.main.children.filter(function (x) { return x.className.split(' ').indexOf('cat') >= 0; }).pop();
check('"Fix other MP settings": enabled with AI mode on, its hint in its cell, its row under the last category',
  [fixRow(), fixIndex > byId.main.children.indexOf(lastCat)],
  [['row', [FIX_HINT], FIX_LABEL, false], true]);
buttonByText(FIX_LABEL).fire('click');
check('it asks the mod as "fixsettings" and marks the lists to catch up; the note stands on Settings too',
  [lastSent('fixsettings'), texts(byId.main, 'stale'), byId.main.children[1].className], [{ cmd: 'fixsettings' }, [STALE], 'note stale']);
push(146, upper(ROWS), 1);   // a newer build
check('a newer build: the note is gone', texts(byId.main, 'stale'), []);
push(147, upper(ROWS), 0);
check('with AI mode off the button is disabled', buttonByText(FIX_LABEL).disabled, true);
cats().forEach(function (t) { if (catClass(t) === 'cat open') { buttonByText(t).fire('click'); } });
check('every category folded: the fix row is still the last thing on the page, under them all',
  [cats().map(catClass), fixRow(), byId.main.children.filter(function (x) { return x.className === 'row'; }).length],
  [FOLDED9, ['row', [FIX_HINT], FIX_LABEL, true], 1]);

console.log('25. The switch "Owner decided by AI" left the page; the owner\'s punishment pause (0.39.2)');
// His word of 2026-12-24: the switch mattered only with the plugin installed and began as the button "our mod works";
// "Suspend the mod" holds the mod now. The AI mode is switched in the MCM; off, it is a state the Core sub-tab names.
var ai0 = sentCount('ai');
push(150, upper(ROWS), 1);
onCore('Core');
check('core, AI mode on: no switch "Owner decided by AI"; "Suspend the mod" is the first row of "The owner"',
  [!!switchOf('Owner decided by AI'), rowsInSection('The owner')[0], byId.main.textContent.indexOf('Owner decided by AI') >= 0],
  [false, 'Suspend the mod', false]);
push(151, upper(ROWS), 0);
check('core, AI mode off: no switch of it either, no suspend switch; the state is named as on View and Blocks',
  [!!switchOf('Owner decided by AI'), !!switchOf('Suspend the mod'), texts(byId.main, 'note')],
  [false, false, ['AI mode is off - the owner is not being sent any lists.']]);
check('the page never sends the command "ai" - the MCM is the switch now', sentCount('ai') - ai0, 0);
// The pause: real minutes, 1..5, 3 unless the player chose. The label and the hint are the user's texts of 2026-12-24.
push(152, upper(ROWS), 1);
check('the field stands right under the owner\'s initiative: 3 minutes, its unit, the hint inside the cell; the field takes one digit and says nothing of 0 - it is no value here',
  [rowIndexOf(VIOL_LABEL) - rowIndexOf('Owner initiative: an urge every'), numField(VIOL_LABEL).value, unitOf(VIOL_LABEL), hintsOf(VIOL_LABEL),
   zeroOf(VIOL_LABEL), numField(VIOL_LABEL).maxLength],
  [1, '3', 'minutes', [VIOL_HINT], '', 1]);
VIOL = 5;
push(153, upper(ROWS), 1);
check('the number the mod keeps', numField(VIOL_LABEL).value, '5');
typeInto(VIOL_LABEL, '2');
check('typed: "set" with the key MPN_ViolRepeat and the number; the page shows it at once, the note about the lists does not stand',
  [lastSent('set'), numField(VIOL_LABEL).value, texts(byId.main, 'stale')], [{ cmd: 'set', key: 'MPN_ViolRepeat', value: 2 }, '2', []]);
var rebuilds3 = sentCount('rebuild');
check('the field does not shape the lists - the page asks for no rebuilt lists', [pendingTimers().length, sentCount('rebuild') - rebuilds3], [0, 0]);
key(VIOL_LABEL, '9');
check('kept inside 1..5: a bigger number is 5', [lastSent('set'), numField(VIOL_LABEL).value], [{ cmd: 'set', key: 'MPN_ViolRepeat', value: 5 }, '5']);
key(VIOL_LABEL, '');
check('emptied: the least value, 1 minute', [lastSent('set'), numField(VIOL_LABEL).placeholder], [{ cmd: 'set', key: 'MPN_ViolRepeat', value: 1 }, '1']);
numField(VIOL_LABEL).fire('blur');   // the player left the field
// A record of a build before 0.39.2: 22 core fields.
sandbox.mpnBegin();
sandbox.mpnCore(['1', 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '0', '0', '154', '0', '3', '1', '0', '', '1', '1', '1', '1'].join(SEP));
sandbox.mpnEnd('0');
check('a record of an older build (22 fields): 3 minutes, as the mod kept it before the field existed', numField(VIOL_LABEL).value, '3');
VIOL = 3;

console.log('26. One style for the names of events (0.40.1)');
// His word of 2026-12-25: "Начинается с большой буквы, остальные буквы маленькие" - his screenshots showed "Anal Plug" beside
// "Ankle shackles", "StraitJacket", "Pet Suit", "hood", "A Day in the City", "A night out", "sex". Papyrus keeps one spelling
// of a word per session, whichever the game met first, so the mod's own table (written "Anal plug", "Hood", "Straitjacket")
// reached the panel in other spellings. The style is made by the page, for the eye only: the records, the ids and every
// command keep the mod's spelling. "Jarl" keeps its capital (a title standing in for a name, as the game writes it).
function ev401(k, n, d, more) {
  var r = { k: k, n: n, s: 'scope', c: '', cl: 'g', r: 'not available', t: n + ' - ' + d, d: n + ' - ' + d, w: 'Anywhere', off: '0', src: 'mp' };
  if (more) { Object.keys(more).forEach(function (x) { r[x] = more[x]; }); }
  return r;
}
// 0.41.0: the scenes of the plugin carry its own names again - "(adultery)" left them for the tag on the card (section 27).
var ROWS401 = [
  ev401('rule', 'Anal Plug', 'Put an anal plug in your pet for 12 hours', { src: 'core', h: 12 }),
  ev401('rule', 'Bondage Mittens', "Lock mittens on your pet's hands for 12 hours", { src: 'core', h: 12 }),
  ev401('rule', 'hood', 'Hood your pet for 12 hours', { src: 'core', h: 12 }),
  ev401('rule', 'StraitJacket', 'Strap your pet into a straitjacket for 12 hours', { src: 'core', h: 12 }),
  ev401('rule', 'Naked', 'Keep your pet naked for 12 hours', { src: 'core', h: 12 }),
  ev401('rule', 'Carry your weight (sell yourself)', 'Have your pet have sex with 3 new partners within 12 hours'),
  ev401('scene', 'I Need a Drink', 'Lock your pet up by the inn door while you drink; offer them to the innkeeper after'),
  ev401('scene', 'a night out', 'Tie your pet up at home for the night and go out on your own'),
  ev401('scene', 'A Day in the City', 'Put your pet on display in the city streets while you do your business'),
  ev401('scene', 'Extra Helping hand', 'Have your pet bound on a cross at home, let a follower whip them, then have sex with the helper'),
  ev401('scene', 'helping hand', 'Have your pet bound on a cross at home and let a follower whip them'),
  ev401('scene', 'A stop at an inn', "Tie your pet up for the night in the inn's common room - late visitors may help themselves while you rest"),
  ev401('scene', 'A stop at an inn with company', "Tie your pet up for the night in the inn's common room and find yourself company for your own bed"),
  ev401('scene', 'meeting with the jarl', 'visit the court', { s: 'blocked', c: 'place', cl: 'r', r: 'it does not begin here',
    t: "The 'meeting with the jarl' scene does not begin here - it wants its proper place and hour. Say where you two are going, and call it again once you are there" }),
  ev401('errand', 'Delivery', 'Have your pet carry a package of yours to someone nearby'),
  ev401('trick', 'sex', 'Take your pet right here and now')
];
push(160, ROWS401, 1, 24, 3, [['StraitJacket', 'Active - 5 h left']]);
byId['tab-own'].fire('click');
check('ServitudeNet Events: the names as the game handed them ("Anal Plug", "hood", "StraitJacket") are drawn in one style, in alphabetical order',
  texts(byId.main, 'ev-n'), ['Anal plug', 'Bondage mittens', 'Hood', 'Naked', 'Straitjacket']);
tile('Anal plug').fire('click');
check('the card: the title in the style, the description as it came', [findIn(function (x) { return x.tagName === 'H2'; })._text, texts(byId.main, 'desc')],
  ['Anal plug', ['Put an anal plug in your pet for 12 hours']]);
typeInto('Cooldown', '2');
check('the command goes back with the MOD\'s spelling: the cooldown', lastSent('cd'), { cmd: 'cd', kind: 'rule', name: 'Anal Plug', value: 2 });
typeInto('Lasts', '6');
check('...the hours of a rule of the core', lastSent('hours'), { cmd: 'hours', kind: 'rule', name: 'Anal Plug', value: 6 });
buttonByText('Trigger now').fire('click');
check('...and "Trigger now"', lastSent('trigger'), { cmd: 'trigger', kind: 'rule', name: 'Anal Plug' });
switchOf('Enabled').fire('click');
check('...and the switch', lastSent('off'), { cmd: 'off', kind: 'rule', name: 'Anal Plug', on: false });
check('after the switch the card is still drawn - the title in the style, the state as the page holds it',
  [findIn(function (x) { return x.tagName === 'H2'; })._text, texts(byId.main, 'chip')], ['Anal plug', ['Switched off by you']]);
buttonByText('Back').fire('click');
check('back on the tab the tile is found by the name in the style', tile('Anal plug') !== null, true);
byId['tab-mp'].fire('click');
subTab('Events').fire('click');   // the page keeps the sub-tab last chosen on this tab (the sections before left Settings)
check("Mothra's Petplay: rules, scenes, errands and tricks in the style; sorted by the drawn name, so no capitals first",
  [texts(byId.main, 'ev-n'), heads()],
  [['Carry your weight (sell yourself)', 'A day in the city', 'A night out', 'A stop at an inn', 'A stop at an inn with company', 'Extra helping hand',
    'Helping hand', 'I need a drink', 'Meeting with the Jarl', 'Delivery', 'Sex'],
   ['Rules', 'Scenes', 'Errands', 'Tricks']]);
check('"Jarl" keeps its capital - a title standing in for a name', tile('Meeting with the Jarl') !== null, true);
tile('Meeting with the Jarl').fire('click');
check('the refusal of a place block is not quoted on the card (0.41.1): the status names the kind, "Conditions" the place', texts(byId.main, 'quote'), []);   // until 0.41.0 the quote read "... it wants its proper place and hour ..."
buttonByText('Back').fire('click');
onCore('Core');
check('Active rules on Core: the name in the style, the status as the mod words it', [texts(byId.main, 'on-n'), texts(byId.main, 'on-s')], [['Straitjacket'], ['Active - 5 h left']]);
// The View sub-tab: the lists as the prompt gets them ("Name - hint"), "Rules on the pet" ("Name - status; Name - status") and "Lately" (the mod's sentences).
// Only NAMES are restyled - a hint keeps its own words: a rule may be called Naked or Sex, ordinary words inside a sentence.
sandbox.mpnBegin();
sandbox.mpnCore(['1', 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '0', '0', '161', '0', '3', '1', '0', '', '1', '1', '1', '1', '1', '3'].join(SEP));
sandbox.mpnSeen(['2', '2', ['Anal Plug - Put an anal plug in your pet for 12 hours', 'Carry your weight (sell yourself) - Have your pet have sex with 3 new partners within 12 hours'].join(SEP2), '',
  '3', '3', ['A stop at an inn - Tie your pet up for the night', 'A stop at an inn with company - Tie your pet up for the night', 'A Day in the City - Put your pet on display in the city streets while you do your business'].join(SEP2),
  '0', '0', [], '', "the 'sex' trick (1 h ago), then the 'A Day in the City' scene (just now), then a Delivery errand (3 h ago), then the 'something' scene (5 h ago)",
  'Bondage Mittens - 10 h left; StraitJacket - Active - 4 h left', '0', '0', ''].join(SEP));
sandbox.mpnOnPet('StraitJacket' + SEP + 'Active - 5 h left');
sandbox.mpnNear('');
sandbox.mpnCollar(COLLARS.join(SEP2));
for (var i401 = 0; i401 < SETS.length; i401 += 6) { sandbox.mpnSet(SETS.slice(i401, i401 + 6).join(SEP2)); }
sandbox.mpnRows(records(ROWS401));
sandbox.mpnEnd(String(ROWS401.length));
onCore('View');
check('the lists of View: the name at the head of a line in the style; a name that is the beginning of another name is told from it',
  texts(byId.main, 'line').slice(0, 5),
  ['Anal plug - Put an anal plug in your pet for 12 hours',
   'Carry your weight (sell yourself) - Have your pet have sex with 3 new partners within 12 hours',
   'A stop at an inn - Tie your pet up for the night',
   'A stop at an inn with company - Tie your pet up for the night',
   'A day in the city - Put your pet on display in the city streets while you do your business']);
check('the rest of the picture: "Rules on the pet" and "Lately" with their names in the style; what is no name stays as it came',
  infoKv().filter(function (kv) { return kv[0] === 'Rules on the pet' || kv[0] === 'Lately with your pet'; }),
  [['Rules on the pet', 'Bondage mittens - 10 h left; Straitjacket - Active - 4 h left'],
   ['Lately with your pet', "the 'Sex' trick (1 h ago), then the 'A day in the city' scene (just now), then a Delivery errand (3 h ago), then the 'something' scene (5 h ago)"]]);
check('nothing was sent to the mod under a restyled name', sent.filter(function (s) { return s.name === 'Anal plug' || s.name === 'Hood' || s.name === 'Sex'; }).length, 0);

console.log('27. Tags of an event (0.41.0)');
// His order of 2026-12-25: a tag is a mark of an event, shown inside its card ("Tags: tag, tag, tag") and never on the tile; an event
// carries several tags or none - and one without any shows the row with "None" (his word after the demo). They ride as the 14th field
// of the record, as the source wrote them ("device,heavy"). The core's own mark "town" is not a tag for the player - "Where it starts"
// says it - and "instant" is not one either. The style is that of the names: Papyrus may hand "DEVICE" for "device" (the game keeps
// one spelling of a word per session).
function tg410(k, n, tg, more) {
  var r = { k: k, n: n, s: 'scope', c: '', cl: 'g', r: 'not available', t: n + ' - d', d: n + ' - d', w: 'Anywhere', off: '0', src: 'mp', tg: tg };
  if (more) { Object.keys(more).forEach(function (x) { r[x] = more[x]; }); }
  return r;
}
var ROWS410 = [
  tg410('rule', 'Armbinder', 'device,heavy', { src: 'core', h: 4, w: 'A town or a home' }),
  tg410('rule', 'Gag', 'device', { src: 'core', h: 12 }),
  tg410('rule', 'Naked', '', { src: 'core', h: 12 }),
  tg410('scene', 'Shop display', 'town,adultery,long'),
  tg410('scene', 'Walkies', 'town', { w: 'A town or a home' }),
  tg410('errand', 'Breeding', 'town,creature', { w: 'A town or a home' })
];
function cardKv() {              // the "label / value" rows of the open card, top to bottom
  var out = [];
  (function walk(x) {
    if (x.className === 'kv') { out.push([x.children[0]._text, x.children[1].textContent]); }
    x.children.forEach(walk);
  })(byId.main);
  return out;
}
function kvOf(label) {           // the value of a "label / value" row of the open card; null = no such row
  var kv = cardKv().filter(function (x) { return x[0] === label; });
  return kv.length ? kv[0][1] : null;
}
function cardOrder() {           // the children of the card, top to bottom ("kv <label>" for a "label / value" row)
  var out = [];
  (function walk(x) {
    if (x.className === 'card') { x.children.forEach(function (c) { out.push(c.className === 'kv' ? 'kv ' + c.children[0]._text : c.className); }); }
    x.children.forEach(walk);
  })(byId.main);
  return out;
}
// Every click of this section goes through this: on a page that does not know the 14th field the records of the section are
// dropped, there is no tile and no card - the check fails by its value, the run goes on.
function fireIt(e) { if (e) { e.fire('click'); } }
var sent410 = sent.length;
push(170, ROWS410, 1);
byId['tab-own'].fire('click');
check('the tiles carry no tags - a name and its status, as before',
  [texts(byId.main, 'ev-n'), (tile('Armbinder') || { textContent: '' }).textContent.indexOf('Device') >= 0],
  [['Armbinder', 'Gag', 'Naked'], false]);
fireIt(tile('Armbinder'));
check('the card of a heavy rule: "Tags" - Device, Heavy - right under the description, before "Conditions"',
  [cardOrder().slice(0, 5), kvOf('Tags'), kvOf('Conditions')],
  [['', 'desc', 'kv Tags', 'kv Conditions', 'kv Status'], 'Device, Heavy', 'A town or a home']);   // the first child is the title (h2); the row was "Where it starts" until 0.41.0
fireIt(switchOf('Enabled'));       // the page holds the player's switch itself until the rebuilt lists arrive
check('after the switch the tags are still on the card', [kvOf('Tags'), kvOf('Status')], ['Device, Heavy', 'Switched off by you']);
fireIt(buttonByText('Back'));
fireIt(tile('Gag'));
if (numField('Cooldown')) { typeInto('Cooldown', '2'); }
check('after a typed cooldown too - the other state the page keeps by itself', [kvOf('Tags'), kvOf('Conditions')], ['Device', 'Anywhere']);
fireIt(buttonByText('Back'));
fireIt(tile('Naked'));
check('a rule without tags: the row is there and says "None" (his word of 2026-12-25 after the demo)', [kvOf('Tags'), kvOf('Conditions')], ['None', 'Anywhere']);
byId['tab-mp'].fire('click');
fireIt(subTab('Events'));
fireIt(tile('Shop display'));
check('a scene of the plugin: Adultery, Long - a record with empty hours and the tags behind them', kvOf('Tags'), 'Adultery, Long');
fireIt(buttonByText('Back'));
fireIt(tile('Walkies'));
check('only the core\'s own mark "town": nothing to show - "None"; "Conditions" says the mark', [kvOf('Tags'), kvOf('Conditions')], ['None', 'A town or a home']);
fireIt(buttonByText('Back'));
fireIt(tile('Breeding'));
check('the errand: Creature', kvOf('Tags'), 'Creature');
// The words as the game may hand them: the kind, the class and the tags in another case.
var CASE410 = [tg410('rule', 'Yoke', 'DEVICE,Heavy', { src: 'core', h: 4 }), tg410('errand', 'Breeding', 'CREATURE', { w: 'A town or a home' })]
  .map(function (r) { r.k = r.k.toUpperCase(); r.cl = r.cl.toUpperCase(); return r; });
push(171, CASE410, 1);           // the card of Breeding stays open: it is drawn again from the new record
check('the tags in another case ("CREATURE") are known and drawn in the style', kvOf('Tags'), 'Creature');
byId['tab-own'].fire('click');
fireIt(tile('Yoke'));
check('...and "DEVICE,Heavy"', kvOf('Tags'), 'Device, Heavy');
// An event without tags, as the mod sends every one of them since 0.41.0: 14 fields, the last one empty. (Records of 12 and 13
// fields - those of older builds - draw their cards as before: every section above is made of them.)
push(172, [{ k: 'rule', n: 'Hood', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'Hood - d', d: 'Hood - d', w: 'Anywhere', off: '0', src: 'core', h: 12, tg: '' }], 1);
fireIt(tile('Hood'));
check('a record of 14 fields with empty tags: the row says "None"', [kvOf('Tags'), kvOf('Status')], ['None', "In the owner's lists"]);
check('nothing about the tags went back to the mod', sent.slice(sent410).filter(function (s) { return Object.keys(s).indexOf('tg') >= 0; }).length, 0);

console.log('28. The limit of device rules on Blocks and the Content sub-tab of Core (0.41.0)');
// His order of 2026-12-25: «Maximum device rules» stands by «Maximum rules» - when as many rules with the tag Device stand on the pet
// as it allows, the other device rules are blocked and the rest stay free. And a new sub-tab Content: «Allow creature content» and
// «Allow adultery content», Off by default (his word); an event with such a tag is grey like "switched off by you", but its status
// names the switch. The mod decides everything (MPN_Blocks.CoreBlock); the page only draws what its record says and sends the
// player's choice under the key. The three settings ride as the 24th-26th fields of the core record; a record of an older build
// has none of them, and the page then shows 10 / Off / Off. Every click of this section goes through fireIt: on a page that knows
// neither the row nor the sub-tab there is nothing to click, and the check fails by its value.
var sent28 = sent.length;
function switchText(label) { var b = switchOf(label); return b ? b.textContent : null; }   // null = no such row
function fieldValue(label) { var f = numField(label); return f ? f.value : null; }
DEVMAX = 2;
push(180, upper(ROWS), 1, 0, 3, ONPET);
onCore('Blocks');
var md28 = numField('Maximum device rules');      // null on a page that does not know the field: the checks below then fail by their value
check('blocks: "Maximum device rules" stands right under "Maximum rules", with "at once" and what its 0 means',
  [!!md28, md28 ? rowIndexOf('Maximum device rules') - rowIndexOf('Maximum rules') : null, md28 ? unitOf('Maximum device rules') : null, md28 ? zeroOf('Maximum device rules') : null],
  [true, 1, 'at once', '0 = no device rules']);
check('blocks: the field shows the mod\'s number', fieldValue('Maximum device rules'), '2');
if (numField('Maximum device rules')) {
  typeInto('Maximum device rules', '3');
  check('blocks: the typed limit went to the mod under its own key', lastSent('set'), { cmd: 'set', key: 'MPN_MaxDeviceRules', value: 3 });
  check('...the field shows it at once, without waiting for the mod', fieldValue('Maximum device rules'), '3');
  DEVMAX = 3;
  push(180, upper(ROWS), 1, 0, 3, ONPET);      // the same build: the note stands until a newer one
  check('...and the lists are marked to catch up', [fieldValue('Maximum device rules'), texts(byId.main, 'stale')], ['3', [STALE]]);
  typeInto('Maximum device rules', '12');
  check('blocks: it stays inside 0-10', [fieldValue('Maximum device rules'), lastSent('set').value], ['10', 10]);
  typeInto('Maximum device rules', '0');
  check('blocks: 0 is a number like any other', [fieldValue('Maximum device rules'), lastSent('set').value], ['0', 0]);
}
DEVMAX = 10;
push(181, upper(ROWS), 1, 0, 3, ONPET);
onCore('Blocks');
check('blocks: a newer build brings the mod\'s number, and the note is gone', [fieldValue('Maximum device rules'), texts(byId.main, 'stale').length], ['10', 0]);
// The sub-tab
onCore('Core');
check('core: "Content" stands between Blocks and Devices', subtabs(), standing(CORE_SUBS, 'Core'));
fireIt(subTab('Content'));
check('content: two switches and nothing else on top, both off until the player allows (his word: off by default)',
  [subtabs(), topToBottom(), switchText('Allow creature content'), switchText('Allow adultery content')],
  [standing(CORE_SUBS, 'Content'), ['Allow creature content', 'Allow adultery content'], 'Off', 'Off']);
check('content: the hints stand inside the cells, under the labels',
  [hintsOf('Allow creature content'), hintsOf('Allow adultery content')],
  [['Off: events with the tag Creature are switched off.'], ['Off: events with the tag Adultery are switched off.']]);
fireIt(switchOf('Allow creature content'));
check('content: the switch goes to the mod under its key with 1, lights up, and the lists are marked to catch up',
  [lastSent('set'), switchText('Allow creature content'), texts(byId.main, 'stale')], [{ cmd: 'set', key: 'MPN_Content|creature', value: 1 }, 'On', [STALE]]);
fireIt(switchOf('Allow adultery content'));
check('...the other one too', [lastSent('set'), switchText('Allow adultery content')], [{ cmd: 'set', key: 'MPN_Content|adultery', value: 1 }, 'On']);
CREATURE = 1; ADULTERY = 1;
push(182, upper(ROWS), 1, 0, 3, ONPET);
check('content: the rebuilt lists keep the sub-tab standing, both switches as the mod now has them, and the note is gone',
  [subtabs(), switchText('Allow creature content'), switchText('Allow adultery content'), texts(byId.main, 'stale').length],
  [standing(CORE_SUBS, 'Content'), 'On', 'On', 0]);
fireIt(switchOf('Allow creature content'));
check('content: switched back off - 0 goes to the mod', lastSent('set'), { cmd: 'set', key: 'MPN_Content|creature', value: 0 });
var closes28 = sentCount('close');
pressKey('Escape', 27);
check('Escape on Content steps back to the Core sub-tab, the panel stays open', [subtabs(), sentCount('close') - closes28], [standing(CORE_SUBS, 'Core'), 0]);
push(183, upper(ROWS), 0, 0, 3, ONPET);
if (subTab('Content')) { onCore('Content'); }
check('AI off: the Content sub-tab is there too - the switches are the player\'s own setting', [!!switchOf('Allow creature content'), !!switchOf('Allow adultery content')], [true, true]);
// A record of a build before 0.41.0: 23 core fields.
DEVMAX = 4; CREATURE = 1; ADULTERY = 1;
sandbox.mpnBegin();
sandbox.mpnCore(['1', 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '0', '0', '7', '0', '3', '1', '0', '', '1', '1', '1', '1', '1', '3'].join(SEP));   // 23 fields
sandbox.mpnEnd('0');
onCore('Blocks');
check('a record of an older build: the limit of device rules is 10 - nothing changes for a player until they lower it', fieldValue('Maximum device rules'), '10');
if (subTab('Content')) { subTab('Content').fire('click'); }
check('...and both content switches are off', [switchText('Allow creature content'), switchText('Allow adultery content')], ['Off', 'Off']);
// What the mod's record makes of a held event: grey as "switched off by you" is (class x), sorted with it, the status as the mod words it.
function ev28(k, n, c, cl, r, tg, more) {
  var e = { k: k, n: n, s: 'blocked', c: c, cl: cl, r: r, t: n + ' - d', d: 'd', w: 'Anywhere', off: '0', src: 'mp', tg: tg };
  if (more) { Object.keys(more).forEach(function (x) { e[x] = more[x]; }); }
  return e;
}
var HELD28 = [
  ev28('errand', 'Breeding', 'creature', 'x', 'creature content is off', 'town,creature', { w: 'A town or a home' }),
  ev28('scene', 'Shop display', 'adultery', 'x', 'adultery content is off', 'town,adultery,long'),
  ev28('scene', 'Walkies', '', 'g', 'not available', 'town', { s: 'scope', w: 'A town or a home' })
];
push(185, HELD28, 1);
byId['tab-mp'].fire('click');
fireIt(subTab('Events'));
check('content off: the tiles are grey like "switched off by you", sorted after the free ones, and each says which switch is off',
  [texts(byId.main, 'ev-n'), texts(byId.main, 'ev-s'), tile('Breeding') ? tile('Breeding').className : null, tile('Shop display') ? tile('Shop display').className : null],
  [['Walkies', 'Shop display', 'Breeding'], [LISTS, 'Adultery content is off', 'Creature content is off'], 'ev x', 'ev x']);
function chipText() { var c = findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }); return c ? c.textContent : null; }
fireIt(tile('Breeding'));
check('card of a held errand: the chip and the status line name the switch; its Tags row stands as before; "Enabled" stays On - the player did not switch the event off; "Trigger now" is there, as on every card',
  [chipText(), kvOf('Status'), kvOf('Tags'), switchText('Enabled'), !!buttonByText('Trigger now'), cardOrder().indexOf('kv Status') - cardOrder().indexOf('kv Tags')],
  ['Creature content is off', 'Creature content is off', 'Creature', 'On', true, 2]);
check('card: no quote of a refusal under the status - the reason is the switch, not the event\'s mechanics', texts(byId.main, 'quote'), []);
fireIt(buttonByText('Back'));
fireIt(tile('Shop display'));
check('card of a held scene: the same for adultery', [kvOf('Status'), kvOf('Tags'), switchText('Enabled')], ['Adultery content is off', 'Adultery, Long', 'On']);
// A device rule held by the device limit: red, a block that clears by itself.
push(186, [
  ev28('rule', 'Armbinder', 'devlimit', 'r', 'the limit of device rules is reached (2 of 2)', 'device,heavy', { w: 'A town or a home', src: 'core', h: 4 }),
  ev28('rule', 'Naked', '', 'g', 'not available', '', { s: 'scope', src: 'core', h: 12 })
], 1);
byId['tab-own'].fire('click');
check('a device rule held by the device limit: red with its numbers, sorted after a free rule; a rule without the tag is free',
  [texts(byId.main, 'ev-n'), texts(byId.main, 'ev-s'), tile('Armbinder') ? tile('Armbinder').className : null],
  [['Naked', 'Armbinder'], [LISTS, 'The limit of device rules is reached (2 of 2)'], 'ev r']);
var keys28 = [];
sent.slice(sent28).forEach(function (s) { if (s.cmd === 'set' && keys28.indexOf(s.key) < 0) { keys28.push(s.key); } });
check('the page sent nothing but "set" and its "state" reports in this section, and "set" only under the three new keys',
  [sent.slice(sent28).filter(function (s) { return s.cmd !== 'set' && s.cmd !== 'state'; }).length, keys28],
  [0, ['MPN_MaxDeviceRules', 'MPN_Content|creature', 'MPN_Content|adultery']]);
DEVMAX = 10; CREATURE = 0; ADULTERY = 0;

console.log('29. An event that needs a mod the game lacks (0.41.1)');
// His word of 2026-12-25: «вот у нас есть некоторые ивенты которые скрываются если не установлены доп требования. Например breeding,
// lactacid и т.д. Можно ли вместо скрытия их тоже делать серыми с комментарием вроде "Requires *pluginname*?» The mod does it
// all: the record of such an event comes grey (class x) with the code "missing" and the reason "requires <the mod>". The page is
// NOT changed for it - it draws what the record says - so this section is a guard of the contract, and it passes on the page of
// 0.41.0 as well: the first letter is made a capital and the mod's own letters are kept; no quote under the status (the reason
// is not the event's mechanics); the tile is sorted with the switched-off events.
function ev29(k, n, r, line, tg, w, src, h) {
  var e = { k: k, n: n, s: 'blocked', c: 'missing', cl: 'x', r: r, t: line, d: line, w: w, off: '0', src: src, tg: tg };
  if (h !== undefined) { e.h = h; }
  return e;
}
push(190, [ev29('errand', 'Breeding', 'requires More Nasty Critters', 'Breeding - You bring a tame animal for your pet', 'town,creature', 'A town or a home', 'mp'), copy(ROWS)[4]], 1);
byId['tab-mp'].fire('click');
check('a missing mod: the tile is grey like "switched off by you", sorted after the free ones, and says which mod it needs - in the mod\'s own letters',
  [texts(byId.main, 'ev-n'), texts(byId.main, 'ev-s'), tile('Breeding') ? tile('Breeding').className : null],
  [['Delivery', 'Breeding'], [LISTS, 'Requires More Nasty Critters'], 'ev x']);
fireIt(tile('Breeding'));
check('card: the chip and the status line name the mod; the Tags row stands; "Enabled" stays On - the player did not switch the event off; no quote under the status',
  [chipText(), kvOf('Status'), kvOf('Tags'), switchText('Enabled'), texts(byId.main, 'quote'), !!buttonByText('Trigger now')],
  ['Requires More Nasty Critters', 'Requires More Nasty Critters', 'Creature', 'On', [], true]);
fireIt(buttonByText('Back'));
push(191, [ev29('rule', 'Gag', 'requires Devious Devices', 'Gag - Silence your pet with a gag for 12 hours', 'device', 'Anywhere', 'core', 12), copy(ROWS)[3]], 1);
byId['tab-own'].fire('click');
check('a device rule of the core without Devious Devices: the same (the tab lists the kinds in their order - the rule first, the free scene after it)',
  [texts(byId.main, 'ev-n'), texts(byId.main, 'ev-s'), tile('Gag') ? tile('Gag').className : null],
  [['Gag', 'A night on display'], ['Requires Devious Devices', LISTS], 'ev x']);
fireIt(tile('Gag'));
check('...its card: the mod named, its tag as before', [kvOf('Status'), kvOf('Tags'), !!buttonByText('Back')], ['Requires Devious Devices', 'Device', true]);
fireIt(buttonByText('Back'));

console.log('30. «Conditions» on the card - the place and the hours; the block of a scene is the place or the hour (0.41.1)');
// His order of 2026-12-25, before the build: «Переименовать в карточке ивента "Where it starts" в "Conditions" и помимо места
// (уже выводится) также выводить точный временной промежуток (если его есть). Если его нет (вроде в A time on display нет
// ограничения по времени), то не выводить», and «разделить подсказку блокировки сцен "it does not begin here" на ... и "it does
// not begin at this hour"». The mod does it: the record's place field holds what the source declared (place + hours, as the
// owner's refusal words it - a small first letter) or the tag's place as before; the code of an hour block is "hour". The page
// names the row «Conditions», makes the first letter a capital, and quotes no refusal under a place or an hour block - the
// row has just said it. On a page that knows none of it every check fails by its value.
function ev30(n, c, r, w, more) {
  var e = { k: 'scene', n: n, s: 'blocked', c: c, cl: 'r', r: r, t: n + ' - refusal', d: n + ' - d', w: w, off: '0', src: 'mp', tg: 'town' };
  if (more) { Object.keys(more).forEach(function (x) { e[x] = more[x]; }); }
  return e;
}
var HOUR30 = 'in an inn, from 14:30 to 22:30';
push(192, [
  ev30('A stop at an inn', 'hour', 'it does not begin at this hour', HOUR30),
  ev30('Walkies', 'place', 'it does not begin here', 'outdoors in a walled city, from 8:00 to 20:00'),
  ev30('A time on display', 'place', 'it does not begin here', "in an inn's common room", { src: 'core' }),
  copy(ROWS)[5]
], 1);
byId['tab-mp'].fire('click');
check('an hour block: the tile is red and says so in the owner\'s words', [tile('A stop at an inn') ? tile('A stop at an inn').className : null, (tile('A stop at an inn') || { children: [] }).children.length > 1 ? tile('A stop at an inn').children[1].textContent : null],
  ['ev r', 'It does not begin at this hour']);
fireIt(tile('A stop at an inn'));
check('the card: the row is "Conditions" - the place and the exact hours, a capital first letter; no "Where it starts" any more',
  [kvOf('Conditions'), kvOf('Where it starts'), cardOrder().indexOf('kv Conditions') - cardOrder().indexOf('kv Tags'), cardOrder().indexOf('kv Status') - cardOrder().indexOf('kv Conditions')],
  ['In an inn, from 14:30 to 22:30', null, 1, 1]);
check('...the status line and the chip name the hour; no refusal is quoted under it', [kvOf('Status'), chipText(), texts(byId.main, 'quote')], ['It does not begin at this hour', 'It does not begin at this hour', []]);
fireIt(buttonByText('Back'));
fireIt(tile('Walkies'));
check('a place block: "Conditions" with the place and the hours, the status as before, no quote', [kvOf('Conditions'), kvOf('Status'), texts(byId.main, 'quote')], ['Outdoors in a walled city, from 8:00 to 20:00', 'It does not begin here', []]);
fireIt(buttonByText('Back'));
push(193, [ev30('A time on display', 'place', 'it does not begin here', "in an inn's common room", { src: 'core', tg: 'town,long' }), copy(ROWS)[3]], 1);
byId['tab-own'].fire('click');
fireIt(tile('A time on display'));
check('a scene without a time limit: the place alone - nothing is invented for the hours', kvOf('Conditions'), "In an inn's common room");
fireIt(buttonByText('Back'));
// What stays as it was: the tag's place for events that declared nothing, and the quote of the other refusals.
push(194, [
  ev30('Helping hand', 'place', 'it does not begin here', 'A town or a home'),
  ev30('Night out', 'busy', 'something else is already going on', 'Anywhere', { cl: 'r', t: "Heavy bondage prevents this scene - free your pet of it first" }),
  copy(ROWS)[5]
], 1);
byId['tab-mp'].fire('click');
fireIt(tile('Helping hand'));
check('a record without conditions of its own: "Conditions" keeps the tag\'s place', kvOf('Conditions'), 'A town or a home');
fireIt(buttonByText('Back'));
fireIt(tile('Night out'));
check('the quote of a busy refusal stays, as before', texts(byId.main, 'quote'), ['Heavy bondage prevents this scene - free your pet of it first']);

console.log('\nRESULT: ' + (fails === 0 ? 'all passed' : fails + ' FAILED'));
process.exit(fails === 0 ? 0 : 1);
