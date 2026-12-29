// tools/ethers-check.js -- the independent byte check of every permit field.
//
//   cd tools && npm install ethers && node ethers-check.js
//
// It prints the EIP-712 domain separator, both typehashes, a struct hash, a
// digest, a signature and the two call datas, all computed by ethers.js --
// a different implementation, in a different language, by other people --
// so that lib/fhlo-escrow can be pinned to them rather than to itself.
// What it prints is pasted into desk/tests/lib/fhlo-escrow.hoon as the
// expected values of test-ethers-*; if ethers and the kernel ever disagree,
// that test fails and the permit does not go out.
const { ethers } = require("ethers");
const H = ethers.keccak256, T = ethers.toUtf8Bytes;

const CHAIN = 11155111;                                  // Sepolia
const VAULT = "0x00000000000000000000000000000000beef0001";
const TO    = "0x000000000000000000000000000000000abc0001";
const AMT   = 40000000000000000000n;                     // 40 FHLO
const IDTXT = "wd";
const ID    = H(T(IDTXT));
const DEADL = 1800000000n;
const KEY   = ethers.Wallet.createRandom().privateKey;

const domain = { name: "Fhloston Withdrawal", version: "1", chainId: CHAIN, verifyingContract: VAULT };
const wtypes = { Withdraw: [
  { name: "to", type: "address" }, { name: "amount", type: "uint256" },
  { name: "id", type: "bytes32" }, { name: "deadline", type: "uint256" } ] };
const dtypes = { Deposit: [
  { name: "from", type: "address" }, { name: "amount", type: "uint256" },
  { name: "id", type: "bytes32" }, { name: "deadline", type: "uint256" } ] };
const wmsg = { to: TO, amount: AMT, id: ID, deadline: DEADL };
const dmsg = { from: TO, amount: AMT, id: ID, deadline: DEADL };

const out = {};
out.domain_typehash = H(T("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"));
out.withdraw_typehash = H(T("Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline)"));
out.deposit_typehash = H(T("Deposit(address from,uint256 amount,bytes32 id,uint256 deadline)"));
out.domain_separator = ethers.TypedDataEncoder.hashDomain(domain);
out.withdraw_struct_hash = ethers.TypedDataEncoder.hashStruct("Withdraw", wtypes, wmsg);
out.withdraw_digest = ethers.TypedDataEncoder.hash(domain, wtypes, wmsg);
out.deposit_digest = ethers.TypedDataEncoder.hash(domain, dtypes, dmsg);
out.id_of_wd = ID;

// the signature, and the two checks the contract will make
const w = new ethers.Wallet(KEY);
out.signer_address = w.address;
const sig = w.signingKey.sign(out.withdraw_digest);
out.sig_r = sig.r; out.sig_s = sig.s; out.sig_v = sig.v;
const N = 0xfffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd0364141n;
out.sig_s_is_low = BigInt(sig.s) <= N / 2n;
out.recovered = ethers.recoverAddress(out.withdraw_digest, sig);
out.verify_typed_data = ethers.verifyTypedData(domain, wtypes, wmsg, sig.serialized);

// the padded words and the call datas the kernel builds by hand
const abi = ethers.AbiCoder.defaultAbiCoder();
out.word_address = abi.encode(["address"], [TO]);
out.word_amount = abi.encode(["uint256"], [AMT]);
out.call_used = ethers.id("used(bytes32)").slice(0, 10) + abi.encode(["bytes32"], [ID]).slice(2);
out.call_confirms = ethers.id("confirms(bytes32)").slice(0, 10) + abi.encode(["bytes32"], [ID]).slice(2);
out.selector_used = ethers.id("used(bytes32)").slice(0, 10);
out.selector_confirms = ethers.id("confirms(bytes32)").slice(0, 10);
out.ethers_version = ethers.version;
for (const [k, v] of Object.entries(out)) console.log(k.padEnd(22), v);
