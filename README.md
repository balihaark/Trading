# Blauplug Trading Platform

Blauplug is a modern, real-time virtual trading platform designed to simulate the fast-paced stock market. It provides users with live market data, advanced charting, and AI-powered insights to help make informed trading decisions.

## 🌟 Key Features

*   **Real-Time Market Data**: Get live price updates and market trends directly from the Indian stock market (NSE) using the Zerodha integration.
*   **AI Smart Analysis**: Understand stock movements with AI-generated technical analysis that looks at short, medium, and long-term trends to provide clear, actionable insights.
*   **Interactive Charts**: View beautiful, high-performance candlestick charts to visualize historical and live price action.
*   **Virtual Portfolio**: Build and manage your own virtual portfolio, track your performance, and maintain a personal trade journal.
*   **Market Hours Intelligence**: The platform naturally adapts, streaming live data during market hours and displaying historical trends when the market is closed.

## 🛠️ Project Details

The platform consists of a **Frontend** application for users and a **Backend** server that handles data and logic.

*   **Mobile App (Frontend)**: Built with Flutter, offering a smooth, responsive, and beautiful user interface.
*   **Server (Backend)**: Built with Node.js and Express to ensure fast API responses and handle data streaming.
*   **Databases**: Uses PostgreSQL for secure user data storage and Redis for ultra-fast, real-time data caching.
*   **Smart Integrations**: Connects with Zerodha for accurate market data and Google Gemini for intelligent AI analysis.

## 🚀 Getting Started

To run this project locally, you will need the following installed:
*   **Flutter** (to run the frontend app)
*   **Node.js**, **PostgreSQL**, and **Redis** (to run the backend server)

### 1. Backend Setup
Navigate to the `backend/` folder and create a `.env` file with your configuration:
```env
PORT=8000
DATABASE_URL=postgres://user:password@localhost:5432/blauplug
REDIS_URL=redis://localhost:6379
ZERODHA_API_KEY=your_key
ZERODHA_API_SECRET=your_secret
ZERODHA_ACCESS_TOKEN=your_token
GEMINI_API_KEY=your_gemini_key
JWT_SECRET=your_jwt_secret
```
Run `npm install` and then `npm run dev` to start the server.

### 2. Frontend Setup
Navigate to the `frontend/` folder. Ensure your API URLs are correctly pointing to your local backend.
Run `flutter pub get` to install dependencies, and then `flutter run` to launch the application.
