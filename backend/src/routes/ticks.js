const express = require('express');
const router = express.Router();
const db = require('../db');
const Joi = require('joi');
const validate = require('../middleware/validate');
const { getTickCache, getSnapshotCache, setTickCache } = require('../redis');
const { processTick } = require('../services/internalDataService');
const { getMarketStatus } = require('../utils/marketHours');

// ── Schemas ─────────────────────────────────────────────────
const tickSchema = {
  body: Joi.object({
    symbol: Joi.string().required(),
    exchange: Joi.string().default('NSE'),
    ltp: Joi.number().required(),
    volume: Joi.number().default(0),
    bid: Joi.number().allow(null).default(null),
    ask: Joi.number().allow(null).default(null),
  }),
};

// ── Routes ──────────────────────────────────────────────────

// POST /ticks - Ingest tick from Kite websocket or simulator
router.post('/', validate(tickSchema), async (req, res, next) => {
  try {
    const { symbol, exchange, ltp, volume, bid, ask } = req.body;

    // Process Tick (Cache + WS + Async DB)
    await processTick(req.wss, { symbol, exchange, ltp, volume, bid, ask });

    res.status(201).json({ data: { success: true } });
  } catch (err) {
    next(err);
  }
});

// GET /ticks/snapshot - Get latest price for all symbols
// Live mode: serve from Redis cache. Closed: query last known from DB.
router.get('/snapshot', async (req, res, next) => {
    try {
        const marketStatus = getMarketStatus();

        // During live hours, try Redis/memory cache first
        if (marketStatus.is_open) {
            const cached = await getSnapshotCache();
            if (cached && Object.keys(cached).length > 0) {
                const data = Object.values(cached).map(t => ({
                    symbol: t.symbol,
                    exchange: t.exchange || 'NSE',
                    ltp: t.ltp,
                    volume: t.volume,
                    time: t.timestamp || t.cached_at,
                }));
                return res.json({
                    data,
                    market_status: marketStatus,
                    source: 'live_cache',
                });
            }
        }

        // Fallback: query last known price from database or fetch explicitly from Kite
        try {
            let ltpMap = {};
            if (process.env.ACTIVE_BROKER === 'zerodha' && process.env.ZERODHA_API_KEY && process.env.ZERODHA_ACCESS_TOKEN) {
                try {
                    const { KiteConnect } = require('kiteconnect');
                    const kite = new KiteConnect({ api_key: process.env.ZERODHA_API_KEY });
                    kite.setAccessToken(process.env.ZERODHA_ACCESS_TOKEN);
                    const fundRes = await db.query('SELECT symbol FROM fundamentals');
                    const symbols = fundRes.rows.map(r => `NSE:${r.symbol}`);
                    if (symbols.length > 0) {
                        const ltpData = await kite.getLTP(symbols);
                        for (const key of Object.keys(ltpData)) {
                             ltpMap[key.replace('NSE:', '')] = ltpData[key].last_price;
                        }
                    }
                } catch(e) {
                    console.warn('[Ticks] Fallback Zerodha Kite getLTP failed:', e.message);
                }
            }

            const query = `
                SELECT DISTINCT ON (symbol) 
                    symbol, exchange, close as ltp, volume, time
                FROM price_candles
                ORDER BY symbol, time DESC
            `;
            const result = await db.query(query);
            const dbData = result.rows;
            
            const fundRes = await db.query('SELECT symbol FROM fundamentals');
            const data = fundRes.rows.map(r => {
                 const dbRow = dbData.find(d => d.symbol === r.symbol);
                 return {
                     symbol: r.symbol,
                     exchange: 'NSE',
                     ltp: ltpMap[r.symbol] || (dbRow ? dbRow.ltp : 0.0),
                     volume: dbRow ? dbRow.volume : 0,
                     time: new Date().toISOString()
                 };
            });

            res.json({
                data,
                market_status: marketStatus,
                source: Object.keys(ltpMap).length > 0 ? 'zerodha_fallback' : (marketStatus.is_open ? 'database_fallback' : 'historical'),
            });
        } catch (dbErr) {
            console.warn('[Ticks] DB fallback failed, returning empty snapshot.', dbErr.message);
            res.json({
                data: [],
                market_status: marketStatus,
                source: 'offline_fallback',
            });
        }
    } catch (err) {
        next(err);
    }
});

// GET /ticks/live/:symbol - Get live cached tick for a single symbol
router.get('/live/:symbol', async (req, res, next) => {
    try {
        const symbol = req.params.symbol.toUpperCase();
        const marketStatus = getMarketStatus();

        // Try Redis cache
        const cached = await getTickCache(symbol);
        if (cached) {
            return res.json({
                data: cached,
                market_status: marketStatus,
                source: 'live_cache',
            });
        }

        // Fallback to DB
        const query = `
            SELECT symbol, exchange, close as ltp, volume, time
            FROM price_candles
            WHERE symbol = $1
            ORDER BY time DESC
            LIMIT 1
        `;
        const result = await db.query(query, [symbol]);

        if (result.rows.length === 0) {
            return res.status(404).json({
                error: 'NOT_FOUND',
                message: `No price data for ${symbol}`,
                market_status: marketStatus,
            });
        }

        res.json({
            data: result.rows[0],
            market_status: marketStatus,
            source: 'historical',
        });
    } catch (err) {
        next(err);
    }
});

module.exports = router;
