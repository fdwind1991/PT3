# ADR-004: Evidence-Informed, Not Black-Box AI

## Status

Accepted

## Context

Training recommendations affect user behavior and must be understandable.

## Decision

Use deterministic rules, confidence, evidence grades and future personalization hooks. Recommendations must be explainable and user-reviewable.

## Alternatives considered

- Black-box model-generated recommendations.
- Static program templates only.

## Consequences

Rule-based explainability improves trust and testability. Personalization can be added through transparent rolling averages or Bayesian-style confidence updates.

## Impact on:

- App architecture: science engines and explanation services.
- Data model: evidence and confidence fields.
- Privacy: no opaque health-data processing.
- Testing: scoring and recommendation tests mandatory.
- Documentation: evidence register required.

