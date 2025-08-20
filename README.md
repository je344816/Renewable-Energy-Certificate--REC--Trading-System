# Renewable Energy Certificate (REC) Trading System

A comprehensive blockchain-based system for tracking, trading, and reporting renewable energy certificates built on the Stacks blockchain using Clarity smart contracts.

## Overview

The REC Trading System provides a complete infrastructure for renewable energy certificate management, from generation tracking to corporate sustainability reporting. The system consists of five interconnected smart contracts that handle the entire REC lifecycle.

## System Architecture

### Core Components

1. **REC Core Contract** (`rec-core.clar`)
    - Certificate issuance and management
    - Ownership tracking and transfers
    - Certificate retirement functionality
    - Authorization management for issuers

2. **Trading Market Contract** (`rec-trading.clar`)
    - Marketplace for REC trading
    - Order book management (buy/sell orders)
    - Trade execution and settlement
    - Price discovery and market statistics

3. **Energy Generation Contract** (`energy-generation.clar`)
    - Renewable energy facility registration
    - Generation data recording and verification
    - Grid integration tracking
    - Automated REC issuance

4. **Reporting Contract** (`rec-reporting.clar`)
    - Corporate sustainability reporting
    - Compliance tracking and ESG metrics
    - Audit management and verification
    - Portfolio management for corporate buyers

5. **Registry Contract** (`rec-registry.clar`)
    - Central registry for all system entities
    - Cross-contract data coordination
    - System-wide statistics and analytics

## Key Features

### For Energy Generators
- **Facility Registration**: Register renewable energy facilities with detailed specifications
- **Generation Tracking**: Record energy generation with meter readings and verification
- **Automated REC Issuance**: Automatic certificate creation upon verified generation
- **Grid Integration**: Track grid stability contributions and energy storage coordination

### for Traders and Market Participants
- **Order Management**: Create and manage buy/sell orders with flexible parameters
- **Price Discovery**: Real-time market pricing and historical data
- **Trade Execution**: Automated matching and settlement of orders
- **Market Analytics**: Volume, pricing trends, and liquidity metrics

### For Corporate Buyers
- **Portfolio Management**: Track renewable energy procurement goals
- **Compliance Reporting**: Generate sustainability reports for various standards
- **ESG Metrics**: Calculate environmental, social, and governance scores
- **Audit Support**: Built-in verification and audit trail capabilities

## Smart Contract Details

### REC Core Contract

**Key Functions:**
- `issue-certificate`: Create new renewable energy certificates
- `transfer-certificate`: Transfer certificate ownership
- `retire-certificate`: Retire certificates for compliance
- `authorize-issuer`: Manage authorized certificate issuers

**Data Structures:**
- Certificate properties (energy type, generation date, MWh amount, vintage year)
- Ownership and balance tracking
- Retirement records and reasons

### Trading Market Contract

**Key Functions:**
- `create-buy-order`: Place buy orders with price and quantity
- `create-sell-order`: List certificates for sale
- `execute-trade`: Match and execute trades
- `cancel-order`: Cancel existing orders

**Features:**
- Trading fee collection (0.25% default)
- Order expiration management
- Market statistics tracking
- Price history recording

### Energy Generation Contract

**Key Functions:**
- `register-facility`: Register renewable energy facilities
- `record-generation`: Submit generation data with meter readings
- `verify-generation`: Third-party verification of generation claims
- `record-grid-integration`: Track grid stability and storage data

**Validation:**
- Meter reading consistency checks
- Generation data verification
- Facility capacity validation
- Grid integration metrics

### Reporting Contract

**Key Functions:**
- `create-corporate-portfolio`: Set up corporate renewable energy goals
- `create-sustainability-report`: Generate compliance reports
- `record-rec-retirement`: Track certificate retirements
- `verify-sustainability-report`: Third-party report verification

**Standards Support:**
- GHG Protocol
- RE100 Initiative
- CDP (Carbon Disclosure Project)
- TCFD (Task Force on Climate-related Financial Disclosures)
- SASB (Sustainability Accounting Standards Board)

## Installation and Setup

### Prerequisites
- Node.js 18+ and npm
- Clarinet CLI for Clarity development
- Stacks blockchain access

### Installation

1. **Clone the repository:**
   \`\`\`bash
   git clone <repository-url>
   cd rec-trading-system
   \`\`\`

2. **Install dependencies:**
   \`\`\`bash
   npm install
   \`\`\`

3. **Run tests:**
   \`\`\`bash
   npm test
   \`\`\`

4. **Check Clarity contracts:**
   \`\`\`bash
   clarinet check
   \`\`\`

5. **Run Clarity tests:**
   \`\`\`bash
   clarinet test
   \`\`\`

### Deployment

1. **Configure deployment settings in `Clarinet.toml`**
2. **Deploy contracts to testnet:**
   \`\`\`bash
   clarinet deploy --testnet
   \`\`\`

3. **Deploy to mainnet:**
   \`\`\`bash
   clarinet deploy --mainnet
   \`\`\`

## Usage Examples

### Issuing a REC

```clarity
;; Issue a solar REC for 1000 MWh
(contract-call? .rec-core issue-certificate
  'SP1RECIPIENT
  "SOLAR"
  "California Solar Farm Alpha"
  u1000000  ;; generation date (block height)
  u1000     ;; MWh amount
  u2024     ;; vintage year
  (some "https://metadata.example.com/cert1"))
