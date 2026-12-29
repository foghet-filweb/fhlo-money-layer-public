// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title FhloToken -- the FHLO mint: the whole supply, once
/// @notice The constructor mints every FHLO there will ever be to one address.  Nothing after that
///         can mint, burn, pause, freeze, take a fee or change a rule: this contract has no owner,
///         no roles, no settings and no upgrade path.  What is left is a plain ERC-20.
///
/// The supply is the kernel spec's (rules 3, 5 and 17):
///
///     6,162 for each of 2^32 Azimuth points    26,465,588,477,952
///     the founder's reserve                         1,953,170,298
///     total                                    26,467,541,648,250
///
/// The total is also the volume, to the nearest whole number, of the sphere whose surface area is
/// 2^32: V = SA^(3/2) / (6 * sqrt(pi)).  V / SA is 6,162 and a remainder; the remainder is the reserve.
/// tools/mint-test.mjs checks both readings.
///
/// This is the file of branch fhlo-mint-contract (370497d); only this paragraph is added.  contracts/FhloToken.sol
/// is the later version, which mints straight into W1 and the reserve.  Decision log entry 32 compares them.
///
/// Original work on OpenZeppelin's MIT-licensed ERC20, and on nothing else (rule 4).
contract FhloToken is ERC20 {
    uint256 private constant AIRDROP_POOL = 6_162 * 2 ** 32;
    uint256 private constant FOUNDERS_RESERVE = 1_953_170_298;

    /// @param holder receives the whole supply; OpenZeppelin refuses the zero address
    constructor(address holder) ERC20("FHLO", "FHLO") {
        _mint(holder, (AIRDROP_POOL + FOUNDERS_RESERVE) * 10 ** 18);
    }
}
