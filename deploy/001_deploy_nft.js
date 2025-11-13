module.exports = async ({ getNamedAccounts, deployments }) => {
  const { deploy } = deployments;
  const { deployer } = await getNamedAccounts();

  await deploy("AuctionNFT", {
    from: deployer,
    args: [],
    log: true,
  });
};

module.exports.tags = ["AuctionNFT"];