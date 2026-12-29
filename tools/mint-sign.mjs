//  mint-sign.mjs -- one officer looks at one request and signs it.
//
//    node tools/mint-sign.mjs REQUEST.json                  shows it, signs nothing
//    node tools/mint-sign.mjs REQUEST.json --key KEYFILE    shows it and signs; writes REQUEST.<address>.sig
//
//  It works the hash out itself and does not take the one written in the request.  It contacts nothing.  It refuses any
//  call it cannot put into words.  KEYFILE is a TEST key: it refuses to sign for any chain but Sepolia.
//  An officer with a hardware wallet signs the same typed data there; the .sig file is {"signer","signature"}.
import fs from 'fs';
import { ethers } from './mint-lib.mjs';
import { safeHash, signSafe, inWords } from './safe-lib.mjs';

const [file, flag, keyFile] = process.argv.slice(2);
if (!file || (flag && flag !== '--key') || (flag && !keyFile)) { console.log('usage: mint-sign.mjs REQUEST.json [--key KEYFILE]'); process.exit(2); }
const q = JSON.parse(fs.readFileSync(file, 'utf8')), words = inWords(q), hash = safeHash(q);
if (!words) { console.log('REFUSED: this is not a call an officer is ever asked to make'); process.exit(1); }
console.log(`request   ${q.name}\nchain     ${q.chain}\nSafe      ${q.safe}   number ${q.nonce}\nit will   ${words}\nhash      ${hash}`);
if (q.hash !== hash) { console.log('REFUSED: the hash in the request is not the hash of what it says'); process.exit(1); }
if (flag) {
  if (Number(q.chain) !== 11155111) { console.log('REFUSED: a key in a file signs for Sepolia only'); process.exit(1); }
  const w = new ethers.Wallet(fs.readFileSync(keyFile, 'utf8').trim());
  if (!q.officers.includes(w.address)) { console.log(`REFUSED: ${w.address} is not an officer`); process.exit(1); }
  fs.writeFileSync(file.replace(/\.json$/, `.${w.address}.sig`), JSON.stringify({ signer: w.address, signature: await signSafe(w, q) }) + '\n');
  console.log(`signed by ${w.address}`);
}
