// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {IPermitVerifier} from "./IPermitVerifier.sol";

/// What EcdsaVerifier answers and IPermitVerifier does not ask for.
interface IEcdsaKey {
    function key() external view returns (address);
}

/// @title FhloWithdrawal (v2) -- the withdrawal vault behind the Fhloston escrow
/// @notice TEST NETWORKS ONLY so far; not on mainnet.  First deployed on Sepolia by the
///         mint rehearsal of 28 December 2026 (decision log entry 32).  Copied from branch
///         withdrawal-contract-v2, ccdc145, plus one view: `signer()` with no argument,
///         which FhloAuction's constructor asks for.  v2 builds the decided design in the Doc
///         "Withdrawal Contract: Signer Slot and Retirement" (decisions rev 3,
///         Mike, 17 December 2026) on top of permit-SPEC.md's v1 vault.
///
/// WHAT DID NOT CHANGE (so the ledger's permits are byte-for-byte the same):
///   - the EIP-712 domain ("Fhloston Withdrawal", "1") and the Withdraw struct
///     (to, amount, id, deadline): `digest()` is v1's digest exactly, so
///     lib/fhlo-escrow, tools/permit_check.py and tools/ethers-check.js all
///     still hold;
///   - the four gates (deadline, unused id, non-zero amount, non-zero to), the
///     global `used[id]` replay set and the `Withdrawn` event;
///   - v1's seven-argument `withdraw(to, amount, id, deadline, v, r, s)`, which
///     now means "under signer 0, with no proofs".
///
/// WHAT v2 ADDS (the Doc's six changes, as decided):
///   1. A SIGNER LIST.  Each signer has an id, a verifier (IPermitVerifier: the
///      code that checks its signatures) and a status, Active or Retired.  A
///      permit is submitted naming the signer it was issued under.
///   2. A VERIFIER SLOT.  Signer 0 is an EcdsaVerifier.  A post-quantum
///      verifier is added later as a new signer beside it: no redeploy of the
///      vault or the token, no balance touched.
///   3. A SEPARATE ADMIN.  `admin` is fixed at deploy and is meant to be an
///      off-the-shelf multisig (Safe), m-of-n per deploy (Sepolia: 3-of-5).
///      It may only: propose/cancel a round of signer changes, and pause.  It
///      can never sign a permit and no arm lets it move a token.
///   4. A 48-HOUR DELAY.  Every signer change goes in a ROUND: the admin
///      proposes a bundle of changes, the round waits DELAY on chain, then
///      ANYONE executes it.  The admin may cancel a round until it executes.
///      A round not executed within GRACE (7 days) of its eta LAPSES: it can
///      never execute, and the change must be proposed again (Mike, 12-18).
///      Pausing takes effect at once, because it only stops things; lifting a
///      pause (and anything else that lets more permits pay) is a round.
///   5. RECEIPTS.  Every proposal, cancel, execution, pause, unpause and each
///      single change emits its own event.
///   6. RETIREMENT THAT STILL PAYS, and a PAUSE THAT STOPS NEW PERMITS ONLY.
///      Both rest on the one thing only the ledger knows -- which permits it
///      issued and has not seen paid -- published as a Merkle root.  After a
///      signer is retired, a permit under it pays only with a proof that it is
///      in that signer's root.  While the vault is paused, any permit pays
///      only with a proof that it is in the pause root.  A thief holding an old
///      key cannot add a permit to a root that is already fixed.
///
/// THE MERKLE LEAF.  A leaf binds the WHOLE permit, not only its id (a thief
/// with the old key could otherwise re-sign an outstanding id to themself):
///     leaf = keccak256(bytes.concat(keccak256(abi.encode(uint32 signerId, bytes32 digest))))
/// with `digest` = this vault's EIP-712 digest of the permit.  Pairs are hashed
/// sorted (OpenZeppelin MerkleProof).  `leafOf()` returns it, for the ledger.
///
/// Roots only ever ADD: nothing removes a root, so a permit that was payable
/// under a root stays payable (until its own deadline).  A root the ledger got
/// short can be topped up by a round (AddRetiredRoot / AddPauseRoot).
contract FhloWithdrawal is EIP712 {
    using SafeERC20 for IERC20;

    /// keccak256("Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline)")
    bytes32 public constant WITHDRAW_TYPEHASH =
        0xfcb8c467d33cd0ab1adb038fc9ec16c15b0d0fcd1f7130e14c8d9d0aa03e6af8;

    /// the wait between proposing a round and executing it (Mike: 48 hours)
    uint256 public constant DELAY = 48 hours;

    /// how long after its eta a round may still execute; after that it lapses
    /// (Mike, 12-18: a 7-day window)
    uint256 public constant GRACE = 7 days;

    /// the most changes one round may bundle
    uint256 public constant MAX_CHANGES = 16;

    enum Status { None, Active, Retired }

    enum Op {
        AddSigner,       // verifier          -> a new Active signer, next id
        RetireSigner,    // signerId, root    -> Active becomes Retired; root may be 0 (nothing outstanding)
        AddRetiredRoot,  // signerId, root    -> one more root for a Retired signer
        AddPauseRoot,    // root              -> one more root for the current pause
        Unpause          // (nothing)         -> lifts the pause; its roots stop mattering
    }

    struct Change {
        Op op;
        uint32 signerId;
        address verifier;
        bytes32 root;
    }

    struct Signer {
        IPermitVerifier verifier;
        Status status;
    }

    enum RoundState { None, Pending, Executed, Cancelled }

    struct Round {
        bytes32 hash;     // keccak256(abi.encode(changes))
        uint64 eta;       // earliest execution time
        RoundState state;
    }

    /// the only token this vault pays out
    IERC20 public immutable token;

    /// the multisig (Safe) that proposes rounds and pauses.  Fixed: the Safe's
    /// own owners and threshold change inside the Safe, not here.
    address public immutable admin;

    /// every ledger id already paid -- the replay guard, across all signers
    mapping(bytes32 => bool) public used;

    mapping(uint32 => Signer) internal _signers;
    uint32 public signerCount;

    /// a verifier contract is used for at most one signer id, ever, so a
    /// retired signer cannot come back under a new id with its old permits
    mapping(address => bool) public verifierUsed;

    /// signerId => root => listed.  Only for Retired signers.
    mapping(uint32 => mapping(bytes32 => bool)) public retiredRoot;

    bool public paused;
    /// bumped by every Unpause, so an old pause's roots never count again
    uint64 public pauseEpoch;
    /// pauseEpoch => root => listed
    mapping(uint64 => mapping(bytes32 => bool)) public pauseRoot;

    mapping(uint256 => Round) public rounds;
    uint256 public roundCount;

    event Withdrawn(bytes32 indexed id, address indexed to, uint256 amount);

    event RoundProposed(uint256 indexed roundId, bytes32 hash, uint256 eta, Change[] changes);
    event RoundCancelled(uint256 indexed roundId);
    event RoundExecuted(uint256 indexed roundId);
    event SignerAdded(uint32 indexed signerId, address verifier);
    event SignerRetired(uint32 indexed signerId, bytes32 root);
    event RetiredRootAdded(uint32 indexed signerId, bytes32 root);
    event Paused(uint64 indexed epoch, bytes32 root);
    event PauseRootAdded(uint64 indexed epoch, bytes32 root);
    event Unpaused(uint64 indexed epoch);

    error PermitExpired(uint256 deadline);
    error PermitUsed(bytes32 id);
    error ZeroAmount();
    error ZeroAddress();
    error UnknownSigner(uint32 signerId);
    error BadSignature(uint32 signerId);
    error NotOutstanding(uint32 signerId);
    error PausedNotListed();
    error NotAdmin();
    error AlreadyPaused();
    error NotPaused();
    error EmptyRound();
    error TooManyChanges();
    error RoundNotPending(uint256 roundId);
    error TooEarly(uint256 eta);
    error RoundLapsed(uint256 roundId, uint256 lapsedAfter);
    error RoundMismatch();
    error BadChange(uint256 index);
    error NoCode(address verifier);
    error VerifierUsed(address verifier);
    error SignerNotActive(uint32 signerId);
    error SignerNotRetired(uint32 signerId);

    modifier onlyAdmin() {
        if (msg.sender != admin) revert NotAdmin();
        _;
    }

    /// @param token_    the FHLO token
    /// @param admin_    the Safe (m-of-n, set per deploy)
    /// @param verifier_ signer 0's verifier: an EcdsaVerifier for the escrow key
    constructor(IERC20 token_, address admin_, IPermitVerifier verifier_)
        EIP712("Fhloston Withdrawal", "1")
    {
        if (address(token_) == address(0) || admin_ == address(0)) revert ZeroAddress();
        if (admin_ == address(verifier_)) revert BadChange(0);
        token = token_;
        admin = admin_;
        _addSigner(address(verifier_));
    }

    // ---- reading --------------------------------------------------------

    /// @notice the digest the escrow signs -- unchanged from v1
    function digest(address to, uint256 amount, bytes32 id, uint256 deadline)
        public
        view
        returns (bytes32)
    {
        return _hashTypedDataV4(
            keccak256(abi.encode(WITHDRAW_TYPEHASH, to, amount, id, deadline))
        );
    }

    /// @notice the Merkle leaf of one permit under one signer, for the ledger's root
    function leafOf(uint32 signerId, address to, uint256 amount, bytes32 id, uint256 deadline)
        public
        view
        returns (bytes32)
    {
        return _leaf(signerId, digest(to, amount, id, deadline));
    }

    function signer(uint32 signerId) external view returns (address verifier, Status status) {
        Signer storage s = _signers[signerId];
        return (address(s.verifier), s.status);
    }

    /// @notice v1's getter, kept for FhloAuction: the key behind signer 0.  The auction reads it once,
    ///         when it is deployed, to refuse an extraction wallet that is also the permit key.
    /// @dev    only a view.  It says nothing about a signer added later by a round.
    function signer() external view returns (address) {
        return IEcdsaKey(address(_signers[0].verifier)).key();
    }

    function isPauseRoot(bytes32 root) external view returns (bool) {
        return pauseRoot[pauseEpoch][root];
    }

    /// @notice true while a pending round can no longer execute (its window ran out)
    function isLapsed(uint256 roundId) external view returns (bool) {
        Round storage r = rounds[roundId];
        return r.state == RoundState.Pending && block.timestamp > uint256(r.eta) + GRACE;
    }

    /// @notice the hash `execute` will check, for anyone rebuilding a round
    function hashChanges(Change[] calldata changes) public pure returns (bytes32) {
        return keccak256(abi.encode(changes));
    }

    function domainSeparator() external view returns (bytes32) {
        return _domainSeparatorV4();
    }

    // ---- paying ---------------------------------------------------------

    /// @notice pay one permit under a named signer
    /// @param retiredProof needed only if that signer is Retired (else pass [])
    /// @param pauseProof   needed only while the vault is paused (else pass [])
    function withdraw(
        uint32 signerId,
        address to,
        uint256 amount,
        bytes32 id,
        uint256 deadline,
        bytes calldata sig,
        bytes32[] calldata retiredProof,
        bytes32[] calldata pauseProof
    ) external {
        _withdraw(signerId, to, amount, id, deadline, sig, retiredProof, pauseProof);
    }

    /// @notice v1's call, kept: a permit under signer 0, with no proofs
    function withdraw(
        address to,
        uint256 amount,
        bytes32 id,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        bytes32[] memory none = new bytes32[](0);
        _withdraw(0, to, amount, id, deadline, abi.encodePacked(r, s, v), none, none);
    }

    function _withdraw(
        uint32 signerId,
        address to,
        uint256 amount,
        bytes32 id,
        uint256 deadline,
        bytes memory sig,
        bytes32[] memory retiredProof,
        bytes32[] memory pauseProof
    ) internal {
        //  v1's four gates, in permit-SPEC.md §1's order
        if (block.timestamp > deadline) revert PermitExpired(deadline);
        if (used[id]) revert PermitUsed(id);
        if (amount == 0) revert ZeroAmount();
        if (to == address(0)) revert ZeroAddress();

        Signer storage s = _signers[signerId];
        if (s.status == Status.None) revert UnknownSigner(signerId);

        bytes32 d = digest(to, amount, id, deadline);
        if (!s.verifier.verify(d, sig)) revert BadSignature(signerId);

        if (s.status == Status.Retired || paused) {
            bytes32 leaf = _leaf(signerId, d);
            if (s.status == Status.Retired
                && !retiredRoot[signerId][MerkleProof.processProof(retiredProof, leaf)])
                revert NotOutstanding(signerId);
            if (paused && !pauseRoot[pauseEpoch][MerkleProof.processProof(pauseProof, leaf)])
                revert PausedNotListed();
        }

        //  set before paying: SafeERC20 can call out, and an id is spent once
        used[id] = true;
        token.safeTransfer(to, amount);
        emit Withdrawn(id, to, amount);
    }

    // ---- the admin: pause at once ---------------------------------------

    /// @notice stop NEW permits at once.  Issued ones keep paying: `root` is
    ///         the ledger's Merkle root of every permit it issued and has not
    ///         seen paid (0 if there are none), and while paused a permit pays
    ///         only with a proof against it.  Lifting the pause is a round.
    /// @dev    the ledger must stop issuing (its own `paused`) BEFORE it builds
    ///         the root, or a permit issued in between is not in it; such a
    ///         permit can still be added by an AddPauseRoot round.
    function pause(bytes32 root) external onlyAdmin {
        if (paused) revert AlreadyPaused();
        paused = true;
        if (root != bytes32(0)) pauseRoot[pauseEpoch][root] = true;
        emit Paused(pauseEpoch, root);
    }

    // ---- the admin: rounds behind the delay ------------------------------

    /// @notice propose a bundle of signer changes; it may execute after DELAY
    function propose(Change[] calldata changes) external onlyAdmin returns (uint256 roundId) {
        uint256 n = changes.length;
        if (n == 0) revert EmptyRound();
        if (n > MAX_CHANGES) revert TooManyChanges();
        for (uint256 i; i < n; ++i) _checkShape(changes[i], i);

        roundId = roundCount++;
        bytes32 h = hashChanges(changes);
        uint256 eta = block.timestamp + DELAY;
        rounds[roundId] = Round({hash: h, eta: uint64(eta), state: RoundState.Pending});
        emit RoundProposed(roundId, h, eta, changes);
    }

    /// @notice cancel a round that has not executed yet
    function cancel(uint256 roundId) external onlyAdmin {
        Round storage r = rounds[roundId];
        if (r.state != RoundState.Pending) revert RoundNotPending(roundId);
        r.state = RoundState.Cancelled;
        emit RoundCancelled(roundId);
    }

    /// @notice execute a round whose delay has run out and whose 7-day window
    ///         (eta .. eta + GRACE, both ends included) has not.  Anyone may call it.
    ///         All its changes apply, in order, or none do.
    function execute(uint256 roundId, Change[] calldata changes) external {
        Round storage r = rounds[roundId];
        if (r.state != RoundState.Pending) revert RoundNotPending(roundId);
        if (block.timestamp < r.eta) revert TooEarly(r.eta);
        if (block.timestamp > uint256(r.eta) + GRACE) revert RoundLapsed(roundId, uint256(r.eta) + GRACE);
        if (hashChanges(changes) != r.hash) revert RoundMismatch();
        r.state = RoundState.Executed;
        for (uint256 i; i < changes.length; ++i) _apply(changes[i], i);
        emit RoundExecuted(roundId);
    }

    // ---- inside ---------------------------------------------------------

    function _leaf(uint32 signerId, bytes32 d) internal pure returns (bytes32) {
        return keccak256(bytes.concat(keccak256(abi.encode(signerId, d))));
    }

    /// what can be checked when a round is proposed, before state can move
    function _checkShape(Change calldata c, uint256 i) internal view {
        if (c.op == Op.AddSigner) {
            if (c.verifier == address(0) || c.verifier == admin) revert BadChange(i);
            if (c.signerId != 0 || c.root != bytes32(0)) revert BadChange(i);
        } else if (c.op == Op.RetireSigner) {
            if (c.verifier != address(0)) revert BadChange(i);
        } else if (c.op == Op.AddRetiredRoot) {
            if (c.verifier != address(0) || c.root == bytes32(0)) revert BadChange(i);
        } else if (c.op == Op.AddPauseRoot) {
            if (c.verifier != address(0) || c.signerId != 0 || c.root == bytes32(0)) revert BadChange(i);
        } else {
            // Unpause
            if (c.verifier != address(0) || c.signerId != 0 || c.root != bytes32(0)) revert BadChange(i);
        }
    }

    function _apply(Change calldata c, uint256 i) internal {
        _checkShape(c, i);
        if (c.op == Op.AddSigner) {
            _addSigner(c.verifier);
        } else if (c.op == Op.RetireSigner) {
            Signer storage s = _signers[c.signerId];
            if (s.status != Status.Active) revert SignerNotActive(c.signerId);
            s.status = Status.Retired;
            if (c.root != bytes32(0)) retiredRoot[c.signerId][c.root] = true;
            emit SignerRetired(c.signerId, c.root);
        } else if (c.op == Op.AddRetiredRoot) {
            if (_signers[c.signerId].status != Status.Retired) revert SignerNotRetired(c.signerId);
            retiredRoot[c.signerId][c.root] = true;
            emit RetiredRootAdded(c.signerId, c.root);
        } else if (c.op == Op.AddPauseRoot) {
            if (!paused) revert NotPaused();
            pauseRoot[pauseEpoch][c.root] = true;
            emit PauseRootAdded(pauseEpoch, c.root);
        } else {
            if (!paused) revert NotPaused();
            paused = false;
            emit Unpaused(pauseEpoch);
            ++pauseEpoch;
        }
    }

    function _addSigner(address verifier) internal {
        if (verifier == address(0)) revert ZeroAddress();
        if (verifier.code.length == 0) revert NoCode(verifier);
        if (verifierUsed[verifier]) revert VerifierUsed(verifier);
        verifierUsed[verifier] = true;
        uint32 id = signerCount++;
        _signers[id] = Signer({verifier: IPermitVerifier(verifier), status: Status.Active});
        emit SignerAdded(id, verifier);
    }
}
