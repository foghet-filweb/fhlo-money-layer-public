//  evm-lib.mjs -- an in-memory EVM with a clock, and the whole mint in it: W1, the reserve, the auction
//  and the token, deployed in the order the real ones must be.  Contacts no chain, reads no key.
//  Shared by mint-test, reserve-test and auction-test.

import path from 'path';
import { pathToFileURL } from 'url';
import { MODS, ethers, compile } from './mint-lib.mjs';

const esm = (p) => import(pathToFileURL(path.join(MODS, p, 'dist/esm/index.js')).href);
const { createVM } = await esm('@ethereumjs/vm');
const { Common, Mainnet, Hardfork } = await esm('@ethereumjs/common');
const { hexToBytes, bytesToHex, createAddressFromString } = await esm('@ethereumjs/util');

export const DAY = 86400n;
export const LOT = 6162n * 10n ** 18n;
export const START = 1_800_000_000n;                  // the first auction, on the test clock
const at = (h) => createAddressFromString(h.toLowerCase());
//  chain id 11155111, not mainnet: the stand-in contracts refuse to exist on mainnet
const common = new Common({ chain: { ...Mainnet, name: 'test', chainId: 11155111 }, hardfork: Hardfork.Cancun });

export async function evm() {
  const vm = await createVM({ common }), me = { now: START - 5n * DAY, block: 1n, vm };
  const nonces = {};
  me.raw = (from, to, data, value = 0n) => vm.evm.runCall({ caller: at(from), to: to && at(to), data: hexToBytes(data), value, gasLimit: 10_000_000n,
    block: { header: { number: me.block, timestamp: me.now, gasLimit: 30_000_000n, baseFeePerGas: 0n, coinbase: at('0x' + 'cb'.repeat(20)), difficulty: 0n, prevRandao: new Uint8Array(32), getBlobGasPrice: () => 0n } } });
  const why = (c, r) => { const out = bytesToHex(r.execResult.returnValue); try { return c.iface.parseError(out).name; } catch { return out.length > 2 ? 'revert ' + out.slice(0, 10) : 'revert'; } };
  //  where a deployer's nth contract will be, before it is there
  me.ahead = async (from, n = 0n) => { const a = await vm.stateManager.getAccount(at(from)); return ethers.getCreateAddress({ from, nonce: (a ? a.nonce : 0n) + n }); };
  me.deploy = async (c, args, from) => {
    const r = await me.raw(from, null, c.bin + c.iface.encodeDeploy(args).slice(2));
    if (r.execResult.exceptionError) return { revert: why(c, r) };
    return me.on(c, r.createdAddress.toString(), { logs: r.execResult.logs || [], code: bytesToHex(r.execResult.returnValue) });
  };
  me.on = (c, address, more = {}) => ({ c, address, ...more,
    //  a call: { value, logs } or { revert: name }
    call: async (from, fn, ...args) => {
      const r = await me.raw(from, address, c.iface.encodeFunctionData(fn, args));
      if (r.execResult.exceptionError) return { revert: why(c, r) };
      const v = c.iface.decodeFunctionResult(fn, bytesToHex(r.execResult.returnValue));
      return { value: v.length === 1 ? v[0] : v, logs: r.execResult.logs || [] };
    },
    get: async (fn, ...args) => {                     // a view, thrown rather than returned if it fails
      const r = await me.raw('0x' + 'ee'.repeat(20), address, c.iface.encodeFunctionData(fn, args));
      if (r.execResult.exceptionError) throw new Error(`${fn}: ${why(c, r)}`);
      const v = c.iface.decodeFunctionResult(fn, bytesToHex(r.execResult.returnValue));
      return v.length === 1 ? v[0] : v;
    } });
  return me;
}

export const C = {
  Token: compile('contracts/FhloToken.sol'), Reserve: compile('contracts/FhloReserve.sol'), Auction: compile('contracts/FhloAuction.sol'),
  Vault: compile('contracts/FhloWithdrawal.sol'), Usdc: compile('contracts/test/TestUSDC.sol'), Azimuth: compile('contracts/test/TestAzimuth.sol'),
};

export const who = Object.fromEntries(['deployer', 'llc', 'extraction', 'manager', 'alice', 'bob', 'carol', 'dave', 'eve']
  .map((n) => [n, ethers.getAddress(ethers.id('fhlo test ' + n).slice(0, 42))]));
export const signer = ethers.Wallet.createRandom();   // a fresh throwaway each run

//  The whole mint.  `over` replaces a constructor argument, to see a wrong one refused; it is given the
//  right ones.  Stops at the first refusal and says where.
export async function system(m, over = {}) {
  const d = who.deployer;
  const usdc = await m.deploy(C.Usdc, [6], d), azimuth = await m.deploy(C.Azimuth, [], d);
  const [w1A, reserveA, auctionA, tokenA] = await Promise.all([0n, 1n, 2n, 3n].map((n) => m.ahead(d, n)));
  const a = { w1A, reserveA, auctionA, tokenA, usdc: usdc.address, azimuth: azimuth.address };
  const get = (k, dflt) => (over[k] ? over[k](a, dflt) : dflt);
  const s = { ...a, usdc, azimuth };
  s.w1 = await m.deploy(C.Vault, get('w1', [tokenA, signer.address]), d);
  s.reserve = await m.deploy(C.Reserve, get('reserve', [tokenA, w1A, auctionA, who.llc, START]), d);
  if (s.reserve.revert) return { ...s, stopped: 'reserve', revert: s.reserve.revert };
  s.auction = await m.deploy(C.Auction, get('auction', [reserveA, usdc.address, azimuth.address, who.extraction, who.manager, 50_000n]), d);
  if (s.auction.revert && !over.goOn) return { ...s, stopped: 'auction', revert: s.auction.revert };
  s.token = await m.deploy(C.Token, get('token', [w1A, reserveA]), d);
  if (s.token.revert) return { ...s, stopped: 'token', revert: s.token.revert };
  return s;
}
