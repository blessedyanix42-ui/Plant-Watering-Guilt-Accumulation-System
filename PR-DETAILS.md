## Summary

This pull request implements two Clarity smart contracts that form the core functionality of the Plant-Watering-Guilt-Accumulation-System. These contracts provide blockchain-based accountability for tracking plant care patterns, from denial of obvious plant distress to the dramatic oscillation between neglect and overwatering.

## Changes

### New Contracts

#### 1. brown-leaf-denial-counter.clar

A comprehensive denial tracking system that maintains immutable records of plant care accountability metrics.

**Features:**
- **Plant Registration**: Initialize tracking for individual plants with unique IDs
- **Denial Day Logging**: Record consecutive and total days spent in denial about plant health
- **Excuse Cataloging**: Store and timestamp excuses used to justify plant neglect
- **Reality Check System**: Track moments of acceptance and reset denial counters
- **Shame Index Calculation**: Quantifiable metrics for botanical accountability

**Key Functions:**
- `register-plant`: Initialize a new plant for tracking
- `log-denial-days`: Record days of denial with automatic score calculation
- `add-excuse`: Add timestamped excuses with plausibility ratings
- `reality-check`: Reset denial counters and log acceptance moments
- `calculate-shame-index`: Calculate comprehensive guilt metrics

**Data Structures:**
- Plant denial records with consecutive/total day tracking
- Excuse catalog with plausibility scoring
- Reality check history with acceptance levels
- Global denial score aggregation

#### 2. overwatering-panic-oscillator.clar

A state machine contract modeling the dramatic pendulum between plant neglect and overcompensation.

**Features:**
- **State Tracking**: Monitor transitions between neglect, normal care, and overwatering
- **Oscillation Detection**: Automatically identify and count behavioral swings
- **Panic Event Logging**: Record emergency watering attempts
- **Frequency Analysis**: Calculate oscillation frequency for instability metrics
- **Recovery Attempt Documentation**: Track desperation-driven rescue efforts

**Key Functions:**
- `initialize-plant`: Set up oscillation tracking for a plant
- `log-watering-event`: Record watering events with state and intensity
- `transition-state`: Track state changes with timing analysis
- `log-recovery-attempt`: Document recovery efforts with success probability
- `calculate-instability-score`: Generate behavioral instability metrics

**Data Structures:**
- Plant oscillation state with frequency tracking
- Watering event history with panic flags
- State transition records with timing
- Recovery attempt logs with desperation levels

### Technical Implementation

**Language:** Clarity (Stacks Blockchain)

**Contract Statistics:**
- brown-leaf-denial-counter: 237 lines
- overwatering-panic-oscillator: 315 lines

**Error Handling:**
- Comprehensive error codes for validation
- Authorization checks on all state-changing operations
- Input validation with defined maximum values

**Data Integrity:**
- Immutable blockchain storage
- Cryptographically secured records
- Transparent audit trail

## Testing

All contracts have passed `clarinet check` validation with clean syntax and proper Clarity semantics. The contracts compile successfully and are ready for deployment.

**Validation Output:**
```
✔ 2 contracts checked
! 6 warnings detected (unchecked data warnings - expected for flexible user input)
```

## Configuration Updates

- Updated `Clarinet.toml` with both contract definitions
- Created TypeScript test scaffolds for both contracts
- Maintained existing project configuration

## Impact

This implementation provides:
1. **Accountability**: Immutable records of plant care patterns
2. **Transparency**: Public audit trail of botanical failures
3. **Metrics**: Quantifiable guilt and instability scores
4. **Humor**: Cryptographically secured documentation of universal plant parent struggles

## Next Steps

- Deploy contracts to testnet for integration testing
- Implement comprehensive unit tests
- Create frontend interface for contract interaction
- Add documentation for contract usage patterns

## Notes

These contracts use no cross-contract calls or trait implementations, keeping the architecture simple and self-contained. All functionality is implemented with native Clarity data types and functions.

The warning messages from `clarinet check` regarding "potentially unchecked data" are expected and acceptable for this use case, as the contracts intentionally accept user-provided plant IDs and other parameters that are validated through the contract's business logic.
