-- Paxeer Oracle Network - ScyllaDB Schema
-- Optimized for high-throughput time-series data storage

-- Create keyspace for oracle data
CREATE KEYSPACE IF NOT EXISTS paxeer_oracles
WITH REPLICATION = {
    'class': 'NetworkTopologyStrategy',
    'datacenter1': 3
}
AND DURABLE_WRITES = true;

USE paxeer_oracles;

-- =====================================================
-- TRANSACTION ORACLE TABLES
-- =====================================================

-- Main transaction metrics table
CREATE TABLE IF NOT EXISTS transaction_metrics (
    oracle_address text,
    data_key text,
    timestamp timestamp,
    reporter_address text,
    value bigint,
    data_hash text,
    validated boolean,
    consensus_reached boolean,
    block_number bigint,
    PRIMARY KEY ((oracle_address, data_key), timestamp, reporter_address)
) WITH CLUSTERING ORDER BY (timestamp DESC, reporter_address ASC)
AND COMPACTION = {
    'class': 'TimeWindowCompactionStrategy',
    'compaction_window_unit': 'HOURS',
    'compaction_window_size': 1
}
AND GC_GRACE_SECONDS = 86400; -- 1 day

-- Network health snapshots
CREATE TABLE IF NOT EXISTS network_health (
    date date,
    timestamp timestamp,
    health_score int,
    status text,
    tps bigint,
    avg_gas_used bigint,
    success_rate int,
    pending_txs int,
    block_time int,
    mempool_size int,
    congestion_level int,
    PRIMARY KEY (date, timestamp)
) WITH CLUSTERING ORDER BY (timestamp DESC)
AND COMPACTION = {
    'class': 'TimeWindowCompactionStrategy',
    'compaction_window_unit': 'DAYS',
    'compaction_window_size': 1
};

-- Real-time alerts
CREATE TABLE IF NOT EXISTS transaction_alerts (
    alert_id uuid,
    timestamp timestamp,
    alert_type text,
    severity text,
    message text,
    affected_metrics set<text>,
    resolved boolean,
    resolved_at timestamp,
    PRIMARY KEY (alert_id)
) WITH DEFAULT_TIME_TO_LIVE = 2592000; -- 30 days TTL

-- =====================================================
-- PRICE ORACLE TABLES
-- =====================================================

-- Token price history
CREATE TABLE IF NOT EXISTS token_prices (
    token_address text,
    timestamp timestamp,
    reporter_address text,
    price bigint,
    volume_24h bigint,
    liquidity bigint,
    market_cap bigint,
    price_change_24h bigint,
    data_hash text,
    validated boolean,
    PRIMARY KEY ((token_address), timestamp, reporter_address)
) WITH CLUSTERING ORDER BY (timestamp DESC, reporter_address ASC)
AND COMPACTION = {
    'class': 'TimeWindowCompactionStrategy',
    'compaction_window_unit': 'HOURS',
    'compaction_window_size': 1
};

-- Trading pair data
CREATE TABLE IF NOT EXISTS trading_pairs (
    pair_id text,
    timestamp timestamp,
    reporter_address text,
    token0 text,
    token1 text,
    price bigint,
    volume_24h bigint,
    liquidity bigint,
    fees_24h bigint,
    data_hash text,
    validated boolean,
    PRIMARY KEY ((pair_id), timestamp, reporter_address)
) WITH CLUSTERING ORDER BY (timestamp DESC, reporter_address ASC);

-- Market sentiment data
CREATE TABLE IF NOT EXISTS market_sentiment (
    date date,
    timestamp timestamp,
    fear_greed_index int,
    volatility_index bigint,
    liquidity_index bigint,
    total_market_cap bigint,
    total_volume_24h bigint,
    dominant_trend text,
    PRIMARY KEY (date, timestamp)
) WITH CLUSTERING ORDER BY (timestamp DESC);

-- Price alerts and anomalies
CREATE TABLE IF NOT EXISTS price_alerts (
    token_address text,
    alert_id uuid,
    timestamp timestamp,
    alert_type text,
    current_price bigint,
    threshold_price bigint,
    percentage_change decimal,
    volume_spike boolean,
    liquidity_warning boolean,
    PRIMARY KEY ((token_address), timestamp, alert_id)
) WITH CLUSTERING ORDER BY (timestamp DESC, alert_id ASC)
AND DEFAULT_TIME_TO_LIVE = 2592000; -- 30 days TTL

-- =====================================================
-- LIQUIDITY ORACLE TABLES
-- =====================================================

-- Pool metrics history
CREATE TABLE IF NOT EXISTS pool_metrics (
    pool_address text,
    timestamp timestamp,
    reporter_address text,
    token0 text,
    token1 text,
    tvl bigint,
    volume_24h bigint,
    fees_24h bigint,
    apr int,
    utilization int,
    impermanent_loss int,
    data_hash text,
    validated boolean,
    PRIMARY KEY ((pool_address), timestamp, reporter_address)
) WITH CLUSTERING ORDER BY (timestamp DESC, reporter_address ASC)
AND COMPACTION = {
    'class': 'TimeWindowCompactionStrategy',
    'compaction_window_unit': 'HOURS',
    'compaction_window_size': 2
};

-- Protocol aggregated data
CREATE TABLE IF NOT EXISTS protocol_metrics (
    protocol_name text,
    timestamp timestamp,
    total_tvl bigint,
    total_volume_24h bigint,
    total_fees_24h bigint,
    average_apr int,
    active_users_24h int,
    total_transactions_24h int,
    pool_count int,
    PRIMARY KEY ((protocol_name), timestamp)
) WITH CLUSTERING ORDER BY (timestamp DESC);

-- Yield farming data
CREATE TABLE IF NOT EXISTS yield_farms (
    farm_address text,
    timestamp timestamp,
    reporter_address text,
    farm_apr int,
    farm_tvl bigint,
    reward_rate bigint,
    staking_ratio int,
    reward_token text,
    base_token text,
    data_hash text,
    validated boolean,
    PRIMARY KEY ((farm_address), timestamp, reporter_address)
) WITH CLUSTERING ORDER BY (timestamp DESC, reporter_address ASC);

-- Liquidity risk assessments
CREATE TABLE IF NOT EXISTS risk_assessments (
    pool_address text,
    assessment_id uuid,
    timestamp timestamp,
    risk_score int,
    risk_tier text,
    risk_factors set<text>,
    utilization_risk int,
    impermanent_loss_risk int,
    liquidity_risk int,
    apr_risk int,
    PRIMARY KEY ((pool_address), timestamp, assessment_id)
) WITH CLUSTERING ORDER BY (timestamp DESC, assessment_id ASC);

-- =====================================================
-- CROSS-ORACLE TABLES
-- =====================================================

-- Oracle reporter reputation tracking
CREATE TABLE IF NOT EXISTS reporter_reputation (
    oracle_address text,
    reporter_address text,
    timestamp timestamp,
    reputation_score int,
    total_reports bigint,
    accurate_reports bigint,
    stake_amount bigint,
    last_report timestamp,
    is_active boolean,
    PRIMARY KEY ((oracle_address, reporter_address), timestamp)
) WITH CLUSTERING ORDER BY (timestamp DESC);

-- Consensus data aggregation
CREATE TABLE IF NOT EXISTS consensus_data (
    oracle_address text,
    data_key text,
    timestamp timestamp,
    consensus_value bigint,
    reporter_count int,
    deviation_threshold int,
    validation_status text,
    participating_reporters set<text>,
    PRIMARY KEY ((oracle_address, data_key), timestamp)
) WITH CLUSTERING ORDER BY (timestamp DESC);

-- System-wide events and logs
CREATE TABLE IF NOT EXISTS oracle_events (
    event_id uuid,
    timestamp timestamp,
    oracle_address text,
    event_type text,
    reporter_address text,
    data_key text,
    event_data map<text, text>,
    block_number bigint,
    transaction_hash text,
    PRIMARY KEY ((oracle_address), timestamp, event_id)
) WITH CLUSTERING ORDER BY (timestamp DESC, event_id ASC)
AND COMPACTION = {
    'class': 'TimeWindowCompactionStrategy',
    'compaction_window_unit': 'DAYS',
    'compaction_window_size': 7
};

-- =====================================================
-- MATERIALIZED VIEWS FOR FAST QUERIES
-- =====================================================

-- Latest token prices view
CREATE MATERIALIZED VIEW IF NOT EXISTS latest_token_prices AS
SELECT token_address, timestamp, price, volume_24h, liquidity, market_cap, price_change_24h
FROM token_prices
WHERE token_address IS NOT NULL 
AND timestamp IS NOT NULL 
AND reporter_address IS NOT NULL
AND validated = true
PRIMARY KEY ((token_address), timestamp, reporter_address)
WITH CLUSTERING ORDER BY (timestamp DESC, reporter_address ASC);

-- Current pool metrics view
CREATE MATERIALIZED VIEW IF NOT EXISTS current_pool_metrics AS
SELECT pool_address, timestamp, tvl, volume_24h, apr, utilization, impermanent_loss
FROM pool_metrics
WHERE pool_address IS NOT NULL 
AND timestamp IS NOT NULL 
AND reporter_address IS NOT NULL
AND validated = true
PRIMARY KEY ((pool_address), timestamp, reporter_address)
WITH CLUSTERING ORDER BY (timestamp DESC, reporter_address ASC);

-- Active reporter view
CREATE MATERIALIZED VIEW IF NOT EXISTS active_reporters AS
SELECT oracle_address, reporter_address, timestamp, reputation_score, total_reports, accurate_reports
FROM reporter_reputation
WHERE oracle_address IS NOT NULL 
AND reporter_address IS NOT NULL 
AND timestamp IS NOT NULL
AND is_active = true
PRIMARY KEY ((oracle_address), reputation_score, reporter_address, timestamp)
WITH CLUSTERING ORDER BY (reputation_score DESC, reporter_address ASC, timestamp DESC);

-- =====================================================
-- INDEXES FOR COMMON QUERIES
-- =====================================================

-- Index for querying by timestamp ranges
CREATE INDEX IF NOT EXISTS transaction_metrics_timestamp_idx 
ON transaction_metrics (timestamp);

CREATE INDEX IF NOT EXISTS token_prices_timestamp_idx 
ON token_prices (timestamp);

CREATE INDEX IF NOT EXISTS pool_metrics_timestamp_idx 
ON pool_metrics (timestamp);

-- Index for validation status
CREATE INDEX IF NOT EXISTS validated_data_idx 
ON transaction_metrics (validated);

CREATE INDEX IF NOT EXISTS validated_prices_idx 
ON token_prices (validated);

-- =====================================================
-- USER-DEFINED FUNCTIONS
-- =====================================================

-- Calculate percentage change
CREATE OR REPLACE FUNCTION percentage_change(old_val bigint, new_val bigint)
RETURNS NULL ON NULL INPUT
RETURNS decimal
LANGUAGE java
AS '
    if (old_val == 0) return new java.math.BigDecimal(0);
    return new java.math.BigDecimal((new_val - old_val) * 100.0 / old_val);
';

-- Calculate average with null safety
CREATE OR REPLACE FUNCTION safe_average(values list<bigint>)
RETURNS NULL ON NULL INPUT
RETURNS bigint
LANGUAGE java
AS '
    if (values.isEmpty()) return 0L;
    long sum = 0;
    for (Long val : values) {
        if (val != null) sum += val;
    }
    return sum / values.size();
';

-- =====================================================
-- INITIAL DATA SETUP
-- =====================================================

-- Insert initial oracle configuration
INSERT INTO oracle_events (event_id, timestamp, oracle_address, event_type, event_data) VALUES (
    uuid(),
    toTimestamp(now()),
    'system',
    'SCHEMA_INITIALIZED',
    {'version': '1.0.0', 'features': 'time_series_optimized'}
);
