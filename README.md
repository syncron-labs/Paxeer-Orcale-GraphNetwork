# 🔮 Paxeer Oracle Network

**High-Performance Distributed Oracle System for Aurora's Paxeer Blockchain**

[![Solidity](https://img.shields.io/badge/Solidity-0.8.20-blue.svg)](https://solidity.readthedocs.io/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Network](https://img.shields.io/badge/Network-Paxeer-purple.svg)](https://explorer.paxeer.dev)

## 🌐 Live Deployment on Paxeer Network

| Oracle Type | Contract Address | Explorer Link | Status |
|-------------|------------------|---------------|---------|
| **Transaction Oracle** | `0x81FeEE1C69b246Aa5b38796ecbBC11FC064a4E60` | [View ↗](http://0x4e45425e.explorer.aurora-cloud.dev/address/0x81FeEE1C69b246Aa5b38796ecbBC11FC064a4E60#code) | ✅ Verified |
| **Price Oracle** | `0x53ccF625b68eD5F037Ea8060aaC26156D7F9F6A0` | [View ↗](http://0x4e45425e.explorer.aurora-cloud.dev/address/0x53ccF625b68eD5F037Ea8060aaC26156D7F9F6A0#code) | ✅ Verified |
| **Liquidity Oracle** | `0x78A6A44968B91F4a2F31fe8E7dc0755E11541D21` | [View ↗](http://0x4e45425e.explorer.aurora-cloud.dev/address/0x78A6A44968B91F4a2F31fe8E7dc0755E11541D21#code) | ✅ Verified |

## 🏗️ Architecture Overview

The Paxeer Oracle Network consists of specialized oracle contracts that monitor different aspects of the DeFi ecosystem:

```
┌─────────────────────────────────────────────────────────────┐
│                    Paxeer Oracle Network                    │
├───────────────┬──────────────────┬──────────────────────────┤
│ Transaction   │ Price Oracle     │ Liquidity Oracle         │
│ Oracle        │                  │                          │
│               │                  │                          │
│ • TPS         │ • Token Prices   │ • Pool TVL               │
│ • Gas Usage   │ • 24h Volume     │ • Volume Metrics         │
│ • Success     │ • Market Cap     │ • APR Calculations       │
│   Rates       │ • Price Changes  │ • Utilization Rates      │
│ • Block Time  │ • Liquidity      │ • Impermanent Loss       │
│ • Mempool     │ • Sentiment      │ • Fee Collection         │
└───────────────┴──────────────────┴──────────────────────────┘
                            │
                            ▼
                    ┌─────────────────┐
                    │   ScyllaDB      │
                    │  Time-Series    │
                    │   Database      │
                    └─────────────────┘
```

## 🚀 Quick Start

### Prerequisites
- Node.js 16+
- Hardhat
- ScyllaDB (for data collection)
- Paxeer network RPC access

### Clone & Setup
```bash
git clone <repository-url>
cd paxeer-oracle-network
npm install

# Configure environment
cp .env.example .env
# Edit .env with your private key
```

### Deploy to Paxeer
```bash
npx hardhat run deployment/deploy_oracle_network.js --network paxeer-network
```

## 📁 Repository Structure

```
paxeer-oracle-network/
├── transaction-oracle/     # Transaction monitoring oracle
├── price-oracle/          # Token price tracking oracle  
├── liquidity-oracle/      # Liquidity pool metrics oracle
├── base-oracle/           # Core oracle functionality
├── deployment/            # Deployment scripts
├── database/             # ScyllaDB schemas
└── monitoring/           # Data collection services
```

## 🌍 Network Information

**Paxeer Network (Aurora Virtual Chain)**
- **Chain ID**: `1313161822`
- **RPC URL**: `https://0x4e45425e.rpc.aurora-cloud.dev`
- **Explorer**: `http://0x4e45425e.explorer.aurora-cloud.dev`
- **Native Currency**: ETH (with sponsored gas support)

## 🔧 Key Features

- **High Performance**: Optimized for high-frequency data updates
- **Consensus-Based**: Multi-reporter validation with reputation scoring
- **Real-Time**: Sub-second data ingestion and querying
- **Scalable**: Designed to handle ecosystem growth
- **Token Stakes**: Support for PAXUSD and bETH staking (V2)

## 📊 Supported Data Types

### Transaction Metrics
- **TPS (Transactions Per Second)**: Real-time network throughput
- **Gas Usage**: Average and peak gas consumption
- **Success Rates**: Transaction success/failure ratios
- **Block Times**: Network confirmation speeds
- **Mempool Size**: Pending transaction counts

### Price Data
- **Token Prices**: USD-denominated pricing
- **24h Volume**: Trading volume metrics
- **Market Caps**: Total token valuations
- **Price Changes**: Percentage movements
- **Liquidity Depth**: Available trading liquidity

### Liquidity Metrics
- **Total Value Locked (TVL)**: Pool liquidity amounts
- **Volume Metrics**: 24h trading volumes per pool
- **APR Calculations**: Annual percentage returns
- **Utilization Rates**: Pool usage efficiency
- **Impermanent Loss**: LP position tracking

## 🏪 Oracle Contract Categories

Each oracle category has its own detailed documentation:

- **[Transaction Oracle →](./transaction-oracle/README.md)** - Network performance monitoring
- **[Price Oracle →](./price-oracle/README.md)** - Token price tracking
- **[Liquidity Oracle →](./liquidity-oracle/README.md)** - DeFi pool analytics
- **[Base Oracle →](./base-oracle/README.md)** - Core functionality

## 🔌 Integration Examples

### Reading Oracle Data
```javascript
const oracle = new ethers.Contract(ORACLE_ADDRESS, ORACLE_ABI, provider);

// Get current TPS
const tps = await oracle.getCurrentValue(ethers.id("NETWORK_TPS"));

// Get token price
const price = await oracle.getCurrentValue(ethers.id("PRICE_PAXUSD"));

// Get pool TVL
const tvl = await oracle.getCurrentValue(ethers.id("POOL_TVL_MAIN"));
```

### REST API Access
```bash
# Get overview
curl http://localhost:3001/api/overview

# Get transaction metrics
curl http://localhost:3001/api/metrics/transaction

# Get token prices
curl http://localhost:3001/api/prices/paxusd
```

## 📈 Performance Metrics

- **Throughput**: 10,000+ oracle updates per second
- **Latency**: <100ms average response time
- **Availability**: 99.9% uptime target
- **Consensus**: 3+ reporter validation
- **Storage**: ScyllaDB time-series optimization

## 🛠️ Development

### Running Tests
```bash
npx hardhat test
```

### Deploy to Testnet
```bash
npx hardhat run deployment/deploy_oracle_network.js --network aurora-testnet
```

### Start Data Collection
```bash
node monitoring/oracle_data_collector.js
```

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🔗 Links

- **Live Network**: [Paxeer Explorer](http://0x4e45425e.explorer.aurora-cloud.dev)
- **Documentation**: [Full Docs](./docs/)
- **API Reference**: [API Docs](./docs/api.md)
- **Aurora Virtual Chains**: [Aurora Cloud](https://aurora.dev)

## 💬 Support

- **Discord**: [Join our community](https://discord.gg/aurora)
- **Telegram**: [Paxeer Discussion](https://t.me/paxeer)
- **Issues**: [GitHub Issues](../../issues)

---

Built with ❤️ for the Paxeer DeFi ecosystem
