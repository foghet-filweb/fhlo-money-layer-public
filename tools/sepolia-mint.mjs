//  FINISHED (24 December 2026), and kept as the record of that run.  FhloToken's constructor now takes
//  two addresses, so this only runs at commit 370497d; tools/sepolia-reserve.mjs is what replaces it.
//
//  sepolia-mint.mjs -- deploy contracts/FhloToken.sol on Sepolia and prove supply, balances and a transfer.
//
//    node tools/sepolia-mint.mjs check    reads only: simulates the deployment, sends nothing
//    node tools/sepolia-mint.mjs live     deploys once, sends one transfer, then checks at both nodes
//
//  Sepolia only: it stops if either node is on another chain.  It does NOT publish the source anywhere.
//  Keys are the Sepolia TEST keys in FHLO_KEYS (default /path/to/fhloston-keys); none is ever printed.
//  A live run keeps its transaction hashes in FHLO_RUN/mint-run.json, each written the moment it is sent,
//  so running it again carries on with the same token instead of deploying another.

import fs from 'fs';
import { ethers, solc, ONE, SUPPLY, ok, eq, finish, compile, BACK_DOORS, doorData, checkCode } from './mint-lib.mjs';

const MODE = process.argv[2];
if (!['check', 'live'].includes(MODE)) { console.log('usage: sepolia-mint.mjs check|live'); process.exit(2); }
const CHAIN = 11155111n, RPC = ['https://ethereum-sepolia-rpc.publicnode.com', 'https://sepolia.drpc.org'];
const KEYS = process.env.FHLO_KEYS || '/path/to/fhloston-keys', RUN = `${process.env.FHLO_RUN || '/path/to/fhloston-tools/sepolia'}/mint-run.json`;
const key = (n) => new ethers.Wallet(fs.readFileSync(`${KEYS}/${n}.key`, 'utf8').trim());
const D = key('sepolia-deployer'), W = key('sepolia-recipient').address, SENT = 6162n * ONE;
const prov = RPC.map((u) => new ethers.JsonRpcProvider(u, Number(CHAIN), { staticNetwork: true, batchMaxCount: 1 }));
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function retry(f, n = 4) { for (let i = 0; ; i++) { try { return await f(); } catch (e) { if (i >= n || e.code === 'CALL_EXCEPTION') throw e; await sleep(2000 * 2 ** i); } } }

console.log(`FHLO mint on Sepolia -- ${MODE === 'live' ? 'LIVE' : 'CHECK (nothing sent)'}\n${new Date().toISOString()}  compiler ${solc.version()}`);
const T = compile('contracts/FhloToken.sol'), init = T.bin + T.iface.encodeDeploy([D.address]).slice(2);
for (const [i, p] of prov.entries()) if (BigInt(await retry(() => p.send('eth_chainId', []))) !== CHAIN) throw new Error(`node ${i + 1} is not Sepolia`);
console.log(`deployer and first holder ${D.address}\ntest recipient            ${W}`);

const run = fs.existsSync(RUN) ? JSON.parse(fs.readFileSync(RUN, 'utf8')) : {};
if (MODE === 'check') {
  const sim = await retry(() => prov[0].call({ from: D.address, data: init }));
  ok(sim === T.code, 'a simulated deployment on live Sepolia state gives the compiled code');
  const [gas, fee, bal, n, pend] = await Promise.all([prov[0].estimateGas({ from: D.address, data: init }), prov[0].getFeeData(), prov[0].getBalance(D.address), prov[0].getTransactionCount(D.address), prov[0].getTransactionCount(D.address, 'pending')]);
  ok(bal > gas * fee.maxFeePerGas * 2n, `the deployer can pay: has ${ethers.formatEther(bal)}, needs about ${ethers.formatEther(gas * fee.maxFeePerGas)} test ETH (${gas} gas)`);
  eq(pend, n, 'the deployer has nothing else waiting');
  console.log(`  a live run would ${run.deploy ? 'carry on from ' + run.deploy : 'deploy now'}`);
  finish();
} else {
  const w = D.connect(prov[0]);
  const step = async (name, tx) => {
    if (!run[name]) { run[name] = (await w.sendTransaction(tx)).hash; fs.writeFileSync(RUN, JSON.stringify(run, null, 1), { mode: 0o600 }); }
    const [r] = await Promise.all(prov.map((p) => p.waitForTransaction(run[name], 3, 900000)));
    if (!r || r.status !== 1) throw new Error(`${name} failed on chain: ${run[name]}`);
    console.log(`  ${name}: ${r.hash}  block ${r.blockNumber}  gas ${r.gasUsed}`);
    return r;
  };
  console.log('\nsent');
  const dep = await step('deploy', { data: init }), token = dep.contractAddress;
  console.log(`  token ${token}`);
  const sent = await step('transfer', { to: token, data: T.iface.encodeFunctionData('transfer', [W, SENT]) });

  for (const [i, p] of prov.entries()) {
    console.log(`\nnode ${i + 1}: ${RPC[i]}`);
    const c = new ethers.Contract(token, T.abi, p), a = { blockTag: sent.blockNumber }, b = { blockTag: sent.blockNumber - 1 };
    const v = (fn, args = [], o = a) => retry(() => c[fn](...args, o));
    ok(await retry(() => p.getCode(token)) === T.code, `the code on chain is byte for byte the compiled code  (${ethers.keccak256(T.code)})`);
    eq(await v('totalSupply'), SUPPLY, 'totalSupply is 26,467,541,648,250 with 18 decimals');
    eq(await v('decimals'), 18, 'decimals'); eq(await v('name'), 'FHLO', 'name'); eq(await v('symbol'), 'FHLO', 'symbol');
    eq(await v('balanceOf', [D.address], b), SUPPLY, 'before the transfer the first holder had all of it');
    eq(await v('balanceOf', [W], b), 0, 'and the recipient had none');
    eq(await v('balanceOf', [W]), SENT, 'after it the recipient has exactly the 6,162 sent: no fee');
    eq(await v('balanceOf', [D.address]), SUPPLY - SENT, 'and the first holder has exactly the rest');
    const logs = await retry(() => p.getLogs({ address: token, fromBlock: dep.blockNumber, toBlock: sent.blockNumber }));
    const mints = logs.filter((l) => l.topics[1] === ethers.ZeroHash);
    eq(`${logs.length} events, ${mints.length} mint`, '2 events, 1 mint', 'one mint and one transfer, and nothing else');
    let refused = 0;
    for (const s of BACK_DOORS) try { await retry(() => p.call({ from: D.address, to: token, data: doorData(s) })); } catch (e) { if (e.code === 'CALL_EXCEPTION') refused++; else throw e; }
    eq(refused, BACK_DOORS.length, 'every back-door call from the deployer is refused (mint, burn, owner, pause, fee, upgrade and so on)');
  }
  console.log(''); checkCode(await retry(() => prov[0].getCode(token)), 'the code on chain');
  finish();
}
