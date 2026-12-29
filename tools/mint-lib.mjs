//  mint-lib.mjs -- what tools/mint-test.mjs and tools/sepolia-mint.mjs share: one compile of
//  contracts/FhloToken.sol and one set of checks on the compiled code, so the test and the
//  deployment cannot drift apart.

import fs from 'fs';
import path from 'path';
import { createRequire } from 'module';
import { fileURLToPath } from 'url';

export const REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const MODS = process.env.NODE_MODULES || path.join(REPO, 'node_modules');
const req = createRequire(path.join(MODS, 'noop.js'));
export const { ethers } = req('ethers');
export const solc = req('solc');

export const ONE = 10n ** 18n;
export const WHOLE = 26_467_541_648_250n;             // rule 3, typed out: not derived from the contract
export const SUPPLY = WHOLE * ONE;

let pass = 0, fail = 0;
export const ok = (b, what) => { b ? pass++ : fail++; console.log((b ? '  PASS  ' : '  FAIL  ') + what); return b; };
export const eq = (a, b, what) => ok(String(a).toLowerCase() === String(b).toLowerCase(), `${what}  (${a}${String(a).toLowerCase() === String(b).toLowerCase() ? '' : ' wanted ' + b})`);
export const finish = () => { console.log(`\n${fail ? 'FAILED' : 'ALL PASS'}: ${pass} passed, ${fail} failed`); process.exitCode = fail ? 1 : 0; };

export function compile(file) {                        // the settings of tools/compile-withdrawal.js
  const sources = {};
  const add = (name) => {
    if (sources[name]) return;
    const content = fs.readFileSync(name.startsWith('@') ? path.join(MODS, name) : path.join(REPO, name), 'utf8');
    sources[name] = { content };
    for (const m of content.matchAll(/^import[^;]*?"([^"]+)";/gm))
      add(m[1].startsWith('@') ? m[1] : path.posix.join(path.posix.dirname(name), m[1]));
  };
  add(file);
  const settings = { optimizer: { enabled: true, runs: 200 }, evmVersion: 'cancun',
    outputSelection: { '*': { '*': ['abi', 'metadata', 'evm.bytecode.object', 'evm.deployedBytecode'] } } };
  const out = JSON.parse(solc.compile(JSON.stringify({ language: 'Solidity', sources, settings })));
  const said = out.errors || [];
  const bad = said.find((e) => e.severity === 'error');
  if (bad) throw new Error(bad.formattedMessage);
  const c = out.contracts[file][path.basename(file, '.sol')];
  return { file, settings, warnings: said.length, sources: Object.keys(sources), abi: c.abi, iface: new ethers.Interface(c.abi),
    bin: '0x' + c.evm.bytecode.object, code: '0x' + c.evm.deployedBytecode.object,
    refs: Object.values(c.evm.deployedBytecode.immutableReferences || {}).flat(),
    immutables: Object.keys(c.evm.deployedBytecode.immutableReferences || {}).length };
}

//  The nine functions of ERC-20, and nothing else.
export const ERC20_ONLY = ['allowance(address,address)', 'approve(address,uint256)', 'balanceOf(address)', 'decimals()',
  'name()', 'symbol()', 'totalSupply()', 'transfer(address,uint256)', 'transferFrom(address,address,uint256)'];

//  Calls a token with a back door would answer.  This one must refuse every one of them.
export const BACK_DOORS = ['mint(address,uint256)', 'mint(uint256)', 'burn(uint256)', 'burnFrom(address,uint256)', 'owner()',
  'transferOwnership(address)', 'pause()', 'setFee(uint256)', 'upgradeTo(address)', 'grantRole(bytes32,address)', 'blacklist(address)'];
export const doorData = (sig) => {
  const f = ethers.FunctionFragment.from('function ' + sig);
  const v = { address: '0x' + '11'.repeat(20), uint256: 1n, bytes32: ethers.ZeroHash };
  return new ethers.Interface([f]).encodeFunctionData(f, f.inputs.map((i) => v[i.type]));
};

//  Opcodes in runtime code, stepping over PUSH data and leaving off the metadata at the end.
export function opcodes(code) {
  const b = ethers.getBytes(code), end = b.length - 2 - (b[b.length - 2] * 256 + b[b.length - 1]);
  const seen = new Set();
  for (let i = 0; i < end; i++) { seen.add(b[i]); if (b[i] >= 0x60 && b[i] <= 0x7f) i += b[i] - 0x5f; }
  return seen;
}
export function checkCode(code, who) {
  const seen = opcodes(code);
  const banned = { CREATE: 0xf0, CALL: 0xf1, CALLCODE: 0xf2, DELEGATECALL: 0xf4, CREATE2: 0xf5, STATICCALL: 0xfa, SELFDESTRUCT: 0xff };
  const hit = Object.keys(banned).filter((k) => seen.has(banned[k]));
  ok(hit.length === 0, `${who} cannot call out, delegate, create or self-destruct${hit.length ? '  -- has ' + hit : ''}`);
}
