const db = require('../db');
let KiteConnect;
try {
  KiteConnect = require('kiteconnect').KiteConnect;
} catch (e) {
  console.warn("KiteConnect missing, zerodha sync may fail.");
}

const NIFTY_100_SYMBOLS = [
    // Nifty 50
    'RELIANCE', 'TCS', 'HDFCBANK', 'ICICIBANK', 'INFY', 
    'ITC', 'SBIN', 'BHARTIARTL', 'BAJFINANCE', 'LARSEN',
    'KOTAKBANK', 'HINDUNILVR', 'AXISBANK', 'MARUTI', 'SUNPHARMA',
    'TITAN', 'ULTRACEMCO', 'TATAMOTORS', 'NTPC', 'BAJAJFINSV',
    'TATASTEEL', 'POWERGRID', 'ASIANPAINT', 'M&M', 'HCLTECH',
    'ADANIENT', 'ADANIPORTS', 'NESTLEIND', 'ONGC', 'TECHM',
    'WIPRO', 'COALINDIA', 'HINDALCO', 'GRASIM', 'BAJAJ-AUTO',
    'JSWSTEEL', 'INDUSINDBK', 'DRREDDY', 'CIPLA', 'APOLLOHOSP',
    'TATACONSUM', 'BRITANNIA', 'DIVISLAB', 'EICHERMOT', 'HEROMOTOCO',
    'BPCL', 'UPL', 'SHREECEM', 'SBILIFE', 'HDFCLIFE',
    // Nifty Next 50
    'ADANIGREEN', 'ADANIPOWER', 'ATGL', 'AMBUJACEM', 'DMART',
    'BANKBARODA', 'BEL', 'CANBK', 'CHOLAFIN', 'DLF',
    'GAIL', 'GODREJCP', 'HAL', 'HAVELLS', 'INDIGO',
    'IOC', 'IRCTC', 'JSWENERGY', 'LTIM', 'LICI',
    'MINDTREE', 'MUTHOOTFIN', 'PAGEIND', 'PIIND', 'PNB',
    'PIDILITIND', 'SIEMENS', 'SRF', 'TATAPOWER', 'TRENT',
    'VBL', 'VEDL', 'ZOMATO', 'ABBOTINDIA', 'AUSMALL',
    'BANDHANBNK', 'BERGEPAINT', 'BIOCON', 'COLPAL', 'DABUR',
    'ICICIPRULI', 'IDFCFIRSTB', 'INDUSTOWER', 'JINDALSTEL', 'MARICO',
    'MPHASIS', 'NMDC', 'PGHH', 'SBICARD', 'TATAELXSI'
];

async function syncInstruments() {
    if (process.env.ACTIVE_BROKER !== 'zerodha') {
        console.log('[SyncInstruments] ACTIVE_BROKER is not zerodha. Skipping sync.');
        return;
    }

    const apiKey = process.env.ZERODHA_API_KEY;
    const accessToken = process.env.ZERODHA_ACCESS_TOKEN;

    if (!apiKey || !accessToken || !KiteConnect) {
        console.warn('[SyncInstruments] Missing API credentials or KiteConnect. Skipping sync.');
        return;
    }

    try {
        console.log('[SyncInstruments] Ensuring fundamentals table and instrument_token column exist...');
        await db.query(`
            CREATE TABLE IF NOT EXISTS fundamentals (
                symbol VARCHAR(32) PRIMARY KEY,
                company_name VARCHAR(255),
                sector VARCHAR(64),
                industry VARCHAR(128),
                market_cap BIGINT,
                pe_ratio NUMERIC(10,2),
                updated_at TIMESTAMPTZ DEFAULT NOW()
            );
        `);
        await db.query(`ALTER TABLE fundamentals ADD COLUMN IF NOT EXISTS instrument_token BIGINT;`);
    } catch (e) {
        console.warn('[SyncInstruments] Database migration fallback detected:', e.message);
        return; // If DB is totally off, skip sync gracefully
    }

    try {
        console.log('[SyncInstruments] Fetching all NSE instruments from Zerodha APIs...');
        const kite = new KiteConnect({ api_key: apiKey });
        kite.setAccessToken(accessToken);

        const instruments = await kite.getInstruments('NSE');
        console.log(`[SyncInstruments] Fetched ${instruments.length} total NSE instruments.`);

        const matchedInstruments = instruments.filter(inst => 
            NIFTY_100_SYMBOLS.includes(inst.tradingsymbol)
        );

        console.log(`[SyncInstruments] Filtered ${matchedInstruments.length} Nifty 100 instruments. Upserting to Database...`);

        for (const inst of matchedInstruments) {
            const query = `
                INSERT INTO fundamentals (symbol, company_name, sector, instrument_token, updated_at)
                VALUES ($1, $2, $3, $4, NOW())
                ON CONFLICT (symbol) DO UPDATE 
                SET company_name = EXCLUDED.company_name,
                    instrument_token = EXCLUDED.instrument_token,
                    updated_at = EXCLUDED.updated_at
            `;
            // Note: Since instrument definitions from Kite do not perfectly map to specific business sectors,
            // we will populate a dummy sector 'Nifty 50' if creating new rows. Existing rows' sectors will be preserved 
            // implicitly because ON CONFLICT DO UPDATE doesn't alter 'sector'.
            await db.query(query, [inst.tradingsymbol, inst.name || inst.tradingsymbol, 'Nifty 50', inst.instrument_token]);
        }

        console.log('[SyncInstruments] ✅ Synchronized successfully!');

    } catch (error) {
        console.error('[SyncInstruments] Failed to sync instruments:', error.message);
    }
}

module.exports = syncInstruments;
