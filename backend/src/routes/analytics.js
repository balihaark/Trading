const express = require('express');
const router = express.Router();
const db = require('../db');
const Joi = require('joi');
const validate = require('../middleware/validate');

// ── Schemas ─────────────────────────────────────────────────
const pnlQuerySchema = {
  query: Joi.object({
    symbol: Joi.string().default('RELIANCE'),
  }),
};

const sectorQuerySchema = {
  query: Joi.object({
    sector: Joi.string().max(64).optional(),
  }),
};

// ── Routes ──────────────────────────────────────────────────

// GET /analytics/pnl
// Shows the trend of closing prices over time
router.get('/pnl', validate(pnlQuerySchema), async (req, res, next) => {
    try {
        const symbol = req.query.symbol.toUpperCase();
        const query = `
            SELECT 
                time::date AS date, 
                (array_agg(close ORDER BY time DESC))[1] AS daily_pnl 
            FROM price_candles 
            WHERE symbol = $1 
            GROUP BY 1 
            ORDER BY 1 ASC LIMIT 30
        `;
        const result = await db.query(query, [symbol]);
        res.json({ data: result.rows });
    } catch (err) {
        next(err);
    }
});

// GET /analytics/volume?sector=Finance
// Shows volume distribution from current/historical candles
router.get('/volume', validate(sectorQuerySchema), async (req, res, next) => {
    try {
        const { sector } = req.query;

        // First try real volume from price_candles (last 7 days)
        let query, params;
        if (sector) {
            query = `
                SELECT pc.symbol, COALESCE(sum(pc.volume), 0) as total_volume
                FROM price_candles pc
                INNER JOIN fundamentals f ON UPPER(f.symbol) = UPPER(pc.symbol)
                WHERE pc.time >= now() - interval '7 days'
                  AND LOWER(f.sector) = LOWER($1)
                GROUP BY pc.symbol
                ORDER BY total_volume DESC LIMIT 15
            `;
            params = [sector];
        } else {
            query = `
                SELECT symbol, COALESCE(sum(volume), 0) as total_volume
                FROM price_candles
                WHERE time >= now() - interval '7 days'
                GROUP BY symbol
                ORDER BY total_volume DESC LIMIT 25
            `;
            params = [];
        }

        const result = await db.query(query, params);

        // If price_candles has no data, fall back to fundamentals table
        if (result.rows.length === 0) {
            const fallback = await db.query(
                `SELECT symbol, 0 as total_volume FROM fundamentals ORDER BY symbol LIMIT 25`
            );
            return res.json({ data: fallback.rows });
        }

        res.json({ data: result.rows });
    } catch (err) {
        next(err);
    }
});


// GET /analytics/behavior
// Now summarizes backend health/stats since trades are live-only
router.get('/behavior', async (req, res, next) => {
    try {
        const query = `
            SELECT 
                (SELECT count(*) FROM price_candles) as total_data_points,
                (SELECT count(*) FROM fundamentals) as symbols_tracked,
                (SELECT count(*) FROM users) as active_users
        `;
        const result = await db.query(query);
        res.json({ data: {
            ...result.rows[0],
            status: 'LIVE_ZERODHA_SYNC',
            uptime: Math.floor(process.uptime())
        }});
    } catch (err) {
        next(err);
    }
});

// GET /analytics/distribution
// Professional view: Portfolio / Sector distribution based on tracked caps
router.get('/distribution', validate(sectorQuerySchema), async (req, res, next) => {
    try {
        const { sector } = req.query;
        let query, params;
        if (sector) {
            query = `
                SELECT symbol, market_cap as volume
                FROM fundamentals
                WHERE LOWER(sector) = LOWER($1)
                ORDER BY market_cap DESC LIMIT 5
            `;
            params = [sector];
        } else {
            query = `
                SELECT sector as symbol, SUM(market_cap) as volume
                FROM fundamentals
                GROUP BY sector
                ORDER BY volume DESC LIMIT 5
            `;
            params = [];
        }
        const result = await db.query(query, params);
        res.json({ data: result.rows });
    } catch (err) {
        next(err);
    }
});


// GET /analytics/trending
// Fetches the top tracked symbols with their basic stats
router.get('/trending', async (req, res, next) => {
    try {
        const query = `
            SELECT 
                f.symbol, f.company_name, f.sector,
                (SELECT close FROM price_candles WHERE symbol = f.symbol ORDER BY time DESC LIMIT 1) as ltp,
                (SELECT (close - open)/open * 100 FROM price_candles WHERE symbol = f.symbol ORDER BY time DESC LIMIT 1) as change_percent
            FROM fundamentals f
            WHERE f.instrument_token IS NOT NULL
            ORDER BY change_percent DESC NULLS LAST
            LIMIT 105
        `;
        const result = await db.query(query);
        let rows = result.rows;

        let ltpMap = {};
        if (process.env.ACTIVE_BROKER === 'zerodha' && process.env.ZERODHA_API_KEY && process.env.ZERODHA_ACCESS_TOKEN) {
            try {
                const { KiteConnect } = require('kiteconnect');
                const kite = new KiteConnect({ api_key: process.env.ZERODHA_API_KEY });
                kite.setAccessToken(process.env.ZERODHA_ACCESS_TOKEN);
                const symbols = rows.map(r => `NSE:${r.symbol}`);
                if (symbols.length > 0) {
                    const ltpData = await kite.getLTP(symbols);
                    for (const key of Object.keys(ltpData)) {
                         ltpMap[key.replace('NSE:', '')] = ltpData[key].last_price;
                    }
                }
            } catch(e) {
                console.warn('[Analytics] Fallback Zerodha getLTP failed:', e.message);
            }
        }

        rows = rows.map(r => ({
            ...r,
            ltp: ltpMap[r.symbol] || parseFloat(r.ltp || 0),
            change_percent: parseFloat(r.change_percent || 0)
        }));

        res.json({ data: rows });
    } catch (dbErr) {
        console.warn('[Analytics] DB fallback failed for trending, returning offline mock list.', dbErr.message);
        res.json({
            data: [
                { symbol: 'RELIANCE', company_name: 'Reliance Industries', sector: 'Energy', ltp: 0.0, change_percent: 0.0 },
                { symbol: 'TCS', company_name: 'Tata Consultancy Services', sector: 'IT', ltp: 0.0, change_percent: 0.0 },
                { symbol: 'INFY', company_name: 'Infosys', sector: 'IT', ltp: 0.0, change_percent: 0.0 },
                { symbol: 'HDFCBANK', company_name: 'HDFC Bank', sector: 'Finance', ltp: 0.0, change_percent: 0.0 },
                { symbol: 'ICICIBANK', company_name: 'ICICI Bank', sector: 'Finance', ltp: 0.0, change_percent: 0.0 }
            ]
        });
    }
});

module.exports = router;
