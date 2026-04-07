const { setTickCache } = require('../redis');
const db = require('../db');

/**
 * Shared Tick Processing Service
 * 
 * Centralizes the logic for handling incoming stock ticks to ensure consistency
 * and performance across both API routes and background jobs (ZerodhaTicker).
 */

// ── Bulk Insert Queue to fix DB connection exhaustion ──
const tickBuffer = [];

setInterval(() => {
    if (tickBuffer.length === 0) return;
    const batch = [...tickBuffer];
    tickBuffer.length = 0; // Clear immediately
    
    let values = [];
    let params = [];
    let pi = 1;

    for (const b of batch) {
        values.push(`(NOW(), $${pi++}, $${pi++}, $${pi++}, $${pi++}, $${pi++}, $${pi++})`);
        params.push(b.symbol, b.exchange, b.ltp, b.volume, b.bid || null, b.ask || null);
    }

    db.query(`INSERT INTO price_ticks (time, symbol, exchange, ltp, volume, bid, ask) VALUES ${values.join(',')}`, params)
        .catch(err => {
            // console.warn('[InternalData] Delayed batch insert error (silent):', err.message);
        });
}, 3000); // Flush every 3 seconds

async function processTick(wss, tickData) {
    const { symbol, exchange, ltp, volume, bid, ask } = tickData;

    // 1. Update Redis/In-memory Cache (Fast)
    try {
        await setTickCache(symbol, {
            symbol, exchange, ltp, volume, bid, ask,
            timestamp: new Date().toISOString(),
        });
    } catch (e) {
        // Non-fatal cache error
    }

    // 2. Broadcast to WebSocket Clients (Fast)
    if (wss) {
        const payload = JSON.stringify({
            type: 'TICK',
            symbol, ltp, volume,
            change: 0, change_percent: 0,
            timestamp: new Date().toISOString(),
        });

        wss.clients.forEach((client) => {
            if (client.readyState === 1 /* WebSocket.OPEN */) {
                client.send(payload);
            }
        });
    }

    // 3. Buffer Database Insert (Prevents Neon timeout crashes on tick burst)
    tickBuffer.push({ symbol, exchange, ltp, volume, bid, ask });

    return true;
}

module.exports = { processTick };
