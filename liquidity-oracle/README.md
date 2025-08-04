# 🏊 Liquidity Oracle

**Advanced liquidity pool monitoring and DeFi analytics for Paxeer ecosystem**

## 🌐 Deployed Contract

- **Address**: `0x78A6A44968B91F4a2F31fe8E7dc0755E11541D21`
- **Network**: Paxeer (Chain ID: 1313161822)
- **Explorer**: [View Contract](http://0x4e45425e.explorer.aurora-cloud.dev/address/0x78A6A44968B91F4a2F31fe8E7dc0755E11541D21#code)
- **Status**: ✅ Verified and Live

## 🌊 Monitored Liquidity Metrics

The Liquidity Oracle tracks comprehensive DeFi pool analytics:

### Core Pool Metrics
- **Total Value Locked (TVL)**: Aggregate pool liquidity
- **Trading Volume**: 24h volume per pool
- **Fee Collection**: Trading fees earned
- **Annual Percentage Rate (APR)**: Yield calculations
- **Utilization Rate**: Pool usage efficiency
- **Impermanent Loss**: LP position tracking

### Advanced Analytics
- **Volume-to-TVL Ratio**: Pool efficiency metrics
- **Liquidity Depth**: Order book analysis
- **Price Impact**: Slippage calculations
- **LP Token Performance**: Share value tracking
- **Historical Yields**: Time-series APR data
- **Risk Metrics**: Volatility and correlation

## 🔑 Data Keys

```solidity
// Pool TVL keys (append pool identifier)
bytes32 POOL_TVL_MAIN = keccak256("POOL_TVL_MAIN");
bytes32 POOL_TVL_PAXUSD_ETH = keccak256("POOL_TVL_PAXUSD_ETH");
bytes32 POOL_TVL_BETH_ETH = keccak256("POOL_TVL_BETH_ETH");

// Volume keys
bytes32 POOL_VOLUME_24H_MAIN = keccak256("POOL_VOLUME_24H_MAIN");
bytes32 POOL_VOLUME_7D_MAIN = keccak256("POOL_VOLUME_7D_MAIN");

// Performance keys
bytes32 POOL_APR_MAIN = keccak256("POOL_APR_MAIN");
bytes32 POOL_FEES_24H_MAIN = keccak256("POOL_FEES_24H_MAIN");
bytes32 POOL_UTILIZATION_MAIN = keccak256("POOL_UTILIZATION_MAIN");

// Risk metrics
bytes32 POOL_IMPERMANENT_LOSS_MAIN = keccak256("POOL_IMPERMANENT_LOSS_MAIN");
bytes32 POOL_VOLATILITY_MAIN = keccak256("POOL_VOLATILITY_MAIN");
```

## 🔌 Contract Interface

### Core Functions

```solidity
// Get pool TVL in USD
function getPoolTVL(string memory poolId) external view returns (uint256);

// Get comprehensive pool data
function getPoolAnalytics(string memory poolId) external view returns (
    uint256 tvl,
    uint256 volume24h,
    uint256 apr,
    uint256 fees24h,
    uint256 utilization,
    int256 impermanentLoss
);

// Report pool liquidity data (reporters only)
function reportPoolData(
    string memory poolId,
    uint256 tvl,
    uint256 volume24h,
    uint256 fees24h,
    uint256 apr,
    uint256 utilization,
    int256 impermanentLoss
) external;

// Bulk pool reporting
function reportMultiplePools(
    string[] memory poolIds,
    uint256[] memory tvls,
    uint256[] memory volumes,
    uint256[] memory aprs
) external;

// Calculate impermanent loss
function calculateImpermanentLoss(
    uint256 priceRatio,
    uint256 initialRatio
) external pure returns (int256);
```

### Events

```solidity
event PoolDataReported(
    address indexed reporter,
    string indexed poolId,
    uint256 tvl,
    uint256 volume24h,
    uint256 apr,
    uint256 timestamp
);

event LiquidityAlert(
    string indexed poolId,
    uint256 tvl,
    uint256 previousTVL,
    int256 changePercent,
    uint256 timestamp
);

event HighYieldAlert(
    string indexed poolId,
    uint256 apr,
    uint256 threshold,
    uint256 timestamp
);

event ImpermanentLossAlert(
    string indexed poolId,
    int256 impermanentLoss,
    uint256 threshold,
    uint256 timestamp
);
```

## 🚀 Integration Examples

### JavaScript/Web3.js
```javascript
const { ethers } = require('ethers');

const LIQUIDITY_ORACLE_ADDRESS = '0x78A6A44968B91F4a2F31fe8E7dc0755E11541D21';
const LIQUIDITY_ORACLE_ABI = [
    "function getPoolTVL(string poolId) view returns (uint256)",
    "function getPoolAnalytics(string poolId) view returns (uint256, uint256, uint256, uint256, uint256, int256)",
    "function getCurrentValue(bytes32 dataKey) view returns (uint256)",
    "event PoolDataReported(address indexed reporter, string indexed poolId, uint256 tvl, uint256 volume24h, uint256 apr, uint256 timestamp)"
];

const provider = new ethers.JsonRpcProvider('https://0x4e45425e.rpc.aurora-cloud.dev');
const liquidityOracle = new ethers.Contract(LIQUIDITY_ORACLE_ADDRESS, LIQUIDITY_ORACLE_ABI, provider);

// Get pool TVL
async function getPoolTVL(poolId) {
    try {
        const tvl = await liquidityOracle.getPoolTVL(poolId);
        const formattedTVL = parseFloat(tvl.toString()) / 1e18;
        console.log(`${poolId} TVL: $${formattedTVL.toLocaleString()}`);
        return formattedTVL;
    } catch (error) {
        console.error(`Error fetching ${poolId} TVL:`, error);
    }
}

// Get comprehensive pool analytics
async function getPoolAnalytics(poolId) {
    try {
        const [tvl, volume24h, apr, fees24h, utilization, impermanentLoss] = 
            await liquidityOracle.getPoolAnalytics(poolId);
        
        return {
            poolId,
            tvl: parseFloat(tvl.toString()) / 1e18,
            volume24h: parseFloat(volume24h.toString()) / 1e18,
            apr: parseFloat(apr.toString()) / 100, // Convert from basis points
            fees24h: parseFloat(fees24h.toString()) / 1e18,
            utilization: parseFloat(utilization.toString()) / 100,
            impermanentLoss: parseFloat(impermanentLoss.toString()) / 100
        };
    } catch (error) {
        console.error(`Error fetching ${poolId} analytics:`, error);
    }
}

// Real-time pool monitoring
liquidityOracle.on("PoolDataReported", (reporter, poolId, tvl, volume24h, apr, timestamp) => {
    console.log(`🔄 Pool Update: ${poolId}`);
    console.log(`   TVL: $${(parseFloat(tvl.toString()) / 1e18).toLocaleString()}`);
    console.log(`   Volume 24h: $${(parseFloat(volume24h.toString()) / 1e18).toLocaleString()}`);
    console.log(`   APR: ${(parseFloat(apr.toString()) / 100).toFixed(2)}%`);
});

// Liquidity alerts
liquidityOracle.on("LiquidityAlert", (poolId, tvl, previousTVL, changePercent, timestamp) => {
    const change = parseFloat(changePercent.toString()) / 100;
    console.log(`🚨 Liquidity Alert: ${poolId} TVL changed ${change.toFixed(2)}%`);
});

// Calculate pool performance metrics
async function calculatePoolMetrics(poolId, timeframe = '24h') {
    const analytics = await getPoolAnalytics(poolId);
    
    if (!analytics) return null;
    
    const metrics = {
        ...analytics,
        volumeToTVLRatio: analytics.volume24h / analytics.tvl,
        feeYield: (analytics.fees24h / analytics.tvl) * 365 * 100, // Annualized fee yield
        efficiency: analytics.utilization * (analytics.volume24h / analytics.tvl),
        riskAdjustedReturn: analytics.apr / (Math.abs(analytics.impermanentLoss) + 1)
    };
    
    return metrics;
}
```

### Python Integration
```python
from web3 import Web3
import json
from datetime import datetime, timedelta

w3 = Web3(Web3.HTTPProvider('https://0x4e45425e.rpc.aurora-cloud.dev'))

contract_address = '0x78A6A44968B91F4a2F31fe8E7dc0755E11541D21'
contract_abi = [...] # ABI from above

liquidity_oracle = w3.eth.contract(address=contract_address, abi=contract_abi)

class LiquidityAnalyzer:
    def __init__(self):
        self.oracle = liquidity_oracle
    
    def get_pool_tvl(self, pool_id):
        """Get pool TVL in USD"""
        try:
            tvl_wei = self.oracle.functions.getPoolTVL(pool_id).call()
            return tvl_wei / 1e18
        except Exception as e:
            print(f"Error getting {pool_id} TVL: {e}")
            return None
    
    def get_pool_analytics(self, pool_id):
        """Get comprehensive pool data"""
        try:
            result = self.oracle.functions.getPoolAnalytics(pool_id).call()
            tvl, volume24h, apr, fees24h, utilization, impermanent_loss = result
            
            return {
                'pool_id': pool_id,
                'tvl': tvl / 1e18,
                'volume_24h': volume24h / 1e18,
                'apr': apr / 100,  # Convert from basis points
                'fees_24h': fees24h / 1e18,
                'utilization': utilization / 100,
                'impermanent_loss': impermanent_loss / 100,
                'timestamp': datetime.now()
            }
        except Exception as e:
            print(f"Error getting {pool_id) analytics: {e}")
            return None
    
    def calculate_yield_metrics(self, pool_data):
        """Calculate advanced yield metrics"""
        if not pool_data:
            return None
        
        # Fee yield (annualized from daily fees)
        fee_yield = (pool_data['fees_24h'] / pool_data['tvl']) * 365 * 100
        
        # Volume efficiency 
        volume_efficiency = pool_data['volume_24h'] / pool_data['tvl']
        
        # Risk-adjusted return
        risk_factor = max(abs(pool_data['impermanent_loss']), 0.01)
        risk_adjusted_return = pool_data['apr'] / risk_factor
        
        return {
            'fee_yield_annual': fee_yield,
            'volume_efficiency': volume_efficiency,
            'risk_adjusted_return': risk_adjusted_return,
            'total_yield': pool_data['apr'] + fee_yield
        }

# Usage examples
analyzer = LiquidityAnalyzer()

# Get main pool data
main_pool = analyzer.get_pool_analytics("MAIN")
if main_pool:
    print(f"Main Pool TVL: ${main_pool['tvl']:,.2f}")
    print(f"APR: {main_pool['apr']:.2f}%")
    print(f"Utilization: {main_pool['utilization']:.1f}%")
    
    # Calculate advanced metrics
    metrics = analyzer.calculate_yield_metrics(main_pool)
    print(f"Total Yield: {metrics['total_yield']:.2f}%")
```

## 📊 Data Formats

### Pool Analytics Structure
```json
{
  "timestamp": "2025-08-04T18:15:00Z",
  "pool_id": "PAXUSD_ETH_MAIN",
  "pool_address": "0x...",
  "tvl": 2500000.00,
  "volume_24h": 150000.00,
  "volume_7d": 1200000.00,
  "fees_24h": 450.00,
  "apr": 15.25,
  "utilization": 65.5,
  "impermanent_loss": -2.1,
  "token0": {
    "symbol": "PAXUSD",
    "address": "0x48db0E61f3A3FDc87ecdDd94bf81DFC48F1a015E",
    "balance": 1250000.00,
    "price": 1.00
  },
  "token1": {
    "symbol": "ETH", 
    "address": "0x...",
    "balance": 500.00,
    "price": 2500.00
  },
  "reporter": "0xaEC4e11D398527209188F9d56622A7941ec047c3"
}
```

### Metric Precision
- **TVL & Volume**: 18 decimals (wei precision)
- **APR & Rates**: 4 decimals (basis points, 1% = 10000)
- **Percentages**: 2 decimals
- **Prices**: 8 decimals (standard oracle precision)

## 🔧 Deployment

### Deploy Script
```javascript
const { ethers } = require('hardhat');

async function deployLiquidityOracle() {
    const LiquidityOracle = await ethers.getContractFactory('LiquidityOracle');
    
    const oracle = await LiquidityOracle.deploy(
        "0xaEC4e11D398527209188F9d56622A7941ec047c3", // API endpoint
        { gasPrice: 0 } // Sponsored gas
    );
    
    await oracle.waitForDeployment();
    
    const address = await oracle.getAddress();
    console.log("LiquidityOracle deployed to:", address);
    
    // Register initial pools
    await oracle.registerPool("MAIN", "0x...", "PAXUSD", "ETH");
    await oracle.registerPool("PAXUSD_ETH", "0x...", "PAXUSD", "ETH");
    
    return address;
}
```

## 🛡️ Risk Management

### Impermanent Loss Calculation
```solidity
function calculateImpermanentLoss(
    uint256 priceRatio,
    uint256 initialRatio
) external pure returns (int256) {
    // IL = (2 * sqrt(ratio) / (1 + ratio)) - 1
    uint256 sqrtRatio = sqrt(priceRatio);
    uint256 numerator = 2 * sqrtRatio;
    uint256 denominator = 1e18 + priceRatio;
    
    int256 impermanentLoss = int256(numerator * 1e18 / denominator) - 1e18;
    return impermanentLoss / 1e16; // Convert to percentage
}
```

### Alert Thresholds
- **TVL Drop**: >10% decrease in 1 hour
- **High Impermanent Loss**: >5% loss threshold
- **Low Liquidity**: <$100k TVL warning
- **Unusual Volume**: >500% of average volume

## 📋 Use Cases

### DeFi Protocols
- **Liquidity Mining**: APR-based reward distribution
- **Pool Optimization**: Capital efficiency analysis
- **Risk Assessment**: Impermanent loss monitoring
- **Rebalancing**: Automated portfolio management

### Yield Farming
- **Strategy Selection**: Highest APR pools
- **Risk-Adjusted Returns**: IL-adjusted yields
- **Performance Tracking**: Historical yield analysis
- **Multi-Pool Strategies**: Diversified yield farming

### Analytics Platforms
- **DeFi Dashboards**: Real-time pool metrics
- **Research Tools**: Historical performance data
- **Risk Calculators**: IL and volatility analysis
- **Portfolio Trackers**: LP position monitoring

## 🔍 Advanced Features

### Pool Comparison
```javascript
async function comparePoolsAPR(poolIds) {
    const comparisons = [];
    
    for (const poolId of poolIds) {
        const analytics = await getPoolAnalytics(poolId);
        const metrics = await calculatePoolMetrics(poolId);
        
        comparisons.push({
            pool: poolId,
            apr: analytics.apr,
            riskAdjustedReturn: metrics.riskAdjustedReturn,
            volumeEfficiency: metrics.volumeToTVLRatio,
            impermanentLoss: analytics.impermanentLoss
        });
    }
    
    // Sort by risk-adjusted return
    return comparisons.sort((a, b) => b.riskAdjustedReturn - a.riskAdjustedReturn);
}
```

### Yield Optimization
```javascript
async function findBestYieldOpportunity(minTVL = 100000) {
    const pools = await getAllPoolIds();
    const opportunities = [];
    
    for (const poolId of pools) {
        const analytics = await getPoolAnalytics(poolId);
        
        if (analytics.tvl >= minTVL && analytics.impermanentLoss > -10) {
            opportunities.push({
                pool: poolId,
                score: analytics.apr - Math.abs(analytics.impermanentLoss),
                ...analytics
            });
        }
    }
    
    return opportunities.sort((a, b) => b.score - a.score);
}
```

## 📚 Additional Resources

- [Base Oracle Documentation](../base-oracle/README.md)
- [Price Oracle Integration](../price-oracle/README.md)
- [DeFi Analytics Guide](../docs/defi-analytics.md)
- [Impermanent Loss Calculator](../docs/il-calculator.md)

---

**Part of the Paxeer Oracle Network ecosystem**
