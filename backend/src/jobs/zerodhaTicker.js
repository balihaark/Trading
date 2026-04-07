/**
 * Zerodha KiteTicker — Market-Hours-Aware Live Data Ingestion
 * 
 * Connects to Zerodha WebSocket ONLY during market hours (9:15–15:30 IST).
 * On each tick: stores in DB, updates Redis cache, broadcasts via WS.
 * Auto-disconnects at market close, auto-reconnects at market open.
 */

const { KiteTicker } = require('kiteconnect');
const http = require('http');
require('dotenv').config({ path: require('path').resolve(__dirname, '../../.env') });

const { isMarketOpen, onMarketEvent } = require('../utils/marketHours');
const { setTickCache, setSnapshotCache } = require('../redis');
const db = require('../db');
const { processTick } = require('../services/internalDataService');

// Remove top-level caching of API_KEY and ACCESS_TOKEN to support dynamic refreshes
const API_PORT = process.env.API_GATEWAY_PORT || 8000;

// ── Instrument Token Map ────────────────────────────────────
// Loaded dynamically from DB during startTicker()
let TOKENS = {};
let instrumentTokens = [];

// ── State ───────────────────────────────────────────────────
let ticker = null;
let isConnected = false;
const latestTicks = {}; // In-memory snapshot for broadcasting

// ── Lifecycle ───────────────────────────────────────────────

function canStart() {
    if (!process.env.ZERODHA_API_KEY || !process.env.ZERODHA_ACCESS_TOKEN) {
        console.warn('[ZerodhaTicker] Missing ZERODHA_API_KEY or ZERODHA_ACCESS_TOKEN. Skipping.');
        return false;
    }
    return true;
}

async function startTicker() {
    if (!canStart()) return;
    if (isConnected) {
        console.log('[ZerodhaTicker] Already connected. Skipping start.');
        return;
    }

    // Always attempt to connect immediately requested from user
    console.log('[ZerodhaTicker] Executing ticker unconditionally...');

    console.log('[ZerodhaTicker] Fetching dynamic instrument tokens from DB...');
    try {
        const result = await db.query('SELECT symbol, instrument_token FROM fundamentals WHERE instrument_token IS NOT NULL');
        if (result.rows.length === 0) {
            console.warn('[ZerodhaTicker] No instrument tokens found in DB. Did syncInstruments run?');
            return;
        }

        TOKENS = {};
        for (const row of result.rows) {
            TOKENS[row.instrument_token] = row.symbol;
        }
        instrumentTokens = Object.keys(TOKENS).map(Number);
        console.log(`[ZerodhaTicker] Loaded ${instrumentTokens.length} instruments to track.`);
    } catch (e) {
        console.error('[ZerodhaTicker] Failed to load instrument tokens:', e.message);
        return;
    }

    console.log('[ZerodhaTicker] Starting KiteTicker...');

    ticker = new KiteTicker({
        api_key: process.env.ZERODHA_API_KEY,
        access_token: process.env.ZERODHA_ACCESS_TOKEN,
    });

    ticker.connect();

    ticker.on('connect', () => {
        isConnected = true;
        console.log('[ZerodhaTicker] ✅ Connected. Subscribing to', instrumentTokens.length, 'instruments.');
        ticker.subscribe(instrumentTokens);
        ticker.setMode(ticker.modeFull, instrumentTokens);
    });

    ticker.on('ticks', async (ticks) => {
        for (const tick of ticks) {
            const symbol = TOKENS[tick.instrument_token];
            if (!symbol) continue;

            const tickData = {
                symbol,
                exchange: 'NSE',
                ltp: tick.last_price,
                volume: tick.volume_traded || 0,
                bid: tick.depth?.buy?.[0]?.price || null,
                ask: tick.depth?.sell?.[0]?.price || null,
                open: tick.ohlc?.open || null,
                high: tick.ohlc?.high || null,
                low: tick.ohlc?.low || null,
                close: tick.ohlc?.close || null,
                timestamp: new Date().toISOString(),
            };

            // 1. Store in-memory for snapshot
            latestTicks[symbol] = tickData;

            // 2. Process Tick directly (Bypasses HTTP POST overhead)
            // No 'await' here to keep the ticker loop moving as fast as possible
            processTick(null, {
                symbol: tickData.symbol,
                exchange: tickData.exchange,
                ltp: tickData.ltp,
                volume: tickData.volume,
                bid: tickData.bid,
                ask: tickData.ask,
            });
        }

        // 4. Update full snapshot cache (all symbols at once)
        try {
            await setSnapshotCache(latestTicks);
        } catch (e) { /* non-fatal */ }
    });

    ticker.on('disconnect', () => {
        isConnected = false;
        console.log('[ZerodhaTicker] Disconnected.');
    });

    ticker.on('error', (err) => {
        console.error('[ZerodhaTicker] Error:', err.message || err);
    });
}

function stopTicker() {
    if (ticker && isConnected) {
        console.log('[ZerodhaTicker] ⛔ Stopping ticker (market closed).');
        try { ticker.disconnect(); } catch (e) { /* ignore */ }
        isConnected = false;
        ticker = null;
    }
}

// ── Auto Market-Hours Scheduling ────────────────────────────

function init() {
    if (!canStart()) return;

    // Start unconditionally
    startTicker();

    // Auto-start on market open
    onMarketEvent('open', () => {
        console.log('[ZerodhaTicker] 🔔 Market opened! Starting ticker...');
        startTicker();
    });

    // Auto-stop on market close
    onMarketEvent('close', () => {
        console.log('[ZerodhaTicker] 🔔 Market closed! Stopping ticker...');
        stopTicker();
    });
}

// ── Initialize ──────────────────────────────────────────────
init();

module.exports = { startTicker, stopTicker, isConnected: () => isConnected, latestTicks };
