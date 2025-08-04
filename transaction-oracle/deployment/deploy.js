const { ethers } = require('hardhat');

/**
 * Deploy Transaction Oracle to Paxeer Network
 * Monitors network transaction metrics: TPS, gas usage, success rates, block times
 */
async function deployTransactionOracle() {
    console.log("📊 Deploying Transaction Oracle to Paxeer Network...");
    console.log("");
    
    try {
        // Get deployer account
        const [deployer] = await ethers.getSigners();
        const deployerAddress = await deployer.getAddress();
        
        console.log("🔑 Deploying with account:", deployerAddress);
        
        // Check balance
        const balance = await deployer.provider.getBalance(deployerAddress);
        console.log("💰 Account balance:", ethers.formatEther(balance), "ETH");
        
        // Get network info
        const network = await deployer.provider.getNetwork();
        console.log("🌐 Network:", network.name || "Unknown", `(Chain ID: ${network.chainId})`);
        console.log("");
        
        // Deploy Transaction Oracle
        console.log("🚀 Deploying TransactionOracle contract...");
        
        const TransactionOracle = await ethers.getContractFactory('TransactionOracle');
        
        // Deploy with API endpoint parameter (using deployer address as placeholder)
        const transactionOracle = await TransactionOracle.deploy(
            deployerAddress, // API endpoint (can be updated later)
            { 
                gasPrice: 0, // Sponsored gas on Paxeer
                gasLimit: 3000000 
            }
        );
        
        // Wait for deployment
        await transactionOracle.waitForDeployment();
        const contractAddress = await transactionOracle.getAddress();
        
        console.log("✅ TransactionOracle deployed successfully!");
        console.log("📍 Contract Address:", contractAddress);
        console.log("");
        
        // Verify contract automatically
        console.log("🔍 Verifying contract on explorer...");
        try {
            await hre.run("verify:verify", {
                address: contractAddress,
                constructorArguments: [deployerAddress],
                contract: "contracts/TransactionOracle.sol:TransactionOracle"
            });
            console.log("✅ Contract verified successfully!");
        } catch (verifyError) {
            console.log("⚠️  Verification failed:", verifyError.message);
            console.log("   You can verify manually with:");
            console.log(`   npx hardhat verify --network paxeer-network ${contractAddress} "${deployerAddress}"`);
        }
        
        console.log("");
        
        // Setup initial configuration
        console.log("⚙️  Setting up initial configuration...");
        
        try {
            // Add deployer as initial reporter
            const addReporterTx = await transactionOracle.addReporter(
                deployerAddress,
                ethers.parseEther("1.0"), // 1 ETH minimum stake
                { gasPrice: 0 }
            );
            await addReporterTx.wait();
            console.log("✅ Added deployer as initial reporter");
            
            // Test data reporting
            const testTx = await transactionOracle.reportTransactionData(
                150, // TPS
                21000, // Average gas used
                98, // Success rate (98%)
                45, // Pending transactions
                2, // Block time (2 seconds)
                123, // Mempool size
                { gasPrice: 0 }
            );
            await testTx.wait();
            console.log("✅ Submitted test transaction data");
            
        } catch (setupError) {
            console.log("⚠️  Initial setup failed:", setupError.message);
            console.log("   Manual setup may be required");
        }
        
        console.log("");
        
        // Display integration information
        console.log("🔌 Integration Information:");
        console.log("=" + "=".repeat(50));
        console.log(`Contract Address: ${contractAddress}`);
        console.log(`Network: Paxeer (Chain ID: ${network.chainId})`);
        console.log(`Explorer: http://0x4e45425e.explorer.aurora-cloud.dev/address/${contractAddress}`);
        console.log("");
        
        console.log("📊 Available Metrics:");
        console.log("   • NETWORK_TPS - Transactions per second");
        console.log("   • AVG_GAS_USED - Average gas consumption");
        console.log("   • SUCCESS_RATE - Transaction success percentage");
        console.log("   • PENDING_TXS - Pending transaction count");
        console.log("   • BLOCK_TIME - Average block time");
        console.log("   • MEMPOOL_SIZE - Mempool transaction count");
        console.log("");
        
        console.log("🔧 Usage Examples:");
        console.log("```javascript");
        console.log("// Get current TPS");
        console.log(`const oracle = new ethers.Contract("${contractAddress}", ABI, provider);`);
        console.log(`const tps = await oracle.getCurrentValue(ethers.id("NETWORK_TPS"));`);
        console.log("console.log(`Current TPS: ${tps}`);");
        console.log("```");
        console.log("");
        
        // Save deployment info
        const deploymentInfo = {
            network: "Paxeer",
            chainId: network.chainId.toString(),
            contractAddress: contractAddress,
            deployerAddress: deployerAddress,
            deploymentTime: new Date().toISOString(),
            explorerUrl: `http://0x4e45425e.explorer.aurora-cloud.dev/address/${contractAddress}`,
            verificationStatus: "pending",
            metrics: [
                "NETWORK_TPS",
                "AVG_GAS_USED", 
                "SUCCESS_RATE",
                "PENDING_TXS",
                "BLOCK_TIME",
                "MEMPOOL_SIZE"
            ]
        };
        
        const fs = require('fs');
        fs.writeFileSync('../deployment-info.json', JSON.stringify(deploymentInfo, null, 2));
        
        console.log("💾 Deployment info saved to deployment-info.json");
        console.log("");
        console.log("🎉 Transaction Oracle deployment complete!");
        console.log("   Ready to monitor Paxeer network transaction metrics");
        
        return {
            contract: transactionOracle,
            address: contractAddress,
            deploymentInfo
        };
        
    } catch (error) {
        console.error("❌ Deployment failed:", error);
        throw error;
    }
}

// Run deployment if called directly
if (require.main === module) {
    deployTransactionOracle()
        .then(() => process.exit(0))
        .catch((error) => {
            console.error(error);
            process.exit(1);
        });
}

module.exports = deployTransactionOracle;
