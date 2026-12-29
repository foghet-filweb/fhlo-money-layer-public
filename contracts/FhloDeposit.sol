// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

/// The one thing asked of W1: that it pays out the same token.
interface IPaysOut {
    function token() external view returns (address);
}

/// @title FhloDeposit -- the other half: FHLO coming back into escrow
/// @notice TEST NETWORKS ONLY so far; not on mainnet.  Written to
///         withdrawal-metamask-shape.md ("The re-deposit, and what its
///         contract must do").  The re-deposit switch
///         in the ledger is OFF, so even a deployed copy of this contract
///         would credit nobody anything.
///
/// `FhloWithdrawal.sol` pays FHLO out of escrow.  This takes it back.  The two
/// are deliberately separate contracts: one that both takes and pays is one
/// that can be made to buy FHLO back, and rule 22 says escrow never does.
/// This contract holds nothing and pays nobody: each deposit goes from the
/// depositor straight into W1, the withdrawal vault.
/// It has no owner, no rescue arm, no pause and no sweep.
///
/// The gate is a signed permit, and the gate is the whole design.  The escrow
/// ledger decides that a re-deposit may happen, and signs an EIP-712 `Deposit`
/// naming the wallet the tokens come from, the amount, the ledger's own id, and
/// a deadline.  With no valid permit the tokens never move -- so the ledger
/// cannot be talked into crediting FHLO that this contract would not have
/// taken, and nobody can push unasked-for FHLO into escrow and demand credit.
///
/// How the ledger reads it afterwards, and the only view it reads:
///
///   confirms(id) == 0                    this contract has never seen that id
///   confirms(id) == block.number - depositBlock[id] + 1
///                                        how many blocks it is buried under,
///                                        counting its own
///
/// One read answers both questions.  Escrow credits only on an answer of at
/// least `min-confirms` (12 by default), it asks two independent providers and
/// requires the same word from both, and a number it cannot read is not an
/// answer at all -- no answer credits nothing.  `lib/fhlo-escrow.hoon` pins
/// this selector as `++confirms-selector  0xf055.eca3`.
///
/// What it deliberately does NOT do:
///   - no `receive()`, no `fallback()`, and no crediting of a bare ERC-20
///     transfer.  A stray transfer in is not a deposit: it carries no id, so
///     the ledger has nothing to credit and nobody to credit it to.  Such
///     tokens stay put.  Recovering them would need a sweep that cannot touch
///     permitted balances, and that is a legal decision, not a
///     kernel rule, so there is no sweep here.
///   - it keeps no accounts and no balances.  One signer, one token, one
///     id -> block map.  A permit is permission to hand tokens over, not a
///     claim on anything held here.
///   - it never calls back into the ledger, and it cannot.  The ledger learns
///     of a deposit by reading `confirms`, under its own two-provider quorum.
contract FhloDeposit is EIP712 {
    using SafeERC20 for IERC20;

    /// keccak256("Deposit(address from,uint256 amount,bytes32 id,uint256 deadline)")
    bytes32 public constant DEPOSIT_TYPEHASH =
        0x53a81b73461e9198c30bdaab672e4bb7ffcffd1cb1c11d3f6c470038de3d6d15;

    /// the only token this contract will take
    IERC20 public immutable token;

    /// the only address whose permits it honours: the escrow's withdrawal signer
    address public immutable signer;

    /// W1, the withdrawal vault.  Every deposit goes straight through to it, so
    /// what escrow credits is what W1 can pay back out; nothing is kept here.
    address public immutable w1;

    /// the block each id was deposited in; 0 means never.  Deliberately the
    /// block and not a boolean: `confirms` is counted from it, and a deposit
    /// that has not settled yet must be distinguishable from one that has.
    mapping(bytes32 => uint256) public depositBlock;

    event Deposited(bytes32 indexed id, address indexed from, uint256 amount, uint256 blockNumber);

    error PermitExpired(uint256 deadline);
    error PermitUsed(bytes32 id);
    error WrongSigner(address recovered);
    error NotTheDepositor(address caller);
    error ZeroAmount();
    error ZeroAddress();
    error WrongVault();

    //  Its OWN EIP-712 name.  It used
    //  the withdrawal vault's ("Fhloston Withdrawal"), and the ledger read
    //  confirms() at the vault's address.  The ledger now keeps a separate
    //  `deposit-contract` and signs under "Fhloston Deposit", so no permit or
    //  read meant for one contract can be taken for the other's.
    constructor(IERC20 token_, address signer_, address w1_) EIP712("Fhloston Deposit", "1") {
        if (address(token_) == address(0) || signer_ == address(0)) revert ZeroAddress();
        if (w1_ == address(this) || IPaysOut(w1_).token() != address(token_)) revert WrongVault();
        token = token_;
        signer = signer_;
        w1 = w1_;
    }

    /// @notice the digest the escrow signs, for anyone who wants to rebuild it
    function digest(address from, uint256 amount, bytes32 id, uint256 deadline)
        public
        view
        returns (bytes32)
    {
        return _hashTypedDataV4(
            keccak256(abi.encode(DEPOSIT_TYPEHASH, from, amount, id, deadline))
        );
    }

    /// @notice hand FHLO back to escrow under a permit the escrow signed
    /// @dev    `from` must be the caller.  A permit is not transferable: it
    ///         names one wallet, and only that wallet can spend it, so nobody
    ///         can deposit someone else's tokens even holding their approval.
    /// @param from     the wallet the tokens come out of; must be msg.sender
    /// @param amount   base units of `token`
    /// @param id       keccak256 of the ledger's own deposit id
    /// @param deadline unix seconds; the permit is live up to and including it
    /// @param v        27 or 28
    /// @param r        signature halves; ECDSA.recover refuses a high `s`
    function deposit(
        address from,
        uint256 amount,
        bytes32 id,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        if (block.timestamp > deadline) revert PermitExpired(deadline);
        if (depositBlock[id] != 0) revert PermitUsed(id);
        if (amount == 0) revert ZeroAmount();
        if (from == address(0)) revert ZeroAddress();
        if (msg.sender != from) revert NotTheDepositor(msg.sender);

        address recovered = ECDSA.recover(digest(from, amount, id, deadline), v, r, s);
        if (recovered != signer) revert WrongSigner(recovered);

        //  written before the transfer: SafeERC20 can call out, and an id is
        //  spent once.  A re-entrant deposit of the same id hits PermitUsed.
        depositBlock[id] = block.number;
        token.safeTransferFrom(from, w1, amount);
        emit Deposited(id, from, amount, block.number);
    }

    /// @notice 0 if that id was never deposited, else how many blocks the
    ///         deposit is buried under, counting its own
    /// @dev    the ONE view the escrow ledger reads, selector 0xf055eca3
    function confirms(bytes32 id) external view returns (uint256) {
        uint256 b = depositBlock[id];
        if (b == 0) return 0;
        //  b is always <= block.number: it was written in a past or the
        //  current block, so this cannot underflow, and a deposit read in its
        //  own block answers 1, not 0.
        return block.number - b + 1;
    }

    /// @notice the EIP-712 domain separator, as this contract computes it
    function domainSeparator() external view returns (bytes32) {
        return _domainSeparatorV4();
    }
}
