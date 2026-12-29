//  sepolia-reserve.mjs -- the whole reserve and auction plan on Sepolia, end to end: the split mint, a
//  withdrawal the ledger signs by itself, a re-deposit and a top-up into W1, one Vickrey lot from sealed
//  bid to refund, the lot released from the reserve into W1 and credited by the ledger, then the pause.
//
//    node tools/sepolia-reserve.mjs rehearse   every step on live Sepolia state with eth_simulateV1, days
//                                              skipped, and then the 100-year end.  Sends nothing.
//    node tools/sepolia-reserve.mjs live       the same steps as real transactions, as far as today's date
//                                              allows.  A lot takes two real days (bid, reveal, settle):
//                                              run it again when it says to and it carries on.
//
//  Sepolia only.  Keys are TEST keys in FHLO_KEYS (default /path/to/fhloston-keys), outside every repo, and none
//  is ever printed.  The live run keeps its state in FHLO_RUN/reserve-run.json, written as each
//  transaction is sent.  Its salts are there too: without them a bid cannot be revealed.
//  A live run publishes the contracts' source on Sourcify (asked for in the plan, 24 December 2026).
//  The ledger is app/fhlo-escrow itself, off-ship (tools/ledger-eval.py), given the bytes both nodes
//  replied to the ledger's own requests.  Its clock is ours; the chain's is not.
import fs from 'fs';
import path from 'path';
import { ethers, REPO, MODS, ONE, SUPPLY, ok, eq, finish, compile } from './mint-lib.mjs';
import { ledger, ad, ac, pk, wk, nt, ud, hx, fields } from './ledger-lib.mjs';

const MODE = process.argv[2];
if (!['rehearse', 'live'].includes(MODE)) { console.log('usage: sepolia-reserve.mjs rehearse|live'); process.exit(2); }
const LIVE = MODE === 'live', CHAIN = 11155111, DAY = 86400;
const RPC = ['https://ethereum-sepolia-rpc.publicnode.com', 'https://sepolia.drpc.org'];
const KEYS = process.env.FHLO_KEYS || '/path/to/fhloston-keys', RUN = `${process.env.FHLO_RUN || '/path/to/fhloston-tools/sepolia'}/reserve-run.json`;
const LOT = 6162n * ONE, RESERVE = 1_953_170_298n * ONE, POOL = SUPPLY - RESERVE, USD = 1_000_000n;
const say = (s) => console.log(s), sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const key = (n) => new ethers.Wallet(fs.readFileSync(`${KEYS}/${n}.key`, 'utf8').trim());
function keyOrNew(n) {                                 // a live run makes the ones it lacks; a rehearsal borrows an address
  if (fs.existsSync(`${KEYS}/${n}.key`)) return key(n);
  const w = ethers.Wallet.createRandom();
  if (LIVE) fs.writeFileSync(`${KEYS}/${n}.key`, w.privateKey + '\n', { mode: 0o600, flag: 'wx' });
  return w;
}
const D = key('sepolia-deployer'), S = key('sepolia-signer'), M = key('sepolia-pause');
const B1 = keyOrNew('sepolia-bidder-1'), B2 = keyOrNew('sepolia-bidder-2'), X = keyOrNew('sepolia-extraction'), L = keyOrNew('sepolia-llc');

const prov = RPC.map((u) => new ethers.JsonRpcProvider(u, CHAIN, { staticNetwork: true, batchMaxCount: 1 }));
async function retry(f, n = 5) { for (let i = 0; ; i++) { try { return await f(); } catch (e) { if (i >= n || e.code === 'CALL_EXCEPTION' || e.fatal) throw e; await sleep(2000 * 2 ** i); } } }
const run = LIVE && fs.existsSync(RUN) ? JSON.parse(fs.readFileSync(RUN, 'utf8')) : { txs: {}, kept: {} };
const save = () => { if (LIVE) fs.writeFileSync(RUN, JSON.stringify(run, null, 1), { mode: 0o600 }); };
//  a figure read once and kept, so a run picked up later compares against the same "before"
const keep = async (name, f) => { if (run.kept[name] === undefined) { run.kept[name] = await f(); save(); } return run.kept[name]; };

class Sim {                                            // every step so far is replayed, one block each, then one more
  blocks = [];
  async start() { const b = await prov[0].getBlock('latest'); this.base = b.number; this.t = this.now = b.timestamp; this.n = b.number; return prov[0].getTransactionCount(D.address); }
  async many(calls, commit) {
    const block = { blockOverrides: { number: ethers.toQuantity(this.n + 1), time: ethers.toQuantity(Math.max(this.now, this.t + 12)) }, calls };
    const rich = Object.fromEntries([D, M, B1, B2].map((w) => [w.address, { balance: '0xde0b6b3a7640000' }]));
    const all = [...this.blocks, block].map((b, i) => (i ? b : { ...b, stateOverrides: rich }));
    const r = await retry(() => prov[0].send('eth_simulateV1', [{ blockStateCalls: all, validation: false }, ethers.toQuantity(this.base)]));
    if (commit) { this.blocks.push(block); this.n++; this.t = Number(BigInt(block.blockOverrides.time)); this.now = Math.max(this.now, this.t); }
    return r.at(-1).calls;
  }
  async call(from, to, data) { const [r] = await this.many([{ from, to, data }]); return r.status === '0x1' ? { ok: true, data: r.returnData } : { ok: false, data: r.error?.data || r.returnData }; }
  async send(name, w, to, data) {
    const [r] = await this.many([to ? { from: w.address, to, data } : { from: w.address, data }], true);
    if (r.status !== '0x1') throw new Error(`${name} reverted: ${JSON.stringify(r.error)}`);
    return { gas: BigInt(r.gasUsed), hash: '(simulated)' };
  }
  async both(to, data) { const r = await this.call(D.address, to, data); return [r, r]; }
  async reply(_i, body) { const { params: [c] } = JSON.parse(body); return JSON.stringify({ jsonrpc: '2.0', id: 1, result: (await this.call(D.address, c.to, c.data)).data }); }
  async code() { return null; }
  async deeper(n) { this.n += n; this.t += 12 * n; this.now = Math.max(this.now, this.t); }
  async finality() {}
  async until(t) { this.now = Math.max(this.now, t); return true; }
}
class Chain {
  last = run.last || 0;
  async start() { for (const [i, p] of prov.entries()) if (Number(await retry(() => p.send('eth_chainId', []))) !== CHAIN) throw new Error(`node ${i + 1} is not Sepolia`); return prov[0].getTransactionCount(D.address); }
  async raw(i, from, to, data, tag = 'latest') {
    return retry(async () => {
      const j = JSON.parse(await this.reply(i, JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'eth_call', params: [{ from, to, data }, tag] })));
      if (j.error && !j.error.data && !/revert/i.test(j.error.message)) throw new Error(j.error.message);
      return j.error ? { ok: false, data: j.error.data || '0x' } : { ok: true, data: j.result };
    });
  }
  call(from, to, data) { return this.raw(0, from, to, data); }
  both(to, data) { return Promise.all([0, 1].map((i) => this.raw(i, D.address, to, data))); }
  async send(name, w, to, data, value = 0n) {
    if (!run.txs[name]) { run.txs[name] = (await w.connect(prov[0]).sendTransaction({ to, data, value })).hash; save(); }
    const [r] = await Promise.all(prov.map((p, i) => p.waitForTransaction(run.txs[name], i ? 1 : 2, 900000)));
    if (!r || r.status !== 1) throw new Error(`${name} failed on chain: ${run.txs[name]}`);
    this.last = run.last = Math.max(this.last, r.blockNumber); save();
    return { gas: r.gasUsed, hash: r.hash, block: r.blockNumber };
  }
  reply(i, body) { return retry(async () => { const r = await fetch(RPC[i], { method: 'POST', headers: { 'content-type': 'application/json' }, body }); const t = await r.text(); if (!r.ok) throw new Error(`node ${i + 1}: HTTP ${r.status}`); return t; }); }
  code(a) { return Promise.all(prov.map((p) => retry(() => p.getCode(a)))); }
  async deeper(n) { for (;;) { const b = await Promise.all(prov.map((p) => retry(() => p.getBlockNumber()))); if (Math.min(...b) >= this.last + n) return; await sleep(12000); } }
  async finality() { for (let i = 0; i < 200; i++) { const b = await Promise.all(prov.map((p) => retry(() => p.getBlock('finalized')))); if (Math.min(...b.map((x) => x.number)) >= this.last) return; await sleep(20000); } throw new Error('not finalized after an hour'); }
  async until(t) { const now = (await retry(() => prov[0].getBlock('latest'))).timestamp; if (now >= t) return true; if (t - now < 1500) { await sleep((t - now + 15) * 1000); return this.until(t); } return false; }
}
const net = LIVE ? new Chain() : new Sim();

const C = Object.fromEntries(Object.entries({ usdc: 'test/TestUSDC', azimuth: 'test/TestAzimuth', w1: 'FhloWithdrawal', reserve: 'FhloReserve', auction: 'FhloAuction', token: 'FhloToken', deposit: 'FhloDeposit', topup: 'FhloTopUp' }).map(([k, f]) => [k, compile(`contracts/${f}.sol`)]));
const A = {};
const why = (c, r) => { if (r.ok) return 'taken'; try { return c.iface.parseError(r.data).name; } catch { return r.data; } };
const dec = (c, fn, r) => { if (!r.ok) throw new Error(`${fn}: ${why(c, r)}`); const v = c.iface.decodeFunctionResult(fn, r.data); return v.length === 1 ? v[0] : v; };
const get = async (k, fn, ...a) => {                   // a view: both nodes must say the same
  const d = C[k].iface.encodeFunctionData(fn, a);
  for (let i = 0; ; i++) { const [x, y] = await net.both(A[k], d); if (x.data === y.data) return dec(C[k], fn, x); if (i > 10) throw new Error(`the two nodes disagree about ${k}.${fn}`); await sleep(4000); }
};
const send = async (name, w, k, fn, ...a) => { const r = await net.send(name, w, A[k], C[k].iface.encodeFunctionData(fn, a)); say(`  ${name}: ${r.hash}  gas ${r.gas}${r.block ? '  block ' + r.block : ''}`); };
const refused = async (from, k, fn, a, want, what) => { if (!LIVE || !run.done?.[what]) { eq(why(C[k], await net.call(from.address, A[k], C[k].iface.encodeFunctionData(fn, a))), want, what); (run.done ||= {})[what] = 1; save(); } };
const fhlo = () => Promise.all([get('token', 'balanceOf', A.w1), get('token', 'balanceOf', A.reserve)]);

async function sourcify(k) {
  const file = C[k].file, host = 'https://sourcify.dev/server/v2', name = path.basename(file, '.sol');
  const have = async () => { const r = await fetch(`${host}/contract/${CHAIN}/${A[k]}`); return r.ok ? (await r.json()).match : null; };
  let m = await retry(have);
  if (!m) {
    const sources = Object.fromEntries(C[k].sources.map((n) => [n, { content: fs.readFileSync(n.startsWith('@') ? path.join(MODS, n) : path.join(REPO, n), 'utf8') }]));
    const r = await fetch(`${host}/verify/${CHAIN}/${A[k]}`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({
      stdJsonInput: { language: 'Solidity', sources, settings: C[k].settings }, compilerVersion: '0.8.24+commit.e11b9ed9', contractIdentifier: `${file}:${name}` }) });
    if (!r.ok && r.status !== 409) say(`  ${name}: Sourcify answered ${r.status} ${(await r.text()).slice(0, 200)}`);
    for (let i = 0; i < 24 && !m; i++) { await sleep(5000); m = await retry(have); }
  }
  ok(!!m, `${name} is on Sourcify: ${m}  https://repo.sourcify.dev/${CHAIN}/${A[k]}`);
}
const later = (t, what) => { say(`\nNEXT: ${what}, from ${new Date(t * 1000).toISOString()}.  Run this again then.`); finish(); process.exit(); };

//  ---- 1. the mint
say(`FHLO reserve and auction on Sepolia -- ${LIVE ? 'LIVE' : 'REHEARSAL (eth_simulateV1: nothing sent)'}\n${new Date().toISOString()}`);
const nonce = await net.start();
if (run.nonce === undefined) { run.nonce = nonce; run.t0 = LIVE ? (await prov[0].getBlock('latest')).timestamp : net.now; run.start = run.t0 + (LIVE ? 1500 : 600); run.salts = [1, 2, 3, 4].map(() => ethers.hexlify(ethers.randomBytes(32))); save(); }
const { t0, start } = run;
['usdc', 'azimuth', 'w1', 'reserve', 'auction', 'token', 'deposit', 'topup'].forEach((k, i) => { A[k] = ethers.getCreateAddress({ from: D.address, nonce: run.nonce + i }); });
const ctor = { usdc: [6], azimuth: [], w1: [A.token, S.address], reserve: [A.token, A.w1, A.auction, L.address, start],
  auction: [A.reserve, A.usdc, A.azimuth, X.address, M.address, 50_000n], token: [A.w1, A.reserve], deposit: [A.token, S.address, A.w1], topup: [A.token, S.address, A.w1] };
const init = (k) => C[k].bin + C[k].iface.encodeDeploy(ctor[k]).slice(2);
say('\nDEPLOY');
for (const k of Object.keys(ctor)) {
  if (k === 'token') await refused2();
  const r = await net.send('deploy ' + k, D, null, init(k)); say(`  ${path.basename(C[k].file)} ${A[k]}  ${r.hash}  gas ${r.gas}`);
}
async function refused2() {                            // nothing can be minted anywhere but into this W1 and this reserve
  if (run.txs['deploy token']) return;
  const bad = C.token.bin + C.token.iface.encodeDeploy([A.w1, A.auction]).slice(2);
  ok(!(await net.call(D.address, null, bad)).ok, 'the token refuses to be minted with a wrong reserve address');
}
if (LIVE && !run.deployedChecked) { for (const k of Object.keys(ctor)) for (const [i, c] of (await net.code(A[k])).entries()) ok(c.length > 2, `node ${i + 1} has code at ${k}`); run.deployedChecked = 1; save(); }
if (!run.kept.after) {
  say('\nTHE SPLIT MINT');
  eq(await get('token', 'totalSupply'), SUPPLY, 'the supply is 26,467,541,648,250 FHLO');
  const [w, r] = await fhlo();
  eq(w, POOL, 'W1 was sent 6,162 x 2^32'); eq(r, RESERVE, 'the reserve contract was sent 1,953,170,298'); eq(await get('token', 'balanceOf', D.address), 0n, 'the deployer got nothing');
  eq(await get('reserve', 'end') - await get('reserve', 'start'), 36525n * 86400n, 'the term is 36,525 days');
  eq(await get('auction', 'extraction'), X.address, 'winning USDC goes to the extraction wallet'); eq(await get('auction', 'manager'), M.address, 'the pause is on its own key');
  eq(await get('auction', 'reservePrice'), 50_000n, 'the reserve price is $0.05');
  await refused(D, 'reserve', 'release', [1n], 'NotTheAuction', 'the deployer cannot release a lot');
  await refused(D, 'reserve', 'windfall', [], 'TermNotOver', 'and there is no windfall before the end');
  run.kept.after = 1; save();
}
if (LIVE) { say('\nSOURCE'); for (const k of Object.keys(ctor)) await sourcify(k); }

//  ---- 2. the ledger: custody, a withdrawal that signs itself, a re-deposit, a top-up
const SHIP = '~sampel-palnet', AMT = 40n * ONE + 123456789n, DEP = 7n * ONE + 3n, TOP = 3n * ONE + 1n, replay = ledger();
const asked = t0 - 600, dl = t0 + 7200, tick = t0 + 7200 + 3 * 3600;
const asks = (o, id) => Promise.all(o.asks.map(async (a, i) => ({ wire: a.wire, id, reply: await net.reply(i, a.body) })));
const personal = (w, t) => { const g = ethers.Signature.from(w.signMessageSync(t)); return [g.v, hx(g.r), hx(g.s)].join(' '); };
const taken = (o, w, what) => ok(o[w]?.how === 'TAKEN', `the ledger takes ${what || w}${o[w]?.how === 'REFUSED' ? '  -- ' + o[w].text.slice(0, 300) : ''}`);
const cu = (t) => (t.match(/\d[\d.]*/) || ['0'])[0].replace(/\./g, '');
const player = `/x/balance/player/(scot %p ${SHIP})`;
//  the ledger takes what both nodes say a wallet holds, writes it down, and freezes if it cannot cover what it owes
const books = (o, n, w1, w2) => { for (const [k, v] of [['w1', w1], ['w2', w2]]) ok(new RegExp(`${k}-(agrees|corrected)-${v}'`).test(o[n]?.text || ''), `the ledger reads ${k} from both nodes: exactly ${v}`); };
const status = (o, n) => ok(/halted=~/.test(o[n]?.text || ''), 'and the ledger is not frozen');

say('\nTHE LEDGER, AND A PERMIT IT SIGNS BY ITSELF');
const setup = [
  ad('roles', asked, `[%allow ~zod (silt \`(list role)\`~[%airdrop %top-up %withdrawal %deposit %auction %auction-pay])]`),
  ad('rpc', asked, `[%set-rpc '${RPC[0]}']`), ad('rpc2', asked, `[%set-rpc-2 '${RPC[1]}']`), ad('token', asked, `[%set-token ${hx(A.token)}]`),
  ad('domain', asked, `[%set-permit-domain ${ud(CHAIN)} ${hx(A.w1)}]`), ad('deposit contract', asked, `[%set-deposit-contract ${hx(A.deposit)}]`),
  ad('top-up contract', asked, `[%set-top-up-contract ${hx(A.topup)}]`), ad('auction contract', asked, `[%set-auction-contract ${hx(A.auction)}]`),
  ad('signer', asked, `[%set-withdrawal-signer \`${hx(S.privateKey)}]`), ad('window', asked, '[%set-permit-window ~h2]'),
  ad('chain confirms', asked, '[%set-confirm-chain &]'), ad('hold', asked, '[%set-hold ~m5]'), ad('links signed', asked, '[%set-link-sig &]'), ad('two keys', asked, '[%set-withdraw-sig &]'),
  ad('deposit on', asked, '[%set-deposit &]'), ad('top-up on', asked, '[%set-top-up &]'), ad('confirms', asked, '[%set-confirms 12]'),
  //  the reserve first: until it is read the ledger counts nothing there, and W1 alone cannot cover the books
  ad('ask w2', asked, `[%reconcile %w2 ${hx(A.reserve)}]`), ad('ask w1', asked, `[%reconcile %w1 ${hx(A.w1)}]`),
];
const L0 = replay(setup);
for (const w of ['roles', 'rpc', 'rpc2', 'token', 'domain', 'deposit contract', 'top-up contract', 'auction contract', 'signer', 'window', 'chain confirms', 'hold', 'links signed', 'two keys', 'deposit on', 'top-up on', 'confirms'])
  if (L0[w]?.how !== 'TAKEN') throw new Error(`the ledger did not take its setup: ${w}: ${L0[w]?.text}`);
//  the readings land before there is a permit, as they did on the chain: with one on the books the ledger
//  would ask the vault about it before it took a figure for W1 (DESIGN.md section 29)
const rec = await keep('rec', async () => ({ w2: await asks(L0['ask w2'], 'w2'), w1: await asks(L0['ask w1'], 'w1') }));
const signs = [
  ...rec.w2.map((a, i) => nt('w2 ' + i, asked, a)), ...rec.w1.map((a, i) => nt('w1 ' + i, asked, a)), pk('journal', asked, '/x/journal/3'),
  ac('claim', asked, `[%claim-airdrop ${SHIP} &]`),
  ac('link', asked, `[%link ${hx(D.address)} ${SHIP} \`[${ud(dl)} ${personal(D, `fhlo-link/1|${SHIP}|link this wallet to this ship for FHLO escrow withdrawals and re-deposits|expires:${dl}`)}]]`),
  ac('request', asked, `[%withdraw-request 'reserve-w1' ${SHIP} ${ud(AMT)} \`[${personal(D, `fhlo-withdraw/1|reserve-w1|${SHIP}|${AMT}|to:${hx(D.address)}|expires:${dl}`)}] ${ud(dl)}]`),
  pk('permit in the hold', asked + 299, `/x/permit/${"'reserve-w1'"}`, 'permit'),
  wk('wake', asked + 300), pk('permit', asked + 300, `/x/permit/${"'reserve-w1'"}`, 'permit'),
];
const L1 = replay(signs); books(L1, 'journal', POOL, RESERVE);
for (const w of ['claim', 'link'])
  if (L1[w]?.how !== 'TAKEN') throw new Error(`the ledger did not take its setup: ${w}: ${L1[w]?.text}`);
taken(L1, 'request', 'a request with both keys');
eq(L1['permit in the hold'].text, 'NONE', 'inside the hold there is no permit');
ok(/^PERMIT/.test(L1.permit.text), 'when the hold ends the ledger signs it with no poke');
const f = fields(L1.permit.text), w7 = [f.to, BigInt(f.amount), f['id-hash'], BigInt(f.deadline), Number(f.v), f.r, f.s];
if (!run.txs['withdraw']) eq(await get('w1', 'digest', ...w7.slice(0, 4)), f.digest, 'W1 computes the ledger’s digest');
await send('withdraw', D, 'w1', 'withdraw', ...w7);
await refused(D, 'w1', 'withdraw', w7, 'PermitUsed', 'the same permit a second time');
if (!run.kept.usedLate) eq(await get('token', 'balanceOf', D.address), AMT, 'the holder has exactly the amount');
await net.finality();
const L2 = replay([ac('book', tick, `[%withdraw-expire 'reserve-w1']`)]);
const used = await keep('usedLate', () => asks(L2.book, 'reserve-w1'));
const goesIn = [
  ac('deposit ask', tick + 10, `[%deposit-request 'reserve-d1' ${SHIP} ${ud(DEP)} ${hx(D.address)}]`), pk('deposit permit', tick + 10, `/x/vault/deposit/${"'reserve-d1'"}`, 'permit'),
  ac('top-up ask', tick + 10, `[%top-up-request 'reserve-t1' ${SHIP} ${ud(TOP)} ${hx(D.address)}]`), pk('top-up permit', tick + 10, `/x/top-up/permit/${"'reserve-t1'"}`, 'permit'),
  ac('deposit check', tick + 20, `[%deposit-check 'reserve-d1']`), ac('top-up check', tick + 20, `[%top-up-check 'reserve-t1']`), pk('player before', tick + 20, player),
];
const L3 = replay([...used.map((a, i) => nt('used ' + i, tick + 1 + i, a)), pk('totals', tick + 3, '/x/totals'), ...goesIn]);
eq(L3.totals.text.match(/withdrawn=\[base=([\d.]+)/)?.[1].replace(/\./g, ''), AMT, 'both nodes’ finalized answer books exactly the amount out');

say('\nA RE-DEPOSIT AND A TOP-UP GO INTO W1');
const four = (t) => { const g = fields(t); return [D.address, BigInt(g.amount), g['id-hash'], BigInt(g.deadline), Number(g.v), g.r, g.s]; };
for (const [k, fn, perm, amt] of [['deposit', 'deposit', 'deposit permit', DEP], ['topup', 'topUp', 'top-up permit', TOP]]) {
  await send(`approve ${k}`, D, 'token', 'approve', A[k], amt); await send(k, D, k, fn, ...four(L3[perm].text));
  if (!run.kept.credits) eq(await get('token', 'balanceOf', A[k]), 0n, `the ${k} contract keeps nothing`);
}
if (!run.kept.credits) eq((await fhlo())[0], POOL - AMT + DEP + TOP, 'W1 holds both');
await net.deeper(14);
const credits = await keep('credits', async () => { for (let i = 0; ; i++) { const x = [await asks(L3['deposit check'], 'reserve-d1'), await asks(L3['top-up check'], 'reserve-t1')]; if (i > 10 || x.every(([a, b]) => JSON.parse(a.reply).result === JSON.parse(b.reply).result)) return x; await sleep(3000); } });
const landed = credits.flatMap((p, j) => p.map((a, i) => nt(`credit ${j}${i}`, tick + 21 + 2 * j + i, a)));
//  a confirmed re-deposit or top-up waits until both nodes have said what W1 holds now (DESIGN.md section 30).
//  The top-up is confirmed while the re-deposit's reading is still out, so it gets a second reading of its own
const L4a = replay([...landed, pk('player waiting', tick + 25, player)]);
eq(cu(L4a['player waiting'].text), cu(L3['player before'].text), 'both are confirmed; neither is credited before W1 is read');
eq(L4a['credit 01']?.asks?.length, 2, 'and the ledger asks both nodes what W1 holds');
eq(L4a['credit 11']?.asks?.length || 0, 0, 'but does not ask twice at once');
const w1in = await keep('credit w1', () => asks(L4a['credit 01'], 'w1'));
for (const a of w1in) eq(BigInt(JSON.parse(a.reply).result), POOL - AMT + DEP + TOP, 'a node says W1 holds them both');
const L4b = replay([...w1in.map((a, i) => nt('credit w1 ' + i, tick + 26 + i, a)), pk('player between', tick + 27, player)]);
eq(BigInt(cu(L4b['player between'].text)) - BigInt(cu(L3['player before'].text)), DEP, 'the first reading credits the re-deposit');
const w1more = await keep('credit w1 again', () => asks(L4b['credit w1 1'], 'w1'));
eq(w1more.length, 2, 'and the ledger asks again for the top-up');
const L4 = replay([...w1more.map((a, i) => nt('credit w1 again ' + i, tick + 28 + i, a)), pk('player after', tick + 30, player), pk('status after', tick + 30, '/x/status')]);
status(L4, 'status after');
eq(BigInt(cu(L4['player after'].text)) - BigInt(cu(L3['player before'].text)), DEP + TOP, 'and the ledger credits exactly what arrived, one for one');

//  ---- the tight guard (DESIGN.md section 29), on a second copy of the ledger that never booked the withdrawal and
//  knows nothing of the re-deposit or the top-up.  W1 is low by what the permit took, and only the vault's own word
//  for that permit's id may explain it.
say('\nTHE TIGHT GUARD: A PAID PERMIT EXPLAINS ITS OWN AMOUNT AND NOTHING MORE');
const copy = ledger(), g0 = tick + 40, low = POOL - AMT + DEP + TOP, again = (n, t) => ad(n, t, `[%reconcile %w1 ${hx(A.w1)}]`);
const w1low = await keep('guard w1', () => asks(L0['ask w1'], 'w1'));
for (const a of w1low) eq(BigInt(JSON.parse(a.reply).result), low, 'a node says what W1 holds: less the permit, plus what came in');
const two = (n, t, l) => l.map((a, i) => nt(`${n} ${i}`, t + i, a));
const G1 = copy([...setup, ...signs, again('guard ask', g0), ...two('guard w1', g0 + 1, w1low), pk('undecided', g0 + 3, '/x/journal/1'), pk('undecided status', g0 + 3, '/x/status')]);
ok(!/w1-(agrees|corrected)/.test(G1.undecided.text), 'the ledger decides nothing on the figure alone'); status(G1, 'undecided status');
eq(G1['guard w1 1']?.asks?.length, 2, 'it asks both nodes about the one permit on its books');
const spent = await keep('guard spent', () => asks(G1['guard w1 1'], 'reserve-w1'));
for (const a of spent) eq(BigInt(JSON.parse(a.reply).result), 1n, 'a node says the vault has paid it');
//  then two made-up figures: W1 as it stood before the re-deposit and the top-up, where the permit is the whole
//  gap, and that less one base unit (10^-18 of a token)
const reads = (n, t, v) => [again(`${n} ask`, t), ...two(n, t + 1, w1low.map((a) => ({ ...a, reply: JSON.stringify({ jsonrpc: '2.0', id: 1, result: ethers.toBeHex(v, 32) }) }))), ...two(`${n} spent`, t + 3, spent), pk(`${n} journal`, t + 5, '/x/journal/1'), pk(`${n} status`, t + 5, '/x/status')];
const G2 = copy([...two('guard spent', g0 + 4, spent), pk('real journal', g0 + 6, '/x/journal/1'), pk('real status', g0 + 6, '/x/status'), ...reads('exact', g0 + 10, POOL - AMT), ...reads('one less', g0 + 20, POOL - AMT - 1n)]);
for (const [n, v, what] of [['real', low, 'the figure both nodes gave'], ['exact', POOL - AMT, 'the permit as the whole gap']]) { ok(G2[`${n} journal`].text.includes(`w1-corrected-${v}-and-${AMT}-paid-on-permits`), `${what} is taken, with ${AMT} paid on the ledger's own permit`); status(G2, `${n} status`); }
ok(/halted=\[.*why='invariant failed: I2 solvency'/.test(G2['one less status'].text), 'and one base unit less than that FREEZES the ledger');

//  ---- 3. one lot, and one that is never revealed
const P = { d: 70_000, one: 70_001, two: 256 }, [s1, s2, s3, s4] = run.salts;
const bids = [[D, 1, P.d, 700n * USD, 900n * USD, s1], [B1, 1, P.one, 500n * USD, 500n * USD, s2], [B2, 1, P.two, 400n * USD, 650n * USD, s3], [B2, 2, P.two, 999n * USD, 999n * USD, s4]];
if (!(await net.until(start + 30))) later(start + 30, 'day 0, the bids');
say('\nDAY 0: SEALED BIDS');
if (LIVE) for (const [n, w] of [['bidder 1', B1], ['bidder 2', B2], ['manager', M]]) await net.send(`test ETH for ${n}`, D, w.address, '0x', ethers.parseEther('0.02'));
if (!run.txs['reveal 1']) {
  for (const [n, w, p] of [['deployer', D, P.d], ['bidder 1', B1, P.one], ['bidder 2', B2, P.two]]) {
    await send(`${n}: point`, D, 'azimuth', 'claim', p, w.address); await send(`${n}: test USDC`, D, 'usdc', 'mint', w.address, 5000n * USD); await send(`${n}: approve`, w, 'usdc', 'approve', A.auction, 5000n * USD);
  }
  await refused(D, 'auction', 'bid', [1n, P.one, ethers.ZeroHash, 500n * USD], 'NotThePointsOwner', 'a bid with someone else’s point');
  await refused(D, 'auction', 'bid', [9n, P.d, ethers.ZeroHash, 500n * USD], 'NotOpen', 'a bid on tomorrow’s lot');
  for (const [i, [w, lot, p, amt, lock, salt]] of bids.entries()) await send(`bid ${i + 1}`, w, 'auction', 'bid', lot, p, await get('auction', 'sealOf', w.address, lot, p, amt, salt), lock);
  if (!run.kept.held) eq(await get('usdc', 'balanceOf', A.auction), 3049n * USD, 'the contract holds every lock in full'); run.kept.held = 1; save();
  await refused(D, 'auction', 'reveal', [1n, P.d, 700n * USD, s1], 'NotRevealing', 'no reveal on the day of the bids');
}
if (!(await net.until(start + DAY + 30))) later(start + DAY + 30, 'day 1, the reveals (that day only)');
say('\nDAY 1: REVEALS');
for (const [i, [w, lot, p, amt, , salt]] of bids.slice(0, 3).entries()) await send(`reveal ${i + 1}`, w, 'auction', 'reveal', lot, p, amt, salt);
await refused(D, 'auction', 'settle', [1n], 'NotSettling', 'and no sale until the day is over');
if (!(await net.until(start + 2 * DAY + 30))) later(start + 2 * DAY + 30, 'day 2, the sale');
say('\nDAY 2: THE SALE');
const was = await keep('was', async () => (await fhlo()).map(String));
await send('settle', B1, 'auction', 'settle', 1n);
eq(await get('auction', 'winnerOf', 1n), P.d, 'the highest bid won'); eq(await get('usdc', 'balanceOf', X.address), 500n * USD, 'the winner paid the second price, $500, to the extraction wallet');
if (!run.kept.sold) { const [w, r] = await fhlo(); eq(w - BigInt(was[0]), LOT, 'exactly 6,162 FHLO went into W1'); eq(BigInt(was[1]) - r, LOT, 'out of the reserve'); run.kept.sold = 1; save(); }
await refused(B1, 'auction', 'settle', [2n], 'NoWinner', 'a lot nobody revealed is not sold');
for (const [i, [, lot, p]] of bids.entries()) await send(`refund ${i + 1}`, D, 'auction', 'refund', lot, p);
eq(await get('usdc', 'balanceOf', D.address), 4500n * USD, 'the winner is out $500 and no more');
for (const [n, w] of [['loser 1', B1], ['loser 2, who also never revealed one bid', B2]]) eq(await get('usdc', 'balanceOf', w.address), 5000n * USD, `${n} has everything back`);
eq(await get('usdc', 'balanceOf', A.auction), 0n, 'the auction holds nothing');

say('\nTHE LEDGER CREDITS THE LOT, AND ITS BOOKS MEET THE CHAIN');
await net.finality();
const end = tick + 3 * DAY, WIN = `\`@p\`${ud(P.d)}`;
const L5 = replay([ac('lot pending', end, `[%lot-pending 1 ${WIN}]`), ac('lot paid', end, '[%lot-paid 1 500.000.000]'), pk('winner before', end, `/x/balance/player/(scot %p ${WIN})`),
  //  W1 first this time: the lot has left the reserve for W1, and the other order shows a shortfall that is not there
  ad('ask w1 again', end + 10, `[%reconcile %w1 ${hx(A.w1)}]`), ad('ask w2 again', end + 10, `[%reconcile %w2 ${hx(A.reserve)}]`)]);
const paid = await asks(L5['lot paid'], '1'), r1 = await asks(L5['ask w1 again'], 'w1'), r2 = await asks(L5['ask w2 again'], 'w2');
const L6 = replay([...paid.map((a, i) => nt('lot ' + i, end + 11 + i, a)), pk('winner', end + 13, `/x/balance/player/(scot %p ${WIN})`),
  ...r1.map((a, i) => nt('w1 again ' + i, end + 14 + i, a)), ...r2.map((a, i) => nt('w2 again ' + i, end + 16 + i, a)), pk('journal at the end', end + 18, '/x/journal/3'), pk('status', end + 18, '/x/status')]);
eq(cu(L5['winner before'].text), 0, 'nothing on the relay’s word'); eq(cu(L6.winner.text), LOT, 'both nodes read collected(1): the winner is credited 6,162');
books(L6, 'journal at the end', POOL - AMT + DEP + TOP + LOT, RESERVE - LOT); status(L6, 'status');

//  ---- 4. the pause, last: it voids every open lot, and a restart is 30 days off
say('\nTHE PAUSE');
await refused(D, 'auction', 'pause', [], 'NotTheManager', 'nobody but the manager can pause');
await send('pause', M, 'auction', 'pause'); eq(await get('auction', 'paused'), true, 'it takes effect at once');
const lot = await get('auction', 'firstLotToday');
await refused(B1, 'auction', 'bid', [lot, P.one, ethers.ZeroHash, 500n * USD], 'IsPaused', 'no bid is taken');
await send('notice to restart', M, 'auction', 'noticeResume');
const back = Number(await get('auction', 'resumesAt'));
ok(back - (LIVE ? Date.now() / 1000 : net.now) > 30 * DAY - 7200, `it restarts ${new Date(back * 1000).toISOString()}, 30 days on or later`); eq(await get('auction', 'paused'), true, 'and is paused until then');
if (!LIVE) {
  say('\nLATER (simulated only)');
  await net.until(back + 60); eq(await get('auction', 'paused'), false, 'after the notice it runs again');
  const l = await get('auction', 'firstLotToday'); await send('a bid after the restart', B1, 'auction', 'bid', l, P.one, await get('auction', 'sealOf', B1.address, l, P.one, 400n * USD, s1), 400n * USD);
  await net.until(start + 36525 * DAY + 60); const [, left] = await fhlo();
  await send('windfall, by a stranger', B2, 'reserve', 'windfall'); eq(await get('token', 'balanceOf', L.address), left, 'after 36,525 days what is left goes to the LLC’s address'); eq(left, RESERVE - LOT, 'which is the reserve less the one lot sold');
}
if (LIVE) for (const k of Object.keys(ctor)) say(`${k}: https://sepolia.etherscan.io/address/${A[k]}`);
finish();
