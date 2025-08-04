// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title BaseOracle
 * @notice Base contract for all Paxeer network monitoring oracles
 * @dev Provides common functionality for data reporting and validation
 */
abstract contract BaseOracle {
    
    struct DataPoint {
        uint256 value;
        uint256 timestamp;
        bytes32 dataHash;
        address reporter;
        bool validated;
    }
    
    struct ReporterInfo {
        bool isActive;
        uint256 reputation;
        uint256 totalReports;
        uint256 accurateReports;
        uint256 lastReport;
        uint256 stake;
    }
    
    // Core state
    address public owner;
    address public apiEndpoint;
    string public oracleType;
    uint256 public reportingInterval;
    uint256 public minStake;
    uint256 public maxReporters;
    
    // Data storage
    mapping(bytes32 => DataPoint[]) public dataHistory;
    mapping(address => ReporterInfo) public reporters;
    address[] public activeReporters;
    
    // Current data state
    mapping(bytes32 => uint256) public currentValues;
    mapping(bytes32 => uint256) public lastUpdate;
    
    // Validation and consensus
    uint256 public consensusThreshold = 66; // 66% consensus required
    uint256 public maxDeviation = 500; // 5% max deviation
    
    // Events
    event DataReported(address indexed reporter, bytes32 indexed dataKey, uint256 value, uint256 timestamp);
    event ReporterAdded(address indexed reporter, uint256 stake);
    event ReporterRemoved(address indexed reporter, string reason);
    event ConsensusReached(bytes32 indexed dataKey, uint256 value, uint256 timestamp);
    event DataValidated(bytes32 indexed dataKey, uint256 value, bool isValid);
    event APIEndpointUpdated(address indexed newEndpoint);
    
    // Modifiers
    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }
    
    modifier onlyReporter() {
        require(reporters[msg.sender].isActive, "Not active reporter");
        _;
    }
    
    modifier onlyAPIEndpoint() {
        require(msg.sender == apiEndpoint, "Not authorized API endpoint");
        _;
    }
    
    constructor(
        string memory _oracleType,
        uint256 _reportingInterval,
        uint256 _minStake,
        address _apiEndpoint
    ) {
        owner = msg.sender;
        oracleType = _oracleType;
        reportingInterval = _reportingInterval;
        minStake = _minStake;
        apiEndpoint = _apiEndpoint;
        maxReporters = 10;
    }
    
    // Reporter Management
    function addReporter(address reporter) external payable {
        require(msg.value >= minStake, "Insufficient stake");
        require(!reporters[reporter].isActive, "Reporter already active");
        require(activeReporters.length < maxReporters, "Max reporters reached");
        
        reporters[reporter] = ReporterInfo({
            isActive: true,
            reputation: 100, // Starting reputation
            totalReports: 0,
            accurateReports: 0,
            lastReport: 0,
            stake: msg.value
        });
        
        activeReporters.push(reporter);
        emit ReporterAdded(reporter, msg.value);
    }
    
    function removeReporter(address reporter, string calldata reason) external onlyOwner {
        require(reporters[reporter].isActive, "Reporter not active");
        
        // Return stake
        uint256 stake = reporters[reporter].stake;
        reporters[reporter].isActive = false;
        
        // Remove from active list
        for (uint256 i = 0; i < activeReporters.length; i++) {
            if (activeReporters[i] == reporter) {
                activeReporters[i] = activeReporters[activeReporters.length - 1];
                activeReporters.pop();
                break;
            }
        }
        
        payable(reporter).transfer(stake);
        emit ReporterRemoved(reporter, reason);
    }
    
    // Data Reporting
    function reportData(bytes32 dataKey, uint256 value) external onlyReporter {
        require(
            block.timestamp >= reporters[msg.sender].lastReport + reportingInterval,
            "Too soon to report"
        );
        
        bytes32 dataHash = keccak256(abi.encodePacked(dataKey, value, block.timestamp));
        
        DataPoint memory newDataPoint = DataPoint({
            value: value,
            timestamp: block.timestamp,
            dataHash: dataHash,
            reporter: msg.sender,
            validated: false
        });
        
        dataHistory[dataKey].push(newDataPoint);
        reporters[msg.sender].lastReport = block.timestamp;
        reporters[msg.sender].totalReports++;
        
        emit DataReported(msg.sender, dataKey, value, block.timestamp);
        
        // Check for consensus
        _checkConsensus(dataKey);
        
        // Notify off-chain API
        _notifyAPI(dataKey, value, msg.sender);
    }
    
    // Consensus mechanism
    function _checkConsensus(bytes32 dataKey) internal {
        DataPoint[] storage history = dataHistory[dataKey];
        if (history.length == 0) return;
        
        // Get recent reports (last 5 minutes)
        uint256 recentCount = 0;
        uint256 totalValue = 0;
        uint256 cutoffTime = block.timestamp - 300; // 5 minutes
        
        for (uint i = history.length; i > 0; i--) {
            if (history[i-1].timestamp < cutoffTime) break;
            
            recentCount++;
            totalValue += history[i-1].value;
        }
        
        if (recentCount >= (activeReporters.length * consensusThreshold) / 100) {
            uint256 averageValue = totalValue / recentCount;
            
            // Validate recent reports against consensus
            for (uint i = history.length; i > 0 && recentCount > 0; i--) {
                if (history[i-1].timestamp < cutoffTime) break;
                
                uint256 deviation = _calculateDeviation(history[i-1].value, averageValue);
                bool isValid = deviation <= maxDeviation;
                
                history[i-1].validated = isValid;
                
                if (isValid) {
                    reporters[history[i-1].reporter].accurateReports++;
                    _increaseReputation(history[i-1].reporter);
                } else {
                    _decreaseReputation(history[i-1].reporter);
                }
                
                emit DataValidated(dataKey, history[i-1].value, isValid);
                recentCount--;
            }
            
            // Update current value
            currentValues[dataKey] = averageValue;
            lastUpdate[dataKey] = block.timestamp;
            
            emit ConsensusReached(dataKey, averageValue, block.timestamp);
        }
    }
    
    function _calculateDeviation(uint256 value1, uint256 value2) internal pure returns (uint256) {
        uint256 diff = value1 > value2 ? value1 - value2 : value2 - value1;
        return (diff * 10000) / value2; // Basis points
    }
    
    function _increaseReputation(address reporter) internal {
        if (reporters[reporter].reputation < 1000) {
            reporters[reporter].reputation += 1;
        }
    }
    
    function _decreaseReputation(address reporter) internal {
        if (reporters[reporter].reputation > 10) {
            reporters[reporter].reputation -= 5;
        }
    }
    
    // Off-chain API integration
    function _notifyAPI(bytes32 dataKey, uint256 value, address reporter) internal {
        // This would trigger an event that the off-chain API monitors
        // The API endpoint can then process this data
    }
    
    function validateFromAPI(bytes32 dataKey, uint256 index, bool isValid) external onlyAPIEndpoint {
        require(index < dataHistory[dataKey].length, "Invalid index");
        
        DataPoint storage dataPoint = dataHistory[dataKey][index];
        dataPoint.validated = isValid;
        
        if (isValid) {
            reporters[dataPoint.reporter].accurateReports++;
            _increaseReputation(dataPoint.reporter);
        } else {
            _decreaseReputation(dataPoint.reporter);
        }
        
        emit DataValidated(dataKey, dataPoint.value, isValid);
    }
    
    // Abstract functions for specialized oracles
    function getSpecializedData() external view virtual returns (bytes32[] memory keys, uint256[] memory values);
    function getDataDescription(bytes32 dataKey) external view virtual returns (string memory);
    
    // View functions
    function getCurrentValue(bytes32 dataKey) external view returns (uint256) {
        return currentValues[dataKey];
    }
    
    function getDataHistory(bytes32 dataKey, uint256 limit) external view returns (DataPoint[] memory) {
        DataPoint[] storage history = dataHistory[dataKey];
        uint256 length = history.length > limit ? limit : history.length;
        
        DataPoint[] memory result = new DataPoint[](length);
        for (uint256 i = 0; i < length; i++) {
            result[i] = history[history.length - 1 - i];
        }
        
        return result;
    }
    
    function getReporterInfo(address reporter) external view returns (ReporterInfo memory) {
        return reporters[reporter];
    }
    
    function getActiveReporters() external view returns (address[] memory) {
        return activeReporters;
    }
    
    // Admin functions
    function updateAPIEndpoint(address newEndpoint) external onlyOwner {
        apiEndpoint = newEndpoint;
        emit APIEndpointUpdated(newEndpoint);
    }
    
    function updateConsensusThreshold(uint256 newThreshold) external onlyOwner {
        require(newThreshold >= 51 && newThreshold <= 100, "Invalid threshold");
        consensusThreshold = newThreshold;
    }
    
    function updateMaxDeviation(uint256 newDeviation) external onlyOwner {
        require(newDeviation <= 2000, "Deviation too high"); // Max 20%
        maxDeviation = newDeviation;
    }
    
    function updateReportingInterval(uint256 newInterval) external onlyOwner {
        require(newInterval >= 60, "Interval too short"); // Min 1 minute
        reportingInterval = newInterval;
    }
    
    function emergencyPause() external onlyOwner {
        // Emergency pause functionality
    }
    
    // Allow contract to receive ETH for staking
    receive() external payable {}
}
