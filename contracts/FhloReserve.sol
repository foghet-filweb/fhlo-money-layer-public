// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/// @title FhloReserve -- the founder's reserve, sold a lot at a time for 36,525 days
/// @notice Holds 1,953,170,298 FHLO from the mint.  FHLO leaves by exactly two doors:
///
///   release(lot)  the auction contract, and nobody else, says one lot is paid for.  6,162 FHLO goes to
///                 W1.  At most eight a day, never the same lot twice, and not after the term.
///   windfall()    after the term, anyone.  Everything left goes to the minting star's LLC.
///
/// There is no owner, no admin key, no pause, no setting and no upgrade.  Both destinations are fixed
/// when this is deployed.  The clock starts at `start`, the opening of the first auction, and nothing
/// stops it or sets it back.  A day with no sale is missed: its lots are not added to a later day.
contract FhloReserve {
    using SafeERC20 for IERC20;

    uint256 public constant LOT = 6_162 * 10 ** 18;
    uint256 public constant LOTS_A_DAY = 8;
    uint256 public constant TERM_DAYS = 36_525;

    IERC20 public immutable token;
    address public immutable w1;
    address public immutable auction;
    address public immutable llc;
    /// the first auction opens; day 0 begins
    uint256 public immutable start;
    /// the term is over; the Windfall is open
    uint256 public immutable end;

    mapping(uint256 lot => bool) public released;
    mapping(uint256 day => uint256) public releasedOn;

    event LotReleased(uint256 indexed lot, uint256 indexed day);
    event Windfall(uint256 amount);

    error BadAddress();
    error StartInThePast();
    error NotTheAuction();
    error NotStarted();
    error TermOver();
    error TermNotOver(uint256 end);
    error AlreadyReleased(uint256 lot);
    error DailyLimit(uint256 day);
    error NothingLeft();

    /// @dev The token and the auction are deployed after this contract, so their addresses are predicted
    ///      ones.  Each of the two refuses to deploy unless this contract names it, and the mint refuses
    ///      unless all are in place, so a wrong prediction costs gas and no FHLO.
    constructor(IERC20 token_, address w1_, address auction_, address llc_, uint256 start_) {
        if (
            address(token_) == address(0) || w1_.code.length == 0 || auction_ == address(0) || llc_ == address(0)
                || llc_ == address(this) || llc_ == address(token_) || llc_ == w1_ || llc_ == auction_
        ) revert BadAddress();
        if (start_ < block.timestamp) revert StartInThePast();
        token = token_;
        w1 = w1_;
        auction = auction_;
        llc = llc_;
        start = start_;
        end = start_ + TERM_DAYS * 1 days;
    }

    /// @notice the auction contract's paid-lot call
    function release(uint256 lot) external {
        if (msg.sender != auction) revert NotTheAuction();
        if (block.timestamp < start) revert NotStarted();
        if (block.timestamp >= end) revert TermOver();
        if (released[lot]) revert AlreadyReleased(lot);
        uint256 day = (block.timestamp - start) / 1 days;
        if (releasedOn[day] >= LOTS_A_DAY) revert DailyLimit(day);

        released[lot] = true;
        releasedOn[day] += 1;
        emit LotReleased(lot, day);
        token.safeTransfer(w1, LOT);
    }

    /// @notice after the term: everything left, to the LLC, whoever calls
    function windfall() external {
        if (block.timestamp < end) revert TermNotOver(end);
        uint256 amount = token.balanceOf(address(this));
        if (amount == 0) revert NothingLeft();
        emit Windfall(amount);
        token.safeTransfer(llc, amount);
    }
}
