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

/// @title FhloTopUp -- new FHLO into escrow, credited only on the chain's word
/// @notice TEST NETWORKS ONLY so far; not on mainnet.  The shape is FhloDeposit.sol's, line for line, because
///         that shape -- an escrow-signed permit, then one `confirms(bytes32)`
///         view the ledger reads from two providers -- is the one proven end
///         to end on a fake ship (ted/deposit-credit-proof).  Compiled and
///         unit-tested by tools/deposit-test.mjs.  The ledger's top-up switch
///         is OFF, so even a deployed copy would credit nobody anything.
///
/// Before this, a %top-up was credited on the role holder's word: "tx 0x...
/// put N FHLO in", and the ledger believed it.  Now the ledger signs a
/// `TopUp` permit for one wallet linked to one ship, the tokens move only
/// through `topUp` under that permit, and the ledger credits only once
/// `confirms(id)` is at least `min-confirms` deep on BOTH providers.
///
/// It differs from FhloDeposit in exactly three names, and each one keeps a
/// permit for one contract from being spent on the other:
///   - the EIP-712 domain name, "Fhloston Top-Up" (FhloDeposit's is
///     "Fhloston Deposit", the vault's "Fhloston Withdrawal");
///   - the struct, `TopUp(...)` and not `Deposit(...)`, so the typehash
///     differs even under one domain;
///   - the arm, `topUp`.
/// The verifying contract is in every domain as well, so a permit signed for
/// one deployed address is refused by any other.
///
///   confirms(id) == 0                    this contract has never seen that id
///   confirms(id) == block.number - topUpBlock[id] + 1
///                                        how many blocks it is buried under,
///                                        counting its own
///
/// The view keeps FhloDeposit's selector (0xf055eca3) on purpose: the ledger
/// reads both with the same ++confirms-body and the same ++read-word, which
/// is the check already proven.  It asks the TOP-UP contract's address
/// (`top-up-contract`), never the deposit contract's or the vault's.
///
/// Like FhloDeposit, it holds nothing: each top-up goes from the wallet straight
/// into W1, the withdrawal vault.
///
/// What it deliberately does NOT do: no receive(), no fallback(), no owner,
/// no sweep, no pause, nothing that pays out.  A bare ERC-20 transfer in is
/// not a top-up: it carries no id, so nobody is credited for it.
contract FhloTopUp is EIP712 {
    using SafeERC20 for IERC20;

    /// keccak256("TopUp(address from,uint256 amount,bytes32 id,uint256 deadline)")
    bytes32 public constant TOPUP_TYPEHASH =
        0xf8c76da79bca4bccfc44603cd344b8696d7316abb66c42fc7c3cf485484db641;

    /// the only token this contract will take
    IERC20 public immutable token;

    /// the only address whose permits it honours: the escrow's signer
    address public immutable signer;

    /// W1, the withdrawal vault.  Every deposit goes straight through to it, so
    /// what escrow credits is what W1 can pay back out; nothing is kept here.
    address public immutable w1;

    /// the block each id was topped up in; 0 means never
    mapping(bytes32 => uint256) public topUpBlock;

    event ToppedUp(bytes32 indexed id, address indexed from, uint256 amount, uint256 blockNumber);

    error PermitExpired(uint256 deadline);
    error PermitUsed(bytes32 id);
    error WrongSigner(address recovered);
    error NotTheDepositor(address caller);
    error ZeroAmount();
    error ZeroAddress();
    error WrongVault();

    constructor(IERC20 token_, address signer_, address w1_) EIP712("Fhloston Top-Up", "1") {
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
            keccak256(abi.encode(TOPUP_TYPEHASH, from, amount, id, deadline))
        );
    }

    /// @notice put FHLO into escrow under a permit the escrow signed
    /// @dev    `from` must be the caller: a permit names one wallet, and only
    ///         that wallet can spend it.
    function topUp(
        address from,
        uint256 amount,
        bytes32 id,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        if (block.timestamp > deadline) revert PermitExpired(deadline);
        if (topUpBlock[id] != 0) revert PermitUsed(id);
        if (amount == 0) revert ZeroAmount();
        if (from == address(0)) revert ZeroAddress();
        if (msg.sender != from) revert NotTheDepositor(msg.sender);

        address recovered = ECDSA.recover(digest(from, amount, id, deadline), v, r, s);
        if (recovered != signer) revert WrongSigner(recovered);

        //  written before the transfer: an id is spent once, re-entrant or not
        topUpBlock[id] = block.number;
        token.safeTransferFrom(from, w1, amount);
        emit ToppedUp(id, from, amount, block.number);
    }

    /// @notice 0 if that id was never topped up, else how many blocks deep
    /// @dev    the ONE view the escrow ledger reads, selector 0xf055eca3
    function confirms(bytes32 id) external view returns (uint256) {
        uint256 b = topUpBlock[id];
        if (b == 0) return 0;
        return block.number - b + 1;
    }

    /// @notice the EIP-712 domain separator, as this contract computes it
    function domainSeparator() external view returns (bytes32) {
        return _domainSeparatorV4();
    }
}
