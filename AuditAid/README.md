# AuditAid Smart Contract

A decentralized platform for code auditing services built on the Stacks blockchain using Clarity smart contracts.

## Overview

AuditAid connects developers who need code audits with qualified auditors in a trustless, decentralized environment. The platform handles escrow payments, reputation management, and quality assurance through smart contract automation.

## Features

### 🔍 **Audit Request Management**
- Create audit requests with detailed specifications
- Escrow payment system with automatic fund release
- Deadline-based project management
- Cancellation with full refunds for pending requests

### 👨‍💻 **Auditor Ecosystem**
- Professional auditor registration with specializations
- Reputation scoring system based on successful audits
- Verification system for trusted auditors
- Application-based assignment process

### 💰 **Payment & Incentives**
- Automatic payment distribution upon approval
- Platform fee system for sustainability
- Minimum fee requirements to ensure quality
- Rating system affecting auditor reputation

### 🛡️ **Security & Quality**
- Multi-stage approval process
- Status-based state management
- Input validation and authorization checks
- Protection against common smart contract vulnerabilities

## Contract Architecture

### Data Structures

#### Audit Requests
```clarity
{
  client: principal,
  code-hash: (buff 32),
  description: (string-ascii 500),
  reward: uint,
  status: (string-ascii 20),
  created-at: uint,
  deadline: uint
}
```

#### Auditor Profiles
```clarity
{
  reputation-score: uint,
  total-audits: uint,
  successful-audits: uint,
  specializations: (list 5 (string-ascii 50)),
  is-verified: bool
}
```

#### Audit Results
```clarity
{
  findings: (string-ascii 2000),
  severity-score: uint,
  recommendations: (string-ascii 1000),
  completed-at: uint,
  approved: bool
}
```

### Status Flow

```
pending → assigned → completed → approved
    ↓
cancelled
```

## Usage Guide

### For Clients (Developers Seeking Audits)

#### 1. Create Audit Request
```clarity
(contract-call? .auditaid create-audit-request 
  0x1234... ;; code-hash
  "Smart contract for DeFi protocol" ;; description
  u5000000 ;; reward (5 STX)
  u1640995200 ;; deadline (Unix timestamp)
)
```

#### 2. Review Applications
Monitor your audit request and wait for qualified auditors to apply.

#### 3. Approve Results
```clarity
(contract-call? .auditaid approve-audit-result u1) ;; audit-id
```

#### 4. Rate Auditor
```clarity
(contract-call? .auditaid rate-auditor 
  u1 ;; audit-id
  u5 ;; rating (1-5)
  "Excellent work, thorough analysis" ;; feedback
)
```

### For Auditors

#### 1. Register as Auditor
```clarity
(contract-call? .auditaid register-auditor 
  (list "DeFi" "Smart Contracts" "Security" "Solidity" "Clarity")
)
```

#### 2. Apply for Audits
```clarity
(contract-call? .auditaid apply-for-audit 
  u1 ;; audit-id
  u1641081600 ;; estimated-completion
)
```

#### 3. Submit Results
```clarity
(contract-call? .auditaid submit-audit-result 
  u1 ;; audit-id
  "Found critical vulnerability in line 45..." ;; findings
  u8 ;; severity-score (1-10)
  "Recommend implementing access controls..." ;; recommendations
)
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Function can only be called by contract owner |
| u101 | `err-not-found` | Requested resource does not exist |
| u102 | `err-unauthorized` | Caller lacks permission for this action |
| u103 | `err-invalid-status` | Operation not allowed in current status |
| u104 | `err-insufficient-payment` | Payment below minimum requirement |
| u105 | `err-already-exists` | Resource already exists |
| u106 | `err-invalid-input` | Invalid parameter provided |

## Configuration

### Platform Settings
- **Platform Fee**: 5% (configurable by admin)
- **Minimum Audit Fee**: 1 STX (configurable by admin)
- **Maximum Platform Fee**: 20% (hard limit)

### Reputation System
- **Starting Score**: 100 points
- **Successful Audit Bonus**: +10 points
- **Maximum Score**: 1000 points

## Read-Only Functions

### Query Functions
```clarity
;; Get audit request details
(get-audit-request u1)

;; Get auditor profile
(get-auditor-profile 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get audit results
(get-audit-result u1)

;; Calculate platform fee
(calculate-platform-fee u1000000) ;; Returns fee for 1 STX
```

## Security Considerations

### Access Control
- Only audit clients can approve results and rate auditors
- Only assigned auditors can submit results
- Only contract owner can verify auditors and update fees

### Payment Security
- Funds are escrowed in the contract upon request creation
- Payments are only released upon client approval
- Platform fees are automatically deducted and sent to owner

### State Management
- Status-based transitions prevent invalid operations
- Comprehensive input validation on all parameters
- Protection against reentrancy and double-spending

## Deployment

### Prerequisites
- Stacks blockchain testnet/mainnet access
- Clarity CLI or Clarinet for testing
- STX tokens for deployment and testing

### Deploy Steps
1. Compile the contract using Clarinet
2. Deploy to Stacks testnet for testing
3. Verify all functions work as expected
4. Deploy to mainnet

### Testing
```bash
# Run tests with Clarinet
clarinet test

# Check contract syntax
clarinet check

# Console testing
clarinet console
```

## Integration Examples

### Frontend Integration (JavaScript)
```javascript
import { StacksTestnet } from '@stacks/network';
import { callReadOnlyFunction, makeContractCall } from '@stacks/transactions';

// Read audit request
const auditRequest = await callReadOnlyFunction({
  contractAddress: 'ST1234...',
  contractName: 'auditaid',
  functionName: 'get-audit-request',
  functionArgs: [uintCV(1)],
  network: new StacksTestnet(),
  senderAddress: 'ST1234...',
});
```

### Web3 Integration
The contract can be integrated with web applications using the Stacks.js library for seamless user interactions.

## Roadmap

### Phase 1 (Current)
- ✅ Basic audit request/response system
- ✅ Payment escrow and distribution
- ✅ Reputation system
- ✅ Rating mechanism

### Phase 2 (Planned)
- [ ] Multi-auditor assignments for complex projects
- [ ] Dispute resolution mechanism
- [ ] Advanced filtering and search
- [ ] Integration with code repositories

### Phase 3 (Future)
- [ ] DAO governance for platform decisions
- [ ] Token-based incentive system
- [ ] Cross-chain audit support
- [ ] Automated vulnerability detection integration

## Contributing

We welcome contributions to improve AuditAid! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Submit a pull request with detailed description