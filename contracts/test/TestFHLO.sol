// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title TestFHLO -- the FHLO stand-in for the Sepolia tests
/// @notice NOT the FHLO token.  It is worth nothing and is for Sepolia only.  The whole supply goes
///         to the deployer once; unlike MockFHLO there is no mint, so nobody can upset a balance
///         the ledger is being reconciled against by minting into it.
contract TestFHLO is ERC20 {
    constructor(uint256 supply) ERC20("Test FHLO (Sepolia, no value)", "tFHLO") {
        require(block.chainid == 11155111, "Sepolia only");
        _mint(msg.sender, supply);
    }
}
