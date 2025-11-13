NFT 拍卖市场
一个基于 Hardhat 框架开发的去中心化 NFT 拍卖市场，支持多币种出价、Chainlink 预言机价格计算和合约升级功能。

🚀 功能特性
核心功能
ERC721 NFT 支持: 完整的 NFT 铸造、转移和管理功能

多币种拍卖: 支持 ETH 和 ERC20 代币出价

Chainlink 集成: 实时价格转换和美元价值计算

工厂模式: 类似 Uniswap V2 的拍卖实例管理

合约升级: UUPS 代理模式支持无损升级

高级功能
动态手续费: 根据拍卖金额自动调整平台费用

防重入攻击: 全面的安全保护机制

跨链就绪: 为 CCIP 跨链功能预留接口

批量操作: 支持 NFT 批量铸造和管理

📋 项目结构
text
nft-auction-market/
├── contracts/                 # 智能合约
│   ├── auction/              # 拍卖相关合约
│   │   └── Auction.sol       # 主拍卖合约（UUPS 升级版）
│   ├── factory/              # 工厂模式合约
│   │   ├── AuctionFactory.sol # 拍卖工厂
│   │   └── IAuctionFactory.sol # 工厂接口
│   └── tokens/               # 代币合约
│       └── AuctionNFT.sol    # ERC721 NFT 合约
├── deploy/                   # 部署脚本
│   ├── 001_deploy_nft.js
│   ├── 002_deploy_auction.js
│   └── 003_deploy_factory.js
├── test/                     # 测试文件
│   └── AuctionMarket.test.js # 完整测试套件
├── scripts/                  # 辅助脚本
├── hardhat.config.js         # Hardhat 配置
└── package.json             # 项目依赖
🛠 技术栈
区块链开发: Hardhat, Ethers.js

智能合约: Solidity 0.8.19

代币标准: ERC721, ERC20

预言机: Chainlink Price Feeds

升级模式: UUPS 代理模式

测试框架: Mocha, Chai, Waffle

📦 安装和设置
环境要求
Node.js 16.0+

npm 或 yarn

Git

安装步骤
克隆项目

bash
git clone <repository-url>
cd nft-auction-market
安装依赖

bash
npm install
环境配置

bash
cp .env.example .env
# 编辑 .env 文件，添加你的配置
配置环境变量

env
# 网络 RPC URL
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/your-api-key
GOERLI_RPC_URL=https://eth-goerli.g.alchemy.com/v2/your-api-key

# 私钥（用于部署）
PRIVATE_KEY=your_private_key_here

# Etherscan API Key（验证合约）
ETHERSCAN_API_KEY=your_etherscan_api_key
🧪 测试
运行完整的测试套件：

bash
# 运行所有测试
npx hardhat test

# 运行测试并显示覆盖率
npx hardhat coverage

# 运行特定测试文件
npx hardhat test test/AuctionMarket.test.js

# 在 Gas 报告中运行测试
npx hardhat test --gas-report
测试覆盖范围
✅ NFT 铸造和转移

✅ 拍卖创建和管理

✅ 出价和退款机制

✅ 价格预言机集成

✅ 工厂模式功能

✅ 升级功能测试

✅ 安全测试（重入攻击等）

🚀 部署
本地开发网络
启动本地节点

bash
npx hardhat node
部署到本地网络

bash
npx hardhat deploy --network localhost
测试网部署
部署到 Sepolia

bash
npx hardhat deploy --network sepolia
验证合约

bash
npx hardhat etherscan-verify --network sepolia
部署脚本顺序
部署按照以下顺序执行：

AuctionNFT - ERC721 NFT 合约

Auction - 拍卖逻辑合约（实现）

AuctionFactory - 拍卖工厂合约

📖 使用指南
1. 铸造 NFT
javascript
const nft = await ethers.getContract("AuctionNFT");
const tx = await nft.safeMint(userAddress, "https://example.com/token/1");
await tx.wait();
2. 创建拍卖
javascript
const auction = await ethers.getContract("Auction");
const startTime = Math.floor(Date.now() / 1000) + 3600; // 1小时后开始
const endTime = startTime + 86400; // 持续24小时

const tx = await auction.createAuction(
  nftAddress,
  tokenId,
  startTime,
  endTime,
  ethers.utils.parseEther("1.0"), // 起拍价 1 ETH
  ethers.constants.AddressZero // 使用 ETH 支付
);
3. 参与拍卖
javascript
// 使用 ETH 出价
await auction.placeBid(auctionId, ethers.utils.parseEther("1.5"), {
  value: ethers.utils.parseEther("1.5")
});

// 使用 ERC20 代币出价（需要先授权）
await token.approve(auction.address, amount);
await auction.placeBid(auctionId, amount);
4. 结束拍卖
javascript
await auction.endAuction(auctionId);
🔧 合约地址
Sepolia 测试网
合约	地址	验证状态
AuctionNFT	0x...	✅ 已验证
Auction	0x...	✅ 已验证
AuctionFactory	0x...	✅ 已验证
主要功能地址
Chainlink ETH/USD Price Feed: 0x694AA1769357215DE4FAC081bf1f309aDC325306

平台手续费接收地址: 可配置

默认平台手续费: 2.5% (可动态调整)

🔄 合约升级
项目使用 UUPS 代理模式，支持无损升级：

升级步骤
部署新实现合约

bash
npx hardhat run scripts/deploy-new-implementation.js --network sepolia
执行升级

javascript
const AuctionV2 = await ethers.getContractFactory("AuctionV2");
await upgrades.upgradeProxy(proxyAddress, AuctionV2);
升级安全特性
只有合约所有者可以执行升级

升级前会进行完整性检查

支持升级回滚机制

保持用户数据和状态不变

💰 费用结构
平台手续费
基础费用: 2.5%

动态费用: 根据拍卖金额调整

< 1 ETH: 5%

1-10 ETH: 3%

≥ 10 ETH: 2%

Gas 优化
使用 Solidity 0.8.19 优化器

批量操作减少交易次数

视图函数免 Gas 费

🛡 安全特性
已实现的安全措施
防重入攻击保护

整数溢出保护

访问控制权限管理

输入参数验证

紧急暂停功能

审计项目
代码静态分析

手动代码审查

第三方安全审计

🔗 Chainlink 集成
支持的 Price Feeds
ETH/USD

可扩展的 ERC20/USD 价格源

价格计算
solidity
// 获取美元价值
function getUsdValue(uint256 amount, address paymentToken)
    public view returns (uint256) {
    return _getUsdValue(amount, paymentToken);
}
🤝 贡献指南
我们欢迎社区贡献！请阅读以下指南：

开发流程
Fork 项目

创建功能分支 (git checkout -b feature/AmazingFeature)

提交更改 (git commit -m 'Add some AmazingFeature')

推送到分支 (git push origin feature/AmazingFeature)

创建 Pull Request

代码规范
使用 Solidity 0.8.19

遵循 Solidity 样式指南

所有函数都需要测试覆盖

提交前运行完整测试套件

📄 许可证
本项目采用 MIT 许可证 - 查看 LICENSE 文件了解详情。

🆘 支持
如果您遇到问题：

查看 Issues 是否存在类似问题

创建新的 Issue，提供详细描述和复现步骤

联系开发团队: [email@example.com]

🔮 路线图
近期计划
添加前端 dApp 界面

集成更多 Chainlink 功能

支持多链部署

添加高级拍卖类型（荷兰式拍卖等）

长期愿景
跨链拍卖功能 (CCIP)

移动端应用

DAO 治理模式

生态系统代币