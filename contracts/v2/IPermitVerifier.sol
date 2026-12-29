// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title IPermitVerifier -- the slot a signer's checking code plugs into
/// @notice Each signer in FhloWithdrawal's signer list is one of these.  Today's
///         is EcdsaVerifier (one ordinary Ethereum key).  A hash-based
///         (post-quantum) verifier is added later as a NEW signer beside it,
///         by the same delayed admin round, with no change to the vault, the
///         token or any balance.
/// @dev    `verify` is called with STATICCALL (it is `view`), so a verifier can
///         never move tokens, write the vault's state or re-enter it.  It must
///         return false for a bad signature; a revert is treated the same way
///         (the withdrawal reverts and nothing is paid).
interface IPermitVerifier {
    /// @param digest the EIP-712 digest of the Withdraw permit, exactly as
    ///               FhloWithdrawal.digest() builds it
    /// @param sig    the signature, in whatever encoding this verifier reads
    /// @return       true only if `sig` is this signer's signature over `digest`
    function verify(bytes32 digest, bytes calldata sig) external view returns (bool);
}
