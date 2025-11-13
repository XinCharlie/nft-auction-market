// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

contract Auction is Initializable, UUPSUpgradeable, OwnableUpgradeable, ReentrancyGuard {
    struct AuctionInfo {
        address seller;
        address nftContract;
        uint256 tokenId;
        uint256 startTime;
        uint256 endTime;
        uint256 startPrice;
        address paymentToken; // address(0) for ETH
        address highestBidder;
        uint256 highestBid;
        bool ended;
    }

    uint256 public auctionIdCounter;
    mapping(uint256 => AuctionInfo) public auctions;
    mapping(uint256 => mapping(address => uint256)) public bids;

    // Chainlink Price Feeds
    address public ethUsdPriceFeed;
    mapping(address => address) public tokenPriceFeeds;

    // Fees
    uint256 public platformFee; // in basis points (100 = 1%)
    address public feeRecipient;

    event AuctionCreated(
        uint256 indexed auctionId,
        address indexed seller,
        address nftContract,
        uint256 tokenId,
        uint256 startTime,
        uint256 endTime,
        uint256 startPrice,
        address paymentToken
    );

    event BidPlaced(
        uint256 indexed auctionId,
        address indexed bidder,
        uint256 amount,
        uint256 usdAmount
    );

    event AuctionEnded(
        uint256 indexed auctionId,
        address indexed winner,
        uint256 amount
    );

    event AuctionCancelled(uint256 indexed auctionId);

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(
        address _ethUsdPriceFeed,
        address _feeRecipient,
        uint256 _platformFee
    ) public initializer {
        __Ownable_init();
        __UUPSUpgradeable_init();

        ethUsdPriceFeed = _ethUsdPriceFeed;
        feeRecipient = _feeRecipient;
        platformFee = _platformFee;
        auctionIdCounter = 1;
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyOwner {}

    function createAuction(
        address _nftContract,
        uint256 _tokenId,
        uint256 _startTime,
        uint256 _endTime,
        uint256 _startPrice,
        address _paymentToken
    ) external returns (uint256) {
        require(_endTime > _startTime, "Invalid time range");
        require(_startTime >= block.timestamp, "Start time must be in future");
        require(_paymentToken != address(0) || _startPrice > 0, "Invalid start price");

        IERC721 nft = IERC721(_nftContract);
        require(nft.ownerOf(_tokenId) == msg.sender, "Not NFT owner");
        require(nft.isApprovedForAll(msg.sender, address(this)), "Contract not approved");

        uint256 auctionId = auctionIdCounter++;

        auctions[auctionId] = AuctionInfo({
            seller: msg.sender,
            nftContract: _nftContract,
            tokenId: _tokenId,
            startTime: _startTime,
            endTime: _endTime,
            startPrice: _startPrice,
            paymentToken: _paymentToken,
            highestBidder: address(0),
            highestBid: 0,
            ended: false
        });

        emit AuctionCreated(
            auctionId,
            msg.sender,
            _nftContract,
            _tokenId,
            _startTime,
            _endTime,
            _startPrice,
            _paymentToken
        );

        return auctionId;
    }

    function placeBid(uint256 _auctionId, uint256 _amount) external payable nonReentrant {
        AuctionInfo storage auction = auctions[_auctionId];
        require(!auction.ended, "Auction ended");
        require(block.timestamp >= auction.startTime, "Auction not started");
        require(block.timestamp <= auction.endTime, "Auction ended");
        require(_amount >= auction.startPrice, "Bid below start price");
        require(_amount > auction.highestBid, "Bid too low");

        if (auction.paymentToken == address(0)) {
            require(msg.value == _amount, "ETH amount mismatch");
        } else {
            require(msg.value == 0, "ETH not accepted");
            IERC20 token = IERC20(auction.paymentToken);
            require(token.transferFrom(msg.sender, address(this), _amount), "Token transfer failed");
        }

        // Refund previous highest bidder
        if (auction.highestBidder != address(0)) {
            _refundBid(_auctionId, auction.highestBidder, auction.highestBid);
        }

        auction.highestBidder = msg.sender;
        auction.highestBid = _amount;
        bids[_auctionId][msg.sender] = _amount;

        // Calculate USD value using Chainlink
        uint256 usdAmount = _getUsdValue(_amount, auction.paymentToken);

        emit BidPlaced(_auctionId, msg.sender, _amount, usdAmount);
    }

    function endAuction(uint256 _auctionId) external nonReentrant {
        AuctionInfo storage auction = auctions[_auctionId];
        require(!auction.ended, "Auction already ended");
        require(block.timestamp > auction.endTime, "Auction not ended");
        require(msg.sender == auction.seller || msg.sender == owner(), "Not authorized");

        auction.ended = true;

        if (auction.highestBidder != address(0)) {
            // Transfer NFT to winner
            IERC721 nft = IERC721(auction.nftContract);
            nft.transferFrom(auction.seller, auction.highestBidder, auction.tokenId);

            // Calculate and transfer fees
            uint256 feeAmount = (auction.highestBid * platformFee) / 10000;
            uint256 sellerAmount = auction.highestBid - feeAmount;

            if (auction.paymentToken == address(0)) {
                payable(auction.seller).transfer(sellerAmount);
                payable(feeRecipient).transfer(feeAmount);
            } else {
                IERC20 token = IERC20(auction.paymentToken);
                token.transfer(auction.seller, sellerAmount);
                token.transfer(feeRecipient, feeAmount);
            }

            emit AuctionEnded(_auctionId, auction.highestBidder, auction.highestBid);
        } else {
            // No bids, return NFT to seller
            emit AuctionCancelled(_auctionId);
        }
    }

    function _refundBid(uint256 _auctionId, address _bidder, uint256 _amount) internal {
        AuctionInfo storage auction = auctions[_auctionId];

        if (auction.paymentToken == address(0)) {
            payable(_bidder).transfer(_amount);
        } else {
            IERC20 token = IERC20(auction.paymentToken);
            token.transfer(_bidder, _amount);
        }

        bids[_auctionId][_bidder] = 0;
    }

    // Chainlink Price Feed functions
    function setEthPriceFeed(address _priceFeed) external onlyOwner {
        ethUsdPriceFeed = _priceFeed;
    }

    function setTokenPriceFeed(address _token, address _priceFeed) external onlyOwner {
        tokenPriceFeeds[_token] = _priceFeed;
    }

    function _getUsdValue(uint256 _amount, address _paymentToken) internal view returns (uint256) {
        if (_paymentToken == address(0)) {
            // ETH
            (, int256 price, , , ) = AggregatorV3Interface(ethUsdPriceFeed).latestRoundData();
            return (_amount * uint256(price)) / 1e8;
        } else {
            // ERC20 token
            address priceFeed = tokenPriceFeeds[_paymentToken];
            require(priceFeed != address(0), "Price feed not set");

            (, int256 price, , , ) = AggregatorV3Interface(priceFeed).latestRoundData();
            return (_amount * uint256(price)) / 1e8;
        }
    }

    function getUsdValue(uint256 _amount, address _paymentToken) external view returns (uint256) {
        return _getUsdValue(_amount, _paymentToken);
    }

    function getAuction(uint256 _auctionId) external view returns (AuctionInfo memory) {
        return auctions[_auctionId];
    }

    function updatePlatformFee(uint256 _newFee) external onlyOwner {
        require(_newFee <= 1000, "Fee too high"); // Max 10%
        platformFee = _newFee;
    }

    function updateFeeRecipient(address _newRecipient) external onlyOwner {
        require(_newRecipient != address(0), "Invalid address");
        feeRecipient = _newRecipient;
    }

    // Emergency function to cancel auction
    function cancelAuction(uint256 _auctionId) external onlyOwner {
        AuctionInfo storage auction = auctions[_auctionId];
        require(!auction.ended, "Auction already ended");

        auction.ended = true;

        // Refund highest bidder if exists
        if (auction.highestBidder != address(0)) {
            _refundBid(_auctionId, auction.higwardBidder, auction.highestBid);
        }

        emit AuctionCancelled(_auctionId);
    }
}