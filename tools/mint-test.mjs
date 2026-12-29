//  mint-test.mjs -- contracts/FhloToken.sol in an in-memory EVM.  Contacts no chain, reads no key.
//
//    NODE_MODULES=/tmp/fhlo-evm/node_modules node tools/mint-test.mjs
//
//  NODE_MODULES holds the packages pinned in package.json.

import fs from 'fs';
import { REPO, ethers, solc, ONE, WHOLE, SUPPLY, ok, eq, finish, compile, ERC20_ONLY, BACK_DOORS, doorData, opcodes, checkCode } from './mint-lib.mjs';
import { evm, system, C, who, signer } from './evm-lib.mjs';

const m = await evm();
const { alice: ALICE, bob: BOB, deployer: DEPLOYER } = who;
const POOL = 26_465_588_477_952n, RESERVE = 1_953_170_298n;       // typed out, not derived from the contract

console.log('compiler ' + solc.version());
const T = C.Token;

console.log('\nthe number');
eq(6162n * 2n ** 32n + 1_953_170_298n, WHOLE, '6,162 x 2^32 plus the reserve is rule 3’s total');
{
  //  V = SA^(3/2) / (6 sqrt(pi)) with SA = 2^32, so 36 pi V^2 = 2^96.  In integers, with pi held between two 40-digit bounds.
  const lo = 31415926535897932384626433832795028841971n, hi = lo + 1n, S = 10n ** 40n;
  const below = 2n * WHOLE - 1n, above = 2n * WHOLE + 1n;                           // twice V, less and plus a half
  ok(9n * hi * below * below < 2n ** 96n * S && 9n * lo * above * above > 2n ** 96n * S, 'it is the volume, to the nearest whole number, of the sphere of surface area 2^32');
  eq(WHOLE / 2n ** 32n, 6162n, 'V / SA, whole part, is the share per point');
  eq(WHOLE % 2n ** 32n, 1_953_170_298n, 'and the remainder is the founder’s reserve');
}

console.log('\nthe code');
eq(T.warnings, 0, 'solc has no errors and no warnings');
ok(T.sources.every((s) => s === 'contracts/FhloToken.sol' || s.startsWith('@openzeppelin/contracts/')), `built from our file and OpenZeppelin only (${T.sources.length} files)`);
eq(T.abi.filter((x) => x.type === 'function').map((x) => new ethers.Interface([x]).fragments[0].format()).sort().join(' '), [...ERC20_ONLY].sort().join(' '), 'its functions are the nine of ERC-20 and no others');
ok(!T.abi.some((x) => ['receive', 'fallback'].includes(x.type)), 'no receive and no fallback');
eq(T.immutables, 0, 'nothing in the running code varies by who deployed it');
checkCode(T.code, 'the running code');
ok(opcodes(compile('contracts/FhloWithdrawal.sol').code).has(0xf1), 'negative control: the same scan does find CALL in the withdrawal vault');

console.log('\nthe mint, split');
const sys = await system(m), t = sys.token;
if (sys.stopped) { ok(false, `the mint stopped at the ${sys.stopped}: ${sys.revert}`); finish(); process.exit(1); }
const bal = (a) => t.get('balanceOf', a);
const total = () => t.get('totalSupply');
ok(t.code === T.code, `the deployed code is the compiled code  (${(T.code.length - 2) / 2} bytes, ${ethers.keccak256(T.code)})`);
eq(POOL + RESERVE, WHOLE, 'the two parts are the whole');
eq(POOL, 6162n * 2n ** 32n, 'W1’s part is 6,162 for each point');
eq(await total(), SUPPLY, 'totalSupply is exactly the total');
eq(await bal(sys.w1.address), POOL * ONE, 'W1 has 26,465,588,477,952');
eq(await bal(sys.reserve.address), RESERVE * ONE, 'the reserve contract has 1,953,170,298');
eq(await bal(DEPLOYER), 0n, 'the deployer has none');
eq(t.logs.length, 2, 'two events: one Transfer from zero to each');
eq(await t.get('decimals'), 18n, 'decimals');
eq(await t.get('symbol'), 'FHLO', 'symbol');

console.log('\nnothing is minted unless every contract is in place');
{
  const no = async (what, over, stop, why) => { const x = await system(await evm(), over); eq(`${x.stopped}: ${x.revert}`, `${stop}: ${why}`, what); };
  await no('W1 told of another token', { w1: () => [BOB, signer.address] }, 'token', 'NotReady');
  await no('a reserve told of another token', { reserve: (a, d) => [BOB, ...d.slice(1)] }, 'token', 'NotReady');
  await no('the two addresses the wrong way round', { token: (a) => [a.reserveA, a.w1A] }, 'token', 'revert');
  await no('the reserve named twice', { token: (a) => [a.reserveA, a.reserveA] }, 'token', 'NotReady');
  await no('a wallet with no code in W1’s place', { token: (a) => [BOB, a.reserveA] }, 'token', 'revert');
  await no('no auction contract', { goOn: true, auction: (a, d) => [...d.slice(0, 3), ethers.ZeroAddress, ...d.slice(4)] }, 'token', 'NotReady');
}

console.log('\ntransfers');
//  every FHLO leaves W1 under a permit and in no other way
const pay = async (to, amount, id) => {
  const dl = 1_900_000_000n, h = ethers.id(id), g = signer.signingKey.sign(await sys.w1.get('digest', to, amount, h, dl));
  return sys.w1.call(to, 'withdraw', to, amount, h, dl, g.v, g.r, g.s);
};
ok(!(await pay(ALICE, 6162n * ONE, 'w-1')).revert, 'W1 pays a signed permit in this token');
eq(await bal(ALICE), 6162n * ONE, 'all 6,162 arrive: no fee');
eq(await bal(sys.w1.address), (POOL - 6162n) * ONE, 'and exactly that left W1');
eq((await t.call(ALICE, 'transfer', BOB, 6162n * ONE + 1n)).revert, 'ERC20InsufficientBalance', 'nobody sends more than they have');
eq((await t.call(DEPLOYER, 'transferFrom', ALICE, DEPLOYER, 1n)).revert, 'ERC20InsufficientAllowance', 'the deployer cannot take a holder’s tokens');
await t.call(ALICE, 'approve', BOB, 100n);
ok((await t.call(BOB, 'transferFrom', ALICE, BOB, 60n)).value, 'an approved spender can');
eq((await t.call(BOB, 'transferFrom', ALICE, BOB, 41n)).revert, 'ERC20InsufficientAllowance', 'up to what was approved and no more');
eq((await t.call(ALICE, 'transfer', ethers.ZeroAddress, 1n)).revert, 'ERC20InvalidReceiver', 'sending to zero, a burn by another name, is refused');

console.log('\nno back door');
for (const [n, from] of [['deployer', DEPLOYER], ['W1', sys.w1.address], ['reserve', sys.reserve.address]]) for (const sig of BACK_DOORS)
  ok((await m.raw(from, t.address, doorData(sig))).execResult.exceptionError, `${sig} from the ${n} is refused`);
eq((await Promise.all([sys.w1.address, sys.reserve.address, ALICE, BOB].map(bal))).reduce((a, b) => a + b, 0n), SUPPLY, 'after all of that every token is accounted for');
eq(await total(), SUPPLY, 'and totalSupply has not moved');
ok(!/tocwex|syndicate|slab/i.test(fs.readFileSync(`${REPO}/contracts/FhloToken.sol`, 'utf8')), 'no tocwex or Slab name anywhere in the file');
finish();
