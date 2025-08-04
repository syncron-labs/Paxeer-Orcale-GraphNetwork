# 📁 Paxeer Oracle Network - Project Structure

## 🗂️ Repository Organization

```
paxeer-oracle-network/
│
├── 📄 README.md                    # Main project documentation
├── 📄 DEPLOYMENT_SUMMARY.md        # Live deployment details
├── 📄 PROJECT_STRUCTURE.md         # This file
│
├── 📊 transaction-oracle/          # Network transaction monitoring
│   ├── 📄 README.md               # Transaction oracle documentation
│   ├── 📁 contracts/
│   │   └── 🗂️ TransactionOracle.sol # Contract source code
│   ├── 📁 deployment/
│   │   └── 🚀 deploy.js           # Deployment script
│   ├── 📁 docs/                   # Additional documentation
│   └── 📁 scripts/                # Utility scripts
│
├── 💰 price-oracle/               # Token price tracking
│   ├── 📄 README.md               # Price oracle documentation  
│   ├── 📁 contracts/
│   │   └── 🗂️ PriceOracle.sol     # Contract source code
│   ├── 📁 deployment/
│   │   └── 🚀 deploy.js           # Deployment script
│   ├── 📁 docs/                   # Additional documentation
│   └── 📁 scripts/                # Utility scripts
│
├── 🏊 liquidity-oracle/           # DeFi pool analytics
│   ├── 📄 README.md               # Liquidity oracle documentation
│   ├── 📁 contracts/
│   │   └── 🗂️ LiquidityOracle.sol # Contract source code
│   ├── 📁 deployment/
│   │   └── 🚀 deploy.js           # Deployment script
│   ├── 📁 docs/                   # Additional documentation
│   └── 📁 scripts/                # Utility scripts
│
├── ⚡ base-oracle/                # Core oracle infrastructure
│   ├── 📄 README.md               # Base oracle documentation
│   ├── 📁 contracts/
│   │   ├── 🗂️ BaseOracle.sol      # Base oracle contract
│   │   └── 🗂️ TokenStakeOracle.sol # Token staking variant
│   ├── 📁 deployment/
│   │   └── 🚀 deploy.js           # Deployment script
│   ├── 📁 docs/                   # Additional documentation
│   └── 📁 scripts/                # Utility scripts
│
├── 🗄️ database/                   # ScyllaDB schemas and setup
│   ├── 📄 scylla_schema.cql       # Database schema
│   ├── 🚀 setup_database.js       # Database initialization
│   └── 📁 migrations/             # Schema migrations
│
├── 📡 monitoring/                 # Data collection services
│   ├── 🚀 oracle_data_collector.js # Main data collector
│   ├── 📄 docker-compose.yml      # Container setup
│   ├── 📁 api/                    # REST API endpoints
│   └── 📁 websocket/             # Real-time streaming
│
├── 🧪 tests/                      # Test suites
│   ├── 📁 unit/                   # Unit tests
│   ├── 📁 integration/            # Integration tests
│   └── 📁 performance/            # Load testing
│
├── 📚 docs/                       # Additional documentation  
│   ├── 📄 api.md                  # API reference
│   ├── 📄 deployment.md           # Deployment guide
│   ├── 📄 consensus.md            # Consensus algorithm
│   └── 📄 security.md             # Security practices
│
└── 🔧 scripts/                    # Utility scripts
    ├── 🚀 deploy-all.js           # Deploy all oracles
    ├── 🔍 verify-contracts.js     # Batch verification
    └── ⚙️ setup-reporters.js      # Reporter configuration
```

## 📋 File Descriptions

### 📄 Documentation Files
- **README.md**: Comprehensive project overview with quick start guide
- **DEPLOYMENT_SUMMARY.md**: Live deployment status and contract addresses
- **PROJECT_STRUCTURE.md**: This file - repository organization guide

### 🗂️ Smart Contracts
- **BaseOracle.sol**: Core oracle functionality with consensus and validation
- **TransactionOracle.sol**: Network transaction metrics monitoring
- **PriceOracle.sol**: Token price tracking and market data
- **LiquidityOracle.sol**: DeFi pool analytics and liquidity metrics
- **TokenStakeOracle.sol**: Enhanced oracle with ERC20 token staking

### 🚀 Deployment Scripts
- **deploy.js**: Individual oracle deployment scripts
- **deploy-all.js**: Batch deployment for all oracles  
- **verify-contracts.js**: Automated contract verification

### 🗄️ Database Infrastructure
- **scylla_schema.cql**: ScyllaDB time-series database schema
- **oracle_data_collector.js**: Real-time data collection service
- **docker-compose.yml**: Containerized database and monitoring setup

## 🎯 Key Features by Component

### 📊 Transaction Oracle
- **Metrics**: TPS, gas usage, success rates, block times, mempool size
- **Use Cases**: Network performance monitoring, gas optimization
- **Integration**: REST API, WebSocket streams, smart contract calls

### 💰 Price Oracle  
- **Assets**: PAXUSD, bETH, ETH, custom tokens
- **Data**: Spot prices, 24h volume, market cap, price changes
- **Applications**: DeFi pricing, portfolio tracking, arbitrage

### 🏊 Liquidity Oracle
- **Metrics**: TVL, volume, APR, utilization, impermanent loss
- **Analytics**: Pool efficiency, yield optimization, risk assessment
- **DeFi Integration**: Lending protocols, yield farming, analytics

### ⚡ Base Oracle
- **Infrastructure**: Reporter management, consensus mechanism
- **Security**: Multi-reporter validation, reputation system
- **Extensibility**: Foundation for custom oracle implementations

## 🌐 Network Information

**Paxeer Network (Aurora Virtual Chain)**
- **Chain ID**: 1313161822
- **RPC**: `https://0x4e45425e.rpc.aurora-cloud.dev`
- **Explorer**: `http://0x4e45425e.explorer.aurora-cloud.dev`
- **Gas**: Sponsored transactions supported

## 🔌 Integration Points

### Smart Contract Integration
```javascript
// Transaction metrics
const tps = await transactionOracle.getCurrentValue(ethers.id("NETWORK_TPS"));

// Token prices
const price = await priceOracle.getCurrentPrice("PAXUSD");

// Pool analytics
const tvl = await liquidityOracle.getPoolTVL("MAIN");
```

### REST API Integration
```bash
# Health check
curl http://localhost:3001/health

# Get metrics
curl http://localhost:3001/api/metrics/transaction
curl http://localhost:3001/api/prices/paxusd
curl http://localhost:3001/api/liquidity/main
```

### WebSocket Streaming
```javascript
const ws = new WebSocket('ws://localhost:3001/ws/oracle-data');
ws.on('message', (data) => {
    const oracleUpdate = JSON.parse(data);
    console.log('Real-time oracle data:', oracleUpdate);
});
```

## 🚀 Quick Start

### 1. Clone & Setup
```bash
git clone <repository-url>
cd paxeer-oracle-network
npm install
```

### 2. Configure Environment
```bash
cp .env.example .env
# Add your PRIVATE_KEY and other configuration
```

### 3. Deploy Oracles
```bash
# Deploy all oracles
npx hardhat run scripts/deploy-all.js --network paxeer-network

# Or deploy individually
npx hardhat run transaction-oracle/deployment/deploy.js --network paxeer-network
```

### 4. Start Data Collection
```bash
# Setup database
node database/setup_database.js

# Start data collector
node monitoring/oracle_data_collector.js
```

## 📈 Current Status

### ✅ Completed
- All oracle contracts deployed and verified
- ScyllaDB schema created and ready
- Data collection service implemented
- REST API endpoints defined
- Documentation complete

### 🔄 In Progress  
- Reporter configuration and onboarding
- Real-time data collection startup
- Monitoring dashboard development

### 📋 Roadmap
- Token-stake oracle deployment (V2)
- Multi-chain expansion
- Advanced analytics and ML integration
- Governance token implementation

---

🎉 **All components are ready for production deployment and real-time oracle operations!**
