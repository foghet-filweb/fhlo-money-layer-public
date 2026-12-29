//  deposit-test.mjs -- unit tests for contracts/FhloDeposit.sol, in an
//  in-memory EVM.  Nothing is deployed to any chain: @ethereumjs/vm runs the
//  compiled code in this process and the state dies with it.
//
//  Setup, user level, no sudo: the modules are pinned in the repo's own
//  package.json (npm install there, then npm run test:deposit), or by hand:
//      mkdir -p /tmp/fhlo-evm && cd /tmp/fhlo-evm
//      npm install solc@0.8.24 @openzeppelin/contracts@5.6.1 ethers@6 \
//                  @ethereumjs/vm @ethereumjs/common @ethereumjs/util
//      NODE_PATH=$PWD/node_modules node /path/to/fhlo-escrow/tools/deposit-test.mjs \
//          /path/to/fhlo-escrow $PWD/node_modules
//
//  argv[2] the repo root, argv[3] the node_modules holding @openzeppelin.
//  Prints one line per check and ALL PASS or a count of failures, and exits
//  non-zero on any failure.

import fs from 'fs';
import path from 'path';
import { createRequire } from 'module';
import { pathToFileURL } from 'url';

const REPO = process.argv[2] || '/path/to/fhlo-escrow';
const OZ = process.argv[3] || path.join(process.cwd(), 'node_modules');
const require_ = createRequire(path.join(process.cwd(), 'noop.js'));

const solc = require_('solc');
const { ethers } = require_('ethers');
//  the @ethereumjs packages are ES modules, and ESM resolution does not read
//  NODE_PATH -- it resolves relative to THIS file, which lives in the repo and
//  has no node_modules of its own.  So they are imported by their path inside
//  the node_modules directory given as argv[3].
const esm = (pkg) => import(pathToFileURL(path.join(OZ, pkg, 'dist/esm/index.js')).href);
const { createVM } = await esm('@ethereumjs/vm');
const { Common, Mainnet, Hardfork } = await esm('@ethereumjs/common');
const { hexToBytes, bytesToHex, createAddressFromString, createAccount } =
  await esm('@ethereumjs/util');

let pass = 0, fail = 0;
const ok = (b, what) => { if (b) { pass++; console.log('  PASS  ' + what); }
                          else   { fail++; console.log('  FAIL  ' + what); } };
const eq = (a, b, what) => ok(String(a) === String(b), what + '  (' + String(a) + ')');

//  ---- compile ------------------------------------------------------------

function compile(file) {
  const name = path.basename(file);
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
        const q = p.startsWith('@') ? path.join(OZ, p) : path.resolve(path.dirname(file), p);
        return { contents: fs.readFileSync(q, 'utf8') };
      } catch (e) { return { error: 'not found: ' + p }; }
    }
  }));
  for (const e of (out.errors || [])) if (e.severity === 'error') throw new Error(e.formattedMessage);
  const res = {};
  for (const f of Object.keys(out.contracts)) for (const c of Object.keys(out.contracts[f]))
    res[c] = { abi: out.contracts[f][c].abi, bin: out.contracts[f][c].evm.bytecode.object };
  return res;
}

//  Red-team findings 12 and 18 (18 December 2026): the re-deposit contract
//  has its own EIP-712 name now, and top-ups go through a contract of the
//  SAME shape (FhloTopUp.sol).  One suite runs over both, with the names
//  that differ passed in, and then the two are tried against each other.
const KINDS = [
  { file: 'FhloDeposit.sol', name: 'FhloDeposit', domain: 'Fhloston Deposit',
    type: 'Deposit', th: 'DEPOSIT_TYPEHASH', blk: 'depositBlock', fn: 'deposit',
    thv: '0x53a81b73461e9198c30bdaab672e4bb7ffcffd1cb1c11d3f6c470038de3d6d15' },
  { file: 'FhloTopUp.sol', name: 'FhloTopUp', domain: 'Fhloston Top-Up',
    type: 'TopUp', th: 'TOPUP_TYPEHASH', blk: 'topUpBlock', fn: 'topUp',
    thv: '0xf8c76da79bca4bccfc44603cd344b8696d7316abb66c42fc7c3cf485484db641' },
];
for (const k of KINDS) k.art = compile(path.join(REPO, 'contracts', k.file))[k.name];
const tok = compile(path.join(REPO, 'contracts/test/MockFHLO.sol')).MockFHLO;
console.log('compiler ' + solc.version());

//  ---- the players --------------------------------------------------------

const SIGNER = ethers.Wallet.createRandom();   // test vector
const STRANGER = ethers.Wallet.createRandom();   // test vector
const DEPOSITOR = '0x1111111111111111111111111111111111111111';
const OTHER     = '0x2222222222222222222222222222222222222222';

const common = new Common({ chain: Mainnet, hardfork: Hardfork.Cancun });
const vm = await createVM({ common });

const addr = (h) => createAddressFromString(h);
for (const h of [SIGNER.address, STRANGER.address, DEPOSITOR, OTHER]) {
  const a = createAccount({ nonce: 0n, balance: 10n ** 20n });
  await vm.stateManager.putAccount(addr(h.toLowerCase()), a);
}

const CHAIN = 1;
let blockNumber = 1n;
const runCall = async (opts) => vm.evm.runCall({
  ...opts, block: { header: { number: blockNumber, timestamp: 1_800_000_000n,
                              gasLimit: 30_000_000n, baseFeePerGas: 0n,
                              coinbase: addr(OTHER), difficulty: 0n,
                              prevRandao: new Uint8Array(32),
                              getBlobGasPrice: () => 0n } },
  gasLimit: 10_000_000n
});

async function deploy(bin, args, abi, from) {
  const iface = new ethers.Interface(abi);
  const data = bin + (args.length ? iface.encodeDeploy(args).slice(2) : '');
  const r = await runCall({ caller: addr(from.toLowerCase()), data: hexToBytes('0x' + data) });
  if (r.execResult.exceptionError) throw new Error('deploy: ' + r.execResult.exceptionError.error);
  return r.createdAddress;
}

async function call(to, abi, fn, args, from) {
  const iface = new ethers.Interface(abi);
  const r = await runCall({ caller: addr(from.toLowerCase()), to,
                            data: hexToBytes(iface.encodeFunctionData(fn, args)) });
  if (r.execResult.exceptionError) {
    let reason = r.execResult.exceptionError.error;
    const rv = bytesToHex(r.execResult.returnValue);
    if (rv && rv !== '0x') { try { reason = iface.parseError(rv).name; } catch (e) {} }
    return { revert: reason };
  }
  const rv = bytesToHex(r.execResult.returnValue);
  const outs = iface.getFunction(fn).outputs;
  return { value: outs.length ? iface.decodeFunctionResult(fn, rv) : null,
           logs: r.execResult.logs || [] };
}

const T = await deploy(tok.bin, [], tok.abi, DEPOSITOR);
//  W1 is the real withdrawal vault, and OTHER_W1 one that pays another token
const vlt = compile(path.join(REPO, 'contracts/FhloWithdrawal.sol')).FhloWithdrawal;
const W1 = await deploy(vlt.bin, [T.toString(), SIGNER.address], vlt.abi, DEPOSITOR);
const OTHER_W1 = await deploy(vlt.bin, [OTHER, SIGNER.address], vlt.abi, DEPOSITOR);
const deployed = {};
async function suite(K) {
const dep = K.art.abi ? K.art : null;
blockNumber = 1n;
const D = await deploy(dep.bin, [T.toString(), SIGNER.address, W1.toString()], dep.abi, DEPOSITOR);
const held = async (a) => (await call(T, tok.abi, 'balanceOf', [a.toString()], OTHER)).value[0];
const refused = async (w1) => { try { await deploy(dep.bin, [T.toString(), SIGNER.address, w1], dep.abi, DEPOSITOR); return false; } catch { return true; } };
console.log('== ' + K.name + ': deployed in memory only: token ' + T.toString() + ', contract ' + D.toString());
console.log('');

//  ---- the permit ---------------------------------------------------------

const DOMAIN = { name: K.domain, version: '1', chainId: CHAIN,
                 verifyingContract: D.toString() };
const TYPES = { [K.type]: [ { name: 'from', type: 'address' },
                           { name: 'amount', type: 'uint256' },
                           { name: 'id', type: 'bytes32' },
                           { name: 'deadline', type: 'uint256' } ] };
const sign = async (w, v) => ethers.Signature.from(await w.signTypedData(DOMAIN, TYPES, v));

const ID1 = ethers.id(K.fn + '-0001');
const ID2 = ethers.id(K.fn + '-0002');
const AMT = 6162n * 10n ** 18n;
const DEADLINE = 1_900_000_000n;

await call(T, tok.abi, 'mint', [DEPOSITOR, AMT * 10n], DEPOSITOR);
await call(T, tok.abi, 'approve', [D.toString(), AMT * 10n], DEPOSITOR);

//  ---- the checks ---------------------------------------------------------

console.log('what the ledger pins');
{
  const th = (await call(D, dep.abi, K.th, [], OTHER)).value[0];
  eq(th, ethers.id(K.type + '(address from,uint256 amount,bytes32 id,uint256 deadline)'),
     K.th + ' is keccak of the ' + K.type + ' type');
  eq(th, K.thv,
     'and it is the constant the spec published');
  const sel = ethers.id('confirms(bytes32)').slice(0, 10);
  eq(sel, '0xf055eca3', 'confirms(bytes32) selector is ++confirms-selector');
  const want = '0xf055eca3' + ID1.slice(2);
  eq(new ethers.Interface(dep.abi).encodeFunctionData('confirms', [ID1]), want,
     'the call data is the selector then the id, as ++confirms-call builds it');
  const ds = (await call(D, dep.abi, 'domainSeparator', [], OTHER)).value[0];
  eq(ds, ethers.TypedDataEncoder.hashDomain(DOMAIN), 'domainSeparator matches ethers');
  const dg = (await call(D, dep.abi, 'digest', [DEPOSITOR, AMT, ID1, DEADLINE], OTHER)).value[0];
  eq(dg, ethers.TypedDataEncoder.hash(DOMAIN, TYPES, { from: DEPOSITOR, amount: AMT,
                                                       id: ID1, deadline: DEADLINE }),
     'digest() matches what a wallet would sign');
}

console.log('');
console.log('before any deposit');
{
  const c = (await call(D, dep.abi, 'confirms', [ID1], OTHER)).value[0];
  eq(c, 0n, 'confirms is 0 for an id it has never seen');
  const b = (await call(D, dep.abi, K.blk, [ID1], OTHER)).value[0];
  eq(b, 0n, 'depositBlock is 0 too');
}

console.log('');
console.log('a good permit');
let sig1;
{
  sig1 = await sign(SIGNER, { from: DEPOSITOR, amount: AMT, id: ID1, deadline: DEADLINE });
  const before = await held(W1);
  const r = await call(D, dep.abi, K.fn,
                       [DEPOSITOR, AMT, ID1, DEADLINE, sig1.v, sig1.r, sig1.s], DEPOSITOR);
  ok(!r.revert, 'the deposit goes through' + (r.revert ? ' -- ' + r.revert : ''));
  eq(await held(W1) - before, AMT, 'W1 has the tokens, all of them');
  eq(await held(D), 0n, 'and this contract keeps none');
  eq((await call(D, dep.abi, 'w1', [], OTHER)).value[0].toLowerCase(), W1.toString(), 'w1() is the vault');
  ok(await refused(OTHER), 'it will not deploy with a wallet in the place of W1');
  ok(await refused(OTHER_W1.toString()), 'nor with a vault that pays another token');
  //  and what came in goes back out: W1 pays it under a withdrawal permit
  const wd = { to: OTHER, amount: AMT, id: ethers.id('out-' + K.fn), deadline: DEADLINE };
  const ws = ethers.Signature.from(await SIGNER.signTypedData({ name: 'Fhloston Withdrawal', version: '1', chainId: CHAIN, verifyingContract: W1.toString() },
    { Withdraw: [{ name: 'to', type: 'address' }, { name: 'amount', type: 'uint256' }, { name: 'id', type: 'bytes32' }, { name: 'deadline', type: 'uint256' }] }, wd));
  const o0 = await held(OTHER);
  const w = await call(W1, vlt.abi, 'withdraw', [wd.to, wd.amount, wd.id, wd.deadline, ws.v, ws.r, ws.s], OTHER);
  ok(!w.revert, 'W1 pays the deposited FHLO back out' + (w.revert ? ' -- ' + w.revert : ''));
  eq(await held(OTHER) - o0, AMT, 'the same amount, 1:1'); eq(await held(W1), before, 'and W1 is where it was');
  eq((await call(D, dep.abi, K.blk, [ID1], OTHER)).value[0], blockNumber,
     'depositBlock is this block');
  eq((await call(D, dep.abi, 'confirms', [ID1], OTHER)).value[0], 1n,
     'confirms is 1 in its own block, never 0');
  ok((r.logs || []).length > 0, 'it emitted its event');
}

console.log('');
console.log('confirms counts blocks');
{
  blockNumber = 12n;
  eq((await call(D, dep.abi, 'confirms', [ID1], OTHER)).value[0], 12n,
     'eleven blocks later it reads 12, so min-confirms 12 is met exactly then');
  blockNumber = 11n;
  eq((await call(D, dep.abi, 'confirms', [ID1], OTHER)).value[0], 11n,
     'a block earlier it reads 11, and 11 does not meet 12');
  blockNumber = 1n;
}

console.log('');
console.log('what it refuses');
{
  let r = await call(D, dep.abi, K.fn,
                     [DEPOSITOR, AMT, ID1, DEADLINE, sig1.v, sig1.r, sig1.s], DEPOSITOR);
  eq(r.revert, 'PermitUsed', 'the same id twice');

  const s2 = await sign(SIGNER, { from: DEPOSITOR, amount: AMT, id: ID2, deadline: 1n });
  r = await call(D, dep.abi, K.fn, [DEPOSITOR, AMT, ID2, 1n, s2.v, s2.r, s2.s], DEPOSITOR);
  eq(r.revert, 'PermitExpired', 'a deadline in the past');

  const s3 = await sign(STRANGER, { from: DEPOSITOR, amount: AMT, id: ID2, deadline: DEADLINE });
  r = await call(D, dep.abi, K.fn, [DEPOSITOR, AMT, ID2, DEADLINE, s3.v, s3.r, s3.s], DEPOSITOR);
  eq(r.revert, 'WrongSigner', 'a permit signed by somebody else');

  const s4 = await sign(SIGNER, { from: DEPOSITOR, amount: AMT, id: ID2, deadline: DEADLINE });
  r = await call(D, dep.abi, K.fn, [DEPOSITOR, AMT, ID2, DEADLINE, s4.v, s4.r, s4.s], OTHER);
  eq(r.revert, 'NotTheDepositor', 'somebody else spending a permit that names this wallet');

  const s5 = await sign(SIGNER, { from: DEPOSITOR, amount: 0n, id: ID2, deadline: DEADLINE });
  r = await call(D, dep.abi, K.fn, [DEPOSITOR, 0n, ID2, DEADLINE, s5.v, s5.r, s5.s], DEPOSITOR);
  eq(r.revert, 'ZeroAmount', 'an amount of nothing');

  const s6 = await sign(SIGNER, { from: ethers.ZeroAddress, amount: AMT, id: ID2,
                                  deadline: DEADLINE });
  r = await call(D, dep.abi, K.fn,
                 [ethers.ZeroAddress, AMT, ID2, DEADLINE, s6.v, s6.r, s6.s], DEPOSITOR);
  eq(r.revert, 'ZeroAddress', 'the zero address as the depositor');

  //  a high-s signature: EIP-2 says one signature per message, and OZ refuses
  const N = 0xfffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141n;
  //  ethers itself refuses to hold a high s, so the halves go in raw
  const highS = ethers.toBeHex(N - BigInt(s4.s), 32);
  r = await call(D, dep.abi, K.fn,
                 [DEPOSITOR, AMT, ID2, DEADLINE, s4.v === 27 ? 28 : 27, s4.r, highS], DEPOSITOR);
  eq(r.revert, 'ECDSAInvalidSignatureS', 'the same signature with a high s (EIP-2)');

  //  the amount must be the signed amount, not one the caller picks
  r = await call(D, dep.abi, K.fn,
                 [DEPOSITOR, AMT * 2n, ID2, DEADLINE, s4.v, s4.r, s4.s], DEPOSITOR);
  eq(r.revert, 'WrongSigner', 'a permit spent for twice the amount it names');
}

console.log('');
console.log('what it has no way to do');
{
  //  no receive(), no fallback(): plain ether, and an unknown selector
  let r = await runCall({ caller: addr(DEPOSITOR.toLowerCase()), to: D, value: 1n,
                          data: new Uint8Array(0) });
  ok(!!r.execResult.exceptionError, 'plain ether sent to it reverts: there is no receive()');
  r = await runCall({ caller: addr(DEPOSITOR.toLowerCase()), to: D,
                      data: hexToBytes('0xdeadbeef') });
  ok(!!r.execResult.exceptionError, 'an unknown selector reverts: there is no fallback()');

  //  nothing in the ABI pays anything out, to anybody
  const outs = dep.abi.filter(f => f.type === 'function' &&
                                   f.stateMutability !== 'view' &&
                                   f.stateMutability !== 'pure');
  eq(outs.map(f => f.name).join(','), K.fn,
     'the only arm that changes anything is ' + K.fn + '() -- no owner, no sweep, no pause');

  //  a bare transfer in is not a deposit
  const ID3 = ethers.id('a-stray-transfer');
  await call(T, tok.abi, 'transfer', [D.toString(), AMT], DEPOSITOR);
  eq((await call(D, dep.abi, 'confirms', [ID3], OTHER)).value[0], 0n,
     'tokens pushed in without a permit confirm nothing');
  eq(await held(D), AMT, 'they just sit there, and no arm can move them out');
}

deployed[K.name] = { D, DOMAIN, TYPES, sign };
}
for (const K of KINDS) { await suite(K); console.log(''); }

//  ---- the two against each other ------------------------------------------
console.log('a permit for one contract is refused by the other');
{
  const dp = deployed.FhloDeposit, tp = deployed.FhloTopUp;
  const [kd, kt] = KINDS;
  const IDX = ethers.id('cross-0001');
  const AMTX = 10n ** 18n, DL = 1_900_000_000n;
  await call(T, tok.abi, 'mint', [DEPOSITOR, AMTX * 4n], DEPOSITOR);
  await call(T, tok.abi, 'approve', [tp.D.toString(), AMTX * 4n], DEPOSITOR);
  await call(T, tok.abi, 'approve', [dp.D.toString(), AMTX * 4n], DEPOSITOR);
  //  a Deposit permit for the deposit contract, spent at the top-up contract
  const sd = await dp.sign(SIGNER, { from: DEPOSITOR, amount: AMTX, id: IDX, deadline: DL });
  let r = await call(tp.D, kt.art.abi, 'topUp', [DEPOSITOR, AMTX, IDX, DL, sd.v, sd.r, sd.s], DEPOSITOR);
  eq(r.revert, 'WrongSigner', 'a re-deposit permit is no top-up permit');
  //  a TopUp permit for the top-up contract, spent at the deposit contract
  const st = await tp.sign(SIGNER, { from: DEPOSITOR, amount: AMTX, id: IDX, deadline: DL });
  r = await call(dp.D, kd.art.abi, 'deposit', [DEPOSITOR, AMTX, IDX, DL, st.v, st.r, st.s], DEPOSITOR);
  eq(r.revert, 'WrongSigner', 'a top-up permit is no re-deposit permit');
  //  same struct, wrong domain name: a Deposit struct under the top-up's address
  const mixed = { ...tp.DOMAIN, name: kd.domain };
  const sm = ethers.Signature.from(await SIGNER.signTypedData(mixed, dp.TYPES,
               { from: DEPOSITOR, amount: AMTX, id: IDX, deadline: DL }));
  r = await call(tp.D, kt.art.abi, 'topUp', [DEPOSITOR, AMTX, IDX, DL, sm.v, sm.r, sm.s], DEPOSITOR);
  eq(r.revert, 'WrongSigner', 'nor is a Deposit struct pointed at the top-up address');
  eq((await call(tp.D, kt.art.abi, 'confirms', [IDX], OTHER)).value[0], 0n,
     'and the top-up contract confirms nothing for that id');
  eq((await call(dp.D, kd.art.abi, 'confirms', [IDX], OTHER)).value[0], 0n,
     'nor does the deposit contract');
  ok(dp.D.toString() !== tp.D.toString(), 'two contracts, two addresses');
}
console.log('');
console.log(pass + ' PASS, ' + fail + ' FAIL');
console.log(fail === 0 ? 'ALL PASS -- and nothing was deployed to any chain'
                       : 'FAILURES: ' + fail);
process.exit(fail === 0 ? 0 : 1);
