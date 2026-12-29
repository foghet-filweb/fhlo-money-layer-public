//  sepolia-redteam.mjs -- a reserve and an auction on Sepolia for the red team, on the FHLO token that is
//  already there (0x5aCd..., branch fhlo-mint-contract).  Decision log entry 31.
//
//    node tools/sepolia-redteam.mjs rehearse   deploy, fund and check with eth_simulateV1.  Sends nothing.
//    node tools/sepolia-redteam.mjs live       deploy, fund, publish the two sources, send two sealed bids
//                                              on lot 1; then the sale, the daily limit, the pause and the
//                                              end of the term, SIMULATED on the deployed contracts' own
//                                              state.  Run it again on day 1 (reveals) and from day 2 (sale).
//
//  The pause is never sent: it would void every lot and close the auction to the red team for 30 days.
//  Three contracts are deployed, not two: the auction asks W1 who its signer is, and the W1s already on
//  Sepolia are tied to other tokens.
//  Sepolia only.  TEST keys in FHLO_KEYS, outside every repo, never printed.  State, with the bids' salts,
//  in FHLO_RUN/redteam-run.json.
import fs from 'fs';
import path from 'path';
import { ethers, REPO, MODS, ONE, ok, eq, finish, compile } from './mint-lib.mjs';

const MODE = process.argv[2];
if (!['rehearse', 'live'].includes(MODE)) { console.log('usage: sepolia-redteam.mjs rehearse|live'); process.exit(2); }
const LIVE = MODE === 'live', CHAIN = 11155111, DAY = 86400;
const RPC = ['https://ethereum-sepolia-rpc.publicnode.com', 'https://sepolia.drpc.org'];
const KEYS = process.env.FHLO_KEYS || '/path/to/fhloston-keys', RUN = `${process.env.FHLO_RUN || '/path/to/fhloston-tools/sepolia'}/redteam-run.json`;
const LOT = 6162n * ONE, RESERVE = 1_953_170_298n * ONE, USD = 1_000_000n;
const say = (s) => console.log(s), sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const key = (n) => new ethers.Wallet(fs.readFileSync(`${KEYS}/${n}.key`, 'utf8').trim());
const [D, S, M, B, X, L] = ['deployer', 'signer', 'pause', 'bidder-1', 'extraction', 'llc'].map((n) => key('sepolia-' + n));
if (D.address !== '0x4430CfFd99D29EDa9318e74E540e10998b8ddc40') throw new Error('not the deployer named in the brief');

const prov = RPC.map((u) => new ethers.JsonRpcProvider(u, CHAIN, { staticNetwork: true, batchMaxCount: 1 }));
async function retry(f, n = 5) { for (let i = 0; ; i++) { try { return await f(); } catch (e) { if (i >= n || e.code === 'CALL_EXCEPTION') throw e; await sleep(2000 * 2 ** i); } } }
const run = LIVE && fs.existsSync(RUN) ? JSON.parse(fs.readFileSync(RUN, 'utf8')) : { txs: {}, done: {} };
const save = () => { if (LIVE) fs.writeFileSync(RUN, JSON.stringify(run, null, 1), { mode: 0o600 }); };

const C = Object.fromEntries(Object.entries({ w1: 'FhloWithdrawal', reserve: 'FhloReserve', auction: 'FhloAuction', token: 'FhloToken', usdc: 'test/TestUSDC', azimuth: 'test/TestAzimuth' }).map(([k, f]) => [k, compile(`contracts/${f}.sol`)]));
const A = { token: '0x5aCdb885841de07219eBA829BF87e7B0EF888e3A', usdc: '0xa8003837f9aB575Ef56b3046Cdfa5650105A087c', azimuth: '0x4FD34af575fb7Bfac6575445f4C90Fc3CF0f2Ae9' };
const why = (k, r) => { if (r.ok) return 'taken'; try { return C[k].iface.parseError(r.data).name; } catch { return r.data; } };

class Sim {                                            // every step so far is replayed, one block each, then one more
  blocks = [];
  async start() { const b = await retry(() => prov[0].getBlock('latest')); this.base = this.n = b.number; this.t = this.now = b.timestamp; }
  async step(from, to, data, commit) {
    const block = { blockOverrides: { number: ethers.toQuantity(this.n + 1), time: ethers.toQuantity(Math.max(this.now, this.t + 12)) }, calls: [to ? { from, to, data } : { from, data }] };
    const r = (await retry(() => prov[0].send('eth_simulateV1', [{ blockStateCalls: [...this.blocks, block], validation: false }, ethers.toQuantity(this.base)]))).at(-1).calls[0];
    if (commit) { this.blocks.push(block); this.n++; this.t = this.now = Number(BigInt(block.blockOverrides.time)); }
    return r.status === '0x1' ? { ok: true, data: r.returnData, gas: BigInt(r.gasUsed) } : { ok: false, data: r.error?.data || r.returnData };
  }
  call(from, to, data) { return this.step(from, to, data, false); }
  async send(name, w, to, data) { const r = await this.step(w.address, to, data, true); if (!r.ok) throw new Error(`${name} reverted: ${r.data}`); return { gas: r.gas, hash: '(simulated)' }; }
  async until(t) { this.now = Math.max(this.now, t); return true; }
}
class Chain {
  async start() { for (const [i, p] of prov.entries()) if (Number(await retry(() => p.send('eth_chainId', []))) !== CHAIN) throw new Error(`node ${i + 1} is not Sepolia`); }
  async one(i, from, to, data) {
    return retry(async () => {
      const r = await fetch(RPC[i], { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'eth_call', params: [{ from, to, data }, 'latest'] }) });
      if (!r.ok) throw new Error(`node ${i + 1}: HTTP ${r.status}`);
      const j = await r.json();
      if (j.error && !j.error.data && !/revert/i.test(j.error.message)) throw new Error(j.error.message);
      return j.error ? { ok: false, data: j.error.data || '0x' } : { ok: true, data: j.result };
    });
  }
  async call(from, to, data) {                         // both nodes must say the same
    for (let i = 0; ; i++) { const [x, y] = await Promise.all([0, 1].map((n) => this.one(n, from, to, data))); if (x.ok === y.ok && x.data === y.data) return x; if (i > 10) throw new Error('the two nodes disagree'); await sleep(4000); }
  }
  async send(name, w, to, data) {
    if (!run.txs[name]) { run.txs[name] = (await w.connect(prov[0]).sendTransaction({ to, data })).hash; save(); }
    const [r] = await Promise.all(prov.map((p, i) => p.waitForTransaction(run.txs[name], i ? 1 : 2, 900000)));
    if (!r || r.status !== 1) throw new Error(`${name} failed on chain: ${run.txs[name]}`);
    return { gas: r.gasUsed, hash: r.hash, block: r.blockNumber };
  }
  async until(t) { const now = (await retry(() => prov[0].getBlock('latest'))).timestamp; if (now >= t) return true; if (t - now < 1500) { await sleep((t - now + 15) * 1000); return this.until(t); } return false; }
}
const get = async (net, k, fn, ...a) => { const r = await net.call(D.address, A[k], C[k].iface.encodeFunctionData(fn, a)); if (!r.ok) throw new Error(`${k}.${fn}: ${why(k, r)}`); const v = C[k].iface.decodeFunctionResult(fn, r.data); return v.length === 1 ? v[0] : v; };
const send = async (net, name, w, k, fn, ...a) => { const r = await net.send(name, w, A[k], C[k].iface.encodeFunctionData(fn, a)); say(`  ${name}: ${r.hash}  gas ${r.gas}${r.block ? '  block ' + r.block : ''}`); };
const refused = async (net, w, k, fn, a, want, what) => eq(why(k, await net.call(w.address, A[k], C[k].iface.encodeFunctionData(fn, a))), want, what);
const iso = (t) => new Date(Number(t) * 1000).toISOString();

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

//  ---- deploy and fund
say(`FHLO reserve and auction for the red team, Sepolia -- ${LIVE ? 'LIVE' : 'REHEARSAL (eth_simulateV1: nothing sent)'}\n${new Date().toISOString()}`);
const net = LIVE ? new Chain() : new Sim();
await net.start();
if (run.nonce === undefined) {
  run.nonce = await retry(() => prov[0].getTransactionCount(D.address, 'pending'));
  run.start = (await retry(() => prov[0].getBlock('latest'))).timestamp + 900;
  run.salts = [1, 2].map(() => ethers.hexlify(ethers.randomBytes(32))); save();
}
const { start, salts } = run;
['w1', 'reserve', 'auction'].forEach((k, i) => { A[k] = ethers.getCreateAddress({ from: D.address, nonce: run.nonce + i }); });
const ctor = { w1: [A.token, S.address], reserve: [A.token, A.w1, A.auction, L.address, start], auction: [A.reserve, A.usdc, A.azimuth, X.address, M.address, 50_000n] };
say('\nDEPLOY');
for (const k of Object.keys(ctor)) {
  const r = await net.send('deploy ' + k, D, null, C[k].bin + C[k].iface.encodeDeploy(ctor[k]).slice(2));
  say(`  ${path.basename(C[k].file)} ${A[k]}\n    ${r.hash}  gas ${r.gas}${r.block ? '  block ' + r.block : ''}`);
}
if (!run.done.funded) {
  //  the split mint makes these checks in its constructor.  This token was minted before, so they are made here
  say('\nTHE FOUR POINT AT EACH OTHER, THEN THE MONEY');
  const pre = [];
  for (const [k, fn, want] of [['reserve', 'token', A.token], ['reserve', 'w1', A.w1], ['reserve', 'auction', A.auction], ['reserve', 'llc', L.address], ['w1', 'token', A.token], ['auction', 'reserve', A.reserve], ['auction', 'extraction', X.address], ['auction', 'manager', M.address], ['auction', 'paymentToken', A.usdc], ['auction', 'azimuth', A.azimuth]])
    pre.push(eq(await get(net, k, fn), want, `${k}.${fn}`));
  if (pre.includes(false)) throw new Error('not funded: something points at the wrong address');
  await send(net, 'fund the reserve', D, 'token', 'transfer', A.reserve, RESERVE);
  eq(await get(net, 'token', 'balanceOf', A.reserve), RESERVE, 'the reserve holds 1,953,170,298 FHLO');
  eq(await get(net, 'reserve', 'end') - await get(net, 'reserve', 'start'), 36525n * 86400n, 'the term is 36,525 days');
  say(`  opens ${iso(start)}, ends ${iso(await get(net, 'reserve', 'end'))}`);
  await refused(net, D, 'reserve', 'release', [1n], 'NotTheAuction', 'the deployer cannot release a lot');
  await refused(net, D, 'reserve', 'windfall', [], 'TermNotOver', 'and there is no windfall before the end');
  run.done.funded = 1; save();
}
if (LIVE && !run.done.sourcify) { say('\nSOURCE'); for (const k of ['reserve', 'auction']) await sourcify(k); run.done.sourcify = 1; save(); }

//  ---- lot 1: two real bids
const PD = 70_000, PB = 70_001, bids = [[D, PD, 700n * USD, 900n * USD, salts[0]], [B, PB, 500n * USD, 500n * USD, salts[1]]];
const reveals = async (n) => { for (const [i, [w, p, amt, , salt]] of bids.entries()) await send(n, `reveal ${i + 1}`, w, 'auction', 'reveal', 1n, p, amt, salt); };
async function sale(n) {
  const at = () => Promise.all([['token', A.w1], ['token', A.reserve], ['usdc', X.address]].map(([k, a]) => get(n, k, 'balanceOf', a)));
  const was = await at(); await send(n, 'settle lot 1', B, 'auction', 'settle', 1n); const is = await at();
  eq(await get(n, 'auction', 'winnerOf', 1n), PD, 'the highest bid won'); eq(is[2] - was[2], 500n * USD, 'the winner paid the second price, $500, to the extraction wallet');
  eq(is[0] - was[0], LOT, 'and in the same transaction 6,162 FHLO went into W1'); eq(was[1] - is[1], LOT, 'out of the reserve');
}
if (!run.done.bids) {
  await net.until(start + 30);
  say('\nDAY 0: TWO SEALED BIDS ON LOT 1');
  for (const [i, [w, p, amt, lock, salt]] of bids.entries()) {
    await send(net, `approve ${i + 1}`, w, 'usdc', 'approve', A.auction, 4500n * USD);
    await send(net, `bid ${i + 1}`, w, 'auction', 'bid', 1n, p, await get(net, 'auction', 'sealOf', w.address, 1n, p, amt, salt), lock);
  }
  eq(await get(net, 'usdc', 'balanceOf', A.auction), 1400n * USD, 'the contract holds both locks in full');
  await refused(net, M, 'auction', 'settle', [1n], 'NotSettling', 'no sale before the reveals');
  run.done.bids = 1; save();
}

//  ---- the checks that need days, on the deployed contracts' own state
if (!run.done.checked) {
  say(`\nCHECK: SIMULATED${LIVE ? ' ON THE DEPLOYED CONTRACTS (nothing below is sent)' : ''}`);
  const sim = LIVE ? new Sim() : net; if (LIVE) await sim.start();
  const salt = ethers.id('check'), amt = 400n * USD, others = [0n, 2n, 3n, 4n, 5n, 6n, 7n], open = async (w, lot) => send(sim, `bid on lot ${lot}`, w, 'auction', 'bid', lot, PB, await get(sim, 'auction', 'sealOf', B.address, lot, PB, amt, salt), amt);
  for (const l of others) await open(B, l);
  await sim.until(start + DAY + 30); say('  -- day 1');
  await reveals(sim); for (const l of others) await send(sim, `reveal lot ${l}`, B, 'auction', 'reveal', l, PB, amt, salt);
  await open(B, 8n);
  await sim.until(start + 2 * DAY + 30); say('  -- day 2'); await send(sim, 'reveal lot 8', B, 'auction', 'reveal', 8n, PB, amt, salt);
  await sim.until(start + 3 * DAY + 30); say('  -- day 3: nine paid lots, eight a day');
  await sale(sim); await refused(sim, B, 'auction', 'settle', [1n], 'AlreadySettled', 'the same lot cannot be released twice');
  for (const l of others) await send(sim, `settle lot ${l}`, B, 'auction', 'settle', l);
  eq(await get(sim, 'reserve', 'releasedOn', 3n), 8n, 'eight lots have gone today');
  const r = await sim.call(B.address, A.auction, C.auction.iface.encodeFunctionData('settle', [8n]));
  eq(why('reserve', r), 'DailyLimit', 'the ninth paid lot on the same day is refused'); eq(await get(sim, 'auction', 'collected', 8n), false, 'and is not marked paid');
  await sim.until(start + 4 * DAY + 30); say('  -- day 4'); await send(sim, 'settle lot 8', B, 'auction', 'settle', 8n);
  eq(await get(sim, 'reserve', 'releasedOn', 4n), 1n, 'the next day it goes through');
  say('  -- the pause'); const lot = await get(sim, 'auction', 'firstLotToday'), had = await get(sim, 'usdc', 'balanceOf', B.address); await open(B, lot);
  await refused(sim, D, 'auction', 'pause', [], 'NotTheManager', 'nobody but the manager can pause');
  await send(sim, 'pause', M, 'auction', 'pause'); eq(await get(sim, 'auction', 'paused'), true, 'it takes effect at once');
  await refused(sim, B, 'auction', 'bid', [lot + 1n, PB, ethers.ZeroHash, amt], 'IsPaused', 'no bid is taken');
  await send(sim, 'refund', D, 'auction', 'refund', lot, PB); eq(await get(sim, 'usdc', 'balanceOf', B.address), had, 'a lock on an open lot comes back in full');
  say('  -- the end of the term'); const left = await get(sim, 'token', 'balanceOf', A.reserve), llc = await get(sim, 'token', 'balanceOf', L.address);
  await sim.until(start + 36525 * DAY + 60); await send(sim, 'windfall, by a stranger', B, 'reserve', 'windfall');
  eq(await get(sim, 'token', 'balanceOf', L.address) - llc, left, 'everything unsold goes to the fixed LLC address'); eq(left, RESERVE - 9n * LOT, 'which is the reserve less the nine lots sold');
  run.done.checked = 1; save();
}

//  ---- the real sale, on its real days
if (LIVE) {
  for (const k of ['w1', 'reserve', 'auction']) say(`${k}: https://sepolia.etherscan.io/address/${A[k]}`);
  const later = (t, what) => { say(`\nNEXT: ${what}, from ${iso(t)}.  Run this again then.`); finish(); process.exit(); };
  if (!(await net.until(start + DAY + 30))) later(start + DAY + 30, 'the reveals, that day only');
  if (!run.txs['reveal 2']) { say('\nDAY 1: REVEALS'); await reveals(net); }
  if (!(await net.until(start + 2 * DAY + 30))) later(start + 2 * DAY + 30, 'the sale of lot 1');
  if (!run.done.sold) { say('\nTHE SALE, LIVE'); await sale(net); run.done.sold = 1; save(); }
}
finish();
