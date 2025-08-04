// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title TokenStakeOracle
 * @notice Enhanced base oracle that accepts ERC20 token stakes (bETH, PAXUSD, etc.)
 * @dev Supports multiple stake tokens and flexible staking mechanisms
 */
abstract contract TokenStakeOracle is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;
    
    struct DataPoint {
        uint256 value;
        uint256 timestamp;
        bytes32 dataHash;
        address reporter;
        bool validated;
    }
    
    struct ReporterInfo {
        bool isActive;
        uint256 reputation; // 0-1000
        uint256 totalReports;
        uint256 accurateReports;
        uint256 lastReport;
        mapping(address => uint256) tokenStakes; // token => amount
        uint256 totalStakeValue; // USD value of all stakes
    }
    
    struct AcceptedToken {
        bool isAccepted;
        uint256 minStake;
        uint256 usdRate; // Rate to USD (scaled by 1e8)
        uint8 decimals;
        string symbol;
    }
    
    // Oracle configuration
    string public oracleType;
    uint256 public reportingInterval;
    uint256 public minStakeUSD; // Minimum stake in USD (scaled by 1e8)
    address public apiEndpoint;
    uint256 public maxReporters;
    uint256 public consensusThreshold;
    uint256 public maxDeviation; // Basis points (10000 = 100%)
    
    // Data storage
    mapping(bytes32 => DataPoint[]) public dataHistory;
    mapping(bytes32 => uint256) public currentValues;
    mapping(address => ReporterInfo) public reporters;
    address[] public activeReporters;
    
    // Token management
    mapping(address => AcceptedToken) public acceptedTokens;
    address[] public acceptedTokenList;
    
    // Events
    event DataReported(address indexed reporter, bytes32 indexed dataKey, uint256 value, uint256 timestamp);
    event ConsensusReached(bytes32 indexed dataKey, uint256 value, uint256 timestamp);
    event ReporterAdded(address indexed reporter, address indexed token, uint256 amount);
    event ReporterRemoved(address indexed reporter, string reason);
    event TokenAdded(address indexed token, uint256 minStake, uint256 usdRate);
    event TokenUpdated(address indexed token, uint256 newRate);
    event StakeAdded(address indexed reporter, address indexed token, uint256 amount);
    event StakeWithdrawn(address indexed reporter, address indexed token, uint256 amount);
    
    // Modifiers
    modifier onlyReporter() {
        require(reporters[msg.sender].isActive, "Not an active reporter");
        _;
    }
    
    constructor(
        string memory _oracleType,
        uint256 _reportingInterval,
        uint256 _minStakeUSD,
        address _apiEndpoint
    ) Ownable(msg.sender) {
        oracleType = _oracleType;
        reportingInterval = _reportingInterval;
        minStakeUSD = _minStakeUSD;
        apiEndpoint = _apiEndpoint;
        maxReporters = 10;
        consensusThreshold = 3;
        maxDeviation = 500; // 5%
    }
    
    // Token management functions
    function addAcceptedToken(
        address token,
        uint256 minStake,
        uint256 usdRate,
        uint8 decimals,
        string calldata symbol
    ) external onlyOwner {
        require(token != address(0), "Invalid token address");
        require(!acceptedTokens[token].isAccepted, "Token already accepted");
        
        acceptedTokens[token] = AcceptedToken({
            isAccepted: true,
            minStake: minStake,
            usdRate: usdRate,
            decimals: decimals,
            symbol: symbol
        });
        
        acceptedTokenList.push(token);
        emit TokenAdded(token, minStake, usdRate);
    }
    
    function updateTokenRate(address token, uint256 newRate) external onlyOwner {
        require(acceptedTokens[token].isAccepted, "Token not accepted");
        acceptedTokens[token].usdRate = newRate;
        emit TokenUpdated(token, newRate);
    }
    
    function removeAcceptedToken(address token) external onlyOwner {
        require(acceptedTokens[token].isAccepted, "Token not accepted");
        acceptedTokens[token].isAccepted = false;
        
        // Remove from list
        for (uint256 i = 0; i < acceptedTokenList.length; i++) {
            if (acceptedTokenList[i] == token) {
                acceptedTokenList[i] = acceptedTokenList[acceptedTokenList.length - 1];
                acceptedTokenList.pop();
                break;
            }
        }
    }
    
    // Reporter management with token stakes
    function addReporterWithToken(
        address reporter,
        address token,
        uint256 amount
    ) external nonReentrant {
        require(reporter != address(0), "Invalid reporter address");
        require(acceptedTokens[token].isAccepted, "Token not accepted");
        require(amount >= acceptedTokens[token].minStake, "Insufficient stake amount");
        require(!reporters[reporter].isActive, "Reporter already active");
        require(activeReporters.length < maxReporters, "Max reporters reached");
        
        // Calculate USD value of stake
        AcceptedToken memory tokenInfo = acceptedTokens[token];
        uint256 stakeValueUSD = (amount * tokenInfo.usdRate) / (10 ** tokenInfo.decimals);
        require(stakeValueUSD >= minStakeUSD, "Stake value below minimum USD requirement");
        
        // Transfer tokens
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        
        // Initialize reporter
        ReporterInfo storage newReporter = reporters[reporter];
        newReporter.isActive = true;
        newReporter.reputation = 100; // Starting reputation
        newReporter.totalReports = 0;
        newReporter.accurateReports = 0;
        newReporter.lastReport = 0;
        newReporter.tokenStakes[token] = amount;
        newReporter.totalStakeValue = stakeValueUSD;
        
        activeReporters.push(reporter);
        emit ReporterAdded(reporter, token, amount);
    }
    
    function addStake(address token, uint256 amount) external nonReentrant {
        require(reporters[msg.sender].isActive, "Not an active reporter");
        require(acceptedTokens[token].isAccepted, "Token not accepted");
        require(amount > 0, "Amount must be positive");
        
        // Transfer tokens
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        
        // Update stake
        reporters[msg.sender].tokenStakes[token] += amount;
        
        // Update total stake value
        AcceptedToken memory tokenInfo = acceptedTokens[token];
        uint256 additionalValueUSD = (amount * tokenInfo.usdRate) / (10 ** tokenInfo.decimals);
        reporters[msg.sender].totalStakeValue += additionalValueUSD;
        
        emit StakeAdded(msg.sender, token, amount);
    }
    
    function withdrawStake(address token, uint256 amount) external nonReentrant {
        require(reporters[msg.sender].isActive, "Not an active reporter");
        require(reporters[msg.sender].tokenStakes[token] >= amount, "Insufficient stake");
        
        // Calculate remaining stake value
        AcceptedToken memory tokenInfo = acceptedTokens[token];
        uint256 withdrawValueUSD = (amount * tokenInfo.usdRate) / (10 ** tokenInfo.decimals);
        uint256 remainingStakeValue = reporters[msg.sender].totalStakeValue - withdrawValueUSD;
        
        require(remainingStakeValue >= minStakeUSD, "Would fall below minimum stake");
        
        // Update stake
        reporters[msg.sender].tokenStakes[token] -= amount;
        reporters[msg.sender].totalStakeValue = remainingStakeValue;
        
        // Transfer tokens back
        IERC20(token).safeTransfer(msg.sender, amount);
        
        emit StakeWithdrawn(msg.sender, token, amount);
    }
    
    function removeReporter(address reporter, string calldata reason) external onlyOwner {
        require(reporters[reporter].isActive, "Reporter not active");
        
        // Return all stakes
        for (uint256 i = 0; i < acceptedTokenList.length; i++) {
            address token = acceptedTokenList[i];
            uint256 stake = reporters[reporter].tokenStakes[token];
            if (stake > 0) {
                IERC20(token).safeTransfer(reporter, stake);
                reporters[reporter].tokenStakes[token] = 0;
            }
        }
        
        reporters[reporter].isActive = false;
        reporters[reporter].totalStakeValue = 0;
        
        // Remove from active list
        for (uint256 i = 0; i < activeReporters.length; i++) {
            if (activeReporters[i] == reporter) {
                activeReporters[i] = activeReporters[activeReporters.length - 1];
                activeReporters.pop();
                break;
            }
        }
        
        emit ReporterRemoved(reporter, reason);
    }
    
    // Data reporting (same as base oracle)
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
    }
    
    // Consensus mechanism (adapted from base oracle)
    function _checkConsensus(bytes32 dataKey) internal {
        DataPoint[] storage history = dataHistory[dataKey];
        if (history.length < consensusThreshold) return;
        
        // Get recent reports (last hour)
        uint256 cutoff = block.timestamp - 3600; // 1 hour
        uint256[] memory recentValues = new uint256[](activeReporters.length);
        uint256 recentCount = 0;
        
        // Collect recent values
        for (uint256 i = history.length; i > 0; i--) {
            if (history[i-1].timestamp >= cutoff && !history[i-1].validated) {
                recentValues[recentCount] = history[i-1].value;
                recentCount++;
                if (recentCount >= consensusThreshold) break;
            }
        }
        
        if (recentCount >= consensusThreshold) {
            // Calculate average
            uint256 sum = 0;
            for (uint256 i = 0; i < recentCount; i++) {
                sum += recentValues[i];
            }
            uint256 averageValue = sum / recentCount;
            
            // Validate reports within threshold
            bool consensusReached = true;
            for (uint256 i = 0; i < recentCount; i++) {
                uint256 deviation = _calculateDeviation(recentValues[i], averageValue);
                if (deviation > maxDeviation) {
                    consensusReached = false;
                    break;
                }
            }
            
            if (consensusReached) {
                currentValues[dataKey] = averageValue;
                
                // Mark recent reports as validated and update reputation
                for (uint256 i = history.length; i > 0; i--) {
                    if (history[i-1].timestamp >= cutoff && !history[i-1].validated) {
                        history[i-1].validated = true;
                        _increaseReputation(history[i-1].reporter);
                    }
                }
                
                emit ConsensusReached(dataKey, averageValue, block.timestamp);
            }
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
        reporters[reporter].accurateReports++;
    }
    
    function _decreaseReputation(address reporter) internal {
        if (reporters[reporter].reputation > 10) {
            reporters[reporter].reputation -= 5;
        }
    }
    
    // View functions
    function getCurrentValue(bytes32 dataKey) external view returns (uint256) {
        return currentValues[dataKey];
    }
    
    function getDataHistory(bytes32 dataKey, uint256 limit) external view returns (DataPoint[] memory) {
        DataPoint[] storage history = dataHistory[dataKey];
        uint256 length = history.length > limit ? limit : history.length;
        
        DataPoint[] memory result = new DataPoint[](length);
        for (uint256 i = 0; i < length; i++) {
            result[i] = history[history.length - length + i];
        }
        
        return result;
    }
    
    function getReporterStake(address reporter, address token) external view returns (uint256) {
        return reporters[reporter].tokenStakes[token];
    }
    
    function getReporterTotalStakeValue(address reporter) external view returns (uint256) {
        return reporters[reporter].totalStakeValue;
    }
    
    function getAcceptedTokens() external view returns (address[] memory) {
        return acceptedTokenList;
    }
    
    function getActiveReporters() external view returns (address[] memory) {
        return activeReporters;
    }
    
    // Abstract functions for specialized oracles
    function getSpecializedData() external view virtual returns (bytes32[] memory keys, uint256[] memory values);
    function getDataDescription(bytes32 dataKey) external pure virtual returns (string memory);
}
