// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IAuctionFactory {
    function createAuction(
        address _ethUsdPriceFeed,
        address _feeRecipient,
        uint256 _platformFee
    ) external returns (address);

    function getAllAuctions() external view returns (address[] memory);
    function getAuctionsCount() external view returns (uint256);
    function isAuction(address) external view returns (bool);
}