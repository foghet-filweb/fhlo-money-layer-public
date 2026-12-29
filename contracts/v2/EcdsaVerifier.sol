// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {IPermitVerifier} from "./IPermitVerifier.sol";

/// @title EcdsaVerifier -- one ordinary Ethereum key, as a signer slot
/// @notice TEST NETWORKS ONLY so far (see FhloWithdrawal, v2).  This is the verifier for today's
///         escrow withdrawal signer: the 65-byte r||s||v signature the ledger
///         already makes.  It holds one immutable address and nothing else.
contract EcdsaVerifier is IPermitVerifier {
    /// the one key whose signatures this verifier accepts
    address public immutable key;

    error ZeroAddress();

    constructor(address key_) {
        if (key_ == address(0)) revert ZeroAddress();
        key = key_;
    }

    /// @inheritdoc IPermitVerifier
    /// @dev tryRecover refuses a high `s` and a malformed signature without
    ///      reverting, so a bad signature is a plain `false`.
    function verify(bytes32 digest, bytes calldata sig) external view returns (bool) {
        (address got, ECDSA.RecoverError err,) = ECDSA.tryRecover(digest, sig);
        return err == ECDSA.RecoverError.NoError && got == key;
    }
}
