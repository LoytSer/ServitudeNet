// The events panel page (magelight/PetplayAIPanel/views/mpn_panel/index.html) on a fake DOM.
// Run from the project root:  node build/test_panel.js
// The page's own script is executed as it is; the mod's records are fed through the same functions Magelight
// calls (mpnBegin / mpnCore / mpnSeen / mpnRows / mpnEnd). Nothing is written: it only prints the checks.

var fs = require('fs');
var path = require('path');

var html = fs.readFileSync(path.join(__dirname, '..', 'magelight', 'PetplayAIPanel', 'views', 'mpn_panel', 'index.html'), 'utf8');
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
El.prototype.appendChild = function (c) { this.children.push(c); return c; };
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
['panel', 'legend', 'main', 'tab-core', 'tab-mp', 'tab-own', 'close', 'fontMinus', 'fontPlus'].forEach(function (id) {
  var e = new El('div');
  e.id = id;
  byId[id] = e;
});

var sent = [];
var logs = [];
var docKeys = {};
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
  getComputedStyle: function () { return { fontSize: '17px' }; },
  mpnCmd: function (j) { sent.push(JSON.parse(j)); },
  addEventListener: function () {}
};
sandbox.window = sandbox;

// The page's script runs once, as in the game. (It used to run twice here: the first copy never got data and its
// key handler answered every Escape with a "close" - an extra command a real page never sends.)
new Function('window', 'document', 'console', 'JSON', 'Date', 'String', 'parseInt', 'Math', 'setInterval', 'getComputedStyle', script)(
  sandbox, sandbox.document, sandbox.console, JSON, Date, String, parseInt, Math, sandbox.setInterval, sandbox.getComputedStyle);

function pressKey(key, keyCode) {
  (docKeys.keydown || []).forEach(function (f) { f({ key: key, keyCode: keyCode, preventDefault: function () {} }); });
}

// One push of data, as MPN_UI.PushOnce sends it. cdGlobal: the global cooldown in game hours (the 14th core field).
// maxRules: the limit of rules on the pet at once (3 unless given). onPet: the rules standing on the pet, each [name,
// status] (the mpnOnPet record). Both ride at the end of the core record (15 fields: 14th maxRules, 15th one-per-group).
function push(gen, rows, ai, cdGlobal, maxRules, onPet) {
  sandbox.mpnBegin();
  sandbox.mpnCore([(ai === 0 ? '0' : '1'), 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '0', '0', String(gen),
    String(cdGlobal === undefined ? 0 : cdGlobal), String(maxRules === undefined ? 3 : maxRules), '1'].join(SEP));
  sandbox.mpnSeen(['3', '3', ['Gag - a', 'Ask - b', 'Bondage - c'].join(SEP2), '', '2', '2', ['Walkies - a', 'A night on display - b'].join(SEP2),
    '1', '1', ['Delivery - a'], '', 'the Gag rule (1 h ago)', 'none', '1', '2', ['Solo show - a'].join(SEP2)].join(SEP));
  sandbox.mpnOnPet((onPet || []).map(function (r) { return r[0] + SEP + r[1]; }).join(SEP2));
  var batch = rows.map(function (r) { return [r.k, r.n, r.s, r.c, r.cl, r.r, r.t, r.d, r.w, r.off, r.cd || '0', r.src].join(SEP); });
  if (batch.length > 3) { sandbox.mpnRows(batch.slice(0, 3).join(SEP2)); }
  if (batch.length > 0) { sandbox.mpnRows(batch.slice(3).join(SEP2)); }
  sandbox.mpnEnd(String(rows.length));
}
function endLog() {
  for (var i = logs.length - 1; i >= 0; i--) {
    if (logs[i].indexOf('[Petplay AI] page: end') === 0) { return logs[i]; }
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
// The section heading a settings row of the Core screen stands under ("" = above the first heading, null = no such row).
function sectionOfRow(label) {
  var head = '', found = null;
  byId.main.children.forEach(function (x) {
    if (x.tagName === 'H3') { head = x.textContent; }
    else if (found === null && x.className === 'row' && x.children[0] && x.children[0].className === 'lab' && x.children[0].textContent === label) { found = head; }
  });
  return found;
}
function switchOf(label) {
  var row = findIn(function (x) { return x.className === 'row' && x.children[0].className === 'lab' && x.children[0].textContent === label; });
  return row ? row.children[1] : null;
}
// The number field of a row, and the unit standing to its right. Typing into it the way a keyboard does it: the click
// gives the focus (and empties the field), each key an "input" and a "keyup".
function numField(label) { var w = switchOf(label); return w && w.className === 'numwrap' ? w.children[0] : null; }
function unitOf(label) { return switchOf(label).children[1].textContent; }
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
      out.push([x.children[0].textContent, x.children[1].children[0].value, x.children[1].children[1].textContent]);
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
var LISTS = "In the owner's lists";
var DRAWN = 'Not drawn this time';
var STALE = 'The lists catch up when you close the panel.';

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
var viewRow = findIn(function (x) { return x.className === 'btnrow' && x.textContent.indexOf('Redraw the sample') >= 0; });
check('core: "Ask the mod again" sits in the View row, after the other three', viewRow.children.map(function (c) { return c.textContent; }),
  ['What the owner sees', 'Redraw the sample', 'Re-enable all failed scenes', 'Ask the mod again']);
byId['tab-mp'].fire('click');
check('Mothra tab: by groups, in each group by state then name', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show']);
check('statuses in the same order', texts(byId.main, 'ev-s'), [LISTS, DRAWN, 'It does not begin here', 'Needs a town or a home', LISTS, LISTS]);
check('colour classes', texts(byId.main, 'ev').map(function () { return 0; }).length, 6);
check('group headers', heads(), ['Rules', 'Scenes', 'Errands', 'Tricks']);
check('no "Deals" on the tab', byId.main.textContent.indexOf('Deals') >= 0, false);
check('no "Nothing here"', byId.main.textContent.indexOf('Nothing here right now.') < 0, true);
byId['tab-own'].fire('click');
check('Own events tab', texts(byId.main, 'ev-n'), ['A night on display']);
check('own events: the group is called Scenes', heads(), ['Scenes']);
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

console.log('5. what the owner sees, AI off, no events, a bad record');
push(4, upper(ROWS));
byId['tab-core'].fire('click');
check('core: no stale note', texts(byId.main, 'stale').length, 0);
buttonByText('What the owner sees').fire('click');
check('seen: the lists', [byId.main.textContent.indexOf('Gag - a') >= 0, byId.main.textContent.indexOf('Delivery - a') >= 0], [true, true]);
check('seen: the section names', heads(), ['Rules shown to the owner', 'Scenes shown to the owner', 'Errands shown to the owner', 'Tricks shown to the owner (1 of 2 - there may be more)', 'The rest of the owner\'s picture']);
check('seen: the tricks, with "x of y"', byId.main.textContent.indexOf('Solo show - a') >= 0 && byId.main.textContent.indexOf('1 of 2') >= 0, true);
check('seen: rules on the pet', byId.main.textContent.indexOf('Rules on the pet') >= 0, true);
check('seen: no separate court row - the court visit stands inside the scene list', byId.main.textContent.indexOf('Court matters') < 0, true);
check('seen: no "Deals" on the screen', byId.main.textContent.indexOf('Deals') >= 0, false);
check('seen: lately', byId.main.textContent.indexOf('the Gag rule (1 h ago)') >= 0, true);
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
check('a short record is dropped and logged', [lastSent('state').bad, logs[logs.length - 2].indexOf('3 fields instead of 12') >= 0], [1, true]);

console.log('6. the mod opens the panel again: start on the tabs, not on a card left open');
push(7, upper(ROWS));
byId['tab-mp'].fire('click');
tile('Gag').fire('click');
check('a card is open', !!findIn(function (x) { return x.className === 'card'; }), true);
sandbox.mpnOpen();
check('mpnOpen: back on the tab, every event there', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Meeting with the Jarl', 'Walkies', 'Delivery', 'Solo show']);
pressKey('Escape', 27);
check('on a tab: Escape asks the mod to close', lastSent('close'), { cmd: 'close' });

console.log('7. cooldowns: the global one on Core (0-100 game hours), the event\'s own one on its card (0-30 game days)');
var cd = copy(ROWS);
cd[1].cd = '3';                                                     // Ask: its own cooldown is 3 days
cd[0].s = 'blocked'; cd[0].c = 'cooldown'; cd[0].cl = 'r'; cd[0].r = 'on cooldown - back in 3 days';   // Gag: on its cooldown
push(8, cd, 1, 24);
byId['tab-core'].fire('click');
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
byId['tab-core'].fire('click');
check('core: every number setting is a field with a unit to its right', numberRows(),
  [['The owner sees at most', '5', 'at a time'], ['Owner initiative: an urge every', '4', 'hours'], ["Don't repeat past", '0', 'events'],
   ['Maximum rules', '3', 'on the pet at once'], ['Global cooldown', '24', 'hours']]);
// 0.20.3: the owner's urge sits with the owner, the window and the limit among the blocks
check('core: the sections in their order - the Petplay settings section is named for the mod',
  heads(), ['The owner', 'Active rules', 'Blocks', "Mothra's Petplay settings", 'View']);
check('core: which section holds each setting',
  [sectionOfRow('Owner initiative: an urge every'), sectionOfRow("Don't repeat past"), sectionOfRow('Maximum rules'), sectionOfRow("Show the mod's story boxes")],
  ['The owner', 'Blocks', 'Blocks', "Mothra's Petplay settings"]);
check('core: no - or + buttons', stepButtons(), []);
// 0.20.1: one dungeon toggle, and it blocks every event there
check('core: one toggle about dungeons, named for what it blocks',
  [!!switchOf('Block all events in dungeons'), !!switchOf('Restricting events stay out of dungeons'), !!switchOf('Quiet in dungeons')], [true, false, false]);
switchOf('Block all events in dungeons').fire('click');
check('core: the dungeon toggle goes to the mod under the block rule key', lastSent('set'), { cmd: 'set', key: 'MPN_Rule|dungeon', value: 0 });
// 0.20.2: the one-event-per-group toggle stands with what the owner sees
check('core: the one-event-per-group toggle stands in the owner block, switched on by default',
  [switchOf('Show owner at least 1 event from each group if able') !== null,
   switchOf('Show owner at least 1 event from each group if able').textContent,
   heads().indexOf('The owner') < heads().indexOf('Active rules')],
  [true, 'On', true]);
switchOf('Show owner at least 1 event from each group if able').fire('click');
check('core: the toggle goes to the mod under its own key', lastSent('set'), { cmd: 'set', key: 'MPN_OnePerGroup', value: 0 });
check('the page styles the field and the unit', [html.indexOf('input.num {') >= 0, html.indexOf('.unit {') >= 0], [true, true]);
check('the field asks the host\'s on-screen keyboard for the pad of digits, and "Done" for its Enter key',
  [numField('Global cooldown').attrs.inputmode, numField('Global cooldown').attrs.enterkeyhint,
    numField('The owner sees at most').attrs.inputmode, numField('Owner initiative: an urge every').attrs.inputmode],
  ['numeric', 'done', 'numeric', 'numeric']);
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
typeInto('The owner sees at most', '0');
check('a range that starts at 1: "0" reads 1', [numField('The owner sees at most').value, lastSent('set')], ['1', { cmd: 'set', key: 'MPN_OfferCount', value: 1 }]);
typeInto("Don't repeat past", '3');
check('the repeat window is typed too', lastSent('set'), { cmd: 'set', key: 'MPN_NoRepeat', value: 3 });
typeInto('Owner initiative: an urge every', '8');
check('and the initiative', [lastSent('set'), numField('Owner initiative: an urge every').value], [{ cmd: 'set', key: 'MPN_Initiative', value: 8 }, '8']);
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
byId['tab-core'].fire('click');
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
byId['tab-core'].fire('click');
check('core: the limit of rules is a number field, with "on the pet at once" to its right',
  [!!numField('Maximum rules'), numField('Maximum rules').value, unitOf('Maximum rules')], [true, '3', 'on the pet at once']);
check('core: the block "Active rules" stands between the owner\'s settings and the blocks',
  heads(), ['The owner', 'Active rules', 'Blocks', "Mothra's Petplay settings", 'View']);
check('core: the rules on the pet, each with the status as the mod words it (the page adds nothing)',
  [texts(byId.main, 'on-n'), texts(byId.main, 'on-s')],
  [['Gag', 'Ask', 'Bondage'], ['Active - 5 h left, 2 to drink', "Over - waiting for your owner's word", 'Broken - report to your owner']]);
typeInto('Maximum rules', '4');
check('core: the typed limit went to the mod', lastSent('set'), { cmd: 'set', key: 'MPN_MaxRules', value: 4 });
check('core: the field shows what was typed, without waiting for the mod', numField('Maximum rules').value, '4');
push(30, lim, 1, 0, 4, ONPET);
check('core: the lists are marked to catch up when the page is drawn again', texts(byId.main, 'stale'), [STALE]);
typeInto('Maximum rules', '12');
check('core: the limit stays inside 0-10', [numField('Maximum rules').value, lastSent('set').value], ['10', 10]);
push(31, lim, 1, 0, 10, ONPET);
check('core: a newer build brings the mod\'s limit, and the note is gone', [numField('Maximum rules').value, texts(byId.main, 'stale').length], ['10', 0]);
byId['tab-mp'].fire('click');
check('tab: a rule on the pet says so with the time left, in the colour of a block that clears by itself; a rule held by the limit names it',
  [texts(byId.main, 'ev-n').slice(0, 2), texts(byId.main, 'ev-s').slice(0, 2), tile('Gag').className],
  [['Ask', 'Gag'], ['The limit of rules is reached (3 of 3)', 'Active - 5 h left, 2 to drink'], 'ev r']);
tile('Gag').fire('click');
check('card of a rule on the pet: the chip carries its status',
  findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).textContent, 'Active - 5 h left, 2 to drink');
check('card: the status line of the card says the same', texts(byId.main, 'kv').filter(function (t) { return t.indexOf('Status') === 0; })[0], 'StatusActive - 5 h left, 2 to drink');
push(32, upper(ROWS), 1, 0, 3, []);
byId['tab-core'].fire('click');
check('core: no rules on the pet - the block says so', texts(byId.main, 'faint'), ['(none right now)']);
push(33, upper(ROWS), 0, 0, 3, ONPET);
check('AI off: the rules on the pet are not shown (only the AI keeps that list current); the limit field stays',
  [heads().indexOf('Active rules') >= 0, !!numField('Maximum rules')], [false, true]);
push(34, upper(ROWS), 1, 0, 0, []);
check('core: the limit 0 is a number like any other', numField('Maximum rules').value, '0');

console.log('\nRESULT: ' + (fails === 0 ? 'all passed' : fails + ' FAILED'));
process.exit(fails === 0 ? 0 : 1);
