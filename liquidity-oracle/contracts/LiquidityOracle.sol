// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./BaseOracle.sol";

/**
 * @title LiquidityOracle
 * @notice Monitors liquidity pools and DeFi protocols on Paxeer
 * @dev Tracks pool sizes, APRs, utilization rates, and DeFi metrics
 */
contract LiquidityOracle is BaseOracle {
    
    struct PoolMetrics {
        address poolAddress;
        address token0;
        address token1;
        uint256 tvl;                // Total Value Locked
        uint256 volume24h;          // 24h trading volume
        uint256 fees24h;            // 24h fees collected
        uint256 apr;                // Annual Percentage Rate (basis points)
        uint256 utilization;        // Pool utilization rate (basis points)
        uint256 impermanentLoss;    // Current IL (basis points)
        uint256 lastUpdate;
        bool isActive;
    }
    
    struct ProtocolMetrics {
        string protocolName;
        uint256 totalTVL;
        uint256 totalVolume24h;
        uint256 totalFees24h;
        uint256 averageAPR;
        uint256 activeUsers24h;
        uint256 totalTransactions24h;
        bool isActive;
    }
    
    // Pool tracking
    mapping(address => PoolMetrics) public poolMetrics;
    address[] public activePools;
    
    // Protocol aggregation
    mapping(bytes32 => ProtocolMetrics) public protocolMetrics;
    bytes32[] public activeProtocols;
    
    // Cross-protocol metrics
    uint256 public totalEcosystemTVL;
    uint256 public totalEcosystemVolume;
    uint256 public averageEcosystemAPR;
    uint256 public totalActiveLPs;
    
    // Yield farming metrics
    mapping(address => uint256) public farmAPRs;
    mapping(address => uint256) public farmTVLs;
    
    constructor(
        address _apiEndpoint
    ) BaseOracle(
        "LiquidityOracle",
        120, // Report every 2 minutes
        0.1 ether,
        _apiEndpoint
    ) {}
    
    // Pool management
    function addPool(
        address poolAddress,
        address token0,
        address token1
    ) external onlyOwner {
        require(poolAddress != address(0), "Invalid pool address");
        require(!poolMetrics[poolAddress].isActive, "Pool already exists");
        
        poolMetrics[poolAddress] = PoolMetrics({
            poolAddress: poolAddress,
            token0: token0,
            token1: token1,
            tvl: 0,
            volume24h: 0,
            fees24h: 0,
            apr: 0,
            utilization: 0,
            impermanentLoss: 0,
            lastUpdate: 0,
            isActive: true
        });
        
        activePools.push(poolAddress);
    }
    
    function addProtocol(string calldata protocolName) external onlyOwner {
        bytes32 protocolId = keccak256(bytes(protocolName));
        require(!protocolMetrics[protocolId].isActive, "Protocol already exists");
        
        protocolMetrics[protocolId] = ProtocolMetrics({
            protocolName: protocolName,
            totalTVL: 0,
            totalVolume24h: 0,
            totalFees24h: 0,
            averageAPR: 0,
            activeUsers24h: 0,
            totalTransactions24h: 0,
            isActive: true
        });
        
        activeProtocols.push(protocolId);
    }
    
    // Pool reporting
    function reportPoolMetrics(
        address poolAddress,
        uint256 tvl,
        uint256 volume24h,
        uint256 fees24h,
        uint256 apr,
        uint256 utilization,
        uint256 impermanentLoss
    ) external onlyReporter {
        require(poolMetrics[poolAddress].isActive, "Pool not active");
        require(apr <= 100000, "APR too high"); // Max 1000% APR
        require(utilization <= 10000, "Invalid utilization");
        require(impermanentLoss <= 10000, "Invalid IL");
        
        PoolMetrics storage pool = poolMetrics[poolAddress];
        pool.tvl = tvl;
        pool.volume24h = volume24h;
        pool.fees24h = fees24h;
        pool.apr = apr;
        pool.utilization = utilization;
        pool.impermanentLoss = impermanentLoss;
        pool.lastUpdate = block.timestamp;
        
        // Report to base oracle system
        bytes32 tvlKey = keccak256(abi.encodePacked("POOL_TVL", poolAddress));
        bytes32 volumeKey = keccak256(abi.encodePacked("POOL_VOLUME", poolAddress));
        bytes32 aprKey = keccak256(abi.encodePacked("POOL_APR", poolAddress));
        bytes32 utilizationKey = keccak256(abi.encodePacked("POOL_UTILIZATION", poolAddress));
        
        _reportToBase(tvlKey, tvl);
        _reportToBase(volumeKey, volume24h);
        _reportToBase(aprKey, apr);
        _reportToBase(utilizationKey, utilization);
        
        _updateEcosystemMetrics();
    }
    
    function reportProtocolMetrics(
        string calldata protocolName,
        uint256 totalTVL,
        uint256 totalVolume24h,
        uint256 totalFees24h,
        uint256 averageAPR,
        uint256 activeUsers24h,
        uint256 totalTransactions24h
    ) external onlyReporter {
        bytes32 protocolId = keccak256(bytes(protocolName));
        require(protocolMetrics[protocolId].isActive, "Protocol not active");
        
        ProtocolMetrics storage protocol = protocolMetrics[protocolId];
        protocol.totalTVL = totalTVL;
        protocol.totalVolume24h = totalVolume24h;
        protocol.totalFees24h = totalFees24h;
        protocol.averageAPR = averageAPR;
        protocol.activeUsers24h = activeUsers24h;
        protocol.totalTransactions24h = totalTransactions24h;
        
        // Report to base oracle system
        bytes32 protocolTVLKey = keccak256(abi.encodePacked("PROTOCOL_TVL", protocolName));
        bytes32 protocolAPRKey = keccak256(abi.encodePacked("PROTOCOL_APR", protocolName));
        bytes32 protocolUsersKey = keccak256(abi.encodePacked("PROTOCOL_USERS", protocolName));
        
        _reportToBase(protocolTVLKey, totalTVL);
        _reportToBase(protocolAPRKey, averageAPR);
        _reportToBase(protocolUsersKey, activeUsers24h);
        
        _updateEcosystemMetrics();
    }
    
    function reportYieldFarmMetrics(
        address farmAddress,
        uint256 farmAPR,
        uint256 farmTVL,
        uint256 rewardRate,
        uint256 stakingRatio
    ) external onlyReporter {
        require(farmAPR <= 500000, "Farm APR too high"); // Max 5000% APR
        
        farmAPRs[farmAddress] = farmAPR;
        farmTVLs[farmAddress] = farmTVL;
        
        bytes32 farmAPRKey = keccak256(abi.encodePacked("FARM_APR", farmAddress));
        bytes32 farmTVLKey = keccak256(abi.encodePacked("FARM_TVL", farmAddress));
        bytes32 rewardRateKey = keccak256(abi.encodePacked("REWARD_RATE", farmAddress));
        bytes32 stakingRatioKey = keccak256(abi.encodePacked("STAKING_RATIO", farmAddress));
        
        _reportToBase(farmAPRKey, farmAPR);
        _reportToBase(farmTVLKey, farmTVL);
        _reportToBase(rewardRateKey, rewardRate);
        _reportToBase(stakingRatioKey, stakingRatio);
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
    
    // Analytics and aggregation
    function _updateEcosystemMetrics() internal {
        uint256 newTotalTVL = 0;
        uint256 newTotalVolume = 0;
        uint256 totalAPRWeighted = 0;
        uint256 totalTVLForAPR = 0;
        uint256 activeLPCount = 0;
        
        // Aggregate pool metrics
        for (uint256 i = 0; i < activePools.length; i++) {
            PoolMetrics memory pool = poolMetrics[activePools[i]];
            
            newTotalTVL += pool.tvl;
            newTotalVolume += pool.volume24h;
            
            if (pool.tvl > 0) {
                totalAPRWeighted += pool.apr * pool.tvl;
                totalTVLForAPR += pool.tvl;
                activeLPCount++;
            }
        }
        
        // Aggregate protocol metrics
        for (uint256 i = 0; i < activeProtocols.length; i++) {
            ProtocolMetrics memory protocol = protocolMetrics[activeProtocols[i]];
            // Protocol TVL already included in pool metrics
            // Just count active users
            activeLPCount += protocol.activeUsers24h;
        }
        
        totalEcosystemTVL = newTotalTVL;
        totalEcosystemVolume = newTotalVolume;
        averageEcosystemAPR = totalTVLForAPR > 0 ? totalAPRWeighted / totalTVLForAPR : 0;
        totalActiveLPs = activeLPCount;
        
        // Report ecosystem metrics
        bytes32 ECO_TVL = keccak256("ECOSYSTEM_TVL");
        bytes32 ECO_VOLUME = keccak256("ECOSYSTEM_VOLUME");
        bytes32 ECO_APR = keccak256("ECOSYSTEM_APR");
        bytes32 ECO_LPS = keccak256("ECOSYSTEM_LPS");
        
        _reportToBase(ECO_TVL, totalEcosystemTVL);
        _reportToBase(ECO_VOLUME, totalEcosystemVolume);
        _reportToBase(ECO_APR, averageEcosystemAPR);
        _reportToBase(ECO_LPS, totalActiveLPs);
    }
    
    // Risk analysis
    function assessPoolRisk(address poolAddress) external view returns (
        uint256 riskScore,      // 0-100 (100 = highest risk)
        string memory riskTier,
        string[] memory riskFactors
    ) {
        PoolMetrics memory pool = poolMetrics[poolAddress];
        require(pool.isActive, "Pool not active");
        
        riskScore = 0;
        riskFactors = new string[](5);
        uint256 factorCount = 0;
        
        // High utilization risk
        if (pool.utilization > 9000) { // >90%
            riskScore += 30;
            riskFactors[factorCount++] = "High utilization";
        }
        
        // Impermanent loss risk
        if (pool.impermanentLoss > 500) { // >5%
            riskScore += 20;
            riskFactors[factorCount++] = "High impermanent loss";
        }
        
        // Low liquidity risk
        if (pool.tvl < pool.volume24h / 10) {
            riskScore += 25;
            riskFactors[factorCount++] = "Low liquidity";
        }
        
        // Extreme APR risk
        if (pool.apr > 50000) { // >500% APR
            riskScore += 25;
            riskFactors[factorCount++] = "Extreme APR";
        }
        
        // Determine risk tier
        if (riskScore >= 70) riskTier = "High Risk";
        else if (riskScore >= 40) riskTier = "Medium Risk";
        else if (riskScore >= 20) riskTier = "Low Risk";
        else riskTier = "Very Low Risk";
        
        // Resize risk factors array
        string[] memory finalFactors = new string[](factorCount);
        for (uint256 i = 0; i < factorCount; i++) {
            finalFactors[i] = riskFactors[i];
        }
        riskFactors = finalFactors;
    }
    
    // Opportunity analysis
    function findBestYieldOpportunities(uint256 minTVL) external view returns (
        address[] memory pools,
        uint256[] memory aprs,
        uint256[] memory riskScores
    ) {
        uint256 opportunityCount = 0;
        
        // Count valid opportunities
        for (uint256 i = 0; i < activePools.length; i++) {
            PoolMetrics memory pool = poolMetrics[activePools[i]];
            if (pool.tvl >= minTVL && pool.apr > 1000) { // >10% APR
                opportunityCount++;
            }
        }
        
        pools = new address[](opportunityCount);
        aprs = new uint256[](opportunityCount);
        riskScores = new uint256[](opportunityCount);
        
        uint256 index = 0;
        for (uint256 i = 0; i < activePools.length; i++) {
            PoolMetrics memory pool = poolMetrics[activePools[i]];
            if (pool.tvl >= minTVL && pool.apr > 1000) {
                pools[index] = activePools[i];
                aprs[index] = pool.apr;
                
                // Calculate simple risk score
                uint256 risk = 0;
                if (pool.utilization > 8000) risk += 30;
                if (pool.impermanentLoss > 300) risk += 20;
                if (pool.apr > 30000) risk += 20;
                riskScores[index] = risk;
                
                index++;
            }
        }
    }
    
    // Alert system
    function checkLiquidityAlerts() external view returns (
        bool hasAlert,
        string memory alertType,
        address[] memory affectedPools
    ) {
        uint256 alertCount = 0;
        
        // Check for low liquidity pools
        for (uint256 i = 0; i < activePools.length; i++) {
            PoolMetrics memory pool = poolMetrics[activePools[i]];
            
            if (pool.utilization > 9500) { // >95% utilization
                alertCount++;
            }
        }
        
        if (alertCount > 0) {
            hasAlert = true;
            alertType = "High Utilization Warning";
            
            affectedPools = new address[](alertCount);
            uint256 index = 0;
            
            for (uint256 i = 0; i < activePools.length; i++) {
                PoolMetrics memory pool = poolMetrics[activePools[i]];
                if (pool.utilization > 9500) {
                    affectedPools[index++] = activePools[i];
                }
            }
        }
    }
    
    // Override specialized data function
    function getSpecializedData() external view override returns (bytes32[] memory keys, uint256[] memory values) {
        keys = new bytes32[](4);
        values = new uint256[](4);
        
        keys[0] = keccak256("ECOSYSTEM_TVL");
        keys[1] = keccak256("ECOSYSTEM_VOLUME");
        keys[2] = keccak256("ECOSYSTEM_APR");
        keys[3] = keccak256("ECOSYSTEM_LPS");
        
        values[0] = totalEcosystemTVL;
        values[1] = totalEcosystemVolume;
        values[2] = averageEcosystemAPR;
        values[3] = totalActiveLPs;
    }
    
    function getDataDescription(bytes32 dataKey) external pure override returns (string memory) {
        if (dataKey == keccak256("ECOSYSTEM_TVL")) return "Total ecosystem TVL";
        if (dataKey == keccak256("ECOSYSTEM_VOLUME")) return "Total ecosystem volume";
        if (dataKey == keccak256("ECOSYSTEM_APR")) return "Average ecosystem APR";
        if (dataKey == keccak256("ECOSYSTEM_LPS")) return "Total active liquidity providers";
        
        return "Pool or protocol specific metric";
    }
    
    // View functions
    function getPoolMetrics(address poolAddress) external view returns (PoolMetrics memory) {
        return poolMetrics[poolAddress];
    }
    
    function getProtocolMetrics(bytes32 protocolId) external view returns (ProtocolMetrics memory) {
        return protocolMetrics[protocolId];
    }
    
    function getActivePools() external view returns (address[] memory) {
        return activePools;
    }
    
    function getActiveProtocols() external view returns (bytes32[] memory) {
        return activeProtocols;
    }
    
    function getEcosystemOverview() external view returns (
        uint256 tvl,
        uint256 volume,
        uint256 apr,
        uint256 activeLPs
    ) {
        return (totalEcosystemTVL, totalEcosystemVolume, averageEcosystemAPR, totalActiveLPs);
    }
}
