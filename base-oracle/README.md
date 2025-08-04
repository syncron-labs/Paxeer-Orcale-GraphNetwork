# ⚡ Base Oracle

**Core oracle infrastructure providing consensus, validation, and reporter management**

## 📖 Overview

The Base Oracle is the foundational contract that all specialized oracles inherit from. It provides essential functionality for:

- **Reporter Management**: Adding, removing, and tracking oracle reporters
- **Consensus Mechanism**: Multi-reporter validation and data aggregation
- **Reputation System**: Performance-based reporter scoring
- **Data Validation**: Input sanitization and bounds checking
- **Access Control**: Role-based permissions and security

## 🏗️ Architecture

### Contract Hierarchy
```
BaseOracle (Abstract)
├── ReentrancyGuard     // Prevents reentrancy attacks
├── Ownable            // Access control
└── Specialized Oracles:
    ├── TransactionOracle
    ├── PriceOracle
    └── LiquidityOracle
```

### Core Components
- **Reporter Registry**: Manages authorized data reporters
- **Consensus Engine**: Validates and aggregates reported data
- **Reputation Tracker**: Scores reporter accuracy over time
- **Data Storage**: Time-series data with validation metadata

## 🔌 Contract Interface

### Reporter Management
```solidity
// Add new reporter
function addReporter(address reporterAddress, uint256 stakeAmount) external onlyOwner;

// Remove reporter
function removeReporter(address reporterAddress) external onlyOwner;

// Get reporter info
function getReporter(address reporterAddress) external view returns (
    bool isActive,
    uint256 reputation,
    uint256 totalReports,
    uint256 accurateReports,
    uint256 stakeAmount
);

// Get all reporters
function getReporters() external view returns (address[] memory);
function getReportersCount() external view returns (uint256);
```

### Data Reporting & Retrieval
```solidity
// Report data (reporters only)
function reportData(
    bytes32 dataKey,
    uint256 value,
    uint256 timestamp
) external onlyReporter nonReentrant;

// Get current validated value
function getCurrentValue(bytes32 dataKey) external view returns (uint256);

// Get historical data
function getHistoricalData(
    bytes32 dataKey,
    uint256 fromTime,
    uint256 toTime
) external view returns (uint256[] memory values, uint256[] memory timestamps);

// Get data with metadata
function getDataWithMetadata(bytes32 dataKey) external view returns (
    uint256 value,
    uint256 timestamp,
    uint256 reporterCount,
    uint256 confidence
);
```

### Consensus & Validation
```solidity
// Validate reported data
function validateData(
    bytes32 dataKey,
    uint256 value,
    address reporter
) internal returns (bool isValid);

// Calculate consensus value
function calculateConsensus(
    bytes32 dataKey,
    uint256[] memory values,
    address[] memory reporters
) internal returns (uint256 consensusValue);

// Update reporter reputation
function updateReporterReputation(
    address reporter,
    bool wasAccurate
) internal;
```

## 🚀 Implementation Examples

### Custom Oracle Development
```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./BaseOracle.sol";

contract CustomOracle is BaseOracle {
    // Custom data keys
    bytes32 public constant CUSTOM_METRIC = keccak256("CUSTOM_METRIC");
    
    constructor(string memory _apiEndpoint) BaseOracle(_apiEndpoint) {}
    
    // Custom reporting function
    function reportCustomData(
        uint256 metricValue,
        string memory additionalData
    ) external onlyReporter {
        // Validate input
        require(metricValue > 0, "Invalid metric value");
        require(bytes(additionalData).length > 0, "Additional data required");
        
        // Report to base oracle
        _reportToBase(CUSTOM_METRIC, metricValue);
        
        // Emit custom event
        emit CustomDataReported(msg.sender, metricValue, additionalData, block.timestamp);
    }
    
    // Custom data retrieval
    function getCustomMetric() external view returns (uint256) {
        return getCurrentValue(CUSTOM_METRIC);
    }
    
    event CustomDataReported(
        address indexed reporter,
        uint256 metricValue,
        string additionalData,
        uint256 timestamp
    );
}
```

### JavaScript Integration
```javascript
const { ethers } = require('ethers');

class BaseOracleInterface {
    constructor(contractAddress, abi, provider) {
        this.contract = new ethers.Contract(contractAddress, abi, provider);
        this.provider = provider;
    }
    
    // Reporter management
    async addReporter(reporterAddress, stakeAmount, signer) {
        const tx = await this.contract.connect(signer).addReporter(
            reporterAddress,
            ethers.parseEther(stakeAmount.toString())
        );
        return await tx.wait();
    }
    
    async getReporter(reporterAddress) {
        const result = await this.contract.getReporter(reporterAddress);
        return {
            isActive: result[0],
            reputation: result[1].toString(),
            totalReports: result[2].toString(),
            accurateReports: result[3].toString(),
            stakeAmount: ethers.formatEther(result[4])
        };
    }
    
    async getAllReporters() {
        const addresses = await this.contract.getReporters();
        const reporters = [];
        
        for (const address of addresses) {
            const info = await this.getReporter(address);
            reporters.push({ address, ...info });
        }
        
        return reporters;
    }
    
    // Data operations
    async getCurrentValue(dataKey) {
        if (typeof dataKey === 'string') {
            dataKey = ethers.keccak256(ethers.toUtf8Bytes(dataKey));
        }
        const value = await this.contract.getCurrentValue(dataKey);
        return value.toString();
    }
    
    async getDataWithMetadata(dataKey) {
        if (typeof dataKey === 'string') {
            dataKey = ethers.keccak256(ethers.toUtf8Bytes(dataKey));
        }
        
        const result = await this.contract.getDataWithMetadata(dataKey);
        return {
            value: result[0].toString(),
            timestamp: new Date(result[1].toNumber() * 1000),
            reporterCount: result[2].toString(),
            confidence: result[3].toString()
        };
    }
    
    // Event monitoring
    startEventMonitoring() {
        this.contract.on("DataReported", (reporter, dataKey, value, timestamp, event) => {
            console.log("New data reported:", {
                reporter,
                dataKey,
                value: value.toString(),
                timestamp: new Date(timestamp.toNumber() * 1000),
                blockNumber: event.blockNumber
            });
        });
        
        this.contract.on("ReporterAdded", (reporter, stakeAmount, event) => {
            console.log("New reporter added:", {
                reporter,
                stakeAmount: ethers.formatEther(stakeAmount),
                blockNumber: event.blockNumber
            });
        });
    }
}

// Usage example
const baseOracle = new BaseOracleInterface(
    "0x...", // Contract address
    BASE_ORACLE_ABI,
    provider
);

// Monitor events
baseOracle.startEventMonitoring();

// Add a reporter
await baseOracle.addReporter("0x...", 1.0, signer); // 1 ETH stake

// Get current data
const tpsValue = await baseOracle.getCurrentValue("NETWORK_TPS");
console.log(`Current TPS: ${tpsValue}`);
```

## 🛡️ Security Features

### Access Control
```solidity
modifier onlyReporter() {
    require(reporters[msg.sender].isActive, "Not an active reporter");
    _;
}

modifier onlyOwner() {
    require(msg.sender == owner, "Not the owner");
    _;
}

modifier validDataKey(bytes32 dataKey) {
    require(dataKey != bytes32(0), "Invalid data key");
    _;
}
```

### Input Validation
```solidity
function validateData(
    bytes32 dataKey,
    uint256 value,
    address reporter
) internal returns (bool isValid) {
    // Check data freshness
    uint256 lastReport = reporters[reporter].lastReportTime;
    if (block.timestamp - lastReport < MIN_REPORT_INTERVAL) {
        return false;
    }
    
    // Check value bounds
    if (value == 0 || value > MAX_VALUE) {
        return false;
    }
    
    // Check for outliers
    uint256 currentValue = currentValues[dataKey];
    if (currentValue > 0) {
        uint256 deviation = value > currentValue ? 
            (value - currentValue) * 100 / currentValue :
            (currentValue - value) * 100 / currentValue;
            
        if (deviation > MAX_DEVIATION_PERCENT) {
            return false;
        }
    }
    
    return true;
}
```

### Consensus Algorithm
```solidity
function calculateConsensus(
    bytes32 dataKey,
    uint256[] memory values,
    address[] memory reporters
) internal returns (uint256 consensusValue) {
    require(values.length >= MIN_REPORTERS, "Insufficient reporters");
    
    // Sort values for median calculation
    uint256[] memory sortedValues = _quickSort(values);
    
    // Calculate reputation-weighted median
    uint256 totalWeight = 0;
    uint256 weightedSum = 0;
    
    for (uint256 i = 0; i < reporters.length; i++) {
        uint256 weight = reporters[reporters[i]].reputation;
        totalWeight += weight;
        weightedSum += values[i] * weight;
    }
    
    // Use weighted average with median bounds checking
    consensusValue = weightedSum / totalWeight;
    
    // Ensure consensus is within median bounds
    uint256 median = sortedValues[sortedValues.length / 2];
    uint256 lowerBound = median * 95 / 100; // 5% tolerance
    uint256 upperBound = median * 105 / 100;
    
    if (consensusValue < lowerBound) consensusValue = lowerBound;
    if (consensusValue > upperBound) consensusValue = upperBound;
    
    return consensusValue;
}
```

## 📊 Reputation System

### Reputation Calculation
```solidity
struct Reporter {
    bool isActive;
    uint256 reputation;        // 0-1000 scale
    uint256 totalReports;
    uint256 accurateReports;
    uint256 stakeAmount;
    uint256 lastReportTime;
    uint256 joinedTime;
}

function updateReporterReputation(address reporter, bool wasAccurate) internal {
    Reporter storage rep = reporters[reporter];
    
    rep.totalReports++;
    if (wasAccurate) {
        rep.accurateReports++;
    }
    
    // Calculate accuracy percentage
    uint256 accuracy = (rep.accurateReports * 100) / rep.totalReports;
    
    // Update reputation with decay factor for recent performance
    uint256 decayFactor = block.timestamp - rep.lastReportTime > 1 days ? 95 : 100;
    rep.reputation = (accuracy * decayFactor) / 100;
    
    // Minimum reputation threshold
    if (rep.reputation < MIN_REPUTATION && rep.totalReports > 10) {
        rep.isActive = false;
        emit ReporterDeactivated(reporter, rep.reputation);
    }
    
    rep.lastReportTime = block.timestamp;
}
```

### Performance Metrics
```solidity
function getReporterPerformance(address reporter) external view returns (
    uint256 accuracy,
    uint256 consistency,
    uint256 responsiveness,
    uint256 overallScore
) {
    Reporter memory rep = reporters[reporter];
    
    accuracy = rep.totalReports > 0 ? (rep.accurateReports * 100) / rep.totalReports : 0;
    
    // Consistency: based on deviation from consensus
    consistency = rep.reputation; // Simplified
    
    // Responsiveness: based on reporting frequency
    uint256 avgInterval = (block.timestamp - rep.joinedTime) / max(rep.totalReports, 1);
    responsiveness = avgInterval < 3600 ? 100 : (3600 * 100) / avgInterval; // Prefer < 1 hour
    
    overallScore = (accuracy + consistency + responsiveness) / 3;
}
```

## 🔧 Configuration

### Deployment Parameters
```javascript
const deploymentConfig = {
    // Consensus settings
    MIN_REPORTERS: 3,
    MAX_DEVIATION_PERCENT: 20,
    CONSENSUS_THRESHOLD: 66, // 66% agreement required
    
    // Reputation settings
    MIN_REPUTATION: 50,
    INITIAL_REPUTATION: 100,
    REPUTATION_DECAY: 1, // 1% per day without reports
    
    // Staking requirements
    MIN_STAKE_AMOUNT: ethers.parseEther("1.0"),
    SLASH_PERCENTAGE: 10, // 10% stake slashed for bad data
    
    // Timing settings
    MIN_REPORT_INTERVAL: 60, // 1 minute between reports
    MAX_DATA_AGE: 300, // 5 minutes max data age
    VALIDATION_WINDOW: 3600 // 1 hour validation window
};
```

### Environment Setup
```bash
# Deploy base oracle (usually not deployed directly)
npx hardhat run scripts/deploy-base-oracle.js --network paxeer-network

# Configure reporters
npx hardhat run scripts/setup-reporters.js --network paxeer-network

# Test consensus mechanism
npx hardhat test test/BaseOracle.test.js
```

## 📋 Events

### Core Events
```solidity
event DataReported(
    address indexed reporter,
    bytes32 indexed dataKey,
    uint256 value,
    uint256 timestamp
);

event ConsensusReached(
    bytes32 indexed dataKey,
    uint256 consensusValue,
    uint256 reporterCount,
    uint256 confidence
);

event ReporterAdded(
    address indexed reporter,
    uint256 stakeAmount
);

event ReporterRemoved(
    address indexed reporter,
    string reason
);

event ReputationUpdated(
    address indexed reporter,
    uint256 oldReputation,
    uint256 newReputation
);
```

## 🔍 Testing

### Unit Tests
```bash
cd base-oracle
npx hardhat test tests/BaseOracle.test.js
npx hardhat test tests/Consensus.test.js
npx hardhat test tests/Reputation.test.js
```

### Integration Tests
```bash
npx hardhat test tests/integration/
```

## 📚 Additional Resources

- [Specialized Oracle Contracts](../README.md)
- [Consensus Algorithm Details](../docs/consensus.md)
- [Reporter Onboarding Guide](../docs/reporter-guide.md)
- [Security Best Practices](../docs/security.md)

---

**Foundation of the Paxeer Oracle Network**
