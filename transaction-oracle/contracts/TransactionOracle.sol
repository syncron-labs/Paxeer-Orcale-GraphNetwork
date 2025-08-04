// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./BaseOracle.sol";

/**
 * @title TransactionOracle
 * @notice Monitors transaction metrics on Paxeer network
 * @dev Tracks TPS, gas usage, transaction success rates, etc.
 */
contract TransactionOracle is BaseOracle {
    
    // Transaction metrics data keys
    bytes32 public constant TPS = keccak256("TRANSACTIONS_PER_SECOND");
    bytes32 public constant AVG_GAS_USED = keccak256("AVERAGE_GAS_USED");
    bytes32 public constant SUCCESS_RATE = keccak256("SUCCESS_RATE");
    bytes32 public constant PENDING_TXS = keccak256("PENDING_TRANSACTIONS");
    bytes32 public constant BLOCK_TIME = keccak256("AVERAGE_BLOCK_TIME");
    bytes32 public constant MEMPOOL_SIZE = keccak256("MEMPOOL_SIZE");
    
    // Block tracking
    uint256 public lastBlockNumber;
    uint256 public lastBlockTimestamp;
    mapping(uint256 => uint256) public blockTransactionCounts;
    
    // Rolling averages
    uint256[10] private tpsHistory;
    uint256[10] private gasHistory;
    uint256[10] private successRateHistory;
    uint8 private historyIndex;
    
    constructor(
        address _apiEndpoint
    ) BaseOracle(
        "TransactionOracle",
        60, // Report every minute
        0.1 ether, // 0.1 ETH minimum stake
        _apiEndpoint
    ) {
        lastBlockNumber = block.number;
        lastBlockTimestamp = block.timestamp;
    }
    
    // Specialized reporting functions
    function reportTransactionMetrics(
        uint256 tps,
        uint256 avgGasUsed,
        uint256 successRate, // In basis points (10000 = 100%)
        uint256 pendingTxs,
        uint256 avgBlockTime,
        uint256 mempoolSize
    ) external onlyReporter {
        require(successRate <= 10000, "Invalid success rate");
        
        // Update rolling averages
        tpsHistory[historyIndex] = tps;
        gasHistory[historyIndex] = avgGasUsed;
        successRateHistory[historyIndex] = successRate;
        historyIndex = (historyIndex + 1) % 10;
        
        // Report individual metrics
        _reportToBase(TPS, tps);
        _reportToBase(AVG_GAS_USED, avgGasUsed);
        _reportToBase(SUCCESS_RATE, successRate);
        _reportToBase(PENDING_TXS, pendingTxs);
        _reportToBase(BLOCK_TIME, avgBlockTime);
        _reportToBase(MEMPOOL_SIZE, mempoolSize);
        
        // Update block tracking
        if (block.number > lastBlockNumber) {
            blockTransactionCounts[block.number] = block.number - lastBlockNumber;
            lastBlockNumber = block.number;
            lastBlockTimestamp = block.timestamp;
        }
    }
    
    // Internal function to report data to base oracle
    function _reportToBase(bytes32 dataKey, uint256 value) internal {
        bytes32 dataHash = keccak256(abi.encodePacked(dataKey, value, block.timestamp));
        
        DataPoint memory newDataPoint = DataPoint({
            value: value,
            timestamp: block.timestamp,
            dataHash: dataHash,
            reporter: msg.sender,
            validated: false
        });
        
        dataHistory[dataKey].push(newDataPoint);
        emit DataReported(msg.sender, dataKey, value, block.timestamp);
    }
    
    function reportNetworkCongestion(uint256 congestionLevel) external onlyReporter {
        require(congestionLevel <= 100, "Invalid congestion level");
        bytes32 CONGESTION = keccak256("NETWORK_CONGESTION");
        _reportToBase(CONGESTION, congestionLevel);
    }
    
    function reportSponsoredGasMetrics(
        uint256 sponsoredTxs,
        uint256 totalTxs,
        uint256 avgSponsoredGas
    ) external onlyReporter {
        bytes32 SPONSORED_RATIO = keccak256("SPONSORED_TX_RATIO");
        bytes32 SPONSORED_GAS = keccak256("AVG_SPONSORED_GAS");
        
        uint256 sponsoredRatio = totalTxs > 0 ? (sponsoredTxs * 10000) / totalTxs : 0;
        
        _reportToBase(SPONSORED_RATIO, sponsoredRatio);
        _reportToBase(SPONSORED_GAS, avgSponsoredGas);
    }
    
    // Analytics functions
    function getRollingAverage(bytes32 dataKey) external view returns (uint256) {
        uint256[] storage history;
        
        if (dataKey == TPS) {
            return _calculateAverage(tpsHistory);
        } else if (dataKey == AVG_GAS_USED) {
            return _calculateAverage(gasHistory);
        } else if (dataKey == SUCCESS_RATE) {
            return _calculateAverage(successRateHistory);
        }
        
        return currentValues[dataKey];
    }
    
    function _calculateAverage(uint256[10] storage history) internal view returns (uint256) {
        uint256 sum = 0;
        uint256 count = 0;
        
        for (uint256 i = 0; i < 10; i++) {
            if (history[i] > 0) {
                sum += history[i];
                count++;
            }
        }
        
        return count > 0 ? sum / count : 0;
    }
    
    function getNetworkHealth() external view returns (
        uint256 healthScore,
        string memory status
    ) {
        uint256 tps = currentValues[TPS];
        uint256 successRate = currentValues[SUCCESS_RATE];
        uint256 congestion = currentValues[keccak256("NETWORK_CONGESTION")];
        
        // Calculate health score (0-100)
        healthScore = 0;
        
        // TPS component (0-30 points)
        if (tps >= 1000) healthScore += 30;
        else if (tps >= 500) healthScore += 20;
        else if (tps >= 100) healthScore += 10;
        
        // Success rate component (0-40 points)
        healthScore += (successRate * 40) / 10000;
        
        // Congestion component (0-30 points)
        if (congestion <= 20) healthScore += 30;
        else if (congestion <= 50) healthScore += 20;
        else if (congestion <= 80) healthScore += 10;
        
        // Determine status
        if (healthScore >= 80) status = "Excellent";
        else if (healthScore >= 60) status = "Good";
        else if (healthScore >= 40) status = "Fair";
        else status = "Poor";
    }
    
    // Override specialized data function
    function getSpecializedData() external view override returns (bytes32[] memory keys, uint256[] memory values) {
        keys = new bytes32[](6);
        values = new uint256[](6);
        
        keys[0] = TPS;
        keys[1] = AVG_GAS_USED;
        keys[2] = SUCCESS_RATE;
        keys[3] = PENDING_TXS;
        keys[4] = BLOCK_TIME;
        keys[5] = MEMPOOL_SIZE;
        
        values[0] = currentValues[TPS];
        values[1] = currentValues[AVG_GAS_USED];
        values[2] = currentValues[SUCCESS_RATE];
        values[3] = currentValues[PENDING_TXS];
        values[4] = currentValues[BLOCK_TIME];
        values[5] = currentValues[MEMPOOL_SIZE];
    }
    
    function getDataDescription(bytes32 dataKey) external pure override returns (string memory) {
        if (dataKey == TPS) return "Transactions per second";
        if (dataKey == AVG_GAS_USED) return "Average gas used per transaction";
        if (dataKey == SUCCESS_RATE) return "Transaction success rate (basis points)";
        if (dataKey == PENDING_TXS) return "Number of pending transactions";
        if (dataKey == BLOCK_TIME) return "Average block time in seconds";
        if (dataKey == MEMPOOL_SIZE) return "Current mempool size";
        
        return "Unknown metric";
    }
    
    // Real-time monitoring triggers
    function alertHighCongestion() external view returns (bool shouldAlert, uint256 congestionLevel) {
        congestionLevel = currentValues[keccak256("NETWORK_CONGESTION")];
        shouldAlert = congestionLevel > 80; // Alert if congestion > 80%
    }
    
    function alertLowSuccessRate() external view returns (bool shouldAlert, uint256 successRate) {
        successRate = currentValues[SUCCESS_RATE];
        shouldAlert = successRate < 9000; // Alert if success rate < 90%
    }
    
    function alertSlowBlocks() external view returns (bool shouldAlert, uint256 blockTime) {
        blockTime = currentValues[BLOCK_TIME];
        shouldAlert = blockTime > 15; // Alert if blocks > 15 seconds
    }
}
