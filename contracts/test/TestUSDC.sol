// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title TestUSDC -- a play dollar for the auction tests
/// @notice NOT USDC and worth nothing.  Anyone may mint any amount.  Refuses to exist on mainnet.
contract TestUSDC is ERC20 {
    uint8 private immutable places;

    constructor(uint8 places_) ERC20("Test USDC (no value)", "tUSDC") {
        require(block.chainid != 1, "never on mainnet");
        places = places_;
    }

    function decimals() public view override returns (uint8) {
        return places;
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}
