module.exports = async ({ getNamedAccounts, deployments, ethers }) => {
  const { deploy } = deployments;
  const { deployer } = await getNamedAccounts();

  const auction = await ethers.getContract("Auction");

  await deploy("AuctionFactory", {
    from: deployer,
    args: [auction.address],
    log: true,
  });
};

module.exports.tags = ["AuctionFactory"];