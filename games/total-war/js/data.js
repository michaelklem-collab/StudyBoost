// Static game data. All statistics are invented for balance; leaders are fictional.
globalThis.TW = globalThis.TW || {};

TW.SIDES = {
  ua: { name: 'Ukraine', adj: 'Ukrainian', flag: '🇺🇦', leader: 'President Danylo Horbach', staff: 'Gen. Oksana Marchuk', color: '#1d5fbf',
    pitch: 'Smaller, but defending its own ground. Depends on partners for money and modern weapons.',
    pros: ['High public resolve', 'Foreign aid and modern equipment', 'Fast drone innovation'], cons: ['Small economy', 'Limited manpower', 'Power grid under attack'] },
  ru: { name: 'Russia', adj: 'Russian', flag: '🇷🇺', leader: 'President Viktor Sorokin', staff: 'Gen. Arkady Belov', color: '#c5301f',
    pitch: 'Ten times the economy and deep stockpiles, but isolated, and an attacker pays more for every kilometre.',
    pros: ['Large economy and arms industry', 'Deep equipment reserves', 'Energy export income'], cons: ['Sanctions', 'Falling international standing', 'Fragile public consent'] },
};

// pop: millions, ind: share of industry, farm: share of farmland, ter: defender's terrain bonus, home: side it belongs to under international law
TW.REGIONS = Object.fromEntries([
  ['kyiv', 'Kyiv', 4.7, 14, 4, 1.25], ['chernihiv', 'Chernihiv', 1, 2, 6, 1.1], ['sumy', 'Sumy', 1, 2, 5, 1.05], ['kharkiv', 'Kharkiv', 2.6, 8, 7, 1.05],
  ['luhansk', 'Luhansk', 2.1, 5, 4, 1.05], ['donetsk', 'Donetsk', 4.1, 12, 4, 1.25], ['zaporizhzhia', 'Zaporizhzhia', 1.7, 8, 7, 1], ['kherson', 'Kherson', 1, 2, 6, .95],
  ['crimea', 'Crimea', 2.4, 4, 2, 1.3], ['mykolaiv', 'Mykolaiv', 1.1, 4, 6, .95], ['odesa', 'Odesa', 2.4, 6, 7, 1.05], ['dnipro', 'Dnipropetrovsk', 3.1, 14, 6, 1.05],
  ['poltava', 'Poltava', 1.4, 5, 7, 1], ['cherkasy', 'Cherkasy', 1.2, 3, 5, 1], ['kirovohrad', 'Kirovohrad', .9, 2, 6, 1], ['vinnytsia', 'Vinnytsia', 1.5, 3, 6, 1.05],
  ['zhytomyr', 'Zhytomyr', 1.2, 2, 4, 1.2], ['khmelnytskyi', 'Khmelnytskyi', 1.2, 2, 4, 1.05], ['rivne', 'Rivne', 1.1, 2, 2, 1.25], ['volyn', 'Volyn', 1, 1, 2, 1.25],
  ['lviv', 'Lviv', 2.5, 5, 2, 1.1], ['ternopil', 'Ternopil', 1, 1, 3, 1.05], ['ivano', 'Ivano-Frankivsk', 1.3, 2, 1, 1.3], ['chernivtsi', 'Chernivtsi', .9, 1, 1, 1.2], ['zakarpattia', 'Zakarpattia', 1.2, 1, 1, 1.4],
  ['bryansk', 'Bryansk', 1.1, 1.2, 1, 1.15, 'ru'], ['kursk', 'Kursk', 1.1, 1.4, 1.5, 1.05, 'ru'], ['belgorod', 'Belgorod', 1.5, 1.8, 1.5, 1.05, 'ru'],
  ['voronezh', 'Voronezh', 2.3, 2.2, 2, 1.1, 'ru'], ['rostov', 'Rostov', 4.1, 3.4, 3, 1.1, 'ru'], ['krasnodar', 'Krasnodar', 5.8, 3.6, 4, 1.15, 'ru'],
].map(([id, name, pop, ind, farm, ter, home]) => [id, { id, name, pop, ind, farm, ter, home: home || 'ua' }]));

TW.EQ = {
  tanks: { n: 'Tanks', u: '', cost: 3.6, maint: .012 }, afv: { n: 'Armoured vehicles', u: '', cost: 1.4, maint: .004 },
  arty: { n: 'Artillery', u: '', cost: 2.6, maint: .008 }, ad: { n: 'Air defence', u: 'launchers', cost: 11, maint: .05 },
  air: { n: 'Combat aircraft', u: '', cost: 34, maint: .28 }, drones: { n: 'Drones', u: 'thousand', cost: 1.1, maint: .01 },
  missiles: { n: 'Long-range strike', u: 'rounds', cost: 1.1, maint: .002 }, shells: { n: 'Shells', u: 'thousand', cost: 2.3, maint: 0 },
  naval: { n: 'Naval forces', u: 'craft', cost: 9, maint: .1 },
};

// Contracts: id, category, name, quantity, $M, weeks, quality, partner needed (opinion minimum) or null, note
const buy = (id, c, n, q, cost, wk, ql, need, d) => ({ id, c, n, q, cost, wk, ql, need, d });
TW.CONTRACTS = {
  ua: [
    { ...buy('ut1', 'tanks', 'T-64 refurbishment', 40, 55, 5, .85, null, 'Hulls from storage, rebuilt at home.'), lim: 16 },
    buy('ut2', 'tanks', 'Leopard 2 batch', 20, 175, 14, 1.45, ['de', 60], 'Better protected, slower to arrive.'),
    { ...buy('ua1', 'afv', 'BMP repair programme', 90, 50, 4, .8, null, 'Cheap numbers for mechanised brigades.'), lim: 14 },
    buy('ua2', 'afv', 'CV90-class fighting vehicles', 40, 190, 16, 1.5, ['eu', 60], 'Built with a European partner.'),
    buy('ug1', 'arty', 'Bohdana wheeled guns', 24, 72, 9, 1.15, null, 'Home-built 155 mm guns.'),
    buy('ug2', 'arty', 'Tracked 155 mm howitzers', 18, 90, 12, 1.35, ['us', 58], 'Accurate and well protected.'),
    buy('ud1', 'ad', 'Mobile short-range batteries', 14, 95, 7, .9, null, 'Good against drones, weak against missiles.'),
    buy('ud2', 'ad', 'Long-range air defence battery', 8, 420, 18, 1.9, ['us', 68], 'The best shield available, in short supply.'),
    buy('uf1', 'air', 'MiG-29 transfer', 8, 95, 6, .85, ['pl', 60], 'Retired allied aircraft.'),
    buy('uf2', 'air', 'F-16 wing', 10, 430, 26, 1.4, ['us', 66], 'Needs long pilot training.'),
    buy('uw1', 'drones', 'FPV workshop orders', 60, 42, 3, 1, null, 'Hundreds of small makers. Quick and cheap.'),
    buy('uw2', 'drones', 'Heavy bomber drones', 25, 48, 6, 1.4, null, 'Reusable night bombers.'),
    buy('um1', 'missiles', 'Long-range strike drones', 160, 75, 6, .8, null, 'Slow, many get shot down.'),
    buy('um2', 'missiles', 'Cruise missiles', 45, 130, 12, 1.6, ['uk', 64], 'Hard to stop. Partners worry about their use.'),
    buy('us1', 'shells', 'Global shell purchase', 60, 190, 5, 1, ['eu', 50], 'Bought from third countries at a mark-up.'),
    buy('un1', 'naval', 'Sea drone flotilla', 14, 70, 8, 1.4, null, 'Threatens a much larger fleet.'),
  ],
  ru: [
    { ...buy('rt1', 'tanks', 'T-72/T-80 from storage', 90, 125, 5, .85, null, 'Stocks are large but not endless.'), lim: 22 },
    buy('rt2', 'tanks', 'T-90M production run', 30, 165, 12, 1.4, null, 'Needs imported electronics.'),
    { ...buy('ra1', 'afv', 'BMP/BTR from storage', 180, 110, 4, .75, null, 'Old vehicles, quick to field.'), lim: 20 },
    buy('ra2', 'afv', 'BMP-3 production run', 70, 185, 11, 1.2, null, 'The modern standard.'),
    { ...buy('rg1', 'arty', 'Towed guns from storage', 100, 75, 4, .75, null, 'Worn barrels, plenty of them.'), lim: 18 },
    buy('rg2', 'arty', 'Self-propelled guns', 40, 135, 11, 1.2, null, 'Survives counter-fire better.'),
    buy('rd1', 'ad', 'Pantsir batteries', 18, 190, 9, 1, null, 'Close protection for bases and refineries.'),
    buy('rd2', 'ad', 'S-400 battalion', 10, 380, 18, 1.7, null, 'Long reach, slow to replace.'),
    buy('rf1', 'air', 'Su-34 batch', 10, 390, 20, 1.3, null, 'Carries glide bombs to the front.'),
    buy('rf2', 'air', 'Attack helicopters', 14, 240, 14, 1.1, null, 'Strong against armour, exposed to missiles.'),
    buy('rw1', 'drones', 'FPV mass order', 60, 55, 5, .9, null, 'State-run lines, slower to adapt.'),
    buy('rw2', 'drones', 'Imported components deal', 60, 40, 4, 1.05, ['cn', 58], 'Commercial parts through intermediaries.'),
    buy('rm1', 'missiles', 'Licensed one-way drones', 260, 105, 5, .7, ['ir', 60], 'Cheap saturation weapons.'),
    buy('rm2', 'missiles', 'Cruise and ballistic missiles', 70, 190, 10, 1.5, null, 'Expensive and precise.'),
    buy('rs1', 'shells', 'Foreign shell shipment', 220, 330, 5, .85, ['kp', 60], 'Large volume, uneven quality.'),
    buy('rn1', 'naval', 'Corvette refit', 6, 140, 16, 1.2, null, 'Keeps pressure on the shipping lanes.'),
  ],
};

// Formations: men (thousand), equipment needed, attack and defence value, raising cost $M
TW.BRIG = {
  inf: { n: 'Infantry', d: 'Holds ground. The backbone of any defence.', men: 4, need: { afv: 30, arty: 12, drones: .3 }, att: .8, def: 1.15, cost: 35 },
  mech: { n: 'Mechanised', d: 'Armour for offensives. Heavy on tanks and fuel.', men: 4.5, need: { tanks: 50, afv: 130, arty: 18, drones: .3 }, att: 1.9, def: 1.35, cost: 110 },
  arty: { n: 'Artillery', d: 'Firepower for attack and defence. Burns shells.', men: 2, need: { arty: 50, drones: .3 }, att: 1.25, def: 1.15, cost: 70 },
  drone: { n: 'Drone', d: 'Finds and strikes targets. Strong in defence.', men: 1.5, need: { drones: 4 }, att: 1, def: 1.45, cost: 40 },
  terr: { n: 'Territorial', d: 'Light local units. Cheap, only for defence.', men: 3, need: { afv: 5, arty: 3, drones: .1 }, att: .2, def: .65, cost: 12 },
};

TW.MOB = [
  { n: 'Volunteers and contracts', ua: 3.5, ru: 6.5, sup: 0, gdp: 0 }, { n: 'Partial call-up', ua: 8, ru: 11, sup: -4, gdp: -1.5 },
  { n: 'Broad mobilisation', ua: 13, ru: 19, sup: -11, gdp: -4.5 }, { n: 'Total mobilisation', ua: 19, ru: 30, sup: -22, gdp: -10 },
];
TW.TRAIN = [{ n: 'Rushed (4 weeks)', w: 4, q: .72 }, { n: 'Standard (8 weeks)', w: 8, q: 1 }, { n: 'Thorough (14 weeks)', w: 14, q: 1.25 }];
TW.POSTURE = [
  { n: 'Fall back', d: 'Trade ground for lives.', att: 0, def: .55, own: .45, use: .5 }, { n: 'Dig in', d: 'Build positions and hold.', att: 0, def: 1.15, own: .85, use: .8 },
  { n: 'Active defence', d: 'Hold, with local counterattacks.', att: .45, def: 1.02, own: 1, use: 1 }, { n: 'Limited attack', d: 'Steady pressure to gain ground.', att: .85, def: .9, own: 1.15, use: 1.35 },
  { n: 'Major offensive', d: 'Commit everything. Costly, and weak if countered.', att: 1.25, def: .75, own: 1.5, use: 1.9 },
];
TW.PRI = ['Minimal', 'Low', 'Normal', 'High', 'Main effort'];
TW.PRIW = [.25, 1, 2.2, 4, 6.5];
TW.TARGETS = {
  none: { n: 'No strategic strikes', d: 'Save the stockpile.' }, logistics: { n: 'Railways and depots', d: 'Weakens enemy supply near the front.' },
  industry: { n: 'Arms industry', d: 'Slows enemy production.' }, energy: { n: 'Fuel and power', d: 'Hurts the enemy economy. Civilians suffer, and so does your standing.' },
  airbases: { n: 'Air bases and air defence', d: 'Wears down enemy aircraft and launchers.' }, ports: { n: 'Ports and fleet', d: 'Shifts control of the Black Sea.' },
};

// Research: branch, tier, name, cost in points, modifiers
const tech = (id, b, t, n, cost, m, d) => ({ id, b, t, n, cost, m, d });
TW.BRANCH = { land: 'Land forces', drone: 'Drones and electronic warfare', air: 'Air and missile', ind: 'Industry', org: 'Command and people' };
TW.TECH = [
  tech('l1', 'land', 1, 'Reactive armour kits', 60, { armor: .12 }, 'Tanks and vehicles survive longer.'),
  tech('l2', 'land', 2, 'Counter-battery radar network', 110, { arty: .15 }, 'Artillery finds enemy guns faster.'),
  tech('l3', 'land', 3, 'Prefabricated defences', 160, { fort: .4 }, 'Positions are built 40% faster.'),
  tech('l4', 'land', 4, 'Guided shells', 260, { arty: .18, shells: -.2 }, 'More effect for fewer rounds.'),
  tech('d1', 'drone', 1, 'FPV strike units', 60, { drone: .2 }, 'Cheap precision at the front.'),
  tech('d2', 'drone', 2, 'Jamming network', 110, { jam: .2 }, 'Weakens enemy drones by a fifth.'),
  tech('d3', 'drone', 3, 'Fibre-optic control', 170, { drone: .2 }, 'Drones that cannot be jammed.'),
  tech('d4', 'drone', 4, 'Autonomous guidance', 280, { drone: .3, strike: .1 }, 'Drones finish the attack alone.'),
  tech('a1', 'air', 1, 'Layered air defence', 70, { ad: .14 }, 'Intercepts more incoming strikes.'),
  tech('a2', 'air', 2, 'Glide bomb kits', 120, { air: .2 }, 'Aircraft strike from outside air defence range.'),
  tech('a3', 'air', 3, 'Extended-range strike', 190, { strike: .25 }, 'Long-range attacks do more damage.'),
  tech('a4', 'air', 4, 'Interceptor drones', 250, { ad: .22 }, 'Stops cheap drones without costly missiles.'),
  tech('i1', 'ind', 1, 'Dispersed workshops', 60, { hard: .25 }, 'Industry loses less to strikes.'),
  tech('i2', 'ind', 2, 'Shell line automation', 110, { prod: .1, shellp: .35 }, 'Many more shells from the same money.'),
  tech('i3', 'ind', 3, 'Resilient power grid', 170, { grid: .35 }, 'The grid takes less damage and recovers faster.'),
  tech('i4', 'ind', 4, 'Wartime mass production', 280, { prod: .25 }, 'A quarter more output on every line.'),
  tech('o1', 'org', 1, 'Battlefield medicine', 60, { med: .18 }, 'Fewer deaths, more wounded return.'),
  tech('o2', 'org', 2, 'Digital command network', 120, { cmd: .08, intel: .25 }, 'Units coordinate better, and intelligence is sharper.'),
  tech('o3', 'org', 3, 'Rail and truck reform', 160, { log: .12 }, 'Supply reaches the front reliably.'),
  tech('o4', 'org', 4, 'Professional sergeants', 240, { train: .15, cmd: .06 }, 'Better training and small-unit leadership.'),
];

TW.PROJECTS = {
  grid: { n: 'Repair the power grid', cost: 160, wk: 4, d: '+14 energy' }, factory: { n: 'Expand arms industry', cost: { ua: 260, ru: 900 }, wk: 16, d: '+12% arms output' },
  refinery: { n: 'Fuel storage and refining', cost: 190, wk: 8, d: '+1.2 fuel a week' }, rail: { n: 'Railway programme', cost: 220, wk: 10, d: '+5 logistics' },
  grain: { n: 'Grain and food reserves', cost: 110, wk: 6, d: '+14 food' }, civil: { n: 'Civilian investment plan', cost: { ua: 450, ru: 4500 }, wk: 26, d: '+3% peacetime GDP' },
  social: { n: 'Support for families and veterans', cost: { ua: 180, ru: 700 }, wk: 3, d: '+4 public support, −3 war weariness' },
};

// Countries: w = wealth and arms weight, ua/ru = starting opinion, tags
TW.COUNTRIES = Object.fromEntries([
  ['us', 'United States', '🇺🇸', 100, 72, 12, 'west'], ['eu', 'European Union', '🇪🇺', 80, 74, 14, 'west'], ['uk', 'United Kingdom', '🇬🇧', 38, 80, 8, 'west'],
  ['de', 'Germany', '🇩🇪', 42, 66, 22, 'west'], ['pl', 'Poland', '🇵🇱', 24, 80, 5, 'west'], ['fr', 'France', '🇫🇷', 34, 66, 22, 'west'],
  ['tr', 'Türkiye', '🇹🇷', 18, 54, 50, 'mid'], ['in', 'India', '🇮🇳', 26, 42, 62, 'mid'], ['sa', 'Saudi Arabia', '🇸🇦', 22, 46, 54, 'mid'],
  ['cn', 'China', '🇨🇳', 90, 32, 66, 'east'], ['by', 'Belarus', '🇧🇾', 5, 12, 86, 'east'], ['ir', 'Iran', '🇮🇷', 12, 16, 66, 'east'], ['kp', 'North Korea', '🇰🇵', 10, 5, 70, 'east'],
].map(([id, n, f, w, ua, ru, t]) => [id, { id, n, f, w, ua, ru, t }]));

TW.DIPLO = {
  relations: { n: 'Send envoys', pc: 7, d: 'Raises their opinion of you.' }, arms: { n: 'Request weapons', pc: 12, d: 'An arms package, if they agree.' },
  money: { n: 'Request funding', pc: 10, d: 'Weekly payments for half a year.' }, trade: { n: 'Trade agreement', pc: 14, d: 'Lasting boost to your GDP.' },
  sanction: { n: 'Coordinate sanctions', pc: 14, d: 'They restrict trade with your enemy.' }, evade: { n: 'Sanctions workaround', pc: 12, d: 'Lowers pressure from sanctions.' },
  pact: { n: 'Security agreement', pc: 32, d: 'Lasting commitment. Raises escalation.' }, embargo: { n: 'Impose sanctions on them', pc: 6, d: 'Hurts both economies and the relationship.' },
  mediate: { n: 'Ask to mediate', pc: 9, d: 'Builds trust for peace talks.' },
};

TW.STARTS = {
  y22: { n: 'February 2022', d: 'The invasion begins. Thin lines, fast movement, open roads.', date: '2022-02-24' },
  n22: { n: 'November 2022', d: 'The front has hardened after a year of sharp reversals.', date: '2022-11-14' },
  j24: { n: 'January 2024', d: 'A war of attrition. Drones, shells and patience decide.', date: '2024-01-08' },
};
TW.MODES = {
  hist: { n: 'Historical scenario', d: 'Forces and pressures close to the real situation. Major events arrive near their real dates.' },
  alt: { n: 'Alternate history', d: 'Change one thing before the first week and see where it leads.' },
  random: { n: 'Randomised world', d: 'Shuffled economies, alliances and forces, with twice as many surprises.' },
  sandbox: { n: 'Sandbox', d: 'Set the starting conditions yourself. No time limit.' },
};
TW.ALTS = {
  armed: { n: 'Armed in time', d: 'Partners equipped Ukraine two years early, with modern air defence and trained reserves.', fx: { ua: { eq: { ad: 80, tanks: 300, drones: 60, shells: 500 }, morale: 8, xp: .15 }, op: 6 } },
  belarus: { n: 'The northern front', d: 'Belarus opens its territory fully. The road to Kyiv stays open.', fx: { by: 1, ru: { eq: { tanks: 500, afv: 900 }, active: 60, brig: { mech: 8, inf: 6 } }, esc: 10 } },
  isolation: { n: 'A distracted West', d: 'Elections and crises pull partners away. Aid is thin from the start.', fx: { west: -20, ua: { sanc: 0 }, ru: { sanc: -18 } } },
  collapse: { n: 'Oil crash', d: 'Energy prices halve. Russia fights with an emptying treasury.', fx: { oil: .55, ru: { tre: -60000, support: -8, stability: -10 } } },
  stockpile: { n: 'Full arsenals', d: 'Russia spent a decade preparing: more shells, missiles and sanctions-proof industry.', fx: { ru: { eq: { shells: 1800, missiles: 900, ad: 90 }, sanc: -15, ind: 1.3 } } },
  summit: { n: 'The summit that nearly worked', d: 'Talks came close. Trust remains, and both publics want an end.', fx: { trust: 45, ua: { exh: 15 }, ru: { exh: 15 }, esc: -10 } },
};
TW.DIFF = { easy: { n: 'Staff college', d: 'Forgiving. The enemy makes mistakes.', me: 1.1, ai: .94, noise: .45 }, normal: { n: 'Field command', d: 'An even fight.', me: 1, ai: 1, noise: .22 }, hard: { n: 'Total war', d: 'A sharp, better-supplied enemy.', me: .97, ai: 1.08, noise: .08 } };
