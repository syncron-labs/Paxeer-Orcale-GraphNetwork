#!/usr/bin/env node

const OracleNetworkWorker = require('./oracle_worker');
const config = require('./config');
const fs = require('fs');
const path = require('path');

// Create logs directory if it doesn't exist
const logsDir = path.dirname(config.logging.file);
if (!fs.existsSync(logsDir)) {
    fs.mkdirSync(logsDir, { recursive: true });
}

// Setup logging
const winston = require('winston');
const logger = winston.createLogger({
    level: config.logging.level,
    format: winston.format.combine(
        winston.format.timestamp(),
        winston.format.errors({ stack: true }),
        winston.format.json()
    ),
    transports: [
        new winston.transports.File({
            filename: config.logging.file,
            maxsize: config.logging.maxSize,
            maxFiles: config.logging.maxFiles
        }),
        new winston.transports.Console({
            format: winston.format.combine(
                winston.format.colorize(),
                winston.format.simple()
            )
        })
    ]
});

// Global error handlers
process.on('uncaughtException', (error) => {
    logger.error('Uncaught Exception:', error);
    process.exit(1);
});

process.on('unhandledRejection', (reason, promise) => {
    logger.error('Unhandled Rejection at:', promise, 'reason:', reason);
    process.exit(1);
});

async function main() {
    console.log('🚀 Starting Paxeer Oracle Network Worker...');
    console.log('=' * 60);
    
    // Display configuration
    console.log('📋 Configuration:');
    console.log(`   Environment: ${config.environment}`);
    console.log(`   API Port: ${config.apiPort}`);
    console.log(`   WebSocket Port: ${config.wsPort}`);
    console.log(`   Batch Size: ${config.batchSize}`);
    console.log(`   ScyllaDB Hosts: ${config.scyllaHosts.join(', ')}`);
    console.log('');
    
    // Display contract addresses
    console.log('📋 Oracle Contracts:');
    console.log(`   Transaction Oracle: ${config.contracts.transactionOracle}`);
    console.log(`   Price Oracle: ${config.contracts.priceOracle}`);
    console.log(`   Liquidity Oracle: ${config.contracts.liquidityOracle}`);
    console.log('');
    
    // Validate contract addresses
    const addressRegex = /^0x[a-fA-F0-9]{40}$/;
    const contracts = Object.entries(config.contracts);
    
    for (const [name, address] of contracts) {
        if (!addressRegex.test(address)) {
            console.error(`❌ Invalid contract address for ${name}: ${address}`);
            console.error('   Please run the deployment script first or check your configuration');
            process.exit(1);
        }
    }
    
    // Check if ScyllaDB is available
    console.log('🔍 Checking ScyllaDB connection...');
    const cassandra = require('cassandra-driver');
    const testClient = new cassandra.Client({
        contactPoints: config.scyllaHosts,
        localDataCenter: config.datacenter
    });
    
    try {
        await testClient.connect();
        await testClient.execute('SELECT now() FROM system.local');
        console.log('✅ ScyllaDB connection successful');
        await testClient.shutdown();
    } catch (error) {
        console.error('❌ ScyllaDB connection failed:', error.message);
        console.error('   Make sure ScyllaDB is running and accessible');
        console.error('   Installation: https://docs.scylladb.com/getting-started/');
        process.exit(1);
    }
    
    // Initialize worker
    const worker = new OracleNetworkWorker(config);
    
    // Graceful shutdown handlers
    const shutdown = async (signal) => {
        logger.info(`Received ${signal}, shutting down gracefully...`);
        await worker.shutdown();
        process.exit(0);
    };
    
    process.on('SIGTERM', () => shutdown('SIGTERM'));
    process.on('SIGINT', () => shutdown('SIGINT'));
    
    // Start the worker
    try {
        await worker.initialize();
        
        console.log('🎉 Oracle Network Worker is running!');
        console.log('=' * 60);
        console.log('🌐 API Endpoints:');
        console.log(`   Health Check: http://localhost:${config.apiPort}/health`);
        console.log(`   Network Overview: http://localhost:${config.apiPort}/api/overview`);
        console.log(`   Token Prices: http://localhost:${config.apiPort}/api/prices/{token}`);
        console.log(`   Pool Metrics: http://localhost:${config.apiPort}/api/pools/{pool}`);
        console.log(`   Active Alerts: http://localhost:${config.apiPort}/api/alerts`);
        console.log('');
        console.log('🔌 WebSocket:');
        console.log(`   Connect to: ws://localhost:${config.wsPort}`);
        console.log('   Real-time events: transaction_update, price_update, liquidity_update, consensus_reached, alert');
        console.log('');
        console.log('📊 Monitoring:');
        console.log(`   Queue Size: ${worker.processingQueue?.length || 0}`);
        console.log(`   Connected Clients: ${worker.connectedClients?.size || 0}`);
        console.log('');
        console.log('Press Ctrl+C to stop the worker');
        
        // Keep the process alive
        process.stdin.resume();
        
    } catch (error) {
        logger.error('Failed to start worker:', error);
        process.exit(1);
    }
}

// ASCII Art Header
console.log(`
██████╗  █████╗ ██╗  ██╗███████╗███████╗██████╗ 
██╔══██╗██╔══██╗╚██╗██╔╝██╔════╝██╔════╝██╔══██╗
██████╔╝███████║ ╚███╔╝ █████╗  █████╗  ██████╔╝
██╔═══╝ ██╔══██║ ██╔██╗ ██╔══╝  ██╔══╝  ██╔══██╗
██║     ██║  ██║██╔╝ ██╗███████╗███████╗██║  ██║
╚═╝     ╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝

 ██████╗ ██████╗  █████╗  ██████╗██╗     ███████╗
██╔═══██╗██╔══██╗██╔══██╗██╔════╝██║     ██╔════╝
██║   ██║██████╔╝███████║██║     ██║     █████╗  
██║   ██║██╔══██╗██╔══██║██║     ██║     ██╔══╝  
╚██████╔╝██║  ██║██║  ██║╚██████╗███████╗███████╗
 ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝╚══════╝╚══════╝

        Distributed Oracle Network Worker
           Powered by ScyllaDB
`);

// Run the main function
main().catch(console.error);
