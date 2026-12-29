// compile-withdrawal.js -- compile contracts/FhloWithdrawal.sol with solc 0.8.24.
//
// It compiles.  It does not deploy, and it cannot: it builds no transaction, holds no key and
// contacts no RPC endpoint.  Deploying is a separate, deliberate act that nothing in this repo does.
//
// Setup, user level, no sudo:
//     mkdir -p /tmp/solc-0824 && cd /tmp/solc-0824
//     npm install solc@0.8.24 @openzeppelin/contracts@5.6.1
//     NODE_PATH=$PWD/node_modules node /path/to/fhlo-escrow/tools/compile-withdrawal.js \
//         /path/to/fhlo-escrow/contracts/FhloWithdrawal.sol $PWD/node_modules
//
// The second argument is the node_modules directory that holds @openzeppelin, which may be a
// different one from NODE_PATH if the packages were installed separately.  Output: <Contract>.abi.json
// and <Contract>.bin in the directory you run it from -- never in the repo -- and a one-line size
// report per contract.
// Any solc error is printed and the script exits non-zero without writing anything.

const fs = require('fs'), path = require('path');
const solc = require('solc');
const OZ = process.argv[3];                 // node_modules root that holds @openzeppelin
const SRC = process.argv[2];                // the .sol file to compile
const name = path.basename(SRC);

function resolve(p) {
  if (p.startsWith('@')) return path.join(OZ, p);
  return path.resolve(path.dirname(SRC), p);
}

const input = {
  language: 'Solidity',
  sources: { [name]: { content: fs.readFileSync(SRC, 'utf8') } },
  settings: {
    optimizer: { enabled: true, runs: 200 },
    evmVersion: 'cancun',
    outputSelection: { '*': { '*': ['abi', 'evm.bytecode.object', 'evm.deployedBytecode.object', 'metadata'] } }
  }
};

const out = JSON.parse(solc.compile(JSON.stringify(input), {
  import: (p) => {
    try { return { contents: fs.readFileSync(resolve(p), 'utf8') }; }
    catch (e) { return { error: 'not found: ' + p }; }
  }
}));

console.log('compiler ' + solc.version());
let fatal = 0;
for (const e of (out.errors || [])) {
  console.log('[' + e.severity + '] ' + e.formattedMessage.trim().split('\n')[0]);
  if (e.severity === 'error') fatal++;
}
if (fatal) { console.log('RESULT: ' + fatal + ' error(s), no contract produced'); process.exit(1); }
for (const f of Object.keys(out.contracts || {})) {
  for (const c of Object.keys(out.contracts[f])) {
    const o = out.contracts[f][c];
    const dep = o.evm.deployedBytecode.object;
    const cre = o.evm.bytecode.object;
    if (!cre) continue;
    console.log(c + ': creation ' + (cre.length/2) + ' bytes, runtime ' + (dep.length/2) + ' bytes (limit 24576), abi entries ' + o.abi.length);
    fs.writeFileSync(path.join(process.cwd(), c + '.abi.json'), JSON.stringify(o.abi, null, 2));
    fs.writeFileSync(path.join(process.cwd(), c + '.bin'), cre);
  }
}
console.log('RESULT: compiled, nothing deployed');
