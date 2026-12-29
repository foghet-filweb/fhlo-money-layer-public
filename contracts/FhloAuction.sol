// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {FhloReserve} from "./FhloReserve.sol";

/// Azimuth, the Ethereum contract that says who owns an Urbit point.
interface IAzimuth {
    function getOwner(uint32 point) external view returns (address);
}

/// The one thing read from W1: whose key signs its permits.
interface IW1 {
    function signer() external view returns (address);
}

/// @title FhloAuction -- the founder's reserve, sold by sealed second-price auction
/// @notice Eight lots of 6,162 FHLO open every day by themselves.  Nobody opens, closes or judges one.
///         Lot n of day d is number d * 8 + n, and its life is:
///
///   day d        bid     seal a bid and lock USDC, at or above the bid
///   day d + 1    reveal  open the seal; the contract keeps the best bid and the second best
///   then         settle  anyone.  The winner pays the second-best bid, or the reserve price if there is
///                        none; that goes to the extraction wallet, and the reserve releases the lot
///                        into W1, in one transaction or not at all
///
/// Everyone but the winner has the whole lock back from the end of day d + 1; the winner has what is
/// left of theirs back once the lot settles.  A tie goes to the higher Azimuth point (rule 18).
///
/// WHO MAY BID (rule 18): the Ethereum owner, on Azimuth, of a galaxy, star or planet on L1.  A point on
/// L2 is owned on L1 by a deposit address nobody can send from, and a moon or comet is not on Azimuth.
///
/// THE LEVERS, all in the hands of `manager`, and there are only these three:
///   reserve price   } a change takes effect at the first day boundary at least 30 days after notice
///   payment token   } a lot keeps for its whole life the terms it opened with
///   legal pause       at once.  No bid is taken, and every lot not yet settled is void: all of its
///                     locks can be taken back in full.  Starting again needs the same 30-day notice.
///
/// The manager cannot touch a lock, choose a winner, change where money goes or reach the reserve.
/// Paused days are missed; the reserve's clock runs on (FhloReserve).
///
/// A bidder who never reveals gets the whole lock back: no rule sets a forfeit
/// (specs/locked-bids-spec.md, section 8).
contract FhloAuction is ReentrancyGuard {
    using SafeERC20 for IERC20;

    uint256 public constant NOTICE = 30 days;
    /// how long a sold lot may wait to be settled before the winner may take the lock back
    uint256 public constant SETTLE_WINDOW = 30 days;
    uint256 private constant NEVER = type(uint256).max;

    struct Lot {
        IERC20 token; //  the payment token when the lot opened
        uint256 floor; //  the reserve price of the whole lot, in that token
        uint256 best;
        uint256 second;
        uint32 bestPoint;
        bool settled;
    }

    struct Lock {
        address bidder;
        bool revealed;
        uint256 amount; //  still held here for the bidder
        bytes32 seal;
    }

    FhloReserve public immutable reserve;
    IAzimuth public immutable azimuth;
    /// where the winning USDC goes: never W1, and never the address whose key signs W1's permits
    address public immutable extraction;
    address public immutable manager;
    uint256 public immutable start;
    uint256 public immutable end;
    uint256 private immutable lotsADay;
    uint256 private immutable fhloALot;

    //  millionths of a dollar for one FHLO: 50,000 is $0.05
    uint256 private price;
    uint256 private nextPrice;
    uint256 private nextPriceAt;
    IERC20 private payment;
    IERC20 private nextPayment;
    uint256 private nextPaymentAt;
    /// paused while the clock is short of this: 0 is not paused, NEVER is paused with no notice given
    uint256 private resumeAt;
    uint256 public lastPause;

    mapping(uint256 lot => Lot) public lots;
    mapping(uint256 lot => mapping(uint32 point => Lock)) public locks;

    event Bid(uint256 indexed lot, uint32 indexed point, address indexed bidder, uint256 locked, bytes32 seal);
    event Revealed(uint256 indexed lot, uint32 indexed point, uint256 amount);
    event Settled(uint256 indexed lot, uint32 indexed point, uint256 paid);
    event Refunded(uint256 indexed lot, uint32 indexed point, address indexed bidder, uint256 amount);
    event ReservePriceNotice(uint256 microDollars, uint256 effectiveAt);
    event PaymentTokenNotice(address token, uint256 effectiveAt);
    event Paused();
    event ResumeNotice(uint256 effectiveAt);

    error BadAddress();
    error BadPrice();
    error BadToken();
    error NotTheManager();
    error IsPaused();
    error NotPaused();
    error NotOpen(uint256 lot);
    error NotRevealing(uint256 lot);
    error NotSettling(uint256 lot);
    error LotVoid(uint256 lot);
    error AlreadySettled(uint256 lot);
    error NoWinner(uint256 lot);
    error NotThePointsOwner(uint32 point);
    error AlreadyBid(uint32 point);
    error NoBid(uint32 point);
    error BelowReservePrice(uint256 floor);
    error AboveTheLock(uint256 locked);
    error WrongSeal();
    error AlreadyRevealed(uint32 point);
    error NothingToRefund();
    error NotYet();

    modifier onlyManager() {
        if (msg.sender != manager) revert NotTheManager();
        _;
    }

    constructor(
        FhloReserve reserve_,
        IERC20 payment_,
        IAzimuth azimuth_,
        address extraction_,
        address manager_,
        uint256 microDollars
    ) {
        if (reserve_.auction() != address(this)) revert BadAddress();
        address w1 = reserve_.w1();
        if (
            extraction_ == address(0) || extraction_ == address(this) || extraction_ == address(reserve_)
                || extraction_ == w1 || extraction_ == IW1(w1).signer() || manager_ == address(0)
                || address(azimuth_).code.length == 0
        ) revert BadAddress();
        reserve = reserve_;
        azimuth = azimuth_;
        extraction = extraction_;
        manager = manager_;
        start = reserve_.start();
        end = reserve_.end();
        lotsADay = reserve_.LOTS_A_DAY();
        fhloALot = reserve_.LOT() / 10 ** 18;
        _checkPrice(microDollars);
        _checkToken(payment_);
        price = microDollars;
        payment = payment_;
    }

    //  ---- bidding -------------------------------------------------------------

    /// @notice what a bidder hashes.  `salt` is 32 random bytes the bidder keeps until the reveal.
    function sealOf(address bidder, uint256 lot, uint32 point, uint256 amount, bytes32 salt)
        public
        view
        returns (bytes32)
    {
        return keccak256(abi.encode(bidder, lot, point, amount, salt, address(this), block.chainid));
    }

    /// @notice lock USDC and leave a sealed bid, one for each point in each lot
    /// @param locked anything at or above the bid: the chain shows this number, and not the bid
    function bid(uint256 lot, uint32 point, bytes32 seal, uint256 locked) external nonReentrant {
        if (paused()) revert IsPaused();
        uint256 opens = opensAt(lot);
        //  the last days of the term would have no time left to settle in
        if (block.timestamp < opens || block.timestamp >= opens + 1 days || opens + 2 days >= end) revert NotOpen(lot);
        if (azimuth.getOwner(point) != msg.sender) revert NotThePointsOwner(point);
        if (locks[lot][point].bidder != address(0)) revert AlreadyBid(point);

        Lot storage l = lots[lot];
        if (l.floor == 0) (l.token, l.floor) = terms();
        if (locked < l.floor) revert BelowReservePrice(l.floor);

        locks[lot][point] = Lock(msg.sender, false, locked, seal);
        emit Bid(lot, point, msg.sender, locked, seal);
        uint256 before = l.token.balanceOf(address(this));
        l.token.safeTransferFrom(msg.sender, address(this), locked);
        if (l.token.balanceOf(address(this)) - before != locked) revert BadToken();
    }

    /// @notice open a seal.  Anyone holding the amount and the salt may send it for the bidder.
    function reveal(uint256 lot, uint32 point, uint256 amount, bytes32 salt) external {
        uint256 opens = opensAt(lot);
        if (block.timestamp < opens + 1 days || block.timestamp >= opens + 2 days) revert NotRevealing(lot);
        Lot storage l = lots[lot];
        if (_void(l, opens)) revert LotVoid(lot);
        Lock storage k = locks[lot][point];
        if (k.bidder == address(0)) revert NoBid(point);
        if (k.revealed) revert AlreadyRevealed(point);
        if (sealOf(k.bidder, lot, point, amount, salt) != k.seal) revert WrongSeal();
        if (amount < l.floor) revert BelowReservePrice(l.floor);
        if (amount > k.amount) revert AboveTheLock(k.amount);

        k.revealed = true;
        if (amount > l.best || (amount == l.best && point > l.bestPoint)) {
            l.second = l.best;
            l.best = amount;
            l.bestPoint = point;
        } else if (amount > l.second) {
            l.second = amount;
        }
        emit Revealed(lot, point, amount);
    }

    /// @notice the paid-lot call: the price to the extraction wallet, the lot into W1.  Anyone may send it.
    /// @dev    If eight lots have already been released today the reserve refuses, and it can be sent
    ///         again tomorrow.
    function settle(uint256 lot) external nonReentrant {
        uint256 opens = opensAt(lot);
        Lot storage l = lots[lot];
        if (l.settled) revert AlreadySettled(lot);
        if (_void(l, opens)) revert LotVoid(lot);
        if (block.timestamp < opens + 2 days || _lapsed(opens)) revert NotSettling(lot);
        if (l.best == 0) revert NoWinner(lot);

        uint256 paid = l.second > l.floor ? l.second : l.floor;
        l.settled = true;
        locks[lot][l.bestPoint].amount -= paid;
        emit Settled(lot, l.bestPoint, paid);
        l.token.safeTransfer(extraction, paid);
        reserve.release(lot);
    }

    /// @notice give a bidder back what is still held for them.  Anyone may send it; the money goes only to
    ///         the wallet that locked it.
    function refund(uint256 lot, uint32 point) external nonReentrant {
        uint256 opens = opensAt(lot);
        Lot storage l = lots[lot];
        Lock storage k = locks[lot][point];
        uint256 amount = k.amount;
        if (amount == 0) revert NothingToRefund();
        if (!_void(l, opens)) {
            if (block.timestamp < opens + 2 days) revert NotYet();
            bool winning = l.best != 0 && l.bestPoint == point;
            if (winning && !l.settled && !_lapsed(opens)) revert NotYet();
        }
        k.amount = 0;
        emit Refunded(lot, point, k.bidder, amount);
        l.token.safeTransfer(k.bidder, amount);
    }

    //  ---- the levers ----------------------------------------------------------

    /// @notice give notice of a new reserve price.  It replaces any notice not yet in effect.
    function noticeReservePrice(uint256 microDollars) external onlyManager {
        _checkPrice(microDollars);
        price = reservePrice();
        nextPrice = microDollars;
        nextPriceAt = noticeEnds();
        emit ReservePriceNotice(microDollars, nextPriceAt);
    }

    /// @notice give notice of a new payment token.  It replaces any notice not yet in effect.
    function noticePaymentToken(IERC20 token) external onlyManager {
        _checkToken(token);
        payment = paymentToken();
        nextPayment = token;
        nextPaymentAt = noticeEnds();
        emit PaymentTokenNotice(address(token), nextPaymentAt);
    }

    /// @notice the legal pause, at once.  It also withdraws a notice to resume.
    function pause() external onlyManager {
        lastPause = block.timestamp;
        resumeAt = NEVER;
        emit Paused();
    }

    /// @notice give notice that the auctions start again
    function noticeResume() external onlyManager {
        if (resumeAt != NEVER) revert NotPaused();
        resumeAt = noticeEnds();
        emit ResumeNotice(resumeAt);
    }

    //  ---- what anyone can read ------------------------------------------------

    function paused() public view returns (bool) {
        return block.timestamp < resumeAt;
    }

    /// @notice when a pause ends: 0 if none was ever called, the largest number if no notice is given
    function resumesAt() external view returns (uint256) {
        return resumeAt;
    }

    /// @notice millionths of a dollar for one FHLO, today
    function reservePrice() public view returns (uint256) {
        return nextPriceAt != 0 && block.timestamp >= nextPriceAt ? nextPrice : price;
    }

    function paymentToken() public view returns (IERC20) {
        return nextPaymentAt != 0 && block.timestamp >= nextPaymentAt ? nextPayment : payment;
    }

    /// @notice the last notice given of each kind, and when it took or takes effect (0: none given)
    function notices()
        external
        view
        returns (uint256 microDollars, uint256 priceAt, IERC20 token, uint256 tokenAt)
    {
        return (nextPrice, nextPriceAt, nextPayment, nextPaymentAt);
    }

    /// @notice today's payment token, and the reserve price of a whole lot in its base units
    function terms() public view returns (IERC20 token, uint256 floor) {
        token = paymentToken();
        floor = fhloALot * reservePrice() * 10 ** (IERC20Metadata(address(token)).decimals() - 6);
    }

    /// @notice when a notice given now takes effect
    /// @dev    always a day boundary, so every lot of one day has the same terms
    function noticeEnds() public view returns (uint256) {
        uint256 t = block.timestamp + NOTICE;
        return t <= start ? start : start + ((t - start + 1 days - 1) / 1 days) * 1 days;
    }

    /// @notice the first of today's lots
    function firstLotToday() external view returns (uint256) {
        if (block.timestamp < start || block.timestamp >= end) revert NotYet();
        return ((block.timestamp - start) / 1 days) * lotsADay;
    }

    /// @notice when a lot opens for bids.  Reveals begin one day later, settling two days later.
    function opensAt(uint256 lot) public view returns (uint256) {
        uint256 day = lot / lotsADay;
        if (day >= (end - start) / 1 days) revert NotOpen(lot);
        return start + day * 1 days;
    }

    /// @notice is this lot paid for?  The one view the escrow ledger reads, selector 0x77e840ed
    function collected(uint256 lot) external view returns (bool) {
        return lots[lot].settled;
    }

    /// @notice the point that won a settled lot; reverts until it is settled
    function winnerOf(uint256 lot) external view returns (uint32) {
        if (!lots[lot].settled) revert NoWinner(lot);
        return lots[lot].bestPoint;
    }

    //  ---- inside --------------------------------------------------------------

    /// a pause voids every lot that had opened by then and was not settled
    function _void(Lot storage l, uint256 opens) private view returns (bool) {
        return !l.settled && lastPause >= opens;
    }

    /// too late to settle: the window has run out, or the reserve's term has
    function _lapsed(uint256 opens) private view returns (bool) {
        return block.timestamp >= opens + 2 days + SETTLE_WINDOW || block.timestamp >= end;
    }

    function _checkPrice(uint256 microDollars) private pure {
        if (microDollars == 0 || microDollars > 10 ** 18) revert BadPrice();
    }

    function _checkToken(IERC20 token) private view {
        if (address(token).code.length == 0) revert BadToken();
        uint8 d = IERC20Metadata(address(token)).decimals();
        if (d < 6 || d > 18) revert BadToken();
    }
}
