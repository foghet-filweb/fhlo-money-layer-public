//  reserve-test.mjs -- contracts/FhloReserve.sol in an in-memory EVM.  Contacts no chain, reads no key.
//    NODE_MODULES=/tmp/fhlo-evm/node_modules node tools/reserve-test.mjs
import { ethers, ONE, ok, eq, finish } from './mint-lib.mjs';
import { evm, system, C, who, signer, DAY, LOT, START } from './evm-lib.mjs';

const RESERVE = 1_953_170_298n * ONE, TERM = 36_525n * DAY;
const m = await evm(), s = await system(m), { reserve: R, token: T } = s;
const AUCTION = s.auctionA, bal = (a) => T.get('balanceOf', a);
const release = (lot, from = AUCTION) => R.call(from, 'release', lot);       // the auction, impersonated

console.log('what is fixed when it is deployed');
eq(C.Reserve.warnings, 0, 'solc has no errors and no warnings');
for (const [f, v] of [['token', T.address], ['w1', s.w1.address], ['auction', AUCTION], ['llc', who.llc], ['start', START], ['end', START + TERM]]) eq(await R.get(f), v, f);
eq(await R.get('LOT'), LOT, 'a lot is 6,162'); eq(await R.get('LOTS_A_DAY'), 8n, 'eight a day'); eq(await R.get('TERM_DAYS'), 36_525n, 'the term in days');
eq(C.Reserve.abi.filter((f) => f.type === 'function' && !['view', 'pure'].includes(f.stateMutability)).map((f) => f.name).sort().join(), 'release,windfall',
  'only two functions change anything: no owner, no admin, no pause, no setter');
{
  const no = async (what, i, v, want) => { const x = await system(await evm(), { reserve: (a, d) => d.with ? d.with(i, v(a)) : d.map((y, j) => (j === i ? v(a) : y)) }); eq(`${x.stopped}: ${x.revert}`, 'reserve: ' + want, what); };
  await no('no LLC address', 3, () => ethers.ZeroAddress, 'BadAddress');
  await no('the LLC and W1 the same', 3, (a) => a.w1A, 'BadAddress');
  await no('W1 a wallet with no code', 1, () => who.bob, 'BadAddress');
  await no('a first auction in the past', 4, () => START - 6n * DAY, 'StartInThePast');
}

console.log('\nonly the auction, only in the term');
eq((await release(0n)).revert, 'NotStarted', 'before the first auction, not even the auction contract');
m.now = START;
for (const [n, a] of [['the deployer', who.deployer], ['the auction’s manager', who.manager], ['the LLC', who.llc], ['W1', s.w1.address], ['W1’s signer', signer.address], ['a stranger', who.eve]])
  eq((await release(0n, a)).revert, 'NotTheAuction', `${n} releases nothing`);
eq((await R.call(who.llc, 'windfall')).revert, 'TermNotOver', 'no Windfall on the first day, even for the LLC');

console.log('\neight a day');
const w0 = await bal(s.w1.address);
for (let i = 0n; i < 8n; i++) await release(i);
eq(await bal(s.w1.address) - w0, 8n * LOT, 'eight lots go to W1, 6,162 each');
eq(await bal(R.address), RESERVE - 8n * LOT, 'and leave the reserve');
eq((await release(8n)).revert, 'DailyLimit', 'a ninth is refused');
m.now = START + DAY - 1n;
eq((await release(8n)).revert, 'DailyLimit', 'and still refused in the last second of the day');
m.now = START + DAY;
eq((await release(3n)).revert, 'AlreadyReleased', 'the same lot twice is refused, on any day');
ok(!(await release(8n)).revert, 'the next day begins and the ninth goes');
m.now = START + 11n * DAY;
let n = 0; for (let i = 100n; i < 130n; i++) if (!(await release(i)).revert) n++;
eq(n, 8, 'after nine idle days it is still eight: a missed day is missed');
eq(await bal(s.w1.address) - w0, 17n * LOT, 'W1 has had seventeen lots');

console.log('\nthe end of the term');
m.now = START + TERM - 1n;
ok(!(await release(500n)).revert, 'a lot can go in the last second');
eq((await R.call(who.eve, 'windfall')).revert, 'TermNotOver', 'and the Windfall cannot');
m.now = START + TERM;
eq((await release(501n)).revert, 'TermOver', 'a second later no lot can go');
const left = await bal(R.address), total = await T.get('totalSupply');
eq(left, RESERVE - 18n * LOT, 'what is left');
ok(!(await R.call(who.eve, 'windfall')).revert, 'a stranger triggers the Windfall');
eq(await bal(who.llc), left, 'all of it goes to the LLC'); eq(await bal(who.eve), 0n, 'and none to the stranger'); eq(await bal(R.address), 0n, 'nothing stays');
eq((await R.call(who.eve, 'windfall')).revert, 'NothingLeft', 'a second Windfall has nothing to send');
eq(await T.get('totalSupply'), total, 'no FHLO was made or lost');
ok((await m.raw(who.eve, R.address, '0x', 1n)).execResult.exceptionError, 'it takes no ether');
finish();
