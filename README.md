# PlaySafe

Tokenized toy manufacturing safety reports with oracle-based compliance verification on the Stacks blockchain.

## Overview

PlaySafe is a smart contract system that tokenizes toy manufacturing safety reports as NFTs, enabling transparent, immutable, and verifiable compliance tracking. The system leverages oracle integration for on-chain compliance verification, ensuring that safety assessments are trustworthy and tamper-proof.

## Features

- **NFT-Based Safety Reports**: Each safety report is minted as a unique non-fungible token, providing proof of ownership and traceability
- **Oracle-Verified Compliance**: Trusted oracle addresses verify compliance status, ensuring independent and reliable safety assessments
- **Manufacturer Authorization**: Only authorized manufacturers can submit safety reports, maintaining system integrity
- **Compliance Status Tracking**: Reports track multiple compliance states (Pending, Passed, Failed, Under Review)
- **Safety Scoring**: Numerical safety scores provide granular assessment of product safety levels
- **Report Validity Periods**: Configurable expiration periods ensure reports remain current
- **Transferable Tokens**: Safety report NFTs can be transferred between principals
- **Re-verification Support**: Failed or expired reports can request new compliance verification

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Token Standard**: Non-Fungible Token (NFT)
- **Default Validity Period**: 52,560 blocks (~1 year at 10-minute block times)

### Compliance Status Codes

| Code | Status | Description |
|------|--------|-------------|
| 0 | PENDING | Report awaiting oracle verification |
| 1 | PASSED | Product meets safety compliance standards |
| 2 | FAILED | Product does not meet compliance standards |
| 3 | UNDER REVIEW | Report requires additional review |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this action |
| u102 | err-report-not-found | Specified report ID does not exist |
| u103 | err-report-already-exists | Report with this ID already exists |
| u104 | err-invalid-oracle | Caller is not the designated oracle |
| u105 | err-already-verified | Report has already been verified |
| u106 | err-invalid-compliance-status | Invalid compliance status value |
| u107 | err-report-expired | Report has exceeded validity period |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://github.com/stacks-network/stacks.js) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PlaySafe
```

2. Install dependencies and verify setup:
```bash
cd PlaySafe_contract
clarinet check
```

3. Run tests:
```bash
clarinet test
```

4. Launch local console for development:
```bash
clarinet console
```

## Usage Examples

### Register a Manufacturer (Contract Owner Only)

```clarity
(contract-call? .PlaySafe register-manufacturer 'ST1MANUFACTURER...)
```

### Submit a Safety Report (Authorized Manufacturer)

```clarity
(contract-call? .PlaySafe submit-safety-report
    "Teddy Bear Model X"
    "BATCH-2024-001"
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
    "Initial safety assessment for new toy line")
```

### Verify Compliance (Oracle Only)

```clarity
(contract-call? .PlaySafe verify-compliance
    u1                    ;; report-id
    u1                    ;; compliance-result (PASSED)
    u95                   ;; safety-score
    "All safety tests passed. No hazardous materials detected.")
```

### Query Report Details

```clarity
;; Get full report data
(contract-call? .PlaySafe get-safety-report u1)

;; Check if report is compliant
(contract-call? .PlaySafe is-compliant u1)

;; Get comprehensive compliance status
(contract-call? .PlaySafe get-full-compliance-status u1)
```

### Transfer Report Ownership

```clarity
(contract-call? .PlaySafe transfer-report u1 'ST1NEWOWNER...)
```

### Request Re-verification

```clarity
(contract-call? .PlaySafe request-reverification u1)
```

## Contract Functions Documentation

### Administrative Functions (Owner Only)

#### `register-manufacturer`
```clarity
(register-manufacturer (manufacturer principal)) -> (response bool uint)
```
Authorizes a manufacturer to submit safety reports.

#### `revoke-manufacturer`
```clarity
(revoke-manufacturer (manufacturer principal)) -> (response bool uint)
```
Revokes a manufacturer's authorization.

#### `set-oracle`
```clarity
(set-oracle (new-oracle principal)) -> (response bool uint)
```
Sets the trusted oracle address for compliance verification.

#### `set-validity-period`
```clarity
(set-validity-period (new-period uint)) -> (response bool uint)
```
Configures the validity period for safety reports in blocks.

### Public Functions

#### `submit-safety-report`
```clarity
(submit-safety-report
    (product-name (string-ascii 100))
    (product-batch (string-ascii 50))
    (report-hash (buff 32))
    (notes (string-ascii 256))) -> (response uint uint)
```
Submits a new safety report and mints an NFT token. Returns the new report ID.

**Parameters:**
- `product-name`: Name of the toy product
- `product-batch`: Batch identifier for manufacturing run
- `report-hash`: SHA-256 hash of the off-chain safety report document
- `notes`: Additional notes or description

#### `verify-compliance`
```clarity
(verify-compliance
    (report-id uint)
    (compliance-result uint)
    (safety-score uint)
    (verification-notes (string-ascii 256))) -> (response bool uint)
```
Oracle function to verify and update compliance status of a report.

**Parameters:**
- `report-id`: ID of the report to verify
- `compliance-result`: Status code (1=PASSED, 2=FAILED, 3=UNDER_REVIEW)
- `safety-score`: Numerical safety score (0-100 recommended)
- `verification-notes`: Oracle's verification notes

#### `transfer-report`
```clarity
(transfer-report (report-id uint) (recipient principal)) -> (response bool uint)
```
Transfers ownership of a safety report NFT to another principal.

#### `request-reverification`
```clarity
(request-reverification (report-id uint)) -> (response bool uint)
```
Resets a report's verification status to pending for re-evaluation.

### Read-Only Functions

#### `get-safety-report`
```clarity
(get-safety-report (report-id uint)) -> (optional {...})
```
Returns complete safety report data including manufacturer, product info, compliance status, and verification details.

#### `get-verification-details`
```clarity
(get-verification-details (report-id uint)) -> (optional {...})
```
Returns oracle verification record for a report.

#### `is-compliant`
```clarity
(is-compliant (report-id uint)) -> bool
```
Returns true if report has passed compliance and is oracle-verified.

#### `is-report-valid`
```clarity
(is-report-valid (report-id uint)) -> bool
```
Returns true if report is within its validity period.

#### `get-manufacturer-report-count`
```clarity
(get-manufacturer-report-count (manufacturer principal)) -> uint
```
Returns total number of reports submitted by a manufacturer.

#### `is-authorized-manufacturer`
```clarity
(is-authorized-manufacturer (manufacturer principal)) -> bool
```
Checks if a manufacturer is authorized to submit reports.

#### `get-oracle-address`
```clarity
(get-oracle-address) -> principal
```
Returns the current oracle address.

#### `get-current-report-id`
```clarity
(get-current-report-id) -> uint
```
Returns the current report ID nonce (last issued ID).

#### `get-validity-period`
```clarity
(get-validity-period) -> uint
```
Returns the current report validity period in blocks.

#### `get-report-owner`
```clarity
(get-report-owner (report-id uint)) -> (optional principal)
```
Returns the NFT owner of a safety report.

#### `get-full-compliance-status`
```clarity
(get-full-compliance-status (report-id uint)) -> {...}
```
Returns comprehensive compliance information including existence, compliance, verification, validity, and safety score.

## Deployment Guide

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Note the deployed contract address for frontend integration

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Generate mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Apply deployment:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Set the oracle address:
```clarity
(contract-call? .PlaySafe set-oracle 'SP1ORACLEADDRESS...)
```

2. Register initial manufacturers:
```clarity
(contract-call? .PlaySafe register-manufacturer 'SP1MANUFACTURER1...)
```

3. Configure validity period if different from default:
```clarity
(contract-call? .PlaySafe set-validity-period u105120) ;; ~2 years
```

## Security Notes

### Access Control
- **Contract Owner**: Has exclusive rights to register/revoke manufacturers, set oracle address, and configure validity periods
- **Oracle**: Sole authority for compliance verification; ensure this address is controlled by a trusted verification service
- **Manufacturers**: Must be explicitly authorized before submitting reports

### Best Practices

1. **Oracle Security**: The oracle address is critical to system integrity. Use a secure, audited oracle service or multi-signature setup for production deployments.

2. **Report Hash Verification**: The `report-hash` should be a SHA-256 hash of the complete off-chain safety report document, enabling verification of document authenticity.

3. **Validity Period Management**: Reports expire after the validity period. Monitor expiration and plan for re-verification to maintain continuous compliance.

4. **Manufacturer Vetting**: Thoroughly vet manufacturers before authorization. Revoke access immediately if compliance issues are identified.

5. **NFT Transfers**: Report transfers update ownership but retain historical verification data. New owners inherit the compliance status.

6. **Re-verification Limits**: Consider implementing additional controls around re-verification requests to prevent abuse.

### Audit Recommendations

- Conduct a professional smart contract audit before mainnet deployment
- Test all edge cases and error conditions
- Verify oracle integration thoroughly in testnet environment
- Establish incident response procedures for compliance failures

## Data Structures

### Safety Report
```clarity
{
    manufacturer: principal,
    product-name: (string-ascii 100),
    product-batch: (string-ascii 50),
    report-hash: (buff 32),
    submission-block: uint,
    compliance-status: uint,
    oracle-verified: bool,
    verification-block: uint,
    safety-score: uint,
    notes: (string-ascii 256)
}
```

### Oracle Verification Record
```clarity
{
    verified-by: principal,
    verification-timestamp: uint,
    compliance-result: uint,
    verification-notes: (string-ascii 256)
}
```

## License

[Specify your license here]

## Contributing

[Add contribution guidelines here]

## Support

[Add support contact information here]
