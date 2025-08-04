# 📊 Transaction Oracle

**Real-time blockchain transaction metrics monitoring for Paxeer Network**

## 🌐 Deployed Contract

- **Address**: `0x81FeEE1C69b246Aa5b38796ecbBC11FC064a4E60`
- **Network**: Paxeer (Chain ID: 1313161822)
- **Explorer**: [View Contract](http://0x4e45425e.explorer.aurora-cloud.dev/address/0x81FeEE1C69b246Aa5b38796ecbBC11FC064a4E60#code)
- **Status**: ✅ Verified and Live

## 📈 Tracked Metrics

The Transaction Oracle monitors critical network performance indicators:

### Core Transaction Metrics
- **TPS (Transactions Per Second)**: Real-time network throughput
- **Average Gas Used**: Gas consumption per transaction
- **Success Rate**: Percentage of successful transactions
- **Pending Transactions**: Current mempool size
- **Block Time**: Average time between blocks
- **Network Congestion**: Mempool analysis

### Data Keys
```solidity
bytes32 NETWORK_TPS = keccak256("NETWORK_TPS");
bytes32 AVG_GAS_USED = keccak256("AVG_GAS_USED");  
bytes32 SUCCESS_RATE = keccak256("SUCCESS_RATE");
bytes32 PENDING_TXS = keccak256("PENDING_TXS");
bytes32 BLOCK_TIME = keccak256("BLOCK_TIME");
bytes32 MEMPOOL_SIZE = keccak256("MEMPOOL_SIZE");
```

## 🔌 Contract Interface

### Key Functions

```solidity
// Get current transaction metrics
function getCurrentValue(bytes32 dataKey) external view returns (uint256);

// Report new transaction data (reporters only)
function reportTransactionData(
    uint256 tps,
    uint256 avgGasUsed, 
    uint256 successRate,
    uint256 pendingTxs,
    uint256 blockTime,
    uint256 mempoolSize
) external;

// Get network performance summary
function getNetworkStatus() external view returns (
    uint256 currentTPS,
    uint256 avgGas,
    uint256 successRate,
    uint256 congestion
);
```

### Events

```solidity
event TransactionDataReported(
    address indexed reporter,
    uint256 tps,
    uint256 avgGasUsed,
    uint256 successRate,
    uint256 timestamp
);

event NetworkCongestionAlert(
    uint256 mempoolSize,
    uint256 avgGasPrice,
    uint256 timestamp
);
```

## 🚀 Integration Examples

### Web3.js Integration
```javascript
const { ethers } = require('ethers');

const TRANSACTION_ORACLE_ADDRESS = '0x81FeEE1C69b246Aa5b38796ecbBC11FC064a4E60';
const TRANSACTION_ORACLE_ABI = [
    "function getCurrentValue(bytes32 dataKey) view returns (uint256)",
    "function getNetworkStatus() view returns (uint256, uint256, uint256, uint256)",
    "event TransactionDataReported(address indexed reporter, uint256 tps, uint256 avgGasUsed, uint256 successRate, uint256 timestamp)"
];

const provider = new ethers.JsonRpcProvider('https://0x4e45425e.rpc.aurora-cloud.dev');
const oracle = new ethers.Contract(TRANSACTION_ORACLE_ADDRESS, TRANSACTION_ORACLE_ABI, provider);

// Get current TPS
async function getCurrentTPS() {
    const tpsKey = ethers.keccak256(ethers.toUtf8Bytes("NETWORK_TPS"));
    const tps = await oracle.getCurrentValue(tpsKey);
    console.log(`Current TPS: ${tps.toString()}`);
    return tps;
}

// Get network status summary
async function getNetworkStatus() {
    const [tps, avgGas, successRate, congestion] = await oracle.getNetworkStatus();
    return {
        tps: tps.toString(),
        averageGas: avgGas.toString(), 
        successRate: `${successRate}%`,
        congestionLevel: congestion.toString()
    };
}

// Listen for new transaction data
oracle.on("TransactionDataReported", (reporter, tps, avgGas, successRate, timestamp) => {
    console.log(`New transaction data from ${reporter}:`, {
        tps: tps.toString(),
        avgGas: avgGas.toString(),
        successRate: `${successRate}%`,
        timestamp: new Date(timestamp * 1000)
    });
});
```

### REST API Integration
```bash
# Get current transaction metrics
curl "http://localhost:3001/api/oracle/transaction/latest"

# Get specific metric
curl "http://localhost:3001/api/metrics/transaction"

# WebSocket real-time updates
wscat -c ws://localhost:3001/ws/transaction-metrics
```

### Python Integration
```python
from web3 import Web3
import json

# Connect to Paxeer network
w3 = Web3(Web3.HTTPProvider('https://0x4e45425e.rpc.aurora-cloud.dev'))

# Contract setup
contract_address = '0x81FeEE1C69b246Aa5b38796ecbBC11FC064a4E60'
contract_abi = [...] # ABI from above

contract = w3.eth.contract(address=contract_address, abi=contract_abi)

# Get current TPS
tps_key = w3.keccak(text="NETWORK_TPS")
current_tps = contract.functions.getCurrentValue(tps_key).call()
print(f"Current TPS: {current_tps}")

# Get network status
status = contract.functions.getNetworkStatus().call()
print(f"Network Status: TPS={status[0]}, AvgGas={status[1]}, Success={status[2]}%")
```

## 📊 Data Format

### Metric Value Formats
- **TPS**: Integer (transactions per second)
- **Gas Used**: Integer (wei units)
- **Success Rate**: Integer (percentage, 0-100)
- **Pending Transactions**: Integer count
- **Block Time**: Integer (seconds)
- **Mempool Size**: Integer (transaction count)

### Historical Data Structure
```json
{
  "timestamp": "2025-08-04T18:15:00Z",
  "metrics": {
    "tps": 150,
    "avgGasUsed": 21000,
    "successRate": 98,
    "pendingTxs": 45,
    "blockTime": 2,
    "mempoolSize": 123
  },
  "reporter": "0xaEC4e11D398527209188F9d56622A7941ec047c3",
  "blockNumber": 12345678
}
```

## 🔧 Deployment Instructions

### Prerequisites
```bash
npm install hardhat @openzeppelin/contracts
```

### Deploy Script
```javascript
const { ethers } = require('hardhat');

async function deployTransactionOracle() {
    const TransactionOracle = await ethers.getContractFactory('TransactionOracle');
    
    // Deploy with API endpoint (can be contract address or URL)
    const oracle = await TransactionOracle.deploy(
        "0xaEC4e11D398527209188F9d56622A7941ec047c3", // API endpoint
        { gasPrice: 0 } // Sponsored gas on Paxeer
    );
    
    await oracle.waitForDeployment();
    console.log("TransactionOracle deployed to:", await oracle.getAddress());
}
```

### Verification
```bash
npx hardhat verify --network paxeer-network \
  0x81FeEE1C69b246Aa5b38796ecbBC11FC064a4E60 \
  "0xaEC4e11D398527209188F9d56622A7941ec047c3"
```

## 🏗️ Architecture

### Contract Hierarchy
```
TransactionOracle
├── BaseOracle (consensus & validation)
├── ReentrancyGuard (security)
└── Ownable (access control)
```

### Consensus Mechanism
- **Multi-Reporter**: Requires 3+ reporters for validation
- **Reputation-Based**: Weighted by reporter track record
- **Outlier Detection**: Filters extreme values
- **Time Windows**: Data must be recent (<5 minutes)

## 🛡️ Security Features

- **Access Control**: Only authorized reporters can submit data
- **Input Validation**: All metrics are bounds-checked
- **Consensus Required**: Multiple reporters must agree
- **Reentrancy Protection**: Prevents attack vectors
- **Reputation System**: Tracks reporter accuracy

## 📋 Use Cases

### DeFi Applications
- **Gas Price Optimization**: Dynamic fee calculation
- **Transaction Timing**: Optimal submission windows
- **Network Health**: Congestion monitoring
- **Performance Analytics**: Historical trend analysis

### Infrastructure Monitoring
- **Node Performance**: RPC endpoint health
- **Network Scaling**: Capacity planning
- **Alert Systems**: Congestion notifications
- **Dashboard Metrics**: Real-time visualizations

## 🔍 Testing

### Unit Tests
```bash
cd transaction-oracle
npx hardhat test tests/TransactionOracle.test.js
```

### Integration Tests
```bash
npm run test:integration
```

### Performance Tests
```bash
npm run test:performance
```

## 📚 Additional Resources

- [Base Oracle Documentation](../base-oracle/README.md)
- [API Reference](../docs/api.md)
- [Deployment Guide](../docs/deployment.md)
- [Monitoring Setup](../docs/monitoring.md)

---

**Part of the Paxeer Oracle Network ecosystem**
