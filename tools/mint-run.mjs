//  mint-run.mjs -- the whole FHLO mint, in the order of docs/MINT-CHECKLIST.md, driven by one settings file.
//
//    node tools/mint-run.mjs SETTINGS rehearse [--split]   every step with eth_simulateV1 on the live chain.  Sends nothing.
//    node tools/mint-run.mjs SETTINGS live                 the same steps as real transactions.  It stops where officers have
//                                                          to sign (tools/mint-sign.mjs), and carries on when run again.
//
//  STEPS 1-7 are mint day.  The DRILL after them is for a rehearsal only: it spends permits and presses both pauses.
//  Decision log entry 32.  SEPOLIA ONLY: it stops on any other chain, whatever the settings say.
//  Keys are TEST keys in FHLO_KEYS, outside every repo, never printed.  State is FHLO_RUN/<name>-run.json, each
//  transaction written down as it is sent; the officers' requests and signatures are in FHLO_RUN/<name>/.
//  It publishes no source.  The ledger here is the real agent's code, off-ship, given the two nodes' own replies.
import fs from 'fs';
import path from 'path';
import { execFileSync } from 'child_process';
import { ethers, solc, REPO, ONE, SUPPLY, ok as okay, eq as same, finish, compile, BACK_DOORS, doorData, checkCode } from './mint-lib.mjs';
import { ledger, ad, ac, pk, wk, nt, ud, hx, fields } from './ledger-lib.mjs';
import { SAFE, ART, safeC, factoryC, safeHash, signSafe, execData, inWords } from './safe-lib.mjs';

const [file, MODE, flag] = process.argv.slice(2);
if (!file || !['rehearse', 'live'].includes(MODE) || (flag && (flag !== '--split' || MODE === 'live'))) { console.log('usage: mint-run.mjs SETTINGS.json rehearse [--split] | live'); process.exit(2); }
const S = JSON.parse(fs.readFileSync(file, 'utf8')), LIVE = MODE === 'live', DAY = 86400, SPLIT = (flag ? 'split' : S.mint) === 'split';
if (S.chain !== 11155111) throw new Error('this script is for Sepolia only');
const KEYS = process.env.FHLO_KEYS || '/path/to/fhloston-keys', DIR = process.env.FHLO_RUN || '/path/to/fhloston-tools/sepolia', RUN = `${DIR}/${S.name}-run.json`, PAPERS = `${DIR}/${S.name}`;
const LOT = 6162n * ONE, RESERVE = 1_953_170_298n * ONE, POOL = SUPPLY - RESERVE, USD = 1_000_000n, ZERO = ethers.ZeroHash;
const say = (s) => console.log(s), sleep = (ms) => new Promise((r) => setTimeout(r, ms)), iso = (t) => new Date(Number(t) * 1000).toISOString();
let bad = 0;
const ok = (b, w) => { if (!b) bad++; return okay(b, w); }, eq = (a, b, w) => { const r = same(a, b, w); if (!r) bad++; return r; };
const gate = (what) => { if (bad) { finish(); throw new Error(`STOPPED before ${what}: a check above failed`); } };
const key = (n) => new ethers.Wallet(fs.readFileSync(`${KEYS}/${n}.key`, 'utf8').trim());
const D = key(S.deployerKey);
const prov = S.rpc.map((u) => new ethers.JsonRpcProvider(u, S.chain, { staticNetwork: true, batchMaxCount: 1 }));
async function retry(f, n = 5) { for (let i = 0; ; i++) { try { return await f(); } catch (e) { if (i >= n || e.code === 'CALL_EXCEPTION') throw e; await sleep(2000 * 2 ** i); } } }
const run = LIVE && fs.existsSync(RUN) ? JSON.parse(fs.readFileSync(RUN, 'utf8')) : { txs: {}, kept: {}, done: {} };
const save = () => { if (LIVE) fs.writeFileSync(RUN, JSON.stringify(run, null, 1), { mode: 0o600 }); };
const keep = async (n, f) => { if (run.kept[n] === undefined) { run.kept[n] = await f(); save(); } return run.kept[n]; };
const once = async (n, f) => { if (!run.done[n]) { await f(); run.done[n] = 1; save(); } };
let gas = 0n;

class Sim {                                            // every step so far is replayed, one block each, then one more
  blocks = [];
  async start() { const b = await retry(() => prov[0].getBlock('latest')); this.base = this.n = b.number; this.t = this.now = b.timestamp; }
  async step(from, to, data, commit) {
    const block = { blockOverrides: { number: ethers.toQuantity(this.n + 1), time: ethers.toQuantity(Math.max(this.now, this.t + 12)) }, calls: [to ? { from, to, data } : { from, data }] };
    const r = (await retry(() => prov[0].send('eth_simulateV1', [{ blockStateCalls: [...this.blocks, block], validation: false }, ethers.toQuantity(this.base)]))).at(-1).calls[0];
    if (commit) { this.blocks.push(block); this.n++; this.t = this.now = Number(BigInt(block.blockOverrides.time)); }
    return r.status === '0x1' ? { ok: true, data: r.returnData, gas: BigInt(r.gasUsed), logs: r.logs } : { ok: false, data: r.error?.data || r.returnData };
  }
  call(from, to, data) { return this.step(from, to, data, false); }
  async send(name, w, to, data) { const r = await this.step(w.address, to, data, true); if (!r.ok) throw new Error(`${name} reverted: ${r.data}`); return { gas: r.gas, hash: '(simulated)' }; }
  async reply(_i, body) { const { params: [c] } = JSON.parse(body), r = await this.call(D.address, c.to, c.data); return JSON.stringify({ jsonrpc: '2.0', id: 1, result: r.data }); }
  //  a contract made inside a simulation has no code to ask a node for; its constructor's return value is the code
  async code(a) { return this.made?.[a] ? [this.made[a]] : [await retry(() => prov[0].getCode(a))]; }
  until(t) { this.now = Math.max(this.now, t); }
  copy() { const s = new Sim(); return Object.assign(s, this, { blocks: [...this.blocks] }); }
}
class Chain {
  async start() { }
  async reply(i, body) { return retry(async () => { const r = await fetch(S.rpc[i], { method: 'POST', headers: { 'content-type': 'application/json' }, body }); if (!r.ok) throw new Error(`node ${i + 1}: HTTP ${r.status}`); return r.text(); }); }
  async one(i, from, to, data) {
    return retry(async () => {
      const j = JSON.parse(await this.reply(i, JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'eth_call', params: [to ? { from, to, data } : { from, data }, 'latest'] })));
      if (j.error && !j.error.data && !/revert/i.test(j.error.message)) throw new Error(j.error.message);
      return j.error ? { ok: false, data: j.error.data || '0x' } : { ok: true, data: j.result };
    });
  }
  async call(from, to, data) {                         // both nodes must say the same
    for (let i = 0; ; i++) { const [x, y] = await Promise.all([0, 1].map((n) => this.one(n, from, to, data))); if (x.ok === y.ok && x.data === y.data) return x; if (i > 10) throw new Error('the two nodes disagree'); await sleep(4000); }
  }
  async send(name, w, to, data, nonce) {               // a deployment names its nonce: at any other one the addresses would be wrong
    if (!run.txs[name]) { run.txs[name] = (await w.connect(prov[0]).sendTransaction({ to, data, nonce })).hash; save(); }
    const [r] = await Promise.all(prov.map((p, i) => p.waitForTransaction(run.txs[name], i ? 1 : 2, 900000)));
    if (!r || r.status !== 1) throw new Error(`${name} failed on chain: ${run.txs[name]}`);
    return { gas: r.gasUsed, hash: r.hash, block: r.blockNumber };
  }
  code(a) { return Promise.all(prov.map((p) => retry(() => p.getCode(a)))); }
}
const net = LIVE ? new Chain() : new Sim();

const C = { ...Object.fromEntries(Object.entries({ verifier: 'v2/EcdsaVerifier', w1: 'v2/FhloWithdrawal', reserve: 'FhloReserve', auction: 'FhloAuction', token: SPLIT ? 'FhloToken' : 'mint/FhloToken', usdc: 'test/TestUSDC', azimuth: 'test/TestAzimuth' })
  .map(([k, f]) => [k, compile(`contracts/${f}.sol`)])), safe: safeC, factory: factoryC };
const A = { usdc: S.usdc, azimuth: S.azimuth, factory: SAFE.factory, safe: S.safe };
const why = (k, r) => { if (r.ok) return 'taken'; try { const e = C[k].iface.parseError(r.data); return e.name === 'Error' ? e.args[0] : e.name; } catch { return r.data; } };
const get = async (n, k, fn, ...a) => { const r = await n.call(D.address, A[k], C[k].iface.encodeFunctionData(fn, a)); if (!r.ok) throw new Error(`${k}.${fn}: ${why(k, r)}`); const v = C[k].iface.decodeFunctionResult(fn, r.data); return v.length === 1 ? v[0] : v; };
const send = async (n, name, w, k, fn, ...a) => { const r = await n.send(name, w, A[k], C[k].iface.encodeFunctionData(fn, a)); gas += r.gas; say(`  ${name}: ${r.hash}  gas ${r.gas}${r.block ? '  block ' + r.block : ''}`); return r; };
const refused = async (n, from, k, fn, a, want, what) => eq(why(k, await n.call(from, A[k], C[k].iface.encodeFunctionData(fn, a))), want, what);
const holds = (n, who) => get(n, 'token', 'balanceOf', who);

//  what the officers are asked to do.  A request is written down; any `threshold` of them sign it on their own machines
async function officers(n, list, who = [[1, 2], [0, 2], [0, 1]]) {
  const first = Number(await get(n, 'safe', 'nonce')), todo = [];
  for (const [i, [name, k, fn, ...a]] of list.entries()) {
    const f = `${PAPERS}/${name}.json`;
    if (n === net && run.done['officers ' + name]) continue;
    let q = LIVE && n === net && fs.existsSync(f) ? JSON.parse(fs.readFileSync(f, 'utf8')) : null;
    const data = C[k].iface.encodeFunctionData(fn, a);
    if (!q) { q = { name, chain: S.chain, safe: A.safe, nonce: first + todo.length, to: A[k], data, officers: S.officers }; q.words = inWords(q); q.hash = safeHash(q); if (LIVE && n === net) { fs.mkdirSync(PAPERS, { recursive: true, mode: 0o700 }); fs.writeFileSync(f, JSON.stringify(q, null, 1) + '\n'); } }
    if (q.to !== A[k] || q.data !== data || q.safe !== A.safe || q.hash !== safeHash(q)) throw new Error(`${f} asks for something else`);
    let sigs = [];
    if (LIVE && n === net) {
      for (const o of S.officers) { const g = f.replace(/\.json$/, `.${o}.sig`); if (fs.existsSync(g)) sigs.push(JSON.parse(fs.readFileSync(g, 'utf8'))); }
      for (const s of sigs) if (!S.officers.includes(s.signer) || ethers.recoverAddress(q.hash, s.signature) !== s.signer) throw new Error(`${name}: a signature is not that officer's`);
    } else sigs = await Promise.all(who[i % who.length].map(async (x) => { const w = key(`sepolia-officer-${x + 1}`); return { signer: w.address, signature: await signSafe(w, q) }; }));
    todo.push([q, sigs]);
  }
  const short = todo.filter(([, s]) => s.length < S.threshold);
  if (short.length) {
    say(`\nNEXT: ${S.threshold} of the ${S.officers.length} officers sign each of these with tools/mint-sign.mjs, then run this again.`);
    for (const [q, s] of short) say(`  ${PAPERS}/${q.name}.json  (${s.length} so far)\n    ${q.words}\n    hash ${q.hash}`);
    finish(); process.exit();
  }
  for (const [q, all] of todo) {
    const sigs = all.slice(0, S.threshold);
    if (n === net && !run.txs[q.name]) {
      const one = await n.call(D.address, A.safe, execData(q, sigs.slice(0, 1)));
      eq(why('safe', one), 'GS020', `${q.name}: one officer's signature is not enough`);
      const twice = await n.call(D.address, A.safe, execData(q, [sigs[0], sigs[0]]));
      ok(!twice.ok, `${q.name}: nor is the same one twice  (${why('safe', twice)})`);
      gate(q.name);
    }
    const r = await n.send(q.name, D, A.safe, execData(q, sigs)); gas += r.gas;
    say(`  ${q.name}: ${r.hash}  gas ${r.gas}${r.block ? '  block ' + r.block : ''}\n    signed by ${sigs.map((s) => 'officer ' + (S.officers.indexOf(s.signer) + 1)).join(' and ')}: ${q.words}`);
    if (n === net) { run.done['officers ' + q.name] = 1; save(); }
  }
}

//  ---- 1. preflight
say(`FHLO mint, ${S.name} -- ${LIVE ? 'LIVE ON SEPOLIA' : 'SIMULATED (eth_simulateV1: nothing sent)'}, ${SPLIT ? 'the later token, minted straight into W1 and the reserve' : 'the token of branch fhlo-mint-contract, minted to the officers'}`);
say(`${new Date().toISOString()}  commit ${execFileSync('git', ['-C', REPO, 'rev-parse', '--short', 'HEAD'], { encoding: 'utf8' }).trim()}  compiler ${solc.version()}`);
await net.start();
if (!run.done.preflight) {
  say('\n1. PREFLIGHT');
  for (const [i, p] of prov.entries()) eq(BigInt(await retry(() => p.send('eth_chainId', []))), S.chain, `node ${i + 1} is on the right chain`);
  eq(execFileSync('git', ['-C', REPO, 'status', '--porcelain', '--', 'contracts'], { encoding: 'utf8' }).trim(), '', 'the contracts are exactly the committed ones');
  eq(D.address, S.deployer, 'the deployer key is the deployer');
  const parties = [S.deployer, S.permitSigner, S.extraction, S.windfall, ...S.officers];
  eq(new Set(parties.map((a) => ethers.getAddress(a))).size, parties.length, 'deployer, permit signer, extraction, Windfall and every officer are different addresses');
  for (const [k, a] of [['singleton', SAFE.singleton], ['factory', SAFE.factory], ['handler', SAFE.handler]])
    for (const [i, p] of prov.entries()) ok(await retry(() => p.getCode(a)) === ART[k].deployedBytecode, `node ${i + 1}: the standard Safe ${k} is byte for byte Safe 1.4.1`);
  eq(await get(net, 'usdc', 'decimals'), 6, 'the payment token has 6 decimals');
  ok((await retry(() => prov[0].getCode(S.azimuth))).length > 2, 'there is an Azimuth contract');
  const [bal, fee, n, pend] = await Promise.all([prov[0].getBalance(D.address), prov[0].getFeeData(), prov[0].getTransactionCount(D.address), prov[0].getTransactionCount(D.address, 'pending')]);
  ok(bal > 45_000_000n * fee.maxFeePerGas, `the deployer can pay for 45,000,000 gas  (has ${ethers.formatEther(bal)} ETH)`);
  eq(pend, n, 'and has nothing else waiting');
  gate('anything is sent');
  run.nonce = n; run.now = (await retry(() => prov[0].getBlock('latest'))).timestamp;
  run.start = S.auctionStart ? Date.parse(S.auctionStart) / 1000 : run.now + S.auctionStartsInSeconds;
  ok(run.start > run.now + 1800, `the first auction opens ${iso(run.start)}, at least half an hour from now`);
  run.salt = BigInt(ethers.hexlify(ethers.randomBytes(8))).toString(); gate('anything is sent');
  run.done.preflight = 1; save();
}

//  ---- 2. the officers' Safe
let nonce = run.nonce;
const made = {};
if (!S.safe) {
  const setup = safeC.iface.encodeFunctionData('setup', [S.officers, S.threshold, ethers.ZeroAddress, '0x', SAFE.handler, ethers.ZeroAddress, 0, ethers.ZeroAddress]);
  const salt = ethers.solidityPackedKeccak256(['bytes32', 'uint256'], [ethers.keccak256(setup), run.salt]);
  A.safe = ethers.getCreate2Address(SAFE.factory, salt, ethers.keccak256(ethers.concat([ART.factory.deployedBytecode && factoryProxy(), ethers.zeroPadValue(SAFE.singleton, 32)])));
  say('\n2. THE OFFICERS\' SAFE');
  const r = await net.send('make the Safe', D, SAFE.factory, factoryC.iface.encodeFunctionData('createProxyWithNonce', [SAFE.singleton, setup, run.salt]), nonce++); gas += r.gas;
  say(`  Safe ${A.safe}\n    ${r.hash}  gas ${r.gas}${r.block ? '  block ' + r.block : ''}`);
} else say('\n2. THE OFFICERS\' SAFE, ALREADY MADE');
function factoryProxy() { return JSON.parse(fs.readFileSync(`${process.env.NODE_MODULES || REPO + '/node_modules'}/@safe-global/safe-contracts/build/artifacts/contracts/proxies/SafeProxy.sol/SafeProxy.json`, 'utf8')).bytecode; }
await once('safe', async () => {
  eq(await get(net, 'safe', 'VERSION'), '1.4.1', 'it is Safe 1.4.1');
  eq((await get(net, 'safe', 'getOwners')).join(), S.officers.join(), 'its owners are the officers, and only they');
  eq(await get(net, 'safe', 'getThreshold'), S.threshold, `${S.threshold} of ${S.officers.length} must sign`);
  const slot = async (s) => C.safe.iface.decodeFunctionResult('getStorageAt', (await net.call(D.address, A.safe, safeC.iface.encodeFunctionData('getStorageAt', [s, 1]))).data)[0];
  eq(BigInt(await slot(0)), BigInt(SAFE.singleton), 'it runs the standard Safe code');
  eq(BigInt(await slot(ethers.id('guard_manager.guard.address'))), 0n, 'no guard is set');
  eq(BigInt(await slot(ethers.id('fallback_manager.handler.address'))), BigInt(SAFE.handler), 'its fallback handler is the standard one');
  eq((await get(net, 'safe', 'getModulesPaginated', '0x' + '0'.repeat(39) + '1', 10)).array.length, 0, 'no module can act without the officers');
  gate('the contracts');
});

//  ---- 3. the contracts that hold and sell, each told the addresses of the ones still to come
const ORDER = ['verifier', 'w1', 'reserve', 'auction', 'token'];
ORDER.forEach((k, i) => { A[k] = ethers.getCreateAddress({ from: D.address, nonce: nonce + i }); });
const ctor = { verifier: [S.permitSigner], w1: [A.token, A.safe, A.verifier], reserve: [A.token, A.w1, A.auction, S.windfall, run.start],
  auction: [A.reserve, S.usdc, S.azimuth, S.extraction, A.safe, S.reservePriceMicroDollars], token: SPLIT ? [A.w1, A.reserve] : [A.safe] };
async function deploy(k) {
  const init = C[k].bin + C[k].iface.encodeDeploy(ctor[k]).slice(2);
  const made1 = LIVE ? null : (await net.call(D.address, null, init)).data;
  const r = await net.send('deploy ' + k, D, null, init, nonce + ORDER.indexOf(k)); gas += r.gas;
  if (!LIVE) (net.made ||= {})[A[k]] = made1;
  say(`  ${path.basename(C[k].file)} ${A[k]}\n    ${r.hash}  gas ${r.gas}${r.block ? '  block ' + r.block : ''}`);
}
const blank = (code, refs) => { const b = ethers.getBytes(code); for (const { start, length } of refs) b.fill(0, start, start + length); return ethers.hexlify(b); };
async function codeIs(k) { for (const [i, c] of (await net.code(A[k])).entries()) ok(blank(c, C[k].refs) === C[k].code, `${LIVE ? `node ${i + 1}: ` : ''}${path.basename(C[k].file)} on chain is the compiled code, apart from its own fixed settings`); }
say('\n3. THE VAULT, THE RESERVE AND THE AUCTION');
for (const k of ORDER.slice(0, 4)) await deploy(k);
await once('point', async () => {
  say('\n4. THEY POINT AT EACH OTHER, BEFORE ANY FHLO EXISTS');
  for (const k of ORDER.slice(0, 4)) await codeIs(k);
  for (const [k, fn, a, want, what] of [
    ['verifier', 'key', [], S.permitSigner, 'permits are signed by the escrow key'], ['w1', 'token', [], A.token, 'the vault pays the token to come'], ['w1', 'admin', [], A.safe, "the vault's pause is the officers' Safe"],
    ['w1', 'signer()', [], S.permitSigner, 'the vault names the permit key'], ['w1', 'signerCount', [], 1, 'the vault has one signer'], ['w1', 'paused', [], false, 'the vault is open'],
    ['reserve', 'token', [], A.token, 'the reserve holds the token to come'], ['reserve', 'w1', [], A.w1, 'lots go to the vault'], ['reserve', 'auction', [], A.auction, 'only the auction releases lots'], ['reserve', 'llc', [], S.windfall, 'the Windfall address'],
    ['reserve', 'start', [], run.start, `the term starts ${iso(run.start)}`], ['reserve', 'end', [], run.start + 36525 * DAY, `and ends ${iso(run.start + 36525 * DAY)}`],
    ['auction', 'reserve', [], A.reserve, 'the auction sells from the reserve'], ['auction', 'manager', [], A.safe, "the auction's pause is the officers' Safe"], ['auction', 'extraction', [], S.extraction, 'winning USDC goes to the extraction wallet'],
    ['auction', 'paymentToken', [], S.usdc, 'bids are in USDC'], ['auction', 'azimuth', [], S.azimuth, 'bidders are read from Azimuth'], ['auction', 'reservePrice', [], S.reservePriceMicroDollars, 'the reserve price, in millionths of a dollar'], ['auction', 'paused', [], false, 'the auction is not paused']])
    eq(await get(net, k, fn, ...a), want, what);
  gate('the mint');
});

//  ---- 5. the mint
say('\n5. THE MINT');
await deploy('token');
await once('token', async () => {
  await codeIs('token'); checkCode((await net.code(A.token))[0], 'the token');
  eq(await get(net, 'token', 'totalSupply'), SUPPLY, 'the supply is 26,467,541,648,250 FHLO'); eq(await get(net, 'token', 'decimals'), 18, 'with 18 decimals');
  if (!SPLIT) eq(await holds(net, A.safe), SUPPLY, "all of it is in the officers' Safe");
  eq(await holds(net, D.address), 0, 'the deployer has none');
  let no = 0; for (const s of BACK_DOORS) if (!(await net.call(D.address, A.token, doorData(s))).ok) no++;
  eq(no, BACK_DOORS.length, 'the token refuses every back-door call (mint, burn, owner, pause, fee, upgrade and so on)');
  gate('the funding');
});

//  ---- 6. the money goes where it stays
say(`\n6. ${SPLIT ? 'THE MINT PUT THE MONEY WHERE IT STAYS' : 'THE OFFICERS MOVE THE MONEY WHERE IT STAYS'}`);
if (!SPLIT) await officers(net, [['fund-the-reserve', 'token', 'transfer', A.reserve, RESERVE], ['fund-the-vault', 'token', 'transfer', A.w1, POOL]]);
await once('funded', async () => {
  eq(await holds(net, A.reserve), RESERVE, 'the reserve holds 1,953,170,298 FHLO'); eq(await holds(net, A.w1), POOL, 'the vault holds 26,465,588,477,952 FHLO, 6,162 for each of 2^32 points');
  eq(await holds(net, A.safe), 0, 'the officers hold none'); eq(await holds(net, D.address), 0, 'the deployer holds none');
  await refused(net, D.address, 'reserve', 'release', [1n], 'NotTheAuction', 'the deployer cannot release a lot'); await refused(net, A.safe, 'reserve', 'release', [1n], 'NotTheAuction', 'nor can the officers, all together');
  await refused(net, A.safe, 'reserve', 'windfall', [], 'TermNotOver', 'and there is no Windfall before the end');
  for (const [k, sig, a] of [['auction', 'pause', []], ['w1', 'pause', [ZERO]]]) for (const [who, addr] of [['the deployer', D.address], ['one officer alone', S.officers[0]]]) await refused(net, addr, k, sig, a, k === 'w1' ? 'NotAdmin' : 'NotTheManager', `${who} cannot pause the ${k === 'w1' ? 'vault' : 'auction'}`);
  gate('the ledger');
});

//  ---- 7. the ledger is told the addresses and reads the chain
say('\n7. THE LEDGER READS THE CHAIN (the real agent, off-ship)');
const P = key('sepolia-signer'), replay = ledger(), t0 = run.now - 600, dl = t0 + 5 * DAY, SHIP = '~sampel-palnet', AMT = 40n * ONE, ids = ['mint-1', 'mint-2', 'mint-3', 'mint-4'];
const asks = (n, o, id) => Promise.all(o.asks.map(async (a, i) => ({ wire: a.wire, id, reply: await n.reply(i, a.body) })));
const personal = (w, t) => { const g = ethers.Signature.from(w.signMessageSync(t)); return [g.v, hx(g.r), hx(g.s)].join(' '); };
const settings = [['roles', `[%allow ~zod (silt \`(list role)\`~[%airdrop %top-up %withdrawal %deposit %auction %auction-pay])]`], ['node 1', `[%set-rpc '${S.rpc[0]}']`], ['node 2', `[%set-rpc-2 '${S.rpc[1]}']`],
  ['token', `[%set-token ${hx(A.token)}]`], ['vault', `[%set-permit-domain ${ud(S.chain)} ${hx(A.w1)}]`], ['auction', `[%set-auction-contract ${hx(A.auction)}]`], ['permit key', `[%set-withdrawal-signer \`${hx(P.privateKey)}]`],
  ['permit window', '[%set-permit-window ~d7]'], ['hold', '[%set-hold ~m5]'], ['read used()', '[%set-confirm-chain &]'], ['links are signed', '[%set-link-sig &]'], ['requests are signed', '[%set-withdraw-sig &]']];
const L0 = replay([...settings.map(([n, a]) => ad(n, t0, a)), ad('ask reserve', t0, `[%reconcile %w2 ${hx(A.reserve)}]`), ad('ask vault', t0, `[%reconcile %w1 ${hx(A.w1)}]`)]);
for (const [n] of settings) if (L0[n]?.how !== 'TAKEN') { ok(false, `the ledger takes its setting "${n}": ${L0[n]?.text}`); gate('the drill'); }
okay(true, `the ledger takes its ${settings.length} settings`);
const rec = await keep('rec', async () => ({ w2: await asks(net, L0['ask reserve'], 'w2'), w1: await asks(net, L0['ask vault'], 'w1') }));
const L1 = replay([...rec.w2.map((a, i) => nt('w2 ' + i, t0, a)), ...rec.w1.map((a, i) => nt('w1 ' + i, t0, a)), pk('journal', t0, '/x/journal/3'), pk('status', t0, '/x/status'),
  ac('claim', t0, `[%claim-airdrop ${SHIP} &]`), ac('link', t0, `[%link ${hx(D.address)} ${SHIP} \`[${ud(dl)} ${personal(D, `fhlo-link/1|${SHIP}|link this wallet to this ship for FHLO escrow withdrawals and re-deposits|expires:${dl}`)}]]`),
  ...ids.map((id) => ac('request ' + id, t0, `[%withdraw-request '${id}' ${SHIP} ${ud(AMT)} \`[${personal(D, `fhlo-withdraw/1|${id}|${SHIP}|${AMT}|to:${hx(D.address)}|expires:${dl}`)}] ${ud(dl)}]`)),
  wk('wake', t0 + 300), ...ids.map((id) => pk('permit ' + id, t0 + 300, `/x/permit/${`'${id}'`}`, 'permit'))]);
for (const [k, v, what] of [['w2', RESERVE, 'the reserve'], ['w1', POOL, 'the vault']]) ok(new RegExp(`${k}-(agrees|corrected)-${v}'`).test(L1.journal?.text || ''), `both nodes tell the ledger that ${what} holds exactly ${v / ONE} FHLO`);
ok(/halted=~/.test(L1.status?.text || ''), 'the books meet the chain: the ledger is open');
for (const n of ['claim', 'link', ...ids.map((i) => 'request ' + i)]) if (L1[n]?.how !== 'TAKEN') ok(false, `the ledger takes ${n}: ${L1[n]?.text}`);
const permits = ids.map((id) => { const t = L1['permit ' + id]?.text || ''; ok(/^PERMIT/.test(t), `the ledger signs ${id}, 40 FHLO, by itself`); const f = fields(t + ' '); return { a: [f.to, BigInt(f.amount || 0), f['id-hash'], BigInt(f.deadline || 0)], v: Number(f.v), r: f.r, s: f.s, digest: f.digest }; });
gate('the drill');
say(`\nMINT DAY ENDS HERE.  Gas so far: ${gas}`);
for (const [k, v] of Object.entries({ 'officers\' Safe': A.safe, ...Object.fromEntries(ORDER.map((k) => [k, A[k]])), Windfall: S.windfall, extraction: S.extraction })) say(`  ${k.padEnd(14)} ${v}  ${S.explorer}${v}`);

//  ==== THE DRILL: rehearsal only
if (S.chain !== 11155111) { finish(); process.exit(); }  // it presses the pauses and spends permits: never on a real mint
//  one lot sold and the end of the term, always simulated: they take days and a hundred years
await once('sale', async () => {
  say('\nDRILL A. ONE LOT SOLD, AND THE END OF THE TERM (simulated on this state, nothing sent)');
  const sim = LIVE ? new Sim() : net.copy(); if (LIVE) await sim.start();
  const pt = 65_536 + Number(BigInt(ethers.keccak256(A.auction)) % 1_000_000n), salt = ethers.id('drill'), amt = 400n * USD, was = [await holds(sim, A.w1), await holds(sim, A.reserve)], paid = await get(sim, 'usdc', 'balanceOf', S.extraction), llc = await holds(sim, S.windfall);
  await send(sim, 'a free test point', D, 'azimuth', 'claim', pt, D.address); await send(sim, 'test USDC', D, 'usdc', 'mint', D.address, amt); await send(sim, 'approve', D, 'usdc', 'approve', A.auction, amt);
  sim.until(run.start + 30); await send(sim, 'bid', D, 'auction', 'bid', 1n, pt, await get(sim, 'auction', 'sealOf', D.address, 1n, pt, amt, salt), amt);
  sim.until(run.start + DAY + 30); await send(sim, 'reveal', D, 'auction', 'reveal', 1n, pt, amt, salt);
  sim.until(run.start + 2 * DAY + 30); await send(sim, 'settle', D, 'auction', 'settle', 1n);
  const floor = 6162n * BigInt(S.reservePriceMicroDollars);
  eq(await holds(sim, A.w1) - was[0], LOT, 'a paid lot of 6,162 goes into the 2-of-3 vault'); eq(was[1] - await holds(sim, A.reserve), LOT, 'out of the reserve'); eq(await get(sim, 'usdc', 'balanceOf', S.extraction) - paid, floor, 'and a lone bidder pays the reserve price to the extraction wallet');
  sim.until(run.start + 36525 * DAY + 60); await send(sim, 'windfall, sent by anybody', key('sepolia-recipient'), 'reserve', 'windfall');
  eq(await holds(sim, S.windfall) - llc, RESERVE - LOT, 'after 36,525 days the rest goes to the Windfall address'); eq(await holds(sim, A.reserve), 0, 'and the reserve is empty');
});

say('\nDRILL B. A PERMIT IS PAID, THEN THE OFFICERS PRESS BOTH PAUSES');
const [p1, p2, p3, p4] = permits, seven = (p) => [...p.a, p.v, p.r, p.s], sig = (p) => ethers.concat([p.r, p.s, ethers.toBeHex(p.v, 1)]), OLD = 'withdraw(address,uint256,bytes32,uint256,uint8,bytes32,bytes32)', NEW = 'withdraw(uint32,address,uint256,bytes32,uint256,bytes,bytes32[],bytes32[])';
await once('paid', async () => {
  eq(await get(net, 'w1', 'digest', ...p1.a), p1.digest, "the vault works out the ledger's own digest"); const had = await holds(net, D.address);
  await send(net, 'withdraw mint-1', D, 'w1', OLD, ...seven(p1)); eq(await holds(net, D.address) - had, AMT, 'the holder has exactly 40 FHLO');
  await refused(net, D.address, 'w1', OLD, seven(p1), 'PermitUsed', 'and the same permit pays once only');
});
//  the pause list: mint-2 and mint-4, as the ledger would publish them.  mint-3 is left off, as a stolen key's permit would be
const [l2, l4] = await Promise.all([p2, p4].map((p) => get(net, 'w1', 'leafOf', 0, ...p.a))), root = ethers.keccak256(ethers.concat([l2, l4].sort()));
const lift = [[4, 0, ethers.ZeroAddress, ZERO]];
await officers(net, [['pause-the-vault', 'w1', 'pause', root], ['ask-to-lift-the-pause', 'w1', 'propose', lift], ['pause-the-auction', 'auction', 'pause'], ['notice-to-restart', 'auction', 'noticeResume']]);
await once('pressed', async () => {
  eq(await get(net, 'w1', 'paused'), true, 'the vault is paused at once'); eq(await get(net, 'auction', 'paused'), true, 'and so is the auction');
  await refused(net, D.address, 'w1', OLD, seven(p3), 'PausedNotListed', 'a permit that is not on the pause list is not paid');
  await send(net, 'withdraw mint-2', D, 'w1', NEW, 0, ...p2.a, sig(p2), [], [l4]); okay(true, 'a permit on the list still is');
  await refused(net, D.address, 'w1', 'execute', [0, lift], 'TooEarly', 'the vault does not open again before 48 hours');
  const back = Number(await get(net, 'auction', 'resumesAt')); ok(back >= run.start + 29 * DAY && back > run.now + 30 * DAY, `the auction starts again ${iso(back)}, after 30 days' notice`);
  const sim = LIVE ? new Sim() : net.copy(); if (LIVE) await sim.start();
  say('  -- 48 hours on (simulated)'); sim.until(sim.now + 2 * DAY + 60);
  await send(sim, 'anybody lifts the pause', key('sepolia-recipient'), 'w1', 'execute', 0, lift); eq(await get(sim, 'w1', 'paused'), false, 'the vault is open');
  await send(sim, 'withdraw mint-3', D, 'w1', OLD, ...seven(p3)); okay(true, 'and the permit it had held back is paid');
  sim.until(back + 60); eq(await get(sim, 'auction', 'paused'), false, 'and after its notice the auction is open');
});
say(`\nGas in all: ${gas}`);
finish();
