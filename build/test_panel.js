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
El.prototype.fire = function (n) { (this.listeners[n] || []).forEach(function (f) { f({ preventDefault: function () {} }); }); };

var byId = {};
['panel', 'legend', 'main', 'tab-core', 'tab-mp', 'tab-own', 'close', 'fontMinus', 'fontPlus'].forEach(function (id) {
  var e = new El('div');
  e.id = id;
  byId[id] = e;
});

var sent = [];
var logs = [];
var docKeys = {};
var sandbox = {
  document: {
    createElement: function (t) { return new El(t); },
    getElementById: function (id) { return byId[id]; },
    addEventListener: function (n, f) { (docKeys[n] = docKeys[n] || []).push(f); },
    documentElement: { style: {} },
    activeElement: null
  },
  console: { warn: function (m) { logs.push(String(m)); } },
  JSON: JSON, Date: Date, String: String, parseInt: parseInt, Math: Math,
  setInterval: function () {},
  getComputedStyle: function () { return { fontSize: '17px' }; },
  mpnCmd: function (j) { sent.push(JSON.parse(j)); },
  addEventListener: function () {}
};
sandbox.window = sandbox;

new Function('window', 'document', 'console', 'JSON', 'Date', 'String', 'parseInt', 'Math', 'setInterval', 'getComputedStyle', script)(
  sandbox, sandbox.document, sandbox.console, JSON, Date, String, parseInt, Math, sandbox.setInterval, sandbox.getComputedStyle);

function pressKey(key, keyCode) {
  (docKeys.keydown || []).forEach(function (f) { f({ key: key, keyCode: keyCode, preventDefault: function () {} }); });
}

new Function('window', 'document', 'console', 'JSON', 'Date', 'String', 'parseInt', 'Math', 'setInterval', 'getComputedStyle', script)(
  sandbox, sandbox.document, sandbox.console, JSON, Date, String, parseInt, Math, sandbox.setInterval, sandbox.getComputedStyle);

// One push of data, as MPN_UI.PushOnce sends it.
function push(gen, rows, ai) {
  sandbox.mpnBegin();
  sandbox.mpnCore([(ai === 0 ? '0' : '1'), 'Lydia', '1', 'a town, a home or an ordinary interior', '5', '0', '1', '1', '4', '1', '0', '0', String(gen)].join(SEP));
  sandbox.mpnSeen(['3', '3', ['Gag - a', 'Ask - b', 'Bondage - c'].join(SEP2), '', '2', '2', ['Walkies - a', 'A night on display - b'].join(SEP2),
    '1', '1', ['Delivery - a'], '', '', 'the Gag deal (1 h ago)', 'none'].join(SEP));
  var batch = rows.map(function (r) { return [r.k, r.n, r.s, r.c, r.cl, r.r, r.t, r.d, r.w, r.off].join(SEP); });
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
  { k: 'd', n: 'Gag', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'Gag - keep quiet', d: 'Gag - keep quiet', w: 'Anywhere', off: '0' },
  { k: 'd', n: 'Ask', s: 'hidden', c: '', cl: 'y', r: 'not available', t: 'Ask - something', d: 'Ask - something', w: 'Anywhere', off: '0' },
  { k: 'e', n: 'Walkies', s: 'blocked', c: 'sense', cl: 'r', r: 'needs a town or a home', t: "The 'Walkies' scene does not begin here", d: 'Walkies - a walk', w: 'A town or a home', off: '0' },
  { k: 'o', n: 'A night on display', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'A night on display - x', d: 'A night on display - x', w: 'Anywhere', off: '0' },
  { k: 'r', n: 'Delivery', s: 'scope', c: '', cl: 'g', r: 'not available', t: 'Delivery - carry', d: 'Delivery - carry', w: 'A town or a home', off: '0' },
  { k: 'c', n: 'Court visit', s: 'blocked', c: 'place', cl: 'r', r: 'it does not begin here', t: 'there is no court here', d: '', w: 'A town or a home', off: '0' }
];
function copy(rows) {
  return rows.map(function (r) {
    var u = {};
    Object.keys(r).forEach(function (k) { u[k] = r[k]; });
    return u;
  });
}
// Papyrus keeps strings without regard to case: the game may hand the page "D" and "G" for "d" and "g".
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
function buttonByText(t) { return findIn(function (x) { return x.tagName === 'BUTTON' && x.textContent === t; }); }
function switchOf(label) {
  var row = findIn(function (x) { return x.className === 'row' && x.children[0].className === 'lab' && x.children[0].textContent === label; });
  return row ? row.children[1] : null;
}
var LISTS = "In the owner's lists";
var DRAWN = 'Not drawn this time';
var STALE = 'The lists catch up when you close the panel.';

console.log('0. no data yet: the frame only, and nothing next to the panel');
var body = html.split('<body>')[1].split('<' + 'script>')[0];
check('the page body holds ONE element (the panel) - a second visible one would push it off centre',
  [body.slice(0, body.indexOf('<div id="panel">')).trim(), body.slice(body.lastIndexOf('</div>') + 6).trim()], ['', '']);
check('no waiting screen left in the page', [html.indexOf('boot') >= 0, html.indexOf('Waiting for the mod') >= 0], [false, false]);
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
check('the other case is noted in the host log once', logs.filter(function (l) { return l.indexOf('a kind arrived as "D"') >= 0; }).length, 1);
byId['tab-core'].fire('click');
var viewRow = findIn(function (x) { return x.className === 'btnrow' && x.textContent.indexOf('Redraw the sample') >= 0; });
check('core: "Ask the mod again" sits in the View row, after the other three', viewRow.children.map(function (c) { return c.textContent; }),
  ['What the owner sees', 'Redraw the sample', 'Re-enable all failed scenes', 'Ask the mod again']);
byId['tab-mp'].fire('click');
check('Mothra tab: by groups, in each group by state then name', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Walkies', 'Delivery', 'Court visit']);
check('statuses in the same order', texts(byId.main, 'ev-s'), [LISTS, DRAWN, 'Needs a town or a home', LISTS, 'It does not begin here']);
check('colour classes', texts(byId.main, 'ev').map(function () { return 0; }).length, 5);
check('group headers', [byId.main.textContent.indexOf('Deals') >= 0, byId.main.textContent.indexOf('Scenes') >= 0, byId.main.textContent.indexOf('Errands') >= 0, byId.main.textContent.indexOf('Court') >= 0], [true, true, true, true]);
check('no "Nothing here"', byId.main.textContent.indexOf('Nothing here right now.') < 0, true);
byId['tab-own'].fire('click');
check('Own events tab', texts(byId.main, 'ev-n'), ['A night on display']);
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
check('sent: off (kind in lower case, the name untouched)', lastSent('off'), { cmd: 'off', kind: 'd', name: 'Gag', on: false });
check('card: the switch reads Off', switchOf('Enabled').textContent, 'Off');
check('card: chip text and colour', [findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).textContent,
  findIn(function (x) { return x.className.split(' ').indexOf('chip') >= 0; }).className], ['Switched off by you', 'chip x']);
check('stale note', texts(byId.main, 'stale'), [STALE]);
buttonByText('Back').fire('click');
check('tab: the tile is dimmed', tile('Gag').className, 'ev x');
check('tab: switched-off tile sorts last in its group', texts(byId.main, 'ev-n').slice(0, 2), ['Ask', 'Gag']);
check('tab: the tile says so', texts(byId.main, 'ev-s')[1], 'Switched off by you');
check('the names were never touched', texts(byId.main, 'ev-n'), ['Ask', 'Gag', 'Walkies', 'Delivery', 'Court visit']);

console.log('3. the same build again - the switch stays; a newer build - the mod\'s state');
push(1, upper(ROWS));
byId['tab-mp'].fire('click');
check('same build: still switched off', texts(byId.main, 'ev-s')[1], 'Switched off by you');
check('same build: stale note stays', texts(byId.main, 'stale').length, 1);
push(2, upper(ROWS));
byId['tab-mp'].fire('click');
check('new build: the mod\'s state', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Walkies', 'Delivery', 'Court visit']);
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
check('seen: lately', byId.main.textContent.indexOf('the Gag deal (1 h ago)') >= 0, true);
push(5, []);
byId['tab-mp'].fire('click');
check('no events: the note', byId.main.textContent.indexOf('Nothing here right now.') >= 0, true);
check('no events: the page log says so', [endLog().indexOf('rows 0 of 0') >= 0, endLog().indexOf('kinds {}') >= 0], [true, true]);
push(6, upper(ROWS), 0);
check('AI off: the tabs say so', byId.main.textContent.indexOf('AI mode is off') >= 0, true);
check('the page log names the kinds as they arrived (lower-cased)', endLog().indexOf('kinds {"d":2,"e":1,"o":1,"r":1,"c":1}') >= 0, true);
sandbox.mpnBegin();
sandbox.mpnRows(['d', 'Gag', 'scope'].join(SEP));
sandbox.mpnEnd('1');
check('a short record is dropped and logged', [lastSent('state').bad, logs[logs.length - 2].indexOf('3 fields instead of 10') >= 0], [1, true]);

console.log('6. the mod opens the panel again: start on the tabs, not on a card left open');
push(7, upper(ROWS));
byId['tab-mp'].fire('click');
tile('Gag').fire('click');
check('a card is open', !!findIn(function (x) { return x.className === 'card'; }), true);
sandbox.mpnOpen();
check('mpnOpen: back on the tab, every event there', texts(byId.main, 'ev-n'), ['Gag', 'Ask', 'Walkies', 'Delivery', 'Court visit']);
pressKey('Escape', 27);
check('on a tab: Escape asks the mod to close', lastSent('close'), { cmd: 'close' });

console.log('\nRESULT: ' + (fails === 0 ? 'all passed' : fails + ' FAILED'));
process.exit(fails === 0 ? 0 : 1);
