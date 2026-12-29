// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// What the mint asks of the two contracts that receive it.  Read in the constructor only.
interface IFhloHolder {
    function token() external view returns (address);
}

interface IFhloReserve is IFhloHolder {
    function w1() external view returns (address);
    function auction() external view returns (address);
}

/// @title FhloToken -- the FHLO mint: the whole supply, once, already split
/// @notice The constructor mints every FHLO there will ever be, to two addresses.  Nothing after that
///         can mint, burn, pause, freeze, take a fee or change a rule: this contract has no owner,
///         no roles, no settings and no upgrade path.  What is left is a plain ERC-20.
///
/// The supply is the kernel spec's (rules 3, 5 and 17), and each part goes straight to its place:
///
///     to W1            6,162 for each of 2^32 Azimuth points    26,465,588,477,952
///     to the reserve   the founder's reserve                         1,953,170,298
///     total                                                     26,467,541,648,250
///
/// The total is also the volume, to the nearest whole number, of the sphere whose surface area is
/// 2^32: V = SA^(3/2) / (6 * sqrt(pi)).  V / SA is 6,162 and a remainder; the remainder is the reserve.
/// tools/mint-test.mjs checks both readings.
///
/// The token is deployed LAST.  W1, the reserve and the auction are deployed first, each told the
/// address this contract is going to have.  If any of them is missing, or was told another address, the
/// constructor reverts and no FHLO exists: a mistyped address cannot swallow the mint.
///
/// Original work on OpenZeppelin's MIT-licensed ERC20, and on nothing else (rule 4).
contract FhloToken is ERC20 {
    uint256 private constant AIRDROP_POOL = 6_162 * 2 ** 32;
    uint256 private constant FOUNDERS_RESERVE = 1_953_170_298;

    error NotReady();

    /// @param w1      the withdrawal vault, which pays FHLO out on escrow's permits
    /// @param reserve the reserve contract, which releases auction lots into W1
    constructor(address w1, IFhloReserve reserve) ERC20("FHLO", "FHLO") {
        if (
            w1 == address(reserve) || IFhloHolder(w1).token() != address(this)
                || reserve.token() != address(this) || reserve.w1() != w1 || reserve.auction().code.length == 0
        ) revert NotReady();
        _mint(w1, AIRDROP_POOL * 10 ** 18);
        _mint(address(reserve), FOUNDERS_RESERVE * 10 ** 18);
    }
}
