module.exports = async ({ getNamedAccounts, deployments }) => {
  const { deploy } = deployments;
  const { deployer } = await getNamedAccounts();

  // Sepolia ETH/USD Price Feed: 0x694AA1769357215DE4FAC081bf1f309aDC325306
  const ethUsdPriceFeed = "0x694AA1769357215DE4FAC081bf1f309aDC325306";

  await deploy("Auction", {
    from: deployer,
    args: [],
    log: true,
  });
};

module.exports.tags = ["Auction"];