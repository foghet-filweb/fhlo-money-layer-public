// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";

/// @title FhloWithdrawal -- the withdrawal vault behind the Fhloston escrow
/// @notice TEST NETWORKS ONLY so far; not on mainnet.  Written to permit-SPEC.md.
///
/// The escrow ledger (`app/fhlo-escrow`, this repo's Urbit side) decides who
/// is owed what.  It holds no tokens: it signs an EIP-712 `Withdraw` permit
/// naming the wallet, the amount, the ledger's own id for the withdrawal, and
/// a deadline.  Whoever holds the permit submits it here and pays the gas, and
/// this contract pays the tokens out of its own balance -- once per id, and
/// only while the permit is still live.
///
/// What it deliberately does NOT do:
///   - it keeps no accounts.  One signer, one token, one used-id set.  A
///     permit is an instruction to pay, not a claim on a balance here.
///   - it cannot be topped up or drained by anyone but the signer's permits:
///     there is no owner, no rescue arm and no pause.  A wrong `signer` or a
///     lost key is fixed by deploying another vault, not by an admin call.
///   - it never calls back into the ledger.  The ledger learns a permit was
///     paid when `%withdraw-confirm` is poked, and `Withdrawn` is the event
///     that justifies that poke.
contract FhloWithdrawal is EIP712 {
    using SafeERC20 for IERC20;

    /// keccak256("Withdraw(address to,uint256 amount,bytes32 id,uint256 deadline)")
    bytes32 public constant WITHDRAW_TYPEHASH =
        0xfcb8c467d33cd0ab1adb038fc9ec16c15b0d0fcd1f7130e14c8d9d0aa03e6af8;

    /// the only token this vault pays out
    IERC20 public immutable token;

    /// the only address whose permits it honours: the escrow's withdrawal signer
    address public immutable signer;

    /// every ledger id already paid.  The ledger's ids are unique across
    /// the whole ledger, so this is the replay guard.
    mapping(bytes32 => bool) public used;

    event Withdrawn(bytes32 indexed id, address indexed to, uint256 amount);

    error PermitExpired(uint256 deadline);
    error PermitUsed(bytes32 id);
    error WrongSigner(address recovered);
    error ZeroAmount();
    error ZeroAddress();

    constructor(IERC20 token_, address signer_) EIP712("Fhloston Withdrawal", "1") {
        if (address(token_) == address(0) || signer_ == address(0)) revert ZeroAddress();
        token = token_;
        signer = signer_;
    }

    /// @notice the digest the escrow signs, for anyone who wants to rebuild it
    /// @dev    tools/permit_check.py rebuilds exactly this, in pure Python
    function digest(address to, uint256 amount, bytes32 id, uint256 deadline)
        public
        view
        returns (bytes32)
    {
        return _hashTypedDataV4(
            keccak256(abi.encode(WITHDRAW_TYPEHASH, to, amount, id, deadline))
        );
    }

    /// @notice pay out one permit the escrow signed
    /// @param to       the wallet the permit names; the caller is irrelevant
    /// @param amount   base units of `token`
    /// @param id       keccak256 of the ledger's own withdrawal id
    /// @param deadline unix seconds; the permit is live up to and including it
    /// @param v        27 or 28
    /// @param r        signature halves; ECDSA.recover refuses a high `s`
    function withdraw(
        address to,
        uint256 amount,
        bytes32 id,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        //  the four gates, in the order permit-SPEC.md §1 sets them out
        if (block.timestamp > deadline) revert PermitExpired(deadline);
        if (used[id]) revert PermitUsed(id);
        if (amount == 0) revert ZeroAmount();
        if (to == address(0)) revert ZeroAddress();

        address recovered = ECDSA.recover(digest(to, amount, id, deadline), v, r, s);
        if (recovered != signer) revert WrongSigner(recovered);

        //  set before paying: SafeERC20 can call out, and an id is spent once
        used[id] = true;
        token.safeTransfer(to, amount);
        emit Withdrawn(id, to, amount);
    }

    /// @notice the EIP-712 domain separator, as this vault computes it
    function domainSeparator() external view returns (bytes32) {
        return _domainSeparatorV4();
    }
}
