//  pause-page-test.mjs -- the script in web/pause.html, run against the real auction contract in an
//  in-memory EVM, with a stand-in wallet and a stand-in for the page's own elements (there is no
//  browser on this machine, so how the page LOOKS is not judged here).  Contacts no chain, reads no key.
//    NODE_MODULES=/tmp/fhlo-evm/node_modules node tools/pause-page-test.mjs
import fs from 'fs';
import vm from 'vm';
import { ok, eq, finish } from './mint-lib.mjs';
import { evm, system, C, who, DAY, START } from './evm-lib.mjs';

const FILE = new URL('../web/pause.html', import.meta.url);
const src = fs.readFileSync(FILE, 'utf8');
const m = await evm(), s = await system(m);
m.now = START + DAY;
const sel = Object.fromEntries([...src.matchAll(/(\w+): '(0x[0-9a-f]{8})'/g)].map((x) => [x[1], x[2]]));
for (const [f, x] of Object.entries(sel)) eq(x, C.Auction.iface.getFunction(f).selector, `the page’s selector for ${f}`);
eq(src.match(/^const AUCTION = '(.*)';$/m)[1].replace(/^0x[0-9a-fA-F]{40}$/, ''), '', 'the contract is set in one line');

const script = src.match(/<script>([\s\S]*)<\/script>/)[1];
let account = who.eve, chain = 1, refuse = false; const sent = [];
async function wallet({ method, params }) {
  if (method === 'eth_requestAccounts') return [account];
  if (method === 'eth_chainId') return '0x' + chain.toString(16);
  if (method === 'wallet_switchEthereumChain') { chain = Number(params[0].chainId); return null; }
  if (method === 'eth_getTransactionReceipt') return { status: sent[Number(params[0])].status };
  if (!['eth_call', 'eth_sendTransaction'].includes(method)) throw new Error('the wallet was asked for ' + method);
  const c = params[0];
  if (method === 'eth_sendTransaction' && refuse) throw new Error('User rejected the request.');
  const r = await m.raw(c.from || who.eve, c.to, c.data);
  if (method === 'eth_sendTransaction') { sent.push({ ...c, status: r.execResult.exceptionError ? '0x0' : '0x1' }); return '0x' + (sent.length - 1).toString(16); }
  return '0x' + Buffer.from(r.execResult.returnValue).toString('hex');
}
//  the page's elements, as the page itself declares them: an id the script uses and the page lacks fails
let el;
function open(auction) {
  el = Object.fromEntries([...src.matchAll(/<(\w+) id="(\w+)"([^>]*)>([^<]*)/g)].map((x) => [x[2], { textContent: x[4], disabled: / disabled/.test(x[3]) }]));
  const document = { getElementById: (id) => { if (!el[id]) throw new Error('no element ' + id); return el[id]; } };
  vm.runInNewContext(script.replace(/^const AUCTION = '.*';$/m, `const AUCTION = '${auction}';`),
    { document, window: { ethereum: { request: wallet } }, confirm: () => true, setTimeout: (f) => setTimeout(f, 1), Date, console });
}
const text = (id) => el[id].textContent, off = (id) => el[id].disabled;
const press = async (id, id2, re) => { if (el[id].disabled) return ok(false, `${id} could not be pressed`); el[id].onclick(); await new Promise((r) => setTimeout(r, 400)); ok(new RegExp(re).test(text(id2)), `${id}: "${text(id2)}"`); };

open('');
await press('connect', 'said', 'No auction contract');
open(s.auctionA);
ok(await off('pause') && await off('resume'), 'nothing can be pressed before a wallet is connected');
await press('connect', 'state', 'running');
eq(chain, 11155111, 'the wallet is moved to the right network');
ok(await off('pause') && /not the auction's manager/.test(await text('said')), 'a stranger’s wallet cannot press Pause');
account = who.manager;
await press('connect', 'state', 'running');
ok(!(await off('pause')) && await off('resume'), 'the manager can pause, and cannot restart what is running');
refuse = true; await press('pause', 'said', 'Not done'); ok(!(await s.auction.get('paused')) && !(await off('pause')), 'refused in the wallet: nothing changes and the button comes back');
refuse = false; await press('pause', 'state', 'PAUSED. No restart');
ok(await s.auction.get('paused'), 'one press pauses the contract');
ok(await off('pause') && !(await off('resume')), 'then only the restart notice is left');
await press('resume', 'state', 'starts again on');
eq(await s.auction.get('resumesAt'), await s.auction.get('noticeEnds'), 'the notice is the contract’s 30 days');
ok(!(await off('pause')) && await off('resume'), 'Pause works again, to cancel the notice');
await press('pause', 'state', 'No restart');
eq(sent.map((x) => x.to).join(), Array(sent.length).fill(s.auctionA).join(), `all ${sent.length} transactions went to the auction, and to nothing else`);
finish();
