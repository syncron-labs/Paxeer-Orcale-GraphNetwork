const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '../.env') });

const config = {
    // Blockchain configuration
    rpcUrl: 'https://rpc.paxeer.org',
    chainId: 123456,
    
    // ScyllaDB configuration
    scyllaHosts: [
        '127.0.0.1:9042',  // Local ScyllaDB instance
        // Add more nodes for production cluster
        // '10.0.0.2:9042',
        // '10.0.0.3:9042'
    ],
    datacenter: 'datacenter1',
    keyspace: 'paxeer_oracles',
    
    // Server configuration
    apiPort: 3001,
    wsPort: 8080,
    
    // Contract addresses (from deployment)
    contracts: {
        transactionOracle: process.env.TRANSACTION_ORACLE || '0x1234567890123456789012345678901234567890',
        priceOracle: process.env.PRICE_ORACLE || '0x2345678901234567890123456789012345678901',
        liquidityOracle: process.env.LIQUIDITY_ORACLE || '0x3456789012345678901234567890123456789012'
    },
    
    // Processing configuration
    batchSize: 1000,           // Records per batch
    batchInterval: 5000,       // 5 seconds
    alertThresholds: {
        lowTPS: 100,
        lowSuccessRate: 90,    // 90%
        highUtilization: 95,   // 95%
        priceChangeThreshold: 10 // 10%
    },
    
    // Monitoring configuration
    retentionPeriods: {
        rawData: '30d',        // 30 days for raw oracle data
        aggregatedData: '1y',  // 1 year for aggregated metrics
        alerts: '30d'          // 30 days for alerts
    },
    
    // Security configuration
    rateLimiting: {
        windowMs: 15 * 60 * 1000, // 15 minutes
        max: 1000                  // requests per window
    },
    
    // Logging configuration
    logging: {
        level: process.env.LOG_LEVEL || 'info',
        file: './logs/oracle-worker.log',
        maxSize: '100m',
        maxFiles: 5
    },
    
    // Development vs Production
    environment: process.env.NODE_ENV || 'development',
    
    // Feature flags
    features: {
        realTimeAlerts: true,
        historicalAnalysis: true,
        predictiveAnalytics: false, // Future feature
        crossChainOracles: false    // Future feature
    }
};

// Environment-specific overrides
if (config.environment === 'production') {
    config.scyllaHosts = [
        'scylla-1.paxeer.internal:9042',
        'scylla-2.paxeer.internal:9042',
        'scylla-3.paxeer.internal:9042'
    ];
    config.logging.level = 'warn';
    config.batchSize = 5000;
    config.batchInterval = 1000; // 1 second for production
}

// Load contract addresses from deployment file if available
try {
    const deploymentData = require('../paxeer_oracle_deployment.json');
    if (deploymentData) {
        config.contracts.transactionOracle = deploymentData.transactionOracle;
        config.contracts.priceOracle = deploymentData.priceOracle;
        config.contracts.liquidityOracle = deploymentData.liquidityOracle;
        console.log('✅ Loaded contract addresses from deployment file');
    }
} catch (error) {
    console.log('⚠️  Could not load deployment file, using default addresses');
}

module.exports = config;
