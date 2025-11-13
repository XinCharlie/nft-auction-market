// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import "./IAuctionFactory.sol";

contract AuctionFactory is IAuctionFactory {
    address public implementation;
    address[] public allAuctions;
    mapping(address => bool) public isAuction;

    event AuctionCreated(address indexed auction, address indexed creator);

    constructor(address _implementation) {
        implementation = _implementation;
    }

    function createAuction(
        address _ethUsdPriceFeed,
        address _feeRecipient,
        uint256 _platformFee
    ) external returns (address) {
        bytes memory data = abi.encodeWithSignature(
            "initialize(address,address,uint256)",
            _ethUsdPriceFeed,
            _feeRecipient,
            _platformFee
        );

        ERC1967Proxy proxy = new ERC1967Proxy(implementation, data);
        allAuctions.push(address(proxy));
        isAuction[address(proxy)] = true;

        emit AuctionCreated(address(proxy), msg.sender);
        return address(proxy);
    }

    function getAllAuctions() external view returns (address[] memory) {
        return allAuctions;
    }

    function getAuctionsCount() external view returns (uint256) {
        return allAuctions.length;
    }
}