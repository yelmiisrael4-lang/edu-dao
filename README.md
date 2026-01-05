
🎓 **Recognize learning across borders with decentralized educational credentials**

## Overview

EduDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain that manages educational credentials across international boundaries. The system enables educational institutions to issue verifiable credentials, students to prove their qualifications, and employers to verify authentic educational achievements globally.

## Key Features

### 🏫 Institution Management
- **Registration**: Educational institutions can register and become part of the network
- **Verification**: DAO-based governance for institution verification
- **Reputation System**: Track institution credibility and performance

### 🎖️ Credential Issuance
- **Secure Issuance**: Only verified institutions can issue credentials
- **Multiple Types**: Support for degrees, certificates, diplomas, and professional credentials
- **Cryptographic Verification**: Each credential has a unique verification hash

### 🔍 Verification System
- **Real-time Verification**: Instant credential authenticity checks
- **Expiry Management**: Handle time-limited credentials
- **Revocation Support**: Institutions can revoke fraudulent or outdated credentials

### 🗳️ DAO Governance
- **Community Proposals**: Reputation-based proposal creation system
- **Voting Mechanism**: Democratic voting on institution verification and policy changes
- **Decentralized Execution**: Automated execution of passed proposals

## Smart Contract Architecture

### Core Data Structures

#### Institutions
```clarity
{
  name: string-ascii,
  country: string-ascii,
  admin: principal,
  reputation: uint,
  verified: bool,
  credentials-issued: uint,
  date-registered: uint
}
```

#### Credentials
```clarity
{
  student: principal,
  institution-id: uint,
  credential-type: string-ascii,
  field-of-study: string-ascii,
  level: string-ascii,
  grade: string-ascii,
  issue-date: uint,
  expiry-date: optional uint,
  verification-hash: buff,
  verified: bool,
  revoked: bool
}
```

#### Student Records
```clarity
{
  total-credentials: uint,
  verified-credentials: uint,
  reputation-score: uint,
  last-activity: uint
}
```

### Key Functions

#### Public Functions

1. **`register-institution`** - Register a new educational institution
2. **`issue-credential`** - Issue a new credential (verified institutions only)
3. **`revoke-credential`** - Revoke a previously issued credential
4. **`request-verification`** - Request verification of a credential
5. **`create-proposal`** - Create a DAO governance proposal
6. **`vote-on-proposal`** - Vote on active proposals
7. **`execute-proposal`** - Execute passed proposals (contract owner)

#### Read-Only Functions

1. **`get-credential`** - Retrieve credential details
2. **`get-institution`** - Get institution information
3. **`get-student-record`** - Fetch student's credential history
4. **`verify-credential`** - Check credential authenticity
5. **`get-proposal`** - View proposal details
6. **`get-counters`** - Get system statistics

## Usage Guide

### For Educational Institutions

1. **Register**: Call `register-institution` with institution name and country
2. **Get Verified**: Submit to DAO governance for verification
3. **Issue Credentials**: Use `issue-credential` for graduates
4. **Manage**: Revoke credentials if necessary

### For Students

1. **Receive Credentials**: Institution issues credentials to your address
2. **Request Verification**: Use `request-verification` for credential checks
3. **Build Reputation**: Accumulate verified credentials to increase reputation score

### For Employers/Verifiers

1. **Verify Credentials**: Call `verify-credential` with credential ID
2. **Check Details**: Use `get-credential` for complete credential information
3. **Validate Institution**: Verify the issuing institution's status

### For DAO Participants

1. **Create Proposals**: Submit governance proposals for system improvements
2. **Vote**: Participate in democratic decision-making
3. **Execute**: Contract owner executes passed proposals

## Reputation System

### Institution Reputation
- Starts at 0 upon registration
- +100 points for verification approval
- +1 point per credential issued
- Minimum 50 points required to issue credentials

### Student Reputation
- +10 points per verified credential received
- -5 points when credential is revoked
- Minimum 10 points to vote on proposals
- Minimum 100 points to create proposals

## Governance Model

### Proposal Types
- **verify-institution**: Verify new educational institutions
- **update-parameters**: Modify system parameters
- **general**: General governance proposals

### Voting Process
1. Proposals have a voting period of 144 blocks (~1 day)
2. Minimum reputation required to vote: 10 points
3. Simple majority required for passage
4. Contract owner executes passed proposals

## Error Codes

- `u100`: ERR-NOT-AUTHORIZED
- `u101`: ERR-CREDENTIAL-NOT-FOUND
- `u102`: ERR-INSTITUTION-NOT-FOUND
- `u103`: ERR-ALREADY-EXISTS
- `u104`: ERR-INVALID-PARAMETERS
- `u105`: ERR-NOT-INSTITUTION
- `u106`: ERR-EXPIRED-CREDENTIAL
- `u107`: ERR-INSUFFICIENT-REPUTATION
- `u108`: ERR-VOTING-PERIOD-ENDED
- `u109`: ERR-ALREADY-VOTED
- `u110`: ERR-PROPOSAL-NOT-FOUND

## Security Features

- ✅ Only verified institutions can issue credentials
- ✅ Reputation-based governance participation
- ✅ Cryptographic credential verification
- ✅ Time-based proposal voting periods
- ✅ Revocation protection against double-revocation
- ✅ Input validation and access controls

## Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool

### Setup
```bash
cd edu-dao
clarinet check      # Validate contracts
clarinet console    # Interactive testing
```

### Testing
```bash
npm install
npm test           # Run TypeScript tests
```

## Deployment

The contract is ready for deployment on Stacks mainnet or testnet. Ensure proper testing before mainnet deployment.

## Contributing

1. Fork the repository
2. Create feature branch
3. Make changes and test
4. Submit pull request

## License

MIT License - see LICENSE file for details

## Contact

For questions, issues, or contributions, please visit our GitHub repository or contact the development team.

---

**EduDAO** - Democratizing education verification through blockchain technology 🌍📚