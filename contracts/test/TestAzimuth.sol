// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title TestAzimuth -- stands in for Azimuth where there is none
/// @notice Answers the one question FhloAuction asks.  Anyone may claim any point nobody has.
///         Refuses to exist on mainnet, where the real Azimuth is.
contract TestAzimuth {
    mapping(uint32 point => address) public getOwner;

    constructor() {
        require(block.chainid != 1, "never on mainnet");
    }

    function claim(uint32 point, address owner) external {
        require(getOwner[point] == address(0), "taken");
        getOwner[point] = owner;
    }
}
