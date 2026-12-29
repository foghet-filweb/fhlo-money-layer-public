//  withdrawal-v2-test.mjs -- unit tests for contracts/v2/FhloWithdrawal.sol (v2: the
//  signer list, the verifier slot, the Safe admin, the 48-hour rounds, the
//  pause that stops new permits only, and retirement that still pays).
//
//  Everything runs in an in-memory EVM (@ethereumjs/vm) inside this process
//  and dies with it: no chain, no RPC endpoint, no transaction anyone else
//  sees.  The admin is a REAL Safe 1.4.1 (3-of-5), deployed in memory from the
//  @safe-global/safe-contracts build artifacts.  Every key is made at random
//  by this run (ethers.Wallet.createRandom) and never written anywhere: no
//  key, test or otherwise, lives in the repo.
//
//  Setup, user level, no sudo:
//      mkdir -p /tmp/fhlo-evm && cd /tmp/fhlo-evm && npm init -y
//      npm install solc@0.8.24 @openzeppelin/contracts@5.6.1 ethers@6 \
//                  @ethereumjs/vm @ethereumjs/common @ethereumjs/util
//      npm install --legacy-peer-deps @safe-global/safe-contracts@1.4.1
//      NODE_PATH=$PWD/node_modules node /path/to/fhlo-escrow/tools/withdrawal-v2-test.mjs \
//          /path/to/fhlo-escrow $PWD/node_modules
//
//  argv[2] the repo root, argv[3] the node_modules directory.  Prints one line
//  per check and ALL PASS or a count of failures; exits non-zero on any failure.

import fs from 'fs';
import path from 'path';
import { createRequire } from 'module';
import { pathToFileURL } from 'url';

const REPO = process.argv[2] || '/path/to/fhlo-escrow';
const NM = process.argv[3] || path.join(process.cwd(), 'node_modules');
const require_ = createRequire(path.join(NM, 'noop.js'));

const solc = require_('solc');
const { ethers } = require_('ethers');
const esm = (pkg) => import(pathToFileURL(path.join(NM, pkg, 'dist/esm/index.js')).href);
const { createVM } = await esm('@ethereumjs/vm');
const { Common, Mainnet, Hardfork } = await esm('@ethereumjs/common');
const { hexToBytes, bytesToHex, createAddressFromString, createAccount } =
  await esm('@ethereumjs/util');

let pass = 0, fail = 0;
const ok = (b, what) => { if (b) { pass++; console.log('  PASS  ' + what); }
                          else   { fail++; console.log('  FAIL  ' + what); } };
const eq = (a, b, what) => ok(String(a) === String(b),
                              what + '  (' + String(a) + (String(a) === String(b) ? '' : ' != ' + String(b)) + ')');
const reverts = (r, name, what) => ok(r.revert === name,
                                      what + '  (' + (r.revert ? 'reverted ' + r.revert : 'did NOT revert') + ')');
const goes = (r, what) => ok(!r.revert, what + (r.revert ? '  (reverted ' + r.revert + ')' : ''));
const section = (s) => { console.log(''); console.log(s); };

//  ---- compile ------------------------------------------------------------

//  source names are paths under contracts/, so "../X.sol" from test/ resolves
function compile(file) {
  const name = path.relative(path.join(REPO, 'contracts'), file);
  const input = {
    language: 'Solidity',
    sources: { [name]: { content: fs.readFileSync(file, 'utf8') } },
    settings: {
      optimizer: { enabled: true, runs: 200 }, evmVersion: 'cancun',
      outputSelection: { '*': { '*': ['abi', 'evm.bytecode.object'] } }
    }
  };
  const out = JSON.parse(solc.compile(JSON.stringify(input), {
    import: (p) => {
      try {
        const q = p.startsWith('@') ? path.join(NM, p) : path.join(REPO, 'contracts', p);
        return { contents: fs.readFileSync(q, 'utf8') };
      } catch (e) { return { error: 'not found: ' + p }; }
    }
  }));
  const warn = [];
  for (const e of (out.errors || [])) {
    if (e.severity === 'error') throw new Error(e.formattedMessage);
    warn.push(e.formattedMessage.split('\n')[0]);
  }
  const res = { warnings: warn };
  for (const f of Object.keys(out.contracts)) for (const c of Object.keys(out.contracts[f]))
    res[c] = { abi: out.contracts[f][c].abi, bin: out.contracts[f][c].evm.bytecode.object };
  return res;
}

const C = path.join(REPO, 'contracts');
const vaultC = compile(path.join(C, 'v2/FhloWithdrawal.sol'));
const ecdsaC = compile(path.join(C, 'v2/EcdsaVerifier.sol'));
const mockC = compile(path.join(C, 'v2/test/MockSlotVerifier.sol'));
const tokC = compile(path.join(C, 'test/MockFHLO.sol'));
const V = vaultC.FhloWithdrawal, EV = ecdsaC.EcdsaVerifier, MV = mockC.MockSlotVerifier, TK = tokC.MockFHLO;
const SAFE_ART = path.join(NM, '@safe-global/safe-contracts/build/artifacts/contracts');
const art = (p) => JSON.parse(fs.readFileSync(path.join(SAFE_ART, p), 'utf8'));
const SAFE = art('Safe.sol/Safe.json');
const FACTORY = art('proxies/SafeProxyFactory.sol/SafeProxyFactory.json');
console.log('compiler ' + solc.version() + '; Safe artifacts ' + SAFE.contractName + ' 1.4.1');

//  ---- the players: all random, all this run only --------------------------

const rnd = () => ethers.Wallet.createRandom();
const ESCROW = rnd();          // the ledger's withdrawal key (signer 0)
const STRANGER = rnd();
const PLAYER = rnd().address;
const THIEF = rnd().address;
const DEPLOYER = rnd();
const OWNERS = [rnd(), rnd(), rnd(), rnd(), rnd()];    // the Safe's 5 holders

const common = new Common({ chain: Mainnet, hardfork: Hardfork.Cancun });
const vm = await createVM({ common });
const addr = (h) => createAddressFromString(h.toLowerCase());
for (const w of [ESCROW, STRANGER, DEPLOYER, ...OWNERS])
  await vm.stateManager.putAccount(addr(w.address), createAccount({ nonce: 0n, balance: 10n ** 20n }));

let NOW = 1_800_000_000n;
let blockNumber = 1n;
const runCall = async (opts) => vm.evm.runCall({
  ...opts, block: { header: { number: blockNumber, timestamp: NOW,
                              gasLimit: 30_000_000n, baseFeePerGas: 0n,
                              coinbase: addr(PLAYER), difficulty: 0n,
                              prevRandao: new Uint8Array(32),
                              getBlobGasPrice: () => 0n } },
  gasLimit: 15_000_000n
});

async function deploy(bin, args, abi, from) {
  const iface = new ethers.Interface(abi);
  const data = bin.replace(/^0x/, '') + (args.length ? iface.encodeDeploy(args).slice(2) : '');
  const r = await runCall({ caller: addr(from), data: hexToBytes('0x' + data) });
  if (r.execResult.exceptionError) return { revert: decodeRevert(iface, r) };
  return { address: r.createdAddress.toString() };
}

function decodeRevert(iface, r) {
  const rv = bytesToHex(r.execResult.returnValue);
  if (rv && rv.length >= 10) {
    if (rv.startsWith('0x08c379a0'))
      return ethers.AbiCoder.defaultAbiCoder().decode(['string'], '0x' + rv.slice(10))[0];
    try { return iface.parseError(rv).name; } catch (e) {}
  }
  return r.execResult.exceptionError.error;
}

async function call(to, abi, fn, args, from) {
  const iface = new ethers.Interface(abi);
  const r = await runCall({ caller: addr(from), to: addr(to),
                            data: hexToBytes(iface.encodeFunctionData(fn, args)) });
  if (r.execResult.exceptionError) return { revert: decodeRevert(iface, r) };
  const rv = bytesToHex(r.execResult.returnValue);
  const outs = iface.getFunction(fn).outputs;
  const logs = (r.execResult.logs || []).map(([a, topics, data]) =>
    ({ address: bytesToHex(a), topics: topics.map(bytesToHex), data: bytesToHex(data) }));
  return { value: outs.length ? iface.decodeFunctionResult(fn, rv) : null, logs };
}
const view = async (to, abi, fn, args = []) => (await call(to, abi, fn, args, STRANGER.address)).value;

const VI = new ethers.Interface(V.abi);
const events = (r) => (r.logs || []).map((l) => { try { return VI.parseLog(l); } catch (e) { return null; } })
                                    .filter(Boolean);
const eventNames = (r) => events(r).map((e) => e.name).join(',');

//  ---- permits and Merkle roots, the way the ledger would build them -------

let DOMAIN;
const WTYPES = { Withdraw: [ { name: 'to', type: 'address' }, { name: 'amount', type: 'uint256' },
                             { name: 'id', type: 'bytes32' }, { name: 'deadline', type: 'uint256' } ] };
const AMT = 40n * 10n ** 18n;
let idn = 0;
const permit = (to = PLAYER, amount = AMT, deadline = NOW + 7n * 86400n) =>
  ({ to, amount, id: ethers.id('fhlo-wd-' + (++idn)), deadline });
const digestOf = (p) => ethers.TypedDataEncoder.hash(DOMAIN, WTYPES, p);
const ecdsaSig = (w, p) => w.signingKey.sign(digestOf(p));                 // ethers Signature
const sigBytes = (s) => ethers.concat([s.r, s.s, ethers.toBeHex(s.v, 1)]); // r||s||v
const leaf = (sid, p) => ethers.keccak256(ethers.keccak256(
  ethers.AbiCoder.defaultAbiCoder().encode(['uint32', 'bytes32'], [sid, digestOf(p)])));
const hpair = (a, b) => ethers.keccak256(a.toLowerCase() < b.toLowerCase() ? ethers.concat([a, b])
                                                                         : ethers.concat([b, a]));
function tree(leaves) {         // OpenZeppelin MerkleProof shape: sorted pairs, odd node carried up
  const layers = [leaves.slice()];
  while (layers[layers.length - 1].length > 1) {
    const l = layers[layers.length - 1], up = [];
    for (let i = 0; i < l.length; i += 2) up.push(i + 1 < l.length ? hpair(l[i], l[i + 1]) : l[i]);
    layers.push(up);
  }
  return {
    root: layers[layers.length - 1][0],
    proof: (lf) => {
      let i = layers[0].indexOf(lf); const pr = [];
      if (i < 0) throw new Error('leaf not in tree');
      for (let k = 0; k < layers.length - 1; k++) {
        const sib = i ^ 1;
        if (sib < layers[k].length) pr.push(layers[k][sib]);
        i >>= 1;
      }
      return pr;
    }
  };
}

//  ---- deploy: token, signer 0's verifier, a real 3-of-5 Safe, the vault ---

const T = (await deploy(TK.bin, [], TK.abi, DEPLOYER.address)).address;
const EV0 = (await deploy(EV.bin, [ESCROW.address], EV.abi, DEPLOYER.address)).address;

const singleton = (await deploy(SAFE.bytecode, [], SAFE.abi, DEPLOYER.address)).address;
const factory = (await deploy(FACTORY.bytecode, [], FACTORY.abi, DEPLOYER.address)).address;
const SI = new ethers.Interface(SAFE.abi);
const owners = OWNERS.slice().sort((a, b) => (BigInt(a.address) < BigInt(b.address) ? -1 : 1));
const init = SI.encodeFunctionData('setup', [owners.map((w) => w.address), 3, ethers.ZeroAddress, '0x',
                                             ethers.ZeroAddress, ethers.ZeroAddress, 0, ethers.ZeroAddress]);
const made = await call(factory, FACTORY.abi, 'createProxyWithNonce', [singleton, init, 1], DEPLOYER.address);
const SAFE_ADDR = made.value[0];

const vaultArgs = [T, SAFE_ADDR, EV0];
const VAULT = (await deploy(V.bin, vaultArgs, V.abi, DEPLOYER.address)).address;
DOMAIN = { name: 'Fhloston Withdrawal', version: '1', chainId: 1, verifyingContract: VAULT };
await call(T, TK.abi, 'mint', [VAULT, AMT * 1000n], DEPLOYER.address);
console.log('deployed in memory only: token, EcdsaVerifier, Safe 3-of-5, vault ' + VAULT);

//  The Safe, driven the way its holders would: each signs the Safe's own
//  transaction hash from their own key; the Safe checks `threshold` of them.
async function safeExec(to, data, signers) {
  const nonce = (await view(SAFE_ADDR, SAFE.abi, 'nonce'))[0];
  const h = (await view(SAFE_ADDR, SAFE.abi, 'getTransactionHash',
                        [to, 0, data, 0, 0, 0, 0, ethers.ZeroAddress, ethers.ZeroAddress, nonce]))[0];
  const sorted = signers.slice().sort((a, b) => (BigInt(a.address) < BigInt(b.address) ? -1 : 1));
  const sigs = ethers.concat(sorted.map((w) => { const s = w.signingKey.sign(h);
                                                 return ethers.concat([s.r, s.s, ethers.toBeHex(s.v, 1)]); }));
  const r = await call(SAFE_ADDR, SAFE.abi, 'execTransaction',
                       [to, 0, data, 0, 0, 0, 0, ethers.ZeroAddress, ethers.ZeroAddress, sigs],
                       STRANGER.address);
  //  Safe 1.4.1 with safeTxGas = 0 and gasPrice = 0 reverts the whole
  //  execTransaction with GS013 when the inner call fails
  if (r.revert === 'GS013') return { revert: 'inner call failed' };
  if (r.revert) return r;
  //  (with safeTxGas set it would not revert: it emits ExecutionFailure) when the inner call fails: it emits ExecutionFailure
  const failed = r.logs.some((l) => l.topics[0] === SI.getEvent('ExecutionFailure').topicHash);
  return failed ? { revert: 'inner call failed', logs: r.logs } : r;
}
const three = () => [OWNERS[0], OWNERS[2], OWNERS[4]];
const asAdmin = (fn, args, who = three()) => safeExec(VAULT, VI.encodeFunctionData(fn, args), who);

const ZERO = ethers.ZeroHash;
const OP = { AddSigner: 0, RetireSigner: 1, AddRetiredRoot: 2, AddPauseRoot: 3, Unpause: 4 };
const ch = (op, signerId = 0, verifier = ethers.ZeroAddress, root = ZERO) => [op, signerId, verifier, root];

async function proposeRound(changes) {
  const r = await asAdmin('propose', [changes]);
  if (r.revert) return r;
  const ev = (r.logs || []).map((l) => { try { return VI.parseLog(l); } catch (e) { return null; } })
                   .find((e) => e && e.name === 'RoundProposed');
  return { ...r, roundId: ev.args.roundId, eta: ev.args.eta, hash: ev.args.hash };
}
const execRound = (id, changes, from = STRANGER.address) =>
  call(VAULT, V.abi, 'execute', [id, changes], from);
async function passRound(changes) {      // propose, wait out the delay, execute
  const p = await proposeRound(changes);
  if (p.revert) return p;
  NOW = p.eta; blockNumber++;
  return execRound(p.roundId, changes);
}

const pay8 = (sid, p, sig, rp = [], pp = [], from = STRANGER.address) =>
  call(VAULT, V.abi, 'withdraw(uint32,address,uint256,bytes32,uint256,bytes,bytes32[],bytes32[])',
       [sid, p.to, p.amount, p.id, p.deadline, sig, rp, pp], from);
const pay7 = (p, s, from = STRANGER.address) =>
  call(VAULT, V.abi, 'withdraw(address,uint256,bytes32,uint256,uint8,bytes32,bytes32)',
       [p.to, p.amount, p.id, p.deadline, s.v, s.r, s.s], from);
const bal = async (a) => (await view(T, TK.abi, 'balanceOf', [a]))[0];

//  ======================================================================

section('compile');
eq(vaultC.warnings.length + ecdsaC.warnings.length, 0, 'FhloWithdrawal and EcdsaVerifier compile with no warnings');

section('what did not change: the ledger\'s permit is byte-for-byte v1\'s');
{
  eq((await view(VAULT, V.abi, 'WITHDRAW_TYPEHASH'))[0],
     ethers.id('Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline)'),
     'WITHDRAW_TYPEHASH is keccak of v1\'s Withdraw type');
  eq((await view(VAULT, V.abi, 'domainSeparator'))[0], ethers.TypedDataEncoder.hashDomain(DOMAIN),
     'domain is still ("Fhloston Withdrawal", "1"), as ethers computes it');
  const p = permit();
  eq((await view(VAULT, V.abi, 'digest', [p.to, p.amount, p.id, p.deadline]))[0], digestOf(p),
     'digest() is what a wallet signs for v1\'s Withdraw struct');
  eq((await view(VAULT, V.abi, 'leafOf', [3, p.to, p.amount, p.id, p.deadline]))[0], leaf(3, p),
     'leafOf() = keccak(keccak(abi.encode(signerId, digest))), as the ledger will build it');
  eq(VI.getEvent('Withdrawn').topicHash, ethers.id('Withdrawn(bytes32,address,uint256)'),
     'the Withdrawn event the reconcile thread reads is unchanged');
}

section('the deploy');
{
  eq((await view(VAULT, V.abi, 'admin'))[0], SAFE_ADDR, 'admin is the Safe');
  eq((await view(SAFE_ADDR, SAFE.abi, 'getThreshold'))[0], 3n, 'the Safe is 3-of-...');
  eq((await view(SAFE_ADDR, SAFE.abi, 'getOwners'))[0].length, 5, '...-5');
  const s0 = await view(VAULT, V.abi, 'signer(uint32)', [0]);
  eq((await view(VAULT, V.abi, 'signer()'))[0], ESCROW.address, 'signer() with no argument is the escrow key, as FhloAuction asks');
  eq(s0[0].toLowerCase(), EV0.toLowerCase(), 'signer 0 is the escrow key\'s EcdsaVerifier');
  eq(s0[1], 1n, 'signer 0 is Active');
  eq((await view(VAULT, V.abi, 'signerCount'))[0], 1n, 'one signer');
  eq((await view(VAULT, V.abi, 'DELAY'))[0], 172800n, 'DELAY is 48 hours');
  eq((await view(VAULT, V.abi, 'GRACE'))[0], 604800n, 'GRACE is 7 days');
  reverts(await deploy(V.bin, [T, ethers.ZeroAddress, EV0], V.abi, DEPLOYER.address), 'ZeroAddress',
          'no deploy with a zero admin');
  reverts(await deploy(V.bin, [T, EV0, EV0], V.abi, DEPLOYER.address), 'BadChange',
          'no deploy with the admin the same address as the signer');
  reverts(await deploy(V.bin, [T, SAFE_ADDR, ESCROW.address], V.abi, DEPLOYER.address), 'NoCode',
          'no deploy with a bare key as verifier (the slot takes a verifier contract)');
}

section('what the admin can and cannot do');
{
  const fns = VI.fragments.filter((f) => f.type === 'function' && !['view', 'pure'].includes(f.stateMutability))
                          .map((f) => f.format('sighash')).sort();
  eq(fns.join(' '),
     ['cancel(uint256)', 'execute(uint256,(uint8,uint32,address,bytes32)[])', 'pause(bytes32)',
      'propose((uint8,uint32,address,bytes32)[])',
      'withdraw(address,uint256,bytes32,uint256,uint8,bytes32,bytes32)',
      'withdraw(uint32,address,uint256,bytes32,uint256,bytes,bytes32[],bytes32[])'].sort().join(' '),
     'the only writing calls are cancel, execute, pause, propose and the two withdraws -- no arm moves tokens');
  const ch1 = [ch(OP.Unpause)];
  reverts(await call(VAULT, V.abi, 'pause', [ZERO], ESCROW.address), 'NotAdmin', 'the escrow signer cannot pause');
  reverts(await call(VAULT, V.abi, 'pause', [ZERO], OWNERS[0].address), 'NotAdmin', 'one Safe holder alone cannot pause');
  reverts(await call(VAULT, V.abi, 'propose', [ch1], STRANGER.address), 'NotAdmin', 'a stranger cannot propose');
  reverts(await call(VAULT, V.abi, 'cancel', [0], ESCROW.address), 'NotAdmin', 'the escrow signer cannot cancel');
  reverts(await asAdmin('pause', [ZERO], [OWNERS[1], OWNERS[3]]), 'GS020', 'two of five Safe holders cannot act (GS020)');
  const p = permit(SAFE_ADDR);
  reverts(await pay8(0, p, '0x' + '00'.repeat(65), [], [], SAFE_ADDR), 'BadSignature',
          'the Safe itself cannot withdraw without the escrow signature');
}

section('paying under signer 0');
let P1;
{
  P1 = permit();
  const before = await bal(PLAYER);
  const r = await pay7(P1, ecdsaSig(ESCROW, P1));
  goes(r, 'v1\'s seven-argument withdraw pays a permit the escrow key signed');
  eq((await bal(PLAYER)) - before, AMT, 'the player got the amount');
  eq(eventNames(r), 'Withdrawn', 'and Withdrawn was emitted');
  eq((await view(VAULT, V.abi, 'used', [P1.id]))[0], true, 'the id is used');
  reverts(await pay7(P1, ecdsaSig(ESCROW, P1)), 'PermitUsed', 'paying it again is refused');
  reverts(await pay8(0, P1, sigBytes(ecdsaSig(ESCROW, P1))), 'PermitUsed', 'and by the new call too');
  const p2 = permit();
  goes(await pay8(0, p2, sigBytes(ecdsaSig(ESCROW, p2))), 'the new eight-argument withdraw pays under signer 0');
  const p3 = permit(PLAYER, AMT, NOW - 1n);
  reverts(await pay7(p3, ecdsaSig(ESCROW, p3)), 'PermitExpired', 'an expired permit is refused');
  const p4 = permit();
  reverts(await pay7(p4, ecdsaSig(rnd(), p4)), 'BadSignature', 'another key\'s permit is refused');
  reverts(await pay7({ ...p4, amount: AMT + 1n }, ecdsaSig(ESCROW, p4)), 'BadSignature',
          'a changed amount breaks the signature');
  reverts(await pay7({ ...p4, to: THIEF }, ecdsaSig(ESCROW, p4)), 'BadSignature',
          'a changed destination breaks the signature');
  const s = ecdsaSig(ESCROW, p4);
  const n = BigInt('0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141');
  const hi = { r: s.r, s: ethers.toBeHex(n - BigInt(s.s), 32), v: s.v === 27 ? 28 : 27 };
  reverts(await pay7(p4, hi), 'BadSignature', 'the malleable high-s twin is refused');
  reverts(await pay8(7, p4, sigBytes(s)), 'UnknownSigner', 'an unknown signer id is refused');
  reverts(await pay8(0, { ...p4, amount: 0n }, sigBytes(ecdsaSig(ESCROW, { ...p4, amount: 0n }))), 'ZeroAmount',
          'a zero amount is refused');
}

section('rounds: the 48-hour delay, bundles, cancel, receipts');
let MOCK, PQ_TAG;
{
  PQ_TAG = ethers.hexlify(ethers.randomBytes(32));
  MOCK = (await deploy(MV.bin, [PQ_TAG], MV.abi, DEPLOYER.address)).address;
  const add = [ch(OP.AddSigner, 0, MOCK)];

  reverts(await asAdmin('propose', [[]]), 'inner call failed', 'an empty round is refused');
  reverts(await call(VAULT, V.abi, 'propose', [[]], SAFE_ADDR), 'EmptyRound', '  (EmptyRound)');
  reverts(await call(VAULT, V.abi, 'propose', [Array(17).fill(ch(OP.Unpause))], SAFE_ADDR), 'TooManyChanges',
          'more than 16 changes in a round is refused');
  reverts(await call(VAULT, V.abi, 'propose', [[ch(OP.AddSigner, 0, ethers.ZeroAddress)]], SAFE_ADDR), 'BadChange',
          'a malformed change is refused at proposal');
  reverts(await call(VAULT, V.abi, 'propose', [[ch(OP.AddSigner, 0, SAFE_ADDR)]], SAFE_ADDR), 'BadChange',
          'the admin cannot propose itself as a signer');

  const t0 = NOW;
  const p = await proposeRound(add);
  goes(p, 'three of five Safe holders propose adding a second signer');
  eq(p.eta, t0 + 172800n, 'its eta is exactly 48 hours on');
  const rp = (p.logs || []).map((l) => { try { return VI.parseLog(l); } catch (e) { return null; } }).filter(Boolean);
  ok(rp.length === 1 && rp[0].name === 'RoundProposed' && rp[0].args.changes.length === 1
     && rp[0].args.changes[0][2].toLowerCase() === MOCK.toLowerCase(), 'RoundProposed carries the whole change list (the receipt)');
  eq((await view(VAULT, V.abi, 'signerCount'))[0], 1n, 'nothing changed yet');

  reverts(await execRound(p.roundId, add), 'TooEarly', 'executing at once is refused');
  NOW = p.eta - 1n; blockNumber++;
  reverts(await execRound(p.roundId, add), 'TooEarly', 'executing one second before 48 hours is refused');
  NOW = p.eta; blockNumber++;
  reverts(await execRound(p.roundId, [ch(OP.AddSigner, 0, EV0)]), 'RoundMismatch',
          'executing a different change list under that round is refused');
  const e = await execRound(p.roundId, add, STRANGER.address);
  goes(e, 'at 48 hours a stranger (not the admin) executes it');
  eq(eventNames(e), 'SignerAdded,RoundExecuted', 'receipts: SignerAdded then RoundExecuted');
  const s1 = await view(VAULT, V.abi, 'signer(uint32)', [1]);
  ok(s1[0].toLowerCase() === MOCK.toLowerCase() && s1[1] === 1n, 'signer 1 is the new verifier, Active');
  reverts(await execRound(p.roundId, add), 'RoundNotPending', 'a round executes once');

  const q = await proposeRound([ch(OP.Unpause)]);
  const c = await asAdmin('cancel', [q.roundId]);
  goes(c, 'the Safe cancels a pending round');
  ok((c.logs || []).some((l) => { try { return VI.parseLog(l).name === 'RoundCancelled'; } catch (e) { return false; } }),
     'receipt: RoundCancelled');
  NOW += 172800n; blockNumber++;
  reverts(await execRound(q.roundId, [ch(OP.Unpause)]), 'RoundNotPending', 'a cancelled round never executes');
  reverts(await call(VAULT, V.abi, 'cancel', [p.roundId], SAFE_ADDR), 'RoundNotPending',
          'an executed round cannot be cancelled');

  const bad = [ch(OP.AddSigner, 0, (await deploy(EV.bin, [rnd().address], EV.abi, DEPLOYER.address)).address),
               ch(OP.RetireSigner, 9)];
  const b = await proposeRound(bad);
  NOW = b.eta; blockNumber++;
  reverts(await execRound(b.roundId, bad), 'SignerNotActive', 'a round with one bad change fails whole');
  eq((await view(VAULT, V.abi, 'signerCount'))[0], 2n, '...and its good change did not apply');
  eq((await view(VAULT, V.abi, 'rounds', [b.roundId]))[2], 1n, '...and the round is still pending (cancellable)');
  await asAdmin('cancel', [b.roundId]);

  reverts(await passRound([ch(OP.AddSigner, 0, EV0)]), 'VerifierUsed', 'a verifier already used can never be re-added');
  reverts(await passRound([ch(OP.AddSigner, 0, PLAYER)]), 'NoCode', 'a bare address cannot be added as a verifier');
  reverts(await passRound([ch(OP.AddRetiredRoot, 0, ethers.ZeroAddress, ethers.id('x'))]), 'SignerNotRetired',
          'a root cannot be added for an Active signer');
}

section('the verifier slot: a second, non-ECDSA signer beside signer 0');
{
  const mac = (p) => ethers.keccak256(ethers.AbiCoder.defaultAbiCoder().encode(['bytes32', 'bytes32'],
                                                                             [PQ_TAG, digestOf(p)]));
  const p = permit();
  goes(await pay8(1, p, mac(p)), 'a permit under signer 1 pays with signer 1\'s kind of signature');
  const q = permit();
  reverts(await pay8(1, q, sigBytes(ecdsaSig(ESCROW, q))), 'BadSignature', 'the ECDSA key\'s signature does not pass as signer 1');
  reverts(await pay8(0, q, mac(q)), 'BadSignature', 'signer 1\'s signature does not pass as signer 0');
  goes(await pay8(0, q, sigBytes(ecdsaSig(ESCROW, q))), 'signer 0 still pays: the new signer sits beside it');
  reverts(await pay8(1, q, mac(q)), 'PermitUsed', 'one id is paid once, across all signers');
}

section('retirement that still pays (signer 0 retired with the ledger\'s root)');
{
  //  the ledger's outstanding permits under signer 0: issued, never seen paid
  const out = [permit(), permit(), permit(PLAYER, AMT, NOW + 3n * 86400n), permit()];
  const sigs = out.map((p) => ecdsaSig(ESCROW, p));
  const tr = tree(out.map((p) => leaf(0, p)));
  const missed = permit(PLAYER, AMT, NOW + 30n * 86400n);              // the ledger left this one out
  const msig = ecdsaSig(ESCROW, missed);

  const r = await passRound([ch(OP.RetireSigner, 0, ethers.ZeroAddress, tr.root)]);
  goes(r, 'a round retires signer 0 with the Merkle root of its outstanding permits');
  eq(eventNames(r), 'SignerRetired,RoundExecuted', 'receipt: SignerRetired (carrying the root)');
  eq((await view(VAULT, V.abi, 'signer(uint32)', [0]))[1], 2n, 'signer 0 is Retired');

  goes(await pay8(0, out[0], sigBytes(sigs[0]), tr.proof(leaf(0, out[0]))), 'an issued permit in the root pays, with its proof');
  reverts(await pay8(0, out[1], sigBytes(sigs[1])), 'NotOutstanding', 'the same kind of permit with no proof is refused');
  reverts(await pay7(out[1], sigs[1]), 'NotOutstanding', 'v1\'s seven-argument call (no proof) no longer pays under a retired signer');
  //  the thief holds the old key
  const theft = permit(THIEF);
  reverts(await pay8(0, theft, sigBytes(ecdsaSig(ESCROW, theft)), tr.proof(leaf(0, out[1]))), 'NotOutstanding',
          'a NEW permit the stolen key signs is refused, even carrying a real proof');
  const reSigned = { ...out[1], to: THIEF };
  reverts(await pay8(0, reSigned, sigBytes(ecdsaSig(ESCROW, reSigned)), tr.proof(leaf(0, out[1]))), 'NotOutstanding',
          'an outstanding id re-signed to the thief is refused (the leaf binds the whole permit)');
  const bigger = { ...out[1], amount: AMT * 100n };
  reverts(await pay8(0, bigger, sigBytes(ecdsaSig(ESCROW, bigger)), tr.proof(leaf(0, out[1]))), 'NotOutstanding',
          'an outstanding id re-signed for more is refused');
  goes(await pay8(0, out[1], sigBytes(sigs[1]), tr.proof(leaf(0, out[1]))), 'the real permit for that id still pays');
  reverts(await pay8(0, missed, sigBytes(msig), tr.proof(leaf(0, out[3]))), 'NotOutstanding',
          'a permit the ledger left out of the root does not pay...');
  const top = await passRound([ch(OP.AddRetiredRoot, 0, ethers.ZeroAddress, tree([leaf(0, missed)]).root)]);
  goes(top, '...until a round adds a root for it');
  eq(eventNames(top), 'RetiredRootAdded,RoundExecuted', 'receipt: RetiredRootAdded');
  goes(await pay8(0, missed, sigBytes(msig), []), 'now it pays (one-leaf root: empty proof)');
  goes(await pay8(0, out[3], sigBytes(sigs[3]), tr.proof(leaf(0, out[3]))), 'the first root still counts too (roots only add)');
  NOW = out[2].deadline + 1n; blockNumber++;
  reverts(await pay8(0, out[2], sigBytes(sigs[2]), tr.proof(leaf(0, out[2]))), 'PermitExpired',
          'once a listed permit expires it is closed for good');
  const p = permit();
  const mac = ethers.keccak256(ethers.AbiCoder.defaultAbiCoder().encode(['bytes32', 'bytes32'], [PQ_TAG, digestOf(p)]));
  goes(await pay8(1, p, mac), 'signer 1 is untouched by signer 0\'s retirement');
  reverts(await passRound([ch(OP.RetireSigner, 0)]), 'SignerNotActive', 'a retired signer cannot be retired again');
}

section('the pause: new permits stop at once, issued ones always pay');
{
  //  a fresh ECDSA signer (2) for the escrow's new key, added the slow way
  const NEWKEY = rnd();
  const EV2 = (await deploy(EV.bin, [NEWKEY.address], EV.abi, DEPLOYER.address)).address;
  await passRound([ch(OP.AddSigner, 0, EV2)]);
  const sid = Number((await view(VAULT, V.abi, 'signerCount'))[0]) - 1;
  eq(sid, 2, 'the escrow\'s new key is signer 2 (the failed bundle earlier added no signer)');

  const long = () => permit(PLAYER, AMT, NOW + 60n * 86400n);   // outlives the rounds below
  const out = [long(), long(), long()];
  const sigs = out.map((p) => sigBytes(ecdsaSig(NEWKEY, p)));
  const tr = tree(out.map((p) => leaf(sid, p)));
  const t = NOW;
  const pz = await asAdmin('pause', [tr.root]);
  goes(pz, 'three Safe holders pause, with the root of every outstanding permit');
  ok((pz.logs || []).some((l) => { try { const e = VI.parseLog(l); return e.name === 'Paused' && e.args.root === tr.root; }
                           catch (e) { return false; } }), 'receipt: Paused (carrying the root)');
  eq(NOW, t, 'the pause took effect with no delay');
  eq((await view(VAULT, V.abi, 'paused'))[0], true, 'paused');
  reverts(await asAdmin('pause', [ZERO]), 'inner call failed', 'pausing twice is refused (more roots go through a round)');

  goes(await pay8(sid, out[0], sigs[0], [], tr.proof(leaf(sid, out[0]))), 'an issued permit pays during the pause, with its proof');
  reverts(await pay8(sid, out[1], sigs[1]), 'PausedNotListed', 'without its proof it does not');
  const fresh = permit();
  reverts(await pay8(sid, fresh, sigBytes(ecdsaSig(NEWKEY, fresh)), [], tr.proof(leaf(sid, out[1]))), 'PausedNotListed',
          'a NEW permit is refused during the pause, even with a real proof');
  const old = permit();
  reverts(await pay8(0, old, sigBytes(ecdsaSig(ESCROW, old))), 'NotOutstanding',
          'retired and paused: the retired-signer rule still holds');

  const late = permit(PLAYER, AMT, NOW + 30n * 86400n);
  const lsig = sigBytes(ecdsaSig(NEWKEY, late));
  const add = await passRound([ch(OP.AddPauseRoot, 0, ethers.ZeroAddress, tree([leaf(sid, late)]).root)]);
  goes(add, 'a round adds a pause root for a permit the first root missed');
  eq(eventNames(add), 'PauseRootAdded,RoundExecuted', 'receipt: PauseRootAdded');
  goes(await pay8(sid, late, lsig, [], []), 'and it pays');
  goes(await pay8(sid, out[1], sigs[1], [], tr.proof(leaf(sid, out[1]))), 'the first pause root still counts');

  const un = await proposeRound([ch(OP.Unpause)]);
  reverts(await execRound(un.roundId, [ch(OP.Unpause)]), 'TooEarly', 'lifting the pause waits the 48 hours');
  NOW = un.eta; blockNumber++;
  const ue = await execRound(un.roundId, [ch(OP.Unpause)]);
  goes(ue, 'after 48 hours the unpause round executes');
  eq(eventNames(ue), 'Unpaused,RoundExecuted', 'receipt: Unpaused');
  goes(await pay8(sid, fresh, sigBytes(ecdsaSig(NEWKEY, fresh))), 'new permits pay again with no proof');
  eq((await view(VAULT, V.abi, 'pauseEpoch'))[0], 1n, 'pauseEpoch moved on');

  goes(await asAdmin('pause', [ZERO]), 'a second pause, with nothing outstanding (root 0)');
  reverts(await pay8(sid, out[2], sigs[2], [], tr.proof(leaf(sid, out[2]))), 'PausedNotListed',
          'the OLD pause\'s root does not count in a new pause');
  reverts(await passRound([ch(OP.Unpause), ch(OP.Unpause)]), 'NotPaused', 'an unpause when not paused fails the round');
  goes(await passRound([ch(OP.Unpause)]), 'unpaused again');
  goes(await pay8(sid, out[2], sigs[2]), 'and the last issued permit pays');
}

section('the 7-day window: a round not executed within 7 days of its eta lapses (Mike, 12-18)');
{
  const late = [ch(OP.AddSigner, 0, (await deploy(EV.bin, [rnd().address], EV.abi, DEPLOYER.address)).address)];
  const before = (await view(VAULT, V.abi, 'signerCount'))[0];
  const L = await proposeRound(late);
  NOW = L.eta + 604800n; blockNumber++;
  eq((await view(VAULT, V.abi, 'isLapsed', [L.roundId]))[0], false, 'at eta + 7 days exactly the round is not lapsed');
  NOW = L.eta + 604801n; blockNumber++;
  eq((await view(VAULT, V.abi, 'isLapsed', [L.roundId]))[0], true, 'one second past eta + 7 days it is lapsed');
  reverts(await execRound(L.roundId, late), 'RoundLapsed', 'a lapsed round is refused');
  eq((await view(VAULT, V.abi, 'signerCount'))[0], before, '...and its change did not apply');
  NOW += 86400n * 30n; blockNumber++;
  reverts(await execRound(L.roundId, late), 'RoundLapsed', 'a lapsed round stays refused a month on');
  goes(await asAdmin('cancel', [L.roundId]), 'the Safe can still tidy a lapsed round away with cancel');
  eq((await view(VAULT, V.abi, 'isLapsed', [L.roundId]))[0], false, '...after which it reads cancelled, not lapsed');
  const L2 = await proposeRound(late);
  NOW = L2.eta + 604800n; blockNumber++;
  const e2 = await execRound(L2.roundId, late);
  goes(e2, 're-proposed, the same change executes on the last second of its window');
  eq(eventNames(e2), 'SignerAdded,RoundExecuted', '  (receipts as usual)');

}

console.log('');
console.log(pass + ' PASS, ' + fail + ' FAIL');
console.log(fail ? 'FAILED' : 'ALL PASS -- and nothing was deployed to any chain');
process.exit(fail ? 1 : 0);
