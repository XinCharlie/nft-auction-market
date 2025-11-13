const { expect } = require("chai");
const { ethers, upgrades } = require("hardhat");

describe("NFT Auction Market", function () {
  let nft, auction, factory;
  let owner, seller, bidder1, bidder2;

  beforeEach(async function () {
    [owner, seller, bidder1, bidder2] = await ethers.getSigners();

    // Deploy NFT
    const NFT = await ethers.getContractFactory("AuctionNFT");
    nft = await NFT.deploy();
    await nft.deployed();

    // Deploy Auction implementation
    const Auction = await ethers.getContractFactory("Auction");
    auction = await Auction.deploy();
    await auction.deployed();

    // Deploy Factory
    const Factory = await ethers.getContractFactory("AuctionFactory");
    factory = await Factory.deploy(auction.address);
    await factory.deployed();

    // Create a new auction instance through factory
    const ethUsdPriceFeed = "0x694AA1769357215DE4FAC081bf1f309aDC325306"; // Sepolia ETH/USD
    const tx = await factory.createAuction(
      ethUsdPriceFeed,
      owner.address,
      250 // 2.5% platform fee
    );
    const receipt = await tx.wait();
    const auctionAddress = receipt.events.find(e => e.event === "AuctionCreated").args.auction;

    auction = await ethers.getContractAt("Auction", auctionAddress);

    // Mint NFT to seller
    await nft.safeMint(seller.address, "https://example.com/token/1");
    await nft.connect(seller).setApprovalForAll(auction.address, true);
  });

  describe("NFT Contract", function () {
    it("Should mint NFT successfully", async function () {
      await nft.safeMint(owner.address, "https://example.com/token/2");
      expect(await nft.ownerOf(1)).to.equal(owner.address);
    });

    it("Should return correct token URI", async function () {
      const tokenId = await nft.safeMint(owner.address, "https://example.com/token/3");
      expect(await nft.tokenURI(1)).to.equal("https://example.com/token/3");
    });
  });

  describe("Auction Contract", function () {
    it("Should create auction successfully", async function () {
      const startTime = Math.floor(Date.now() / 1000) + 60; // 1 minute from now
      const endTime = startTime + 3600; // 1 hour

      await expect(
        auction.connect(seller).createAuction(
          nft.address,
          0,
          startTime,
          endTime,
          ethers.utils.parseEther("1.0"),
          ethers.constants.AddressZero // ETH auction
        )
      ).to.emit(auction, "AuctionCreated");
    });

    it("Should place bid successfully", async function () {
      const startTime = Math.floor(Date.now() / 1000) + 1;
      const endTime = startTime + 3600;

      await auction.connect(seller).createAuction(
        nft.address,
        0,
        startTime,
        endTime,
        ethers.utils.parseEther("1.0"),
        ethers.constants.AddressZero
      );

      // Wait for auction to start
      await ethers.provider.send("evm_increaseTime", [2]);
      await ethers.provider.send("evm_mine", []);

      await expect(
        auction.connect(bidder1).placeBid(1, ethers.utils.parseEther("1.5"), {
          value: ethers.utils.parseEther("1.5")
        })
      ).to.emit(auction, "BidPlaced");
    });

    it("Should end auction and transfer NFT", async function () {
      const startTime = Math.floor(Date.now() / 1000) + 1;
      const endTime = startTime + 2;

      await auction.connect(seller).createAuction(
        nft.address,
        0,
        startTime,
        endTime,
        ethers.utils.parseEther("1.0"),
        ethers.constants.AddressZero
      );

      // Wait for auction to start
      await ethers.provider.send("evm_increaseTime", [2]);
      await ethers.provider.send("evm_mine", []);

      // Place bid
      await auction.connect(bidder1).placeBid(1, ethers.utils.parseEther("1.5"), {
        value: ethers.utils.parseEther("1.5")
      });

      // Wait for auction to end
      await ethers.provider.send("evm_increaseTime", [3]);
      await ethers.provider.send("evm_mine", []);

      // End auction
      await expect(auction.connect(seller).endAuction(1))
        .to.emit(auction, "AuctionEnded");

      expect(await nft.ownerOf(0)).to.equal(bidder1.address);
    });
  });

  describe("Factory Contract", function () {
    it("Should create new auction instances", async function () {
      const initialCount = await factory.getAuctionsCount();

      const ethUsdPriceFeed = "0x694AA1769357215DE4FAC081bf1f309aDC325306";
      await factory.createAuction(ethUsdPriceFeed, owner.address, 250);

      const finalCount = await factory.getAuctionsCount();
      expect(finalCount).to.equal(initialCount.add(1));
    });

    it("Should track created auctions", async function () {
      const ethUsdPriceFeed = "0x694AA1769357215DE4FAC081bf1f309aDC325306";
      const tx = await factory.createAuction(ethUsdPriceFeed, owner.address, 250);
      const receipt = await tx.wait();
      const auctionAddress = receipt.events.find(e => e.event === "AuctionCreated").args.auction;

      expect(await factory.isAuction(auctionAddress)).to.be.true;
    });
  });
});