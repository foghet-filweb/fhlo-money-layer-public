//  safe-lib.mjs -- the officers' 2-of-3 Safe (Safe 1.4.1, the standard contracts at their standard addresses, the
//  same on Sepolia and mainnet): what an officer signs, and the call that carries the signatures.
//  Shared by tools/mint-run.mjs and tools/mint-sign.mjs, so both work the hash out from the same fields.
import fs from 'fs';
import { ethers, MODS } from './mint-lib.mjs';

export const SAFE = {
  singleton: '0x41675C099F32341bf84BFc5382aF534df5C7461a', factory: '0x4e1DCf7AD4e460CfD30791CCC4F9c8a4f820ec67', handler: '0xfd0732Dc9E303f09fCEf3a7388Ad10A83459Ec99' };
const art = (p) => JSON.parse(fs.readFileSync(`${MODS}/@safe-global/safe-contracts/build/artifacts/contracts/${p}`, 'utf8'));
export const ART = { singleton: art('Safe.sol/Safe.json'), factory: art('proxies/SafeProxyFactory.sol/SafeProxyFactory.json'), handler: art('handler/CompatibilityFallbackHandler.sol/CompatibilityFallbackHandler.json') };
export const safeC = { iface: new ethers.Interface(ART.singleton.abi) }, factoryC = { iface: new ethers.Interface(ART.factory.abi) };

const TYPES = { SafeTx: [['address', 'to'], ['uint256', 'value'], ['bytes', 'data'], ['uint8', 'operation'], ['uint256', 'safeTxGas'], ['uint256', 'baseGas'], ['uint256', 'gasPrice'],
  ['address', 'gasToken'], ['address', 'refundReceiver'], ['uint256', 'nonce']].map(([type, name]) => ({ type, name })) };
const Z = ethers.ZeroAddress;
//  a plain call: no ether, no delegatecall, no gas refund to anybody
const parts = (q) => [{ chainId: q.chain, verifyingContract: q.safe }, TYPES, { to: q.to, value: 0, data: q.data, operation: 0, safeTxGas: 0, baseGas: 0, gasPrice: 0, gasToken: Z, refundReceiver: Z, nonce: q.nonce }];
export const safeHash = (q) => ethers.TypedDataEncoder.hash(...parts(q));
export const signSafe = (wallet, q) => wallet.signTypedData(...parts(q));
//  signatures: [{ signer, signature }].  The Safe wants them in order of address
export function execData(q, sigs) {
  const s = [...sigs].sort((a, b) => (BigInt(a.signer) < BigInt(b.signer) ? -1 : 1)).map((x) => x.signature.slice(2)).join('');
  return safeC.iface.encodeFunctionData('execTransaction', [q.to, 0, q.data, 0, 0, 0, 0, Z, Z, '0x' + s]);
}

//  everything an officer is ever asked to sign, and nothing else, in words
const KNOWN = new ethers.Interface(['function transfer(address to, uint256 amount)', 'function pause(bytes32 root)', 'function pause()', 'function noticeResume()',
  'function propose((uint8 op, uint32 signerId, address verifier, bytes32 root)[] changes)']);
const OPS = ['add a permit signer', 'retire a permit signer', 'add a root to a retired signer', 'add a root to the pause', 'lift the pause'];
export function inWords(q) {
  const p = KNOWN.parseTransaction({ data: q.data });
  if (!p) return null;
  if (p.name === 'transfer') return `send ${ethers.formatUnits(p.args.amount, 18).replace(/\.0$/, '').replace(/\B(?=(\d{3})+(?!\d))/g, ',')} tokens of ${q.to} to ${p.args.to}`;
  if (p.signature === 'pause()') return `pause the auction ${q.to} at once; this voids every open lot`;
  if (p.name === 'pause') return `pause the vault ${q.to} at once, except for permits under root ${p.args.root}`;
  if (p.name === 'noticeResume') return `give 30 days' notice that the auction ${q.to} starts again`;
  return `propose to the vault ${q.to}, to happen 48 hours later: ${p.args.changes.map((c) => OPS[Number(c.op)] + (c.verifier === Z ? '' : ' ' + c.verifier)).join('; ')}`;
}
