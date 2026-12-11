# Changelog

All notable changes to this project will be documented in this file.

This project follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed
- **Automatic payments example**: align `examples/payment/automatic_payment_credential_on_file.rb` with the CREDENTIAL_ON_FILE contract (`type`/`sub_type` on `point_of_interaction`, customer payer, subscription fields, `network_data`/`reference` resent from `expanded.gateway.reference`) and cover CIT, recurring MIT and unscheduled MIT.

### Tests
- Pin the passthrough of CREDENTIAL_ON_FILE request fields, the `X-Expand-Response-Nodes` header and the expanded gateway reference response.
- Pin that the optional `point_of_interaction.location` (`state_id`, `source`) is sent and returned unchanged; the example shows it as an optional field for sellers that report the province/state for tax purposes.

## [3.6.0] - 2026-12-01

### Added
- Support Point order status simulation through `Order#simulate_status`, including empty HTTP 204 responses.
- Complete optional Orders request models for split allocations and rules, taxes, discounts, cash-outs, QR, Point, location, and item units and external categories.

### Fixed
- Recursively serialize request models nested inside hashes while preserving explicit hash values.
- Share the package version with HTTP User-Agent and tracking metadata.
- Correct partial order refund documentation for ordinary and split orders.

## [3.5.1] - 2026-11-13

### Fixed
- Preserve API error details in exceptions when the response has no top-level message.

## [3.5.0] - 2026-08-27

### Added
- **Automatic payments**: support `automatic_payments.subscription` and expanded gateway network data.

### CI
- Publish to RubyGems through GitHub OIDC trusted publishing.

## [3.4.0] - 2026-08-11

### Added
- **Automatic Payments example**: two-step recurring flow ([#156](https://github.com/mercadopago/sdk-ruby/pull/156))
- **Pagination**: support `data` key for Orders v2 API and string paging totals ([#156](https://github.com/mercadopago/sdk-ruby/pull/156))

### Fixed
- **Stored credential**: rename `prev_transaction_ref` to `previous_transaction_reference` ([#156](https://github.com/mercadopago/sdk-ruby/pull/156))
- **`Iterator#call`**: use keyword args for Ruby 4.0 strict kwarg separation ([#156](https://github.com/mercadopago/sdk-ruby/pull/156))

### CI
- Standardize CI/CD workflows ([#166](https://github.com/mercadopago/sdk-ruby/pull/166))
- Migrate tests to mock-based unit tests ([#166](https://github.com/mercadopago/sdk-ruby/pull/166))
- Fix SDK bugs discovered during mock test migration ([#166](https://github.com/mercadopago/sdk-ruby/pull/166))
- Fix Ruby CI: drop 3.2 matrix (gemspec requires >=3.3), add `safe.directory` ([#166](https://github.com/mercadopago/sdk-ruby/pull/166))

## [3.3.0] - 2026-08-04

### Added

- **SDK ergonomics**: typed exceptions, configurable retry, and auto-pagination ([#162](https://github.com/mercadopago/sdk-ruby/pull/162))
  - `MercadoPago::ApiError` now has 12 specific subtypes per HTTP status code
  - Request options gain optional `max_retries`, `retry_on`, `initial_delay_ms`, `max_delay_ms` and `on_retry` callback
  - New auto-pagination support on search endpoints
- **Missing API methods** — `disbursement_refund.list`, `advanced_payment.update`, `customer_card.update`, `payment.update` ([#161](https://github.com/mercadopago/sdk-ruby/pull/161))
- **CREDENTIAL_ON_FILE messaging fields** on Payment types ([#158](https://github.com/mercadopago/sdk-ruby/pull/158)): `first_transaction`, `storage`, `transaction_initiator`, `reference`

### Fixed

- Webhook `tolerance_seconds` unit mismatch — `ts` header value compared in seconds against a millisecond clock ([#163](https://github.com/mercadopago/sdk-ruby/pull/163))
- `constant_time_equals` error on multibyte v1 hash ([#163](https://github.com/mercadopago/sdk-ruby/pull/163))

### Dependencies

- Bump `json` gem ([#159](https://github.com/mercadopago/sdk-ruby/pull/159))
- Bump `actions/cache` to `v6.1.0` ([#160](https://github.com/mercadopago/sdk-ruby/pull/160))
- Bump `actions/checkout` to `v7.0.1` ([#157](https://github.com/mercadopago/sdk-ruby/pull/157))

## [3.2.0] - 2026-06-30

### Added

- **Orders**: helper for creating Checkout Pro orders
  (`sdk.order.create_checkout_pro`). The helper defaults the required
  Checkout Pro fields when omitted, validates conflicting values, and
  returns the created order response with the `checkout_url`.

### Fixed

- **Request options**: custom headers now replace generated headers
  case-insensitively, avoiding duplicate idempotency headers.

## [3.2.0-beta.1] - 2026-06-24

### Added

- **Orders**: helper for creating Checkout Pro orders
  (`sdk.order.create_checkout_pro`). The helper defaults the required
  Checkout Pro fields when omitted, validates conflicting values, and
  returns the created order response with the `checkout_url`.

### Fixed

- **Request options**: custom headers now replace generated headers
  case-insensitively, avoiding duplicate idempotency headers.

## [3.1.0] - 2026-05-27

### Added

- **OAuth**: authorization URL builder, token exchange, and token refresh
  (`sdk.oauth.get_authorization_url`, `.create`, `.refresh`).
  Enables marketplace and platform integrations to operate on behalf of
  other sellers via the OAuth 2.0 authorization code flow.
  Endpoints: `POST /oauth/token`.

- **Point**: in-person payment intent management for MercadoPago Point
  devices (`sdk.point.get_devices`, `.create`, `.get`, `.cancel`).
  Enables card-present transactions through physical Point card readers.
  Endpoints: `GET /point/integration-api/devices`,
  `POST /point/integration-api/devices/{device_id}/payment-intents`,
  `GET /point/integration-api/payment-intents/{id}`,
  `DELETE /point/integration-api/devices/{device_id}/payment-intents/{id}`.
  Note: `change_operating_mode` (PATCH) is not included; requires HttpClient
  PATCH support.

- **Invoice**: retrieval and search of subscription billing invoices
  (`sdk.invoice.get`, `.search`). Enables monitoring of authorized
  payments generated by PreApproval billing cycles.
  Endpoints: `GET /authorized_payments/{id}`,
  `GET /authorized_payments/search`.

- **Chargeback**: retrieval and search of payment dispute records
  (`sdk.chargeback.get`, `.search`). Enables monitoring and response to
  cardholder disputes.
  Endpoints: `GET /v1/chargebacks/{id}`,
  `GET /v1/chargebacks/search`.
