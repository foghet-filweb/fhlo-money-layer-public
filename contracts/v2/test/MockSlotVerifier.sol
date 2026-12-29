// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IPermitVerifier} from "../IPermitVerifier.sol";

/// @title MockSlotVerifier -- TEST ONLY.  Not a signature scheme.
/// @notice A stand-in for the future post-quantum verifier, used only to prove
///         that a second, non-ECDSA verifier plugs into the signer slot.  Its
///         "signature" over a digest is keccak256(abi.encode(tag, digest)) for
///         a tag fixed at deploy, which anyone reading the chain can compute.
///         It must never be deployed anywhere but the in-memory test EVM.
contract MockSlotVerifier is IPermitVerifier {
    bytes32 public immutable tag;

    constructor(bytes32 tag_) {
        tag = tag_;
    }

    function verify(bytes32 digest, bytes calldata sig) external view returns (bool) {
        return sig.length == 32 && bytes32(sig) == keccak256(abi.encode(tag, digest));
    }
}
