//  auction-test.mjs -- contracts/FhloAuction.sol, with the real reserve, W1 and token behind it, in an
//  in-memory EVM.  Contacts no chain, reads no key.
//    NODE_MODULES=/tmp/fhlo-evm/node_modules node tools/auction-test.mjs
import { ethers, ONE, ok, eq, finish } from './mint-lib.mjs';
import { evm, system, C, who, signer, DAY, LOT, START } from './evm-lib.mjs';

const USD = 10n ** 6n, FLOOR = 308_100_000n;           // $0.05 x 6,162 = $308.10, typed out
const { manager: MGR, extraction: EX, alice, bob, carol, dave, eve } = who;
const P = { [alice]: 0n, [bob]: 256n, [carol]: 65_792n, [dave]: 70_000n };      // a galaxy, a star, two planets
const salt = ethers.id('salt');

async function fresh(token) {
  const m = await evm(), s = await system(m);
  if (s.stopped) throw new Error(s.stopped + ' ' + s.revert);
  const h = { m, s, A: s.auction, U: s.usdc, bal: (a) => s.usdc.get('balanceOf', a), day: (d, more = 0n) => { m.now = START + d * DAY + more; } };
  for (const w of [alice, bob, carol, dave, eve]) { await s.usdc.call(w, 'mint', w, 1_000_000n * USD); await s.usdc.call(w, 'approve', s.auctionA, ethers.MaxUint256); }
  for (const w of [alice, bob, carol, dave]) await s.azimuth.call(w, 'claim', P[w], w);
  h.bid = async (w, lot, amount, locked = amount, point = P[w]) => h.A.call(w, 'bid', lot, point, await h.A.get('sealOf', w, lot, point, amount, salt), locked);
  h.reveal = (w, lot, amount, point = P[w], by = w) => h.A.call(by, 'reveal', lot, point, amount, salt);
  h.settle = (lot, by = eve) => h.A.call(by, 'settle', lot);
  h.refund = (w, lot, by = eve, point = P[w]) => h.A.call(by, 'refund', lot, point);
  h.fhlo = () => Promise.all([s.w1A, s.reserveA].map((a) => s.token.get('balanceOf', a)));
  return h;
}
const good = (r, what) => ok(!r.revert, what + (r.revert ? '  -- ' + r.revert : ''));
const no = (r, why, what) => eq(r.revert, why, what);

console.log('what is fixed when it is deployed');
{
  const { A, s } = await fresh();
  eq(C.Auction.warnings, 0, 'solc has no errors and no warnings'); ok(C.Auction.code.length / 2 < 24576, `under the size limit (${C.Auction.code.length / 2} bytes)`);
  eq(await A.get('reservePrice'), 50_000n, 'the reserve price is $0.05'); eq((await A.get('terms'))[1], FLOOR, 'which is $308.10 a lot');
  eq(await A.get('paymentToken'), s.usdc.address, 'the payment token'); eq(await A.get('extraction'), EX, 'the extraction wallet');
  eq(C.Auction.abi.filter((f) => f.type === 'function' && !['view', 'pure'].includes(f.stateMutability)).map((f) => f.name).sort().join(),
    'bid,noticePaymentToken,noticeReservePrice,noticeResume,pause,refund,reveal,settle', 'four things a bidder uses, four a manager does, and nothing else changes anything');
  eq(ethers.id('collected(uint256)').slice(0, 10), '0x77e840ed', 'collected() is the ledger’s ++collected-selector');
  const bad = async (what, i, v, why = 'BadAddress') => { const x = await system(await evm(), { auction: (a, d) => d.map((y, j) => (j === i ? v(a) : y)) }); eq(`${x.stopped}: ${x.revert}`, 'auction: ' + why, what); };
  await bad('the extraction wallet the same as W1', 3, (a) => a.w1A);
  await bad('the extraction wallet the address whose key signs for W1', 3, () => signer.address);
  await bad('the extraction wallet the reserve', 3, (a) => a.reserveA);
  await bad('no manager', 4, () => ethers.ZeroAddress);
  await bad('a payment token that is no contract', 1, () => eve, 'BadToken');
  await bad('a reserve price of nothing', 5, () => 0n, 'BadPrice');
  const x = await system(await evm(), { reserve: (a, d) => d.map((y, j) => (j === 2 ? eve : y)) }); eq(`${x.stopped}: ${x.revert}`, 'auction: BadAddress', 'a reserve that answers to another auction');
}

console.log('\none lot, from bid to refund');
{
  const h = await fresh(), { A, m, s } = h;
  no(await h.bid(alice, 0n, 400n * USD), 'NotOpen', 'no bid before the first day');
  h.day(0n);
  eq(await A.get('firstLotToday'), 0n, 'lots 0 to 7 are open on day 0 with nobody opening them');
  no(await h.bid(alice, 8n, 400n * USD), 'NotOpen', 'day 1’s lot is not');
  good(await h.bid(alice, 0n, 400n * USD, 900n * USD), '~zod seals 400 behind a lock of 900');
  good(await h.bid(bob, 0n, 700n * USD, 700n * USD), 'a star seals 700');
  good(await h.bid(carol, 0n, 500n * USD, 600n * USD), 'a planet seals 500 behind 600');
  good(await h.bid(dave, 0n, 999n * USD), 'another seals 999, and will not reveal');
  eq(await h.bal(A.address), 3199n * USD, 'the contract holds every lock in full');
  no(await h.bid(eve, 0n, 999n * USD, 999n * USD, 5n), 'NotThePointsOwner', 'a wallet with no point cannot bid');
  no(await h.bid(eve, 0n, 999n * USD, 999n * USD, P[bob]), 'NotThePointsOwner', 'nor with someone else’s point');
  no(await h.bid(alice, 0n, 800n * USD), 'AlreadyBid', 'one bid a point a lot');
  no(await h.bid(alice, 1n, 300n * USD, FLOOR - 1n), 'BelowReservePrice', 'a lock under the reserve price');
  no(await h.reveal(bob, 0n, 700n * USD), 'NotRevealing', 'nothing is revealed while bids are open');
  no(await h.settle(0n), 'NotSettling', 'or settled'); no(await h.refund(bob, 0n), 'NotYet', 'or taken back');

  h.day(1n);
  no(await h.bid(alice, 0n, 800n * USD), 'NotOpen', 'bids are closed');
  good(await h.reveal(alice, 0n, 400n * USD), '400 revealed');
  no(await h.reveal(bob, 0n, 650n * USD), 'WrongSeal', 'another number does not fit the seal');
  no(await h.reveal(bob, 0n, 700n * USD, P[carol]), 'WrongSeal', 'nor does another point');
  good(await h.reveal(bob, 0n, 700n * USD, P[bob], eve), '700 revealed, sent by a helper');
  no(await h.reveal(bob, 0n, 700n * USD), 'AlreadyRevealed', 'once only');
  good(await h.reveal(carol, 0n, 500n * USD), '500 revealed');
  no(await h.reveal(dave, 1n, 1n), 'NoBid', 'a point that never bid');
  no(await h.refund(alice, 0n), 'NotYet', 'a loser waits for the reveal to end'); no(await h.settle(0n), 'NotSettling', 'and so does settling');

  h.day(2n);
  no(await h.reveal(dave, 0n, 999n * USD), 'NotRevealing', 'too late to reveal 999');
  no(await h.refund(bob, 0n), 'NotYet', 'the winner cannot take the lock back');
  eq(await A.get('collected', 0n), false, 'collected() is false');
  const [w0, r0] = await h.fhlo();
  good(await h.settle(0n), 'a stranger settles it');
  eq(await h.bal(EX), 500n * USD, 'the winner pays the second price, 500, to the extraction wallet');
  const [w1, r1] = await h.fhlo(); eq(w1 - w0, LOT, 'one lot of 6,162 is in W1'); eq(r0 - r1, LOT, 'out of the reserve');
  eq(await A.get('collected', 0n), true, 'collected() is true'); eq(await A.get('winnerOf', 0n), P[bob], 'the star won');
  no(await h.settle(0n), 'AlreadySettled', 'once only');
  for (const [w, back, n] of [[alice, 900n, 'the loser’s whole lock'], [bob, 200n, 'the winner’s change'], [carol, 600n, 'the runner-up’s whole lock'], [dave, 999n, 'the silent bidder’s whole lock']]) {
    const b = await h.bal(w); await h.refund(w, 0n); eq(await h.bal(w) - b, back * USD, `${n} comes back, whoever asks`);
    no(await h.refund(w, 0n), 'NothingToRefund', '  and only once');
  }
  eq(await h.bal(A.address), 0n, 'the contract holds nothing'); eq(await h.bal(eve), 1_000_000n * USD, 'the helper got nothing');
  no(await h.settle(1n), 'NoWinner', 'a lot nobody bid on sells to nobody');
}

console.log('\nprices and ties');
{
  const h = await fresh(), { A } = h;
  h.day(0n);
  await h.bid(alice, 0n, 5000n * USD);                                                     // alone
  await h.bid(alice, 1n, 600n * USD); await h.bid(bob, 1n, 600n * USD); await h.bid(carol, 1n, 600n * USD);   // a tie
  await h.bid(alice, 2n, FLOOR); await h.bid(bob, 2n, 100n * USD, 400n * USD);                     // one under the reserve price
  await h.bid(alice, 3n, 700n * USD, 600n * USD);                                               // more than the lock
  h.day(1n);
  await h.reveal(alice, 0n, 5000n * USD);
  await h.reveal(carol, 1n, 600n * USD); await h.reveal(alice, 1n, 600n * USD); await h.reveal(bob, 1n, 600n * USD);
  await h.reveal(alice, 2n, FLOOR);
  no(await h.reveal(bob, 2n, 100n * USD), 'BelowReservePrice', 'a bid under the reserve price does not count');
  no(await h.reveal(alice, 3n, 700n * USD), 'AboveTheLock', 'nor does one above its lock');
  h.day(2n);
  const paid = async (lot) => { const b = await h.bal(EX), r = await h.settle(lot); return r.revert || await h.bal(EX) - b; };
  eq(await paid(0n), FLOOR, 'a lone bidder of 5,000 pays the reserve price');
  eq(await paid(1n), 600n * USD, 'a tie pays the tied price'); eq(await A.get('winnerOf', 1n), P[carol], 'and goes to the highest point, revealed first or not');
  eq(await paid(2n), FLOOR, 'a bid exactly at the reserve price wins'); eq(await paid(3n), 'NoWinner', 'no counted bid, no sale');
}
{
  //  every order of revealing gives one answer
  const h = await fresh(), bids = [[alice, 900n], [bob, 800n], [carol, 900n], [dave, 850n]];
  const perms = (a) => (a.length < 2 ? [a] : a.flatMap((x, i) => perms([...a.slice(0, i), ...a.slice(i + 1)]).map((p) => [x, ...p])));
  const ps = perms(bids); const seen = new Set();
  for (let d = 0n; d < 3n; d++) for (let i = 0n; i < 8n; i++) {
    h.day(d * 3n); const lot = d * 24n + i; for (const [w, a] of bids) await h.bid(w, lot, a * USD);
    h.day(d * 3n + 1n); for (const [w, a] of ps[Number(d * 8n + i)]) await h.reveal(w, lot, a * USD);
    h.day(d * 3n + 2n); const b = await h.bal(EX); await h.settle(lot); seen.add(`${await h.A.get('winnerOf', lot)} pays ${await h.bal(EX) - b}`);
  }
  eq([...seen].join(' | '), `${P[carol]} pays ${900n * USD}`, `all ${ps.length} orders of revealing agree`);
}

console.log('\neight a day, and lots that wait too long');
{
  const h = await fresh(), { A, s } = h;
  for (const d of [0n, 1n]) { h.day(d); if (d) for (let i = 0n; i < 8n; i++) await h.reveal(alice, i, 400n * USD); for (let i = 0n; i < 8n; i++) await h.bid(alice, d * 8n + i, 400n * USD); }
  h.day(2n); for (let i = 8n; i < 16n; i++) await h.reveal(alice, i, 400n * USD);
  h.day(3n); let n = 0; for (let i = 0n; i < 9n; i++) if (!(await h.settle(i)).revert) n++;
  eq(n, 8, 'two days’ lots settled on one day: eight go'); const ex = await h.bal(EX);
  no(await h.settle(8n), 'revert ' + ethers.id('DailyLimit(uint256)').slice(0, 10), 'the ninth is refused by the reserve'); eq(await h.bal(EX), ex, 'and no USDC moved for it');
  h.day(4n); good(await h.settle(8n), 'it goes the next day');
  no(await h.refund(alice, 9n), 'NotYet', 'a winner is held to a sold lot');
  h.day(33n, -1n); no(await h.refund(alice, 9n), 'NotYet', 'to the last second of 30 days');
  h.day(33n); no(await h.settle(9n), 'NotSettling', 'then it can no longer settle'); good(await h.refund(alice, 9n), 'and the winner has the lock back');
}

console.log('\nthe pause');
{
  const h = await fresh(), { A } = h;
  for (const f of ['pause', 'noticeResume']) no(await A.call(eve, f), 'NotTheManager', `a stranger cannot ${f}`);
  no(await A.call(EX, 'pause'), 'NotTheManager', 'nor can the extraction wallet'); no(await A.call(eve, 'noticeReservePrice', 1n), 'NotTheManager', 'nor change the price');
  no(await A.call(eve, 'noticePaymentToken', h.U.address), 'NotTheManager', 'nor the token'); no(await A.call(MGR, 'noticeResume'), 'NotPaused', 'there is nothing to resume');
  h.day(0n); await h.bid(alice, 0n, 500n * USD); await h.bid(bob, 0n, 400n * USD);
  h.day(1n); await h.reveal(alice, 0n, 500n * USD); await h.reveal(bob, 0n, 400n * USD); await h.bid(alice, 8n, 500n * USD); await h.bid(bob, 9n, 500n * USD);
  h.day(2n); await h.settle(0n); await h.reveal(alice, 8n, 500n * USD); await h.bid(carol, 16n, 500n * USD);
  good(await A.call(MGR, 'pause'), 'the manager pauses');
  no(await h.bid(dave, 16n, 500n * USD), 'IsPaused', 'no bid in the same second');
  no(await h.reveal(bob, 9n, 500n * USD), 'LotVoid', 'no reveal');
  for (const [w, l] of [[alice, 8n], [bob, 9n], [carol, 16n]]) { const b = await h.bal(w); await h.refund(w, l); eq(await h.bal(w) - b, 500n * USD, `lot ${l}’s bidder has it all back at once`); }
  h.day(3n); no(await h.settle(8n), 'LotVoid', 'a lot won before the pause does not settle');
  eq(await A.get('collected', 0n), true, 'a lot settled before it stands');
  { const b = await h.bal(alice); await h.refund(alice, 0n); eq(await h.bal(alice) - b, 100n * USD, 'and its winner still has the change'); }
  h.day(3n, 500n); good(await A.call(MGR, 'noticeResume'), 'the manager gives notice');
  eq(await A.get('resumesAt'), START + 34n * DAY, 'it takes effect at the first day boundary 30 days on or later');
  no(await A.call(MGR, 'noticeResume'), 'NotPaused', 'notice is given once');
  h.day(34n, -1n); no(await h.bid(dave, 33n * 8n, 500n * USD), 'IsPaused', 'still paused a second before');
  h.day(34n); good(await h.bid(dave, 34n * 8n, 500n * USD), 'open again'); eq(await A.get('paused'), false, 'and says so');
  h.day(35n); good(await h.reveal(dave, 34n * 8n, 500n * USD), 'and'); h.day(36n); good(await h.settle(34n * 8n), 'a lot after the pause runs its course');
  await A.call(MGR, 'pause'); await A.call(MGR, 'noticeResume'); h.day(50n); await A.call(MGR, 'pause'); h.day(90n);
  eq(await A.get('paused'), true, 'pausing again withdraws the notice to resume');
  eq(await h.s.reserve.get('end'), START + 36_525n * DAY, 'the reserve’s clock never moved');
}

console.log('\nthe reserve price and the payment token');
{
  const h = await fresh(), { A, m } = h, other = await m.deploy(C.Usdc, [18], who.deployer);
  await other.call(alice, 'mint', alice, 10_000n * ONE); await other.call(alice, 'approve', A.address, ethers.MaxUint256);
  h.day(5n, 7n); good(await A.call(MGR, 'noticeReservePrice', 100_000n), 'notice of $0.10');
  good(await A.call(MGR, 'noticePaymentToken', other.address), 'and of a token with 18 places');
  eq((await A.get('notices'))[1], START + 36n * DAY, 'both take effect at a day boundary, no less than 30 days on');
  eq(await A.get('reservePrice'), 50_000n, 'today it is still $0.05');
  h.day(35n); await h.bid(alice, 280n, 400n * USD); await h.bid(bob, 280n, 350n * USD);
  h.day(36n, -1n); eq(await A.get('reservePrice'), 50_000n, 'and a second before');
  h.day(36n); const t = await A.get('terms'); eq(t[0], other.address, 'then the token changes'); eq(t[1], 616_200_000_000_000_000_000n, 'and the lot is $616.20 in it');
  good(await h.bid(alice, 288n, 700n * ONE), 'a new lot takes the new token');
  good(await A.call(MGR, 'noticeReservePrice', 1n), 'another notice, while an old lot is still open');
  good(await h.reveal(alice, 280n, 400n * USD), 'the old lot'); await h.reveal(bob, 280n, 350n * USD);
  h.day(37n); await h.reveal(alice, 288n, 700n * ONE); await h.settle(280n); eq(await h.bal(EX), 350n * USD, 'settles in the token and at the terms it opened with');
  h.day(38n); await h.settle(288n); eq(await other.get('balanceOf', EX), 616_200_000_000_000_000_000n, 'the new one settles in the new token');
  await h.refund(alice, 288n); eq(await other.get('balanceOf', alice), 10_000n * ONE - 616_200_000_000_000_000_000n, 'and the change comes back in it');
  h.day(40n); await A.call(MGR, 'noticeReservePrice', 70_000n); eq(await A.get('reservePrice'), 100_000n, 'a new notice replaces one not yet in effect');
  h.day(66n); eq(await A.get('reservePrice'), 100_000n, 'whose day passes with no change'); h.day(70n); eq(await A.get('reservePrice'), 70_000n, 'and the new one waits its own 30 days');
  no(await A.call(MGR, 'noticeReservePrice', 0n), 'BadPrice', 'a price of nothing'); no(await A.call(MGR, 'noticePaymentToken', eve), 'BadToken', 'a token that is no contract');
}

console.log('\nthe end of the term');
{
  const h = await fresh(), { A, s } = h, last = 36_522n;
  h.day(last); good(await h.bid(alice, last * 8n, 400n * USD), 'the last lots that can still settle');
  h.day(last + 1n); await h.reveal(alice, last * 8n, 400n * USD); no(await h.bid(alice, (last + 1n) * 8n, 400n * USD), 'NotOpen', 'no lot opens that could not');
  h.day(36_525n, -1n); good(await h.settle(last * 8n), 'it settles in the last second of the term');
  h.day(36_525n); good(await s.reserve.call(eve, 'windfall'), 'then the Windfall');
  eq(await s.token.get('balanceOf', who.llc), 1_953_170_298n * ONE - LOT, 'takes all but the one lot sold');
}
{
  const h = await fresh(), lot = 36_522n * 8n; h.day(36_522n); await h.bid(alice, lot, 400n * USD); h.day(36_523n); await h.reveal(alice, lot, 400n * USD);
  h.day(36_525n); no(await h.settle(lot), 'NotSettling', 'a lot nobody settled in time does not sell'); good(await h.refund(alice, lot), 'and the winner has the lock back');
}
finish();
