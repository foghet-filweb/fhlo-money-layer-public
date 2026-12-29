// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title MockFHLO -- a stand-in token, for the unit tests only
/// @notice NOT the FHLO token, and never to be deployed anywhere.  It exists
///         so tools/deposit-test.mjs has something for FhloDeposit to pull,
///         and it mints to anyone who asks, which the real token does not.
contract MockFHLO is ERC20 {
    constructor() ERC20("Mock FHLO", "mFHLO") {}

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}
