//  sepolia-proof.mjs -- the Sepolia test, part 1: deploy the stand-in token, the withdrawal vault and
//  the deposit contract, then prove the permit points on chain with permits THE REAL LEDGER issued.
//
//    node tools/sepolia-proof.mjs rehearse   every step against live Sepolia state with
//                                            eth_simulateV1.  Sends nothing, costs nothing.
//    node tools/sepolia-proof.mjs live       the same steps as real transactions.
//
//  The ledger is app/fhlo-escrow itself, run off-ship by tools/ledger-eval.py.  It is given the exact
//  bytes two independent nodes replied with, to the exact request bytes the ledger itself wrote.
//  Its clock is ours: the 5-minute hold and the wait past the permit's deadline are moved by the
//  harness, not waited out.  Everything on the chain side runs on the chain's own time.
//
//  Keys are Sepolia TEST keys in FHLO_KEYS (default /path/to/fhloston-keys), outside every repo.  No key
//  is ever printed.  A live run keeps its state in FHLO_RUN (default /path/to/fhloston-tools/sepolia), so
//  a run that stops carries on with the same contracts instead of deploying again.
//  NODE_MODULES: the directory holding solc 0.8.24, ethers 6 and @openzeppelin (see package.json).

import fs from 'fs';
import path from 'path';
import { createRequire } from 'module';
import { spawnSync } from 'child_process';
import { fileURLToPath } from 'url';

const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const MODS = process.env.NODE_MODULES || path.join(REPO, 'node_modules');
const KEYS = process.env.FHLO_KEYS || '/path/to/fhloston-keys';
const RUN = process.env.FHLO_RUN || '/path/to/fhloston-tools/sepolia';
const req = createRequire(path.join(MODS, 'noop.js'));
const { ethers } = req('ethers');
const solc = req('solc');

const MODE = process.argv[2];
if (!['rehearse', 'live'].includes(MODE)) { console.log('usage: sepolia-proof.mjs rehearse|live'); process.exit(2); }
const LIVE = MODE === 'live';
const CHAIN = 11155111;
const RPC = ['https://ethereum-sepolia-rpc.publicnode.com', 'https://sepolia.drpc.org'];
const ONE = 10n ** 18n;
//  the person's own Sepolia test wallet: a destination and nothing else.  It signs nothing
//  here, and its address is kept with the keys, not in this repo.
const PERSON = ethers.getAddress(fs.readFileSync(`${KEYS}/sepolia-person.address`, 'utf8').trim()), PAMT = 25n * 10n ** 18n + 7n;

let pass = 0, fail = 0;
const say = (s) => console.log(s);
const ok = (b, what) => { b ? pass++ : fail++; say((b ? '  PASS  ' : '  FAIL  ') + what); return b; };
const eq = (a, b, what) => ok(String(a).toLowerCase() === String(b).toLowerCase(), `${what}  (${a}${String(a).toLowerCase() === String(b).toLowerCase() ? '' : ' wanted ' + b})`);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

//  ---- compile (the same settings as tools/compile-withdrawal.js) ----------
function stdInput(file) {
  const sources = {};
  const add = (name, f) => {
    if (sources[name]) return;
    const content = fs.readFileSync(f, 'utf8');
    sources[name] = { content };
    for (const m of content.matchAll(/^import[^;]*?"([^"]+)";/gm)) {
      const n = m[1].startsWith('@') ? m[1] : path.posix.join(path.posix.dirname(name), m[1]);
      add(n, n.startsWith('@') ? path.join(MODS, n) : path.join(REPO, n));
    }
  };
  add(file, path.join(REPO, file));
  return { language: 'Solidity', sources, settings: {
    optimizer: { enabled: true, runs: 200 }, evmVersion: 'cancun',
    outputSelection: { '*': { '*': ['abi', 'evm.bytecode.object', 'metadata'] } } } };
}
function compile(file) {
  const input = stdInput(file), name = path.basename(file, '.sol');
  const out = JSON.parse(solc.compile(JSON.stringify(input)));
  const bad = (out.errors || []).filter((e) => e.severity === 'error');
  if (bad.length) throw new Error(bad[0].formattedMessage);
  const c = out.contracts[file][name];
  return { input, id: `${file}:${name}`, abi: c.abi, iface: new ethers.Interface(c.abi), bin: '0x' + c.evm.bytecode.object };
}
const Token = compile('contracts/test/TestFHLO.sol');
const Vault = compile('contracts/FhloWithdrawal.sol');
const Deposit = compile('contracts/FhloDeposit.sol');

//  ---- keys ----------------------------------------------------------------
const key = (n) => new ethers.Wallet(fs.readFileSync(`${KEYS}/${n}.key`, 'utf8').trim());
function keyOrNew(n) {
  const f = `${KEYS}/${n}.key`;
  if (!fs.existsSync(f)) fs.writeFileSync(f, ethers.Wallet.createRandom().privateKey + '\n', { mode: 0o600, flag: 'wx' });
  return key(n);
}
const D = key('sepolia-deployer'), S = key('sepolia-signer'), P = key('sepolia-pause');
const W = keyOrNew('sepolia-recipient');              // stands in for a player's wallet; never needs ETH

//  ---- the two transports --------------------------------------------------
const prov = RPC.map((u) => new ethers.JsonRpcProvider(u, CHAIN, { staticNetwork: true, batchMaxCount: 1 }));
async function retry(f, n = 4) { for (let i = 0; ; i++) { try { return await f(); } catch (e) { if (i >= n || e.revertData) throw e; await sleep(2000 * 2 ** i); } } }
const post = (i, body) => retry(async () => {
  const r = await fetch(RPC[i], { method: 'POST', headers: { 'content-type': 'application/json' }, body });
  const t = await r.text();
  if (!r.ok) throw new Error(`node ${i + 1}: HTTP ${r.status}`);
  return t;
});

const RUNFILE = `${RUN}/live-run.json`;
const run = LIVE && fs.existsSync(RUNFILE) ? JSON.parse(fs.readFileSync(RUNFILE, 'utf8')) : { txs: {} };
const save = () => { if (LIVE) fs.writeFileSync(RUNFILE, JSON.stringify(run, null, 1), { mode: 0o600 }); };

class Sim {                                            // rehearse: replay every step so far, then one more
  sent = []; bump = 0;
  async many(calls) {
    const blocks = [{ stateOverrides: { [D.address]: { balance: '0xde0b6b3a7640000' }, [W.address]: { balance: '0x0' } }, calls: [...this.sent] }];
    if (this.bump) blocks.push({ blockOverrides: { number: ethers.toQuantity(this.base + 1 + this.bump) }, calls });
    else blocks[0].calls.push(...calls);
    const r = await retry(() => prov[0].send('eth_simulateV1', [{ blockStateCalls: blocks, validation: false }, ethers.toQuantity(this.base)]));
    return r.flatMap((b) => b.calls).slice(-calls.length);
  }
  async call(from, to, data) { const [r] = await this.many([{ from, to, data }]); return r.status === '0x1' ? { ok: true, data: r.returnData } : { ok: false, data: r.error?.data || r.returnData }; }
  async send(name, from, to, data) {
    const c = to ? { from: from.address, to, data } : { from: from.address, data };
    const [r] = await this.many([c]);
    if (r.status !== '0x1') throw new Error(`${name} reverted: ${JSON.stringify(r.error)}`);
    this.sent.push(c);
    return { logs: r.logs, gas: BigInt(r.gasUsed), hash: '(simulated)' };
  }
  async start() { this.base = await prov[0].getBlockNumber(); this.nonce = await prov[0].getTransactionCount(D.address); return this.base; }
  async reply(_i, body) {                              // the ledger's own request body, answered from the simulation
    const { params: [c] } = JSON.parse(body);
    const r = await this.call(D.address, c.to, c.data);
    return JSON.stringify({ jsonrpc: '2.0', id: 1, result: r.data });
  }
  async deeper(n) { this.bump += n; }
  async finality() {}
}
class Chain {
  async start() { this.w = D.connect(prov[0]); if (run.nonce === undefined) { run.nonce = await prov[0].getTransactionCount(D.address); save(); } this.nonce = run.nonce; return prov[0].getBlockNumber(); }
  async call(from, to, data) {
    const r = await retry(async () => { const j = JSON.parse(await post(0, JSON.stringify({ jsonrpc: '2.0', id: 1, method: 'eth_call', params: [{ from, to, data }, 'latest'] })));
      if (j.error && !j.error.data && !/revert/i.test(j.error.message)) throw new Error(j.error.message); return j; });
    return r.error ? { ok: false, data: r.error.data || '0x' } : { ok: true, data: r.result };
  }
  async send(name, from, to, data) {
    if (!run.txs[name]) { const t = await this.w.sendTransaction({ to, data }); run.txs[name] = t.hash; save(); }
    const r = await prov[0].waitForTransaction(run.txs[name], 2, 600000);
    if (!r || r.status !== 1) throw new Error(`${name} failed on chain: ${run.txs[name]}`);
    //  the second node must have it too before anything is read from it
    await prov[1].waitForTransaction(run.txs[name], 1, 600000);
    this.last = r.blockNumber;
    return { logs: r.logs, gas: r.gasUsed, hash: r.hash, block: r.blockNumber };
  }
  reply(i, body) { return post(i, body); }
  async deeper(n) { for (;;) { const b = await Promise.all(prov.map((p) => retry(() => p.getBlockNumber()))); if (Math.min(...b) >= this.last + n) return; await sleep(12000); } }
  async finality() { for (let t = 0; t < 200; t++) { const b = await Promise.all(prov.map((p) => retry(() => p.getBlock('finalized')))); if (Math.min(...b.map((x) => x.number)) >= this.last) return; await sleep(20000); } throw new Error('not finalized after an hour'); }
}
const net = LIVE ? new Chain() : new Sim();

//  ---- the ledger ----------------------------------------------------------
const hx = (v) => { let s = BigInt(v).toString(16), o = []; while (s.length > 4) { o.unshift(s.slice(-4)); s = s.slice(0, -4); } o.unshift(s); return '0x' + o.join('.'); };
const ud = (n) => BigInt(n).toString().replace(/\B(?=(\d{3})+$)/g, '.');
const cord = (s) => `'${s.replace(/\\/g, '\\\\').replace(/'/g, "\\'").replace(/[\x00-\x1f]/g, (c) => '\\' + c.charCodeAt(0).toString(16).padStart(2, '0'))}'`;
const da = (unix) => `(add ~1970.1.1 (mul ${ud(unix)} ~s1))`;
const sigH = (sg) => `[${sg.v} ${hx(sg.r)} ${hx(sg.s)}]`;
const personal = (w, text) => ethers.Signature.from(w.signMessageSync(text));
const HOST = '~zod', SHIP = '~sampel-palnet', OTHER = '~sampel-marsev';
const ad = (what, now, a) => `[${cord(what)} ${da(now)} ${HOST} %ad / '' !>(\`admin\`${a})]`;
const ac = (what, now, a) => `[${cord(what)} ${da(now)} ${HOST} %ac / '' !>(\`action\`${a})]`;
const nt = (what, now, wire, body) => `[${cord(what)} ${da(now)} ${HOST} %nt ${wire} ${cord(body)} !>(~)]`;
const pk = (what, now, p, as = 'noun') => `[${cord(what)} ${da(now)} ${HOST} %pk ${p} '${as}' !>(~)]`;

const DRIVER = `
=/  hexd  |=([n=@ud x=@ux] ^-(tape (weld "0x" (hex-nibbles:ad n x))))
=/  bol
  |=  [src=ship now=@da]
  =/  b  *bowl:gall
  b(our ~zod, src src, now now)
=/  pml
  |=  [nam=tape id=tape p=permit]
  ^-  tape
  ;:  weld  nam  " id="  id  " to="  (hexd 40 to.p)  " amount="  (a-co:co amt.p)
    " id-hash="  (hexd 64 id.p)  " deadline="  (a-co:co deadline.p)
    " digest="  (hexd 64 digest.p)  " v="  (a-co:co v.p)  " r="  (hexd 64 r.p)  " s="  (hexd 64 s.p)
  ==
=/  go
  |=  [a=agent:gall ops=(list [what=@t now=@da src=ship k=@tas w=path b=@t v=vase])]
  ^-  wall
  =|  out=wall
  |-  ^-  wall
  ?~  ops  (flop out)
  =/  b  (bol src.i.ops now.i.ops)
  =/  k  k.i.ops
  =/  w  w.i.ops
  =/  n  (trip what.i.ops)
  ?:  =(%pk k)
    =/  r  (~(on-peek a b) w)
    =/  t=tape
      ?~  r  "~"
      ?~  u.r  "~"
      =/  v  q.u.u.r
      ?.  =('permit' b.i.ops)  (zing (wash [0 4.000] (sell v)))
      =/  p  ;;((unit permit) q.v)
      ?~  p  "NONE"
      (pml "PERMIT" (trip (rear w)) u.p)
    $(ops t.ops, out [:(weld "PEEK " n " = " t) out])
  =/  step
    |.  ^-  (quip card:agent:gall agent:gall)
    ?:  =(%ad k)  (~(on-poke a b) %fhlo-escrow-admin v.i.ops)
    ?:  =(%ac k)  (~(on-poke a b) %fhlo-escrow-action v.i.ops)
    %+  ~(on-arvo a b)  w
    ^-  sign-arvo
    :^  %iris  %http-response  %finished
    [[200 ~] \`['application/json' (as-octs:mimes:html b.i.ops)]]
  ::  +mule over an agent is a fuse-loop, so it only says whether the step
  ::  crashed; the step is pure, and is taken again for its result
  =/  r=(each ~ tang)  (mule |.(=/(x (step) ~)))
  ?:  ?=(%| -.r)
    =/  t=tape  (zing ^-(wall (turn \`tang\`p.r |=(k=tank ^-(tape (weld ~(ram re k) " ; "))))))
    $(ops t.ops, out [:(weld "REFUSED " n " = " t) out])
  =/  y  (step)
  =/  cs=wall
    %+  murn  -.y
    |=  c=card:agent:gall
    ^-  (unit tape)
    =/  d=*  c
    ?.  ?=([%pass * %arvo %i %request *] d)  ~
    =/  h  ;;([%pass p=path %arvo %i %request h=request:http *] d)
    ?~  body.h.h  ~
    \`:(weld "ASK " n " = " (spud p.h) " " (trip url.h.h) " " (trip q.u.body.h.h))
  $(ops t.ops, a +.y, out (weld (flop cs) [(weld "TAKEN " n) out]))
=/  a0=agent:gall  +:~(on-init ag (bol ~zod ~2026.12.1))
`;
const log = [];                                        // every op so far: each eval replays the ledger from birth
function ledger(ops, extra = []) {
  log.push(...ops);
  const src = DRIVER + `^-  wall\n%+  weld\n  ^-  wall\n  :~  "."\n${extra.map((e) => '      ' + e).join('\n')}\n  ==\n%+  go  a0\n:~\n${log.map((l) => '  ' + l).join('\n')}\n==\n`;
  const t = Date.now();
  const p = spawnSync('python3', ['-I', `${REPO}/tools/ledger-eval.py`], { input: src, encoding: 'utf8', maxBuffer: 1 << 26 });
  if (p.status !== 0) throw new Error('the ledger eval failed:\n' + p.stderr);
  say(`  (ledger: ${log.length} steps replayed off-ship in ${Math.round((Date.now() - t) / 1000)} s)`);
  const by = {};
  for (const l of p.stdout.split('\n')) {
    const m = l.match(/^(TAKEN|REFUSED|PEEK|ASK|LIB) (.*?)(?: = (.*))?$/);
    if (!m) continue;
    if (m[1] === 'ASK') { const [, w, u, b] = m[3].match(/^(\S+) (\S+) (.*)$/); ((by[m[2]] ||= {}).asks ||= []).push({ wire: w, url: u, body: b }); }
    else Object.assign(by[m[2]] ||= {}, { how: m[1], text: m[3] || '' });
  }
  if (process.env.DEBUG_LEDGER) for (const [k, v] of Object.entries(by)) say(`    ${v.how} ${k} = ${v.text.slice(0, 900)}`);
  return by;
}
const taken = (L, w, what = w) => ok(L[w]?.how === 'TAKEN', `ledger takes: ${what}${L[w]?.how === 'REFUSED' ? '  -- REFUSED ' + L[w].text.slice(0, 300) : ''}`);
const refused = (L, w, re, what = w) => ok(L[w]?.how === 'REFUSED' && re.test(L[w].text), `ledger refuses: ${what}  ("${(L[w]?.text || L[w]?.how || 'no answer').match(re)?.[0] || (L[w]?.text || '').slice(0, 300)}")`);
const fields = (t) => Object.fromEntries(t.split(' ').slice(1).map((x) => x.split(/=(.*)/s).slice(0, 2)));

function pyCheck(line, f, contract) {                  // the second implementation: pure Python, no ethers, no Hoon
  const l = `PERMIT id=${f.id} to=${f.to} amount=${f.amount} id-hash=${f['id-hash']} deadline=${f.deadline} chain=${CHAIN} contract=${contract} digest=${f.digest} v=${f.v} r=${f.r} s=${f.s} signer=${S.address}`;
  const p = spawnSync('python3', ['-I', `${REPO}/tools/permit_check.py`, 'verify', '-'], { input: l + '\n', encoding: 'utf8' });
  ok(p.status === 0 && /^OK/m.test(p.stdout), `${line}: tools/permit_check.py rebuilds the digest and recovers the signer  (${p.stdout.trim().split('\n')[0].slice(0, 60)}...)`);
}

//  ---- what a contract said, by name ---------------------------------------
const why = (c, r) => { if (r.ok) return 'taken'; try { const e = c.iface.parseError(r.data); return e ? e.name : r.data; } catch { return r.data; } };
const args = (iface, fn, a) => iface.encodeFunctionData(fn, a);

async function main() {
  const base = await net.start();
  const t0 = run.t0 || (run.t0 = Math.floor(Date.now() / 1000)); save();
  const at = (i) => ethers.getCreateAddress({ from: D.address, nonce: net.nonce + i });
  const token = at(0), vault = at(1), dep = at(2);
  say(`FHLO escrow: Sepolia test, part 1 -- ${LIVE ? 'LIVE' : 'REHEARSAL (eth_simulateV1: nothing sent)'}`);
  say(`${new Date(t0 * 1000).toISOString()}  chain ${CHAIN}  head block ${base}`);
  say(`deployer ${D.address}\nsigner   ${S.address}\npause    ${P.address}\nwallet   ${W.address} (test recipient)`);
  say(`token    ${token}\nvault    ${vault}\ndeposit  ${dep}\n`);

  say('POINT 9 -- the keys');
  ok(new Set([D, S, P, W].map((x) => x.address)).size === 4, 'deployer, signer, pause and wallet are four different keys');
  for (const n of ['deployer', 'signer', 'pause', 'recipient']) ok((fs.statSync(`${KEYS}/sepolia-${n}.key`).mode & 0o77) === 0, `sepolia-${n}.key is readable by root only`);
  ok(spawnSync('git', ['-C', KEYS, 'rev-parse']).status !== 0, `${KEYS} is in no git repository`);
  const inRepo = [D, S, P, W].some((w) => spawnSync('git', ['-C', REPO, 'grep', '-qiF', '-f', '-'], { input: w.privateKey.slice(2) + '\n' }).status === 0);
  ok(!inRepo, 'none of the four keys is in this repo');

  //  ---- the ledger, from birth to a signed permit
  const AMT = 40n * ONE + 123456789n;                  // not a round number, on purpose
  const LOT = 6162n * ONE;
  const WINDOW = 7200, dl = t0 + WINDOW, past = t0 - 5;
  const linkText = (who, d) => `fhlo-link/1|${who}|link this wallet to this ship for FHLO escrow withdrawals and re-deposits|expires:${d}`;
  const wdText = (id, amt, to, d) => `fhlo-withdraw/1|${id}|${SHIP}|${amt}|to:${hx(to)}|expires:${d}`;
  const swText = (w, v, d) => `fhlo-switch/1|${w}|${v}|expires:${d}`;
  const linkSig = (w, who, d) => { const g = personal(w, linkText(who, d)); return `\`[${ud(d)} ${g.v} ${hx(g.r)} ${hx(g.s)}]`; };
  const asked = t0 - 600;                              // the request is made ten ledger-minutes ago; the hold is five
  const wd = (w, id, amt, sg) => ac(w, asked, `[%withdraw-request ${cord(id)} ${SHIP} ${ud(amt)} ${sg ? '`' + sigH(sg) : '~'} ${ud(dl)}]`);
  const sw = (w, on, k) => ad(w, asked, `[%switch %paused ${on ? '&' : '|'} ${ud(dl)} \`${sigH(personal(k, swText('paused', on ? 'on' : 'off', dl)))}]`);
  const good = personal(W, wdText('sepolia-w1', AMT, W.address, dl));

  const L1 = ledger([
    ad('roles', asked, `[%allow ${HOST} (silt \`(list role)\`~[%airdrop %top-up %withdrawal %deposit])]`),
    ad('rpc', asked, `[%set-rpc ${cord(RPC[0])}]`), ad('rpc2', asked, `[%set-rpc-2 ${cord(RPC[1])}]`),
    ad('token', asked, `[%set-token ${hx(token)}]`),
    ad('domain', asked, `[%set-permit-domain ${ud(CHAIN)} ${hx(vault)}]`),
    ad('deposit contract', asked, `[%set-deposit-contract ${hx(dep)}]`),
    ad('no-link list', asked, `[%set-no-link (silt \`(list @ux)\`~[${[token, vault, dep].map(hx).join(' ')}])]`),
    //  the person's wallet cannot sign its link message here, so its one withdrawal is taken with the two
    //  wallet-signature switches off and no hold, BEFORE both are turned on for everything that follows
    ad('links unsigned', asked, '[%set-link-sig |]'), ad('signer', asked, `[%set-withdrawal-signer \`${hx(S.privateKey)}]`),
    ad('window', asked, `[%set-permit-window (mul ${ud(WINDOW)} ~s1)]`),
    ac('claim p', asked, `[%claim-airdrop ${OTHER} &]`), ac('link p', asked, `[%link ${hx(PERSON)} ${OTHER} ~]`),
    ac('request p', asked, `[%withdraw-request 'sepolia-p1' ${OTHER} ${ud(PAMT)} ~ ${ud(dl)}]`),
    pk('permit p', asked, `/x/permit/${"'sepolia-p1'"}`, 'permit'),
    ad('links signed', asked, '[%set-link-sig &]'),
    ad('two keys', asked, '[%set-withdraw-sig &]'), ad('chain confirms', asked, '[%set-confirm-chain &]'),
    ad('hold 5m', asked, '[%set-hold ~m5]'),
    ad('caps', asked, `[%set-caps ${ud(50n * ONE)} ${ud(60n * ONE)}]`),
    ad('deposit on', asked, '[%set-deposit &]'),
    ad('switch key', asked, `[%set-switch-key \`${hx(P.address)}]`),
    pk('settings', asked, '/x/permit/settings'), pk('wallets', asked, '/x/totals'),
    ac('claim', asked, `[%claim-airdrop ${SHIP} &]`),
    ac('link zero', asked, `[%link 0x0 ${SHIP} ~]`),
    ...[['token', token], ['vault', vault], ['deposit', dep]].map(([n, x]) => ac(`link ${n}`, asked, `[%link ${hx(x)} ${SHIP} ~]`)),
    ac('link unsigned', asked, `[%link ${hx(W.address)} ${SHIP} ~]`),
    ac('link for another ship', asked, `[%link ${hx(W.address)} ${SHIP} ${linkSig(W, OTHER, dl)}]`),
    ac('link signed by a stranger', asked, `[%link ${hx(W.address)} ${SHIP} ${linkSig(D, SHIP, dl)}]`),
    ac('link expired', asked, `[%link ${hx(W.address)} ${SHIP} ${linkSig(W, SHIP, asked - 1)}]`),
    ac('link', asked, `[%link ${hx(W.address)} ${SHIP} ${linkSig(W, SHIP, dl)}]`),
    ac('link 2', asked, `[%link ${hx(D.address)} ${SHIP} ${linkSig(D, SHIP, dl)}]`),
    ad('pause by the host', asked, '[%set-paused &]'), sw('pause by the signer key', true, S), sw('pause by the pause key', true, P),
    wd('request while paused', 'sepolia-w1', AMT, good),
    sw('unpause by the signer key', false, S), sw('unpause by the pause key', false, P),
    wd('over the permit cap', 'sepolia-big', 51n * ONE, personal(W, wdText('sepolia-big', 51n * ONE, W.address, dl))),
    wd('unsigned request', 'sepolia-w1', AMT, null),
    wd('request signed for another amount', 'sepolia-w1', AMT + 1n, good),
    pk('player before', asked, `/x/balance/player/(scot %p ${SHIP})`),
    wd('request', 'sepolia-w1', AMT, good),
    pk('player after', asked, `/x/balance/player/(scot %p ${SHIP})`),
    pk('permit in the hold', asked, `/x/permit/${"'sepolia-w1'"}`, 'permit'),
    ac('issue in the hold', asked + 299, `[%withdraw-issue 'sepolia-w1']`),
    wd('over the day cap', 'sepolia-w2', 20n * ONE, personal(W, wdText('sepolia-w2', 20n * ONE, W.address, dl))),
    ac('issue', t0, `[%withdraw-issue 'sepolia-w1']`),
    pk('permit', t0, `/x/permit/${"'sepolia-w1'"}`, 'permit'),
    ac('confirm by hand', t0, `[%withdraw-confirm 'sepolia-w1']`),
    ac('expire early', t0 + 60, `[%withdraw-expire 'sepolia-w1']`),
    ad('reconcile vault', t0 + 60, `[%reconcile %w1 ${hx(vault)}]`),
  ], [
    `(weld "LIB used = " (trip (used-body ${hx(vault)} (permit-id 'sepolia-w1'))))`,
    `(weld "LIB held by deposit = " (trip (balance-body ${hx(token)} ${hx(dep)})))`,
    `(weld "LIB link text = " (trip (link-text ${SHIP} ${ud(dl)})))`,
  ]);
  for (const w of ['roles', 'rpc', 'rpc2', 'token', 'domain', 'deposit contract', 'no-link list', 'two keys', 'chain confirms', 'hold 5m', 'window', 'caps', 'deposit on', 'signer', 'switch key', 'claim', 'links unsigned', 'links signed', 'request p'])
    if (L1[w]?.how !== 'TAKEN') throw new Error(`the ledger did not take its setup: ${w}: ${L1[w]?.text}`);
  ok(!L1.settings.text.replace(/[.\s]/g, '').includes(S.privateKey.slice(2).replace(/^0+/, '')), 'the ledger’s permit settings do not show the signing key');
  const custody = BigInt(process.env.FHLO_CUSTODY || L1.wallets.text.match(/w1=\[base=([\d.]+)/)?.[1].replace(/\./g, '') || 0);
  if (!custody) throw new Error('no custody figure in ' + L1.wallets.text);

  say('\nPOINT 3 -- bad addresses are refused, and a link needs the wallet’s signature');
  refused(L1, 'link zero', /the zero address is not a wallet/, 'linking the zero address');
  for (const n of ['token', 'vault', 'deposit']) refused(L1, `link ${n}`, /is a contract address, not a wallet/, `linking the deployed ${n} contract`);
  refused(L1, 'link unsigned', /linked only after it signs/, 'a link with no signature');
  say('\nPOINT 11 -- the link message names the ship, the purpose and an expiry');
  eq(L1['link text'].text, linkText(SHIP, dl), 'the ledger’s message is the one the wallet signed');
  refused(L1, 'link for another ship', /was signed by 0x/, 'a signature naming another ship');
  refused(L1, 'link signed by a stranger', /was signed by 0x/, 'a signature from another wallet');
  refused(L1, 'link expired', /that link signature expired/, 'an expired signature');
  taken(L1, 'link', 'the wallet’s own signature (made by ethers signMessage)');
  say('\nPOINT 8 -- caps, and the pause on its own key');
  refused(L1, 'pause by the host', /signed|switch key/, 'the host flipping the pause unsigned');
  refused(L1, 'pause by the signer key', /not by the switch key/, 'the permit signer flipping the pause');
  taken(L1, 'pause by the pause key'); refused(L1, 'request while paused', /withdrawals are paused/, 'a withdrawal while paused');
  refused(L1, 'unpause by the signer key', /not by the switch key/); taken(L1, 'unpause by the pause key');
  refused(L1, 'over the permit cap', /one permit may be for at most/, '51 FHLO against a 50 permit cap');
  refused(L1, 'over the day cap', /at most \S+ in a day/, '20 more FHLO against a 60 day cap');
  say('\nPOINT 7 -- the balance is debited before anything is signed');
  refused(L1, 'unsigned request', /needs two keys/, 'a request the wallet did not sign');
  refused(L1, 'request signed for another amount', /its destination is pinned|A withdrawal's destination is pinned/, 'a signature for a different amount');
  taken(L1, 'request', 'the withdrawal request');
  const num = (t) => BigInt((t.match(/\d[\d.]*/) || ['0'])[0].replace(/\./g, ''));
  eq(num(L1['player before'].text), LOT, 'player balance before');
  eq(num(L1['player after'].text), LOT - AMT, 'player balance after the request');
  eq(L1['permit in the hold'].text, 'NONE', 'and at that moment no permit exists');
  refused(L1, 'issue in the hold', /waits out the hold first/, 'signing inside the hold');
  taken(L1, 'issue', 'signing after the hold');

  const f = fields(L1.permit.text), lower = (x) => x.toLowerCase();
  const dom = (o = {}) => ({ name: 'Fhloston Withdrawal', version: '1', chainId: CHAIN, verifyingContract: vault, ...o });
  const types = { Withdraw: [{ name: 'to', type: 'address' }, { name: 'amount', type: 'uint256' }, { name: 'id', type: 'bytes32' }, { name: 'deadline', type: 'uint256' }] };
  const msg = { to: W.address, amount: AMT, id: ethers.id('sepolia-w1'), deadline: BigInt(f.deadline) };
  const sig = ethers.Signature.from({ v: Number(f.v), r: f.r, s: f.s });
  say('\nPOINT 1 -- exact address and amount');
  eq(f.to, lower(W.address), 'the permit’s address, 20 bytes'); eq(f.amount, AMT, 'the permit’s amount');
  const good7 = [msg.to, msg.amount, msg.id, msg.deadline, sig.v, sig.r, sig.s];
  const data = args(Vault.iface, 'withdraw', good7);
  eq(data.slice(10, 74), '0'.repeat(24) + lower(W.address).slice(2), 'call data word 1: the address, 00-padded');
  eq(data.slice(74, 138), AMT.toString(16).padStart(64, '0'), 'call data word 2: the amount, 00-padded');
  eq(ethers.dataSlice(Vault.iface.encodeFunctionData('used', [msg.id]), 0), JSON.parse(L1.used.text).params[0].data, 'the ledger’s used(id) call data is ethers’');
  say('\nPOINTS 2 and 10 -- the ledger’s bytes against ethers.js ' + ethers.version);
  eq(f['id-hash'], msg.id, 'id hash'); eq(f.digest, ethers.TypedDataEncoder.hash(dom(), types, msg), 'EIP-712 digest');
  const mine = S.signingKey.sign(f.digest);
  ok(mine.r === f.r && mine.s === f.s && mine.v === Number(f.v), 'the signature, byte for byte what ethers signs');
  eq(ethers.verifyTypedData(dom(), types, msg, sig.serialized), S.address, 'ethers verifyTypedData recovers the signer');
  ok(BigInt(f.s) <= 0xfffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141n / 2n, 'low s');
  pyCheck('permit', f, vault);

  //  ---- the chain
  say('\nDEPLOY');
  const enc = (types, vals) => ethers.AbiCoder.defaultAbiCoder().encode(types, vals).slice(2);
  const supply = custody + 1000000n * ONE;
  const A1 = enc(['uint256'], [supply]), A2 = enc(['address', 'address'], [token, S.address]);
  const A3 = enc(['address', 'address', 'address'], [token, S.address, vault]);   // the deposit contract forwards to the vault
  const send = async (n, to, d) => { const r = await net.send(n, D, to, d); say(`  ${n}: ${r.hash}  gas ${r.gas}${r.block ? '  block ' + r.block : ''}`); return r; };
  await send('deploy TestFHLO', null, Token.bin + A1);
  await send('deploy FhloWithdrawal', null, Vault.bin + A2);
  await send('deploy FhloDeposit', null, Deposit.bin + A3);
  await send('fund the vault with the ledger’s custody figure', token, args(Token.iface, 'transfer', [vault, custody]));
  const view = async (c, addr, fn, a = []) => { const r = await net.call(D.address, addr, args(c.iface, fn, a)); if (!r.ok) throw new Error(`${fn}: ${why(c, r)}`); return c.iface.decodeFunctionResult(fn, r.data)[0]; };
  for (const [n, c, a, name] of [['vault', Vault, vault, 'Fhloston Withdrawal'], ['deposit', Deposit, dep, 'Fhloston Deposit']]) {
    eq(await view(c, a, 'token'), token, `${n}.token()`); eq(await view(c, a, 'signer'), S.address, `${n}.signer() is the test signer`);
    eq(await view(c, a, 'domainSeparator'), ethers.TypedDataEncoder.hashDomain(dom({ name, verifyingContract: a })), `${n}.domainSeparator() is ethers’, for chain ${CHAIN}`);
  }
  if (LIVE) for (const [c, a, A] of [[Vault, vault, A2], [Deposit, dep, A3]]) await verify(c, a, A);

  say('\nPOINT 2 on chain'); eq(await view(Vault, vault, 'digest', [msg.to, msg.amount, msg.id, msg.deadline]), f.digest, 'vault.digest() is the ledger’s digest');

  say('\nPOINTS 3, 6 and 10 on chain -- what the deployed vault refuses');
  const by = (d, m, k = S) => { const g = ethers.Signature.from(k.signingKey.sign(ethers.TypedDataEncoder.hash(d, types, m))); return [m.to, m.amount, m.id, m.deadline, g.v, g.r, g.s]; };
  const N = 0xfffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141n;
  const zero = { ...msg, to: ethers.ZeroAddress }, old = { ...msg, deadline: BigInt(past) }, none = { ...msg, amount: 0n };
  const tryV = async (what, a, want) => eq(why(Vault, await net.call(D.address, vault, args(Vault.iface, 'withdraw', a))), want, what);
  //  a run picked up after the payment has these in its first log: the id is spent now, and that answers first
  if (!run.txs['withdraw, submitted by the deployer']) {
    await tryV('a permit to the zero address', by(dom(), zero), 'ZeroAddress');
    await tryV('a permit for zero', by(dom(), none), 'ZeroAmount');
    await tryV('one base unit more than was signed', [msg.to, AMT + 1n, ...good7.slice(2)], 'WrongSigner');
    await tryV('another address than was signed', [D.address, ...good7.slice(1)], 'WrongSigner');
    await tryV('the same permit signed for mainnet, chain id 1', by(dom({ chainId: 1 }), msg), 'WrongSigner');
    await tryV('the same permit signed for the deposit contract', by(dom({ verifyingContract: dep }), msg), 'WrongSigner');
    await tryV('a permit signed by the pause key', by(dom(), msg, P), 'WrongSigner');
    await tryV('a permit already past its deadline', by(dom(), old), 'PermitExpired');
    await tryV('the high-s twin of the good signature', [...good7.slice(0, 4), sig.v === 27 ? 28 : 27, sig.r, ethers.toBeHex(N - BigInt(sig.s), 32)], 'ECDSAInvalidSignatureS');
  } else say('  (already run before the payment: see the first log)');

  say('\nPOINT 5 -- what both nodes say the vault holds, before the payment');
  const recAsks = L1['reconcile vault'].asks;
  eq(recAsks?.map((a) => a.url).join(' '), RPC.join(' '), 'the ledger asks two different nodes');
  const ask = async (asks) => Promise.all(asks.map(async (a, i) => ({ wire: a.wire, body: await net.reply(i, a.body) })));
  const rec = run.rec || (run.rec = await ask(recAsks)); save();
  for (const [i, r] of rec.entries()) eq(BigInt(JSON.parse(r.body).result), custody, `node ${i + 1}: balanceOf(vault)`);

  say('\nPOINTS 1 and 4 on chain -- the payment');
  const usedAsk = [0, 1].map((i) => ({ wire: '', body: L1.used.text }));
  const before = run.before ? BigInt(run.before) : await view(Token, token, 'balanceOf', [W.address]);
  run.before = String(before); save();
  const paid = await send('withdraw, submitted by the deployer', vault, data);
  const ev = paid.logs.map((l) => { try { return Vault.iface.parseLog(l); } catch { return null; } }).find((e) => e?.name === 'Withdrawn');
  eq(ev?.args.to, W.address, 'Withdrawn names the wallet'); eq(ev?.args.amount, AMT, 'Withdrawn names the amount'); eq(ev?.args.id, msg.id, 'Withdrawn names the ledger’s id');
  eq(await view(Token, token, 'balanceOf', [W.address]) - before, AMT, 'the wallet’s balance rose by exactly that');
  await tryV('the same permit a second time', good7, 'PermitUsed');
  say('\nA WITHDRAWAL TO THE PERSON’S OWN WALLET (destination only: it signed nothing, and the deployer submits)');
  const q = fields(L1['permit p'].text);
  eq(q.to, lower(PERSON), 'the permit names that wallet'); pyCheck('its permit', q, vault);
  const pb = run.pb ? BigInt(run.pb) : await view(Token, token, 'balanceOf', [PERSON]); run.pb = String(pb); save();
  await send('withdraw to the person’s wallet', vault, args(Vault.iface, 'withdraw', [q.to, BigInt(q.amount), q['id-hash'], BigInt(q.deadline), Number(q.v), q.r, q.s]));
  eq(await view(Token, token, 'balanceOf', [PERSON]) - pb, PAMT, 'its balance rose by exactly the amount');
  const word = (b) => { try { return BigInt(JSON.parse(b).result) === 1n ? 'true' : 'false'; } catch { return 'unreadable'; } };
  //  the ledger reads the FINALIZED block, so just after the payment its own question is still answered no
  const early = run.early || (run.early = LIVE ? await ask(usedAsk) : [{ wire: '', body: `{"jsonrpc":"2.0","id":1,"result":"0x${'0'.repeat(64)}"}` }]); save();
  if (LIVE) ok(early.every((e) => word(e.body) !== 'true'), `paid, but not final: neither node tells the ledger "paid"  (${early.map((e) => word(e.body)).join(', ')}; unreadable = the vault itself was not in the finalized block yet)`);
  await net.finality();
  const late = await ask(usedAsk);
  eq(late.map((e) => word(e.body)).join(' '), 'true true', `${LIVE ? 'once finalized' : '(simulated)'}: both nodes say used(id)`);
  const wrong = await ask([0, 1].map(() => ({ wire: '', body: L1['held by deposit'].text })));

  //  ---- the ledger reads the chain
  const tick = dl + 3600 + 60;
  const ew = (n) => `/expire/(scot %t 'sepolia-w1')/${n}`, rw = (n) => `/reconcile/(scot %t 'w1')/${n}`;
  const DEP = 7n * ONE + 3n, chainEnd = tick + 1010;
  const L2 = ledger([
    nt('reconcile one', t0 + 61, rw('one'), rec[0].body), nt('reconcile two', t0 + 62, rw('two'), rec[1].body),
    pk('journal 1', t0 + 62, '/x/journal/2'), pk('status 1', t0 + 62, '/x/status'),
    ac('expire a', tick, `[%withdraw-expire 'sepolia-w1']`),
    nt('split one', tick + 1, ew('one'), early[0].body), nt('split two', tick + 2, ew('two'), late[1].body),
    pk('pending after a split', tick + 2, '/x/totals'), pk('notices 1', tick + 2, '/x/notices'),
    ac('expire b', tick + 1000, `[%withdraw-expire 'sepolia-w1']`),
    nt('final one', tick + 1001, ew('one'), late[0].body), pk('half an answer', tick + 1001, '/x/totals'),
    nt('final two', tick + 1002, ew('two'), late[1].body), pk('done', tick + 1002, '/x/totals'), pk('journal 2', tick + 1002, '/x/journal/2'),
    ac('deposit request', chainEnd, `[%deposit-request 'sepolia-d1' ${SHIP} ${ud(DEP)} ${hx(D.address)}]`),
    pk('deposit permit', chainEnd, `/x/vault/deposit/${"'sepolia-d1'"}`, 'permit'),
    ac('deposit check', chainEnd + 60, `[%deposit-check 'sepolia-d1']`),
  ]);
  say('\nPOINT 5 -- the ledger reads those answers');
  ok(/w1-agrees-/.test(L2['journal 1'].text), 'both nodes agree with the books, and the ledger journals w1-agrees');
  say('\nPOINT 4 -- done only on the chain’s word');
  refused(L1, 'confirm by hand', /goes final only on the chain's answer/, 'an operator saying "paid"');
  refused(L1, 'expire early', /nothing expires early/, 'giving the money back while the permit is live');
  ok(/THE TWO NODES DISAGREED/.test(L2['notices 1'].text), 'one node’s early answer with the other’s final "yes": it says the nodes disagreed');
  const out = (t) => BigInt(t.match(/withdrawn=\[base=([\d.]+)/)[1].replace(/\./g, ''));
  eq(out(L2['pending after a split'].text), 0n, 'and nothing is booked out');
  eq(out(L2['half an answer'].text), 0n, 'nor on one node’s answer alone');
  eq(out(L2.done.text), AMT, 'both final answers agree: exactly the amount is booked out');
  ok(/withdraw-confirm/.test(L2['journal 2'].text), 'journalled as %withdraw-confirm');

  say('\nTHE DEPOSIT ROAD (the ledger’s permit, the deployer’s own tokens)');
  taken(L2, 'deposit request');
  const g = fields(L2['deposit permit'].text);
  const dtypes = { Deposit: [{ name: 'from', type: 'address' }, { name: 'amount', type: 'uint256' }, { name: 'id', type: 'bytes32' }, { name: 'deadline', type: 'uint256' }] };
  const dm = { from: D.address, amount: DEP, id: ethers.id('sepolia-d1'), deadline: BigInt(g.deadline) }, ddom = dom({ name: 'Fhloston Deposit', verifyingContract: dep });
  eq(g.digest, ethers.TypedDataEncoder.hash(ddom, dtypes, dm), 'the deposit digest is ethers’');
  eq(ethers.verifyTypedData(ddom, dtypes, dm, ethers.Signature.from({ v: Number(g.v), r: g.r, s: g.s }).serialized), S.address, 'verifyTypedData recovers the signer');
  const d7 = [dm.from, dm.amount, dm.id, dm.deadline, Number(g.v), g.r, g.s];
  const tryD = async (what, from, a, want) => eq(why(Deposit, await net.call(from, dep, args(Deposit.iface, 'deposit', a))), want, what);
  if (!run.txs['deposit']) {
    await tryD('a stranger spending the deployer’s deposit permit', W.address, d7, 'NotTheDepositor');
    await tryD('the withdrawal permit shown to the deposit contract', W.address, good7, 'WrongSigner');
    await tryD('one unit more than was signed', D.address, [dm.from, DEP + 1n, ...d7.slice(2)], 'WrongSigner');
  }
  await send('approve', token, args(Token.iface, 'approve', [dep, DEP]));
  await send('deposit', dep, args(Deposit.iface, 'deposit', d7));
  const c1 = await view(Deposit, dep, 'confirms', [dm.id]);
  ok(c1 >= 1n, `confirms(id) just after: ${c1}`);
  await tryD('the same deposit permit twice', D.address, d7, 'PermitUsed');
  const shallow = run.shallow || (run.shallow = await ask(L2['deposit check'].asks)); save();
  await net.deeper(14);
  //  each node may be a block apart, and the ledger wants the same word from both: ask until they agree
  let deep; for (let i = 0; i < 10; i++) { deep = await ask(L2['deposit check'].asks); if (JSON.parse(deep[0].body).result === JSON.parse(deep[1].body).result) break; await sleep(3000); }
  const xw = (n) => `/deposit/(scot %t 'sepolia-d1')/${n}`;
  const same = BigInt(JSON.parse(shallow[0].body).result);
  const L3 = ledger([
    nt('shallow one', chainEnd + 61, xw('one'), shallow[0].body), nt('shallow two', chainEnd + 62, xw('two'), shallow[0].body),
    pk('player shallow', chainEnd + 62, `/x/balance/player/(scot %p ${SHIP})`),
    ac('deposit check 2', chainEnd + 5000, `[%deposit-check 'sepolia-d1']`),
    nt('deep one', chainEnd + 5001, xw('one'), deep[0].body), nt('deep two', chainEnd + 5002, xw('two'), deep[1].body),
    pk('player deep', chainEnd + 5002, `/x/balance/player/(scot %p ${SHIP})`),
    ad('reconcile the wrong wallet', chainEnd + 6000, `[%reconcile %w1 ${hx(dep)}]`),
    nt('wrong one', chainEnd + 6001, rw('one'), wrong[0].body), nt('wrong two', chainEnd + 6002, rw('two'), wrong[1].body),
    pk('status 2', chainEnd + 6002, '/x/status'), pk('notices 2', chainEnd + 6002, '/x/notices'),
    ac('request while frozen', chainEnd + 6003, `[%withdraw-request 'sepolia-w3' ${SHIP} ${ud(ONE)} ~ ${ud(dl)}]`),
    ad('resume while frozen', chainEnd + 6004, '[%resume ~]'),
  ]);
  eq(num(L3['player shallow'].text), LOT - AMT, `at depth ${same} the ledger credits nothing`);
  eq(num(L3['player deep'].text), LOT - AMT + DEP, `at depth ${BigInt(JSON.parse(deep[0].body).result)} it credits exactly the deposit`);
  say('\nPOINT 5 -- a mismatch freezes (both nodes truly say this wallet holds less than the books)');
  ok(/THE CHAIN DISAGREES about w1/.test(L3['notices 2'].text), 'the notice for Mike is filed');
  ok(/I2 solvency/.test(L3['status 2'].text), 'the ledger is frozen on I2 solvency');
  refused(L3, 'request while frozen', /ledger is halted/, 'a withdrawal while frozen');
  refused(L3, 'resume while frozen', /cannot resume/, 'resuming while it cannot cover what it owes');

  if (LIVE) { say(''); for (const [n, a] of [['token', token], ['vault', vault], ['deposit', dep]]) say(`${n}: https://sepolia.etherscan.io/address/${a}`); say(`deployer has ${ethers.formatEther(await prov[0].getBalance(D.address))} Sepolia ETH left`); }
  say(`\n${pass} passed, ${fail} failed -- ${fail ? 'FAIL' : 'ALL PASS'}${LIVE ? '' : ' (REHEARSAL: nothing was sent to the chain)'}`);
  process.exit(fail ? 1 : 0);
}

//  Sourcify needs no account.  Verifying publishes the contracts' source, which is what verifying is.
async function verify(c, address, ctor) {
  const host = 'https://sourcify.dev/server/v2', name = c.id.split(':')[1];
  const have = async () => { const r = await fetch(`${host}/contract/${CHAIN}/${address}`); return r.ok ? (await r.json()).match : null; };
  let m = await retry(have);
  if (!m) {
    const r = await fetch(`${host}/verify/${CHAIN}/${address}`, { method: 'POST', headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ stdJsonInput: c.input, compilerVersion: '0.8.24+commit.e11b9ed9', contractIdentifier: c.id }) });
    if (!r.ok && r.status !== 409) say(`  ${name}: Sourcify answered ${r.status} ${(await r.text()).slice(0, 200)}`);
    for (let i = 0; i < 20 && !m; i++) { await sleep(5000); m = await retry(have); }
  }
  ok(!!m, `${name} verified on Sourcify: ${m}  https://repo.sourcify.dev/${CHAIN}/${address}`);
}

main().catch((e) => { console.log('STOPPED: ' + (e.stack || e)); process.exit(1); });
