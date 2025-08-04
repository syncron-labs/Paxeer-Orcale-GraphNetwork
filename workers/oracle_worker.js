const { ethers } = require('ethers');
const cassandra = require('cassandra-driver');
const WebSocket = require('ws');
const express = require('express');
const cors = require('cors');

/**
 * Paxeer Oracle Network Worker
 * Listens to oracle contract events and stores data in ScyllaDB
 */
class OracleNetworkWorker {
    constructor(config) {
        this.config = config;
        this.provider = new ethers.JsonRpcProvider(config.rpcUrl);
        this.app = express();
        
        // Initialize ScyllaDB client
        this.client = new cassandra.Client({
            contactPoints: config.scyllaHosts,
            localDataCenter: config.datacenter,
            keyspace: 'paxeer_oracles',
            pooling: {
                maxRequestsPerConnection: 32768,
                heartBeatInterval: 30000
            },
            socketOptions: {
                readTimeout: 60000
            }
        });
        
        // Contract instances
        this.contracts = {};
        this.eventFilters = {};
        
        // Real-time connections
        this.wsServer = null;
        this.connectedClients = new Set();
        
        // Data processing queues
        this.processingQueue = [];
        this.batchSize = 1000;
        this.batchInterval = 5000; // 5 seconds
        
        this.setupExpress();
        this.setupWebSocket();
    }
    
    async initialize() {
        console.log('🚀 Initializing Oracle Network Worker...');
        
        try {
            // Connect to ScyllaDB
            await this.client.connect();
            console.log('✅ Connected to ScyllaDB');
            
            // Initialize contracts
            await this.initializeContracts();
            
            // Start event listeners
            await this.startEventListeners();
            
            // Start batch processor
            this.startBatchProcessor();
            
            // Start API server
            this.startAPIServer();
            
            console.log('🎉 Oracle Network Worker fully initialized!');
            
        } catch (error) {
            console.error('❌ Initialization failed:', error);
            throw error;
        }
    }
    
    async initializeContracts() {
        console.log('📝 Initializing contract instances...');
        
        const contractConfigs = [
            {
                name: 'TransactionOracle',
                address: this.config.contracts.transactionOracle,
                abi: require('../artifacts/contracts/TransactionOracle.sol/TransactionOracle.json').abi
            },
            {
                name: 'PriceOracle', 
                address: this.config.contracts.priceOracle,
                abi: require('../artifacts/contracts/PriceOracle.sol/PriceOracle.json').abi
            },
            {
                name: 'LiquidityOracle',
                address: this.config.contracts.liquidityOracle,
                abi: require('../artifacts/contracts/LiquidityOracle.sol/LiquidityOracle.json').abi
            }
        ];
        
        for (const config of contractConfigs) {
            this.contracts[config.name] = new ethers.Contract(
                config.address,
                config.abi,
                this.provider
            );
            
            console.log(`✅ ${config.name} contract initialized`);
        }
    }
    
    async startEventListeners() {
        console.log('👂 Starting contract event listeners...');
        
        // Transaction Oracle events
        this.contracts.TransactionOracle.on('DataReported', (reporter, dataKey, value, timestamp, event) => {
            this.handleTransactionData(reporter, dataKey, value, timestamp, event);
        });
        
        this.contracts.TransactionOracle.on('ConsensusReached', (dataKey, value, timestamp, event) => {
            this.handleConsensusData('TransactionOracle', dataKey, value, timestamp, event);
        });
        
        // Price Oracle events
        this.contracts.PriceOracle.on('DataReported', (reporter, dataKey, value, timestamp, event) => {
            this.handlePriceData(reporter, dataKey, value, timestamp, event);
        });
        
        this.contracts.PriceOracle.on('ConsensusReached', (dataKey, value, timestamp, event) => {
            this.handleConsensusData('PriceOracle', dataKey, value, timestamp, event);
        });
        
        // Liquidity Oracle events
        this.contracts.LiquidityOracle.on('DataReported', (reporter, dataKey, value, timestamp, event) => {
            this.handleLiquidityData(reporter, dataKey, value, timestamp, event);
        });
        
        this.contracts.LiquidityOracle.on('ConsensusReached', (dataKey, value, timestamp, event) => {
            this.handleConsensusData('LiquidityOracle', dataKey, value, timestamp, event);
        });
        
        console.log('✅ All event listeners active');
    }
    
    // Transaction data handler
    async handleTransactionData(reporter, dataKey, value, timestamp, event) {
        const data = {
            oracle_address: this.contracts.TransactionOracle.target.toLowerCase(),
            data_key: dataKey,
            timestamp: new Date(Number(timestamp) * 1000),
            reporter_address: reporter.toLowerCase(),
            value: value.toString(),
            data_hash: ethers.keccak256(ethers.toUtf8Bytes(`${dataKey}${value}${timestamp}`)),
            validated: false,
            consensus_reached: false,
            block_number: event.log.blockNumber
        };
        
        // Add to processing queue
        this.addToQueue('transaction_metrics', data);
        
        // Real-time broadcast
        this.broadcastToClients('transaction_update', {
            dataKey: dataKey,
            value: value.toString(),
            timestamp: data.timestamp,
            reporter: reporter
        });
        
        // Check for alerts
        await this.checkTransactionAlerts(dataKey, value);
    }
    
    // Price data handler
    async handlePriceData(reporter, dataKey, value, timestamp, event) {
        // Parse data key to determine if it's price, volume, or liquidity
        const keyStr = dataKey.toString();
        let tokenAddress = null;
        
        if (keyStr.includes('PRICE')) {
            tokenAddress = keyStr.replace('PRICE', '');
        }
        
        const data = {
            token_address: tokenAddress || 'unknown',
            timestamp: new Date(Number(timestamp) * 1000),
            reporter_address: reporter.toLowerCase(),
            price: keyStr.includes('PRICE') ? value.toString() : null,
            volume_24h: keyStr.includes('VOLUME') ? value.toString() : null,
            liquidity: keyStr.includes('LIQUIDITY') ? value.toString() : null,
            data_hash: ethers.keccak256(ethers.toUtf8Bytes(`${dataKey}${value}${timestamp}`)),
            validated: false
        };
        
        this.addToQueue('token_prices', data);
        
        // Real-time broadcast
        this.broadcastToClients('price_update', {
            token: tokenAddress,
            dataType: keyStr.includes('PRICE') ? 'price' : keyStr.includes('VOLUME') ? 'volume' : 'liquidity',
            value: value.toString(),
            timestamp: data.timestamp
        });
        
        // Check for price alerts
        if (keyStr.includes('PRICE')) {
            await this.checkPriceAlerts(tokenAddress, value);
        }
    }
    
    // Liquidity data handler
    async handleLiquidityData(reporter, dataKey, value, timestamp, event) {
        const keyStr = dataKey.toString();
        let poolAddress = null;
        
        if (keyStr.includes('POOL_')) {
            poolAddress = keyStr.split('POOL_')[1];
        }
        
        const data = {
            pool_address: poolAddress || 'ecosystem',
            timestamp: new Date(Number(timestamp) * 1000),
            reporter_address: reporter.toLowerCase(),
            tvl: keyStr.includes('TVL') ? value.toString() : null,
            volume_24h: keyStr.includes('VOLUME') ? value.toString() : null,
            apr: keyStr.includes('APR') ? Number(value) : null,
            utilization: keyStr.includes('UTILIZATION') ? Number(value) : null,
            data_hash: ethers.keccak256(ethers.toUtf8Bytes(`${dataKey}${value}${timestamp}`)),
            validated: false
        };
        
        this.addToQueue('pool_metrics', data);
        
        // Real-time broadcast
        this.broadcastToClients('liquidity_update', {
            pool: poolAddress,
            metric: keyStr.includes('TVL') ? 'tvl' : keyStr.includes('VOLUME') ? 'volume' : 'other',
            value: value.toString(),
            timestamp: data.timestamp
        });
        
        // Check for liquidity alerts
        await this.checkLiquidityAlerts(poolAddress, keyStr, value);
    }
    
    // Consensus data handler
    async handleConsensusData(oracleType, dataKey, value, timestamp, event) {
        const data = {
            oracle_address: this.contracts[oracleType].target.toLowerCase(),
            data_key: dataKey,
            timestamp: new Date(Number(timestamp) * 1000),
            consensus_value: value.toString(),
            reporter_count: 0, // Would need to query contract for this
            validation_status: 'CONSENSUS_REACHED'
        };
        
        this.addToQueue('consensus_data', data);
        
        // Update validated status for related data
        await this.updateValidationStatus(data.oracle_address, dataKey, timestamp);
        
        // Real-time broadcast
        this.broadcastToClients('consensus_reached', {
            oracle: oracleType,
            dataKey: dataKey,
            consensusValue: value.toString(),
            timestamp: data.timestamp
        });
    }
    
    // Queue management
    addToQueue(table, data) {
        this.processingQueue.push({ table, data });
        
        // Process immediately if queue is full
        if (this.processingQueue.length >= this.batchSize) {
            this.processBatch();
        }
    }
    
    startBatchProcessor() {
        setInterval(() => {
            if (this.processingQueue.length > 0) {
                this.processBatch();
            }
        }, this.batchInterval);
    }
    
    async processBatch() {
        if (this.processingQueue.length === 0) return;
        
        const batch = this.processingQueue.splice(0, this.batchSize);
        console.log(`📦 Processing batch of ${batch.length} items`);
        
        // Group by table
        const tableGroups = {};
        batch.forEach(item => {
            if (!tableGroups[item.table]) {
                tableGroups[item.table] = [];
            }
            tableGroups[item.table].push(item.data);
        });
        
        // Execute batch inserts
        const promises = Object.entries(tableGroups).map(([table, items]) =>
            this.batchInsert(table, items)
        );
        
        try {
            await Promise.all(promises);
            console.log(`✅ Batch processing complete`);
        } catch (error) {
            console.error('❌ Batch processing failed:', error);
            // Re-queue failed items
            batch.forEach(item => this.processingQueue.unshift(item));
        }
    }
    
    async batchInsert(table, items) {
        if (items.length === 0) return;
        
        // Prepare batch statements
        const queries = items.map(item => {
            const columns = Object.keys(item);
            const placeholders = columns.map(() => '?').join(', ');
            const values = columns.map(col => item[col]);
            
            return {
                query: `INSERT INTO ${table} (${columns.join(', ')}) VALUES (${placeholders})`,
                params: values
            };
        });
        
        // Execute batch
        await this.client.batch(queries, { prepare: true });
    }
    
    // Alert systems
    async checkTransactionAlerts(dataKey, value) {
        const alerts = [];
        
        if (dataKey.includes('TPS') && Number(value) < 100) {
            alerts.push({
                alert_id: cassandra.types.uuid(),
                timestamp: new Date(),
                alert_type: 'LOW_TPS',
                severity: 'WARNING',
                message: `Low TPS detected: ${value}`,
                affected_metrics: new Set(['TPS']),
                resolved: false
            });
        }
        
        if (dataKey.includes('SUCCESS_RATE') && Number(value) < 9000) {
            alerts.push({
                alert_id: cassandra.types.uuid(),
                timestamp: new Date(),
                alert_type: 'LOW_SUCCESS_RATE',
                severity: 'CRITICAL',
                message: `Low success rate: ${value / 100}%`,
                affected_metrics: new Set(['SUCCESS_RATE']),
                resolved: false
            });
        }
        
        // Store alerts
        for (const alert of alerts) {
            await this.client.execute(
                'INSERT INTO transaction_alerts (alert_id, timestamp, alert_type, severity, message, affected_metrics, resolved) VALUES (?, ?, ?, ?, ?, ?, ?)',
                [alert.alert_id, alert.timestamp, alert.alert_type, alert.severity, alert.message, alert.affected_metrics, alert.resolved],
                { prepare: true }
            );
            
            // Broadcast alert
            this.broadcastToClients('alert', alert);
        }
    }
    
    async checkPriceAlerts(tokenAddress, price) {
        // Implement price volatility alerts
        // This would compare with historical prices and trigger alerts
        // for significant price movements
    }
    
    async checkLiquidityAlerts(poolAddress, metric, value) {
        // Implement liquidity alerts for low TVL, high utilization, etc.
    }
    
    async updateValidationStatus(oracleAddress, dataKey, timestamp) {
        // Update validated flag for consensus data
        const updateQueries = [
            'UPDATE transaction_metrics SET validated = true WHERE oracle_address = ? AND data_key = ? AND timestamp = ?',
            'UPDATE token_prices SET validated = true WHERE token_address = ? AND timestamp = ?',
            'UPDATE pool_metrics SET validated = true WHERE pool_address = ? AND timestamp = ?'
        ];
        
        // Execute relevant updates based on oracle type
        // This is simplified - in production you'd be more specific
    }
    
    // WebSocket setup
    setupWebSocket() {
        this.wsServer = new WebSocket.Server({ port: this.config.wsPort });
        
        this.wsServer.on('connection', (ws) => {
            console.log('🔌 New WebSocket connection');
            this.connectedClients.add(ws);
            
            ws.on('close', () => {
                this.connectedClients.delete(ws);
                console.log('🔌 WebSocket connection closed');
            });
            
            // Send initial data
            ws.send(JSON.stringify({
                type: 'welcome',
                message: 'Connected to Paxeer Oracle Network'
            }));
        });
    }
    
    broadcastToClients(type, data) {
        const message = JSON.stringify({ type, data, timestamp: new Date() });
        
        this.connectedClients.forEach(client => {
            if (client.readyState === WebSocket.OPEN) {
                client.send(message);
            }
        });
    }
    
    // Express API setup
    setupExpress() {
        this.app.use(cors());
        this.app.use(express.json());
        
        // Health check
        this.app.get('/health', (req, res) => {
            res.json({
                status: 'healthy',
                timestamp: new Date(),
                queueSize: this.processingQueue.length,
                connectedClients: this.connectedClients.size
            });
        });
        
        // Get latest metrics
        this.app.get('/api/metrics/:oracle/:dataKey', async (req, res) => {
            try {
                const { oracle, dataKey } = req.params;
                const limit = parseInt(req.query.limit) || 100;
                
                const result = await this.client.execute(
                    'SELECT * FROM transaction_metrics WHERE oracle_address = ? AND data_key = ? ORDER BY timestamp DESC LIMIT ?',
                    [oracle.toLowerCase(), dataKey, limit],
                    { prepare: true }
                );
                
                res.json(result.rows);
            } catch (error) {
                res.status(500).json({ error: error.message });
            }
        });
        
        // Get token price history
        this.app.get('/api/prices/:token', async (req, res) => {
            try {
                const { token } = req.params;
                const limit = parseInt(req.query.limit) || 100;
                
                const result = await this.client.execute(
                    'SELECT * FROM latest_token_prices WHERE token_address = ? ORDER BY timestamp DESC LIMIT ?',
                    [token.toLowerCase(), limit],
                    { prepare: true }
                );
                
                res.json(result.rows);
            } catch (error) {
                res.status(500).json({ error: error.message });
            }
        });
        
        // Get pool metrics
        this.app.get('/api/pools/:pool', async (req, res) => {
            try {
                const { pool } = req.params;
                const limit = parseInt(req.query.limit) || 100;
                
                const result = await this.client.execute(
                    'SELECT * FROM current_pool_metrics WHERE pool_address = ? ORDER BY timestamp DESC LIMIT ?',
                    [pool.toLowerCase(), limit],
                    { prepare: true }
                );
                
                res.json(result.rows);
            } catch (error) {
                res.status(500).json({ error: error.message });
            }
        });
        
        // Get active alerts
        this.app.get('/api/alerts', async (req, res) => {
            try {
                const result = await this.client.execute(
                    'SELECT * FROM transaction_alerts WHERE resolved = false ALLOW FILTERING',
                    [],
                    { prepare: true }
                );
                
                res.json(result.rows);
            } catch (error) {
                res.status(500).json({ error: error.message });
            }
        });
        
        // Network overview
        this.app.get('/api/overview', async (req, res) => {
            try {
                // Get latest data from each oracle type
                const [txMetrics, priceMetrics, liquidityMetrics] = await Promise.all([
                    this.getLatestTransactionMetrics(),
                    this.getLatestPriceMetrics(),
                    this.getLatestLiquidityMetrics()
                ]);
                
                res.json({
                    transaction: txMetrics,
                    price: priceMetrics,
                    liquidity: liquidityMetrics,
                    timestamp: new Date()
                });
            } catch (error) {
                res.status(500).json({ error: error.message });
            }
        });
    }
    
    async getLatestTransactionMetrics() {
        // Implementation to get latest transaction metrics
        return { tps: 1000, successRate: 95, blockTime: 2 };
    }
    
    async getLatestPriceMetrics() {
        // Implementation to get latest price metrics
        return { totalMarketCap: '1000000000', totalVolume: '50000000' };
    }
    
    async getLatestLiquidityMetrics() {
        // Implementation to get latest liquidity metrics
        return { totalTVL: '500000000', averageAPR: 15 };
    }
    
    startAPIServer() {
        this.app.listen(this.config.apiPort, () => {
            console.log(`🌐 API server running on port ${this.config.apiPort}`);
        });
    }
    
    async shutdown() {
        console.log('🛑 Shutting down Oracle Network Worker...');
        
        // Close WebSocket server
        if (this.wsServer) {
            this.wsServer.close();
        }
        
        // Process remaining queue
        if (this.processingQueue.length > 0) {
            await this.processBatch();
        }
        
        // Close ScyllaDB connection
        await this.client.shutdown();
        
        console.log('✅ Shutdown complete');
    }
}

module.exports = OracleNetworkWorker;
