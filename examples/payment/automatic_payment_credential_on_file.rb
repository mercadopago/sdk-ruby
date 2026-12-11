# frozen_string_literal: true

# Example: Automatic Payments with CREDENTIAL_ON_FILE (COF).
#
# Every charge is a POST /v1/payments whose `point_of_interaction` carries
# `type: 'CREDENTIAL_ON_FILE'` and a `sub_type` ('recurring' or 'unscheduled').
# Both fields live at the point_of_interaction level, never inside
# `transaction_data`. The payer is always the stored customer:
# `payer: { type: 'customer', id: customer_id }`.
#
# This example covers three scenarios:
#
#   1. CIT – Customer-Initiated Transaction that stores the card (recurring):
#      `first_transaction: true`, `storage: 'store'`,
#      `transaction_initiator: 'customer'`.
#
#   2. Recurring MIT – Merchant-Initiated Transaction on the stored card:
#      `first_transaction: false`, `storage: 'stored'`,
#      `transaction_initiator: 'merchant'`, plus the subscription fields and
#      the network identifiers returned by the CIT.
#
#   3. Unscheduled MIT – merchant-initiated charge with no fixed schedule:
#      `sub_type: 'unscheduled'`, same stored-credential fields as (2) but no
#      subscription fields.
#
# Network identifiers: send the header `X-Expand-Response-Nodes: gateway.reference`
# and the API returns them flat in `expanded.gateway.reference`. Resend them on
# every following charge:
#
#   expanded.gateway.reference.network_transaction_id      -> network_data.transaction_id
#   expanded.gateway.reference.network_transaction_link_id -> network_data.transaction_link_id (Mastercard only)
#   id of the referenced payment                           -> reference.id
#
# Reference: https://www.mercadopago.com/developers/en/reference

require_relative '../../lib/mercadopago'

sdk = Mercadopago::SDK.new('<ACCESS_TOKEN>')

customer_id = '<CUSTOMER_ID>'
subscription_id = '<SUBSCRIPTION_ID>'

# Ask the API to include the network identifiers in the response.
expand_gateway_reference = Mercadopago::RequestOptions.new(
  custom_headers: { 'X-Expand-Response-Nodes' => 'gateway.reference' }
)

# Builds the identifiers to resend from a payment response that was requested
# with the expansion header above.
def stored_credential_identifiers(payment)
  gateway_reference = payment.dig('expanded', 'gateway', 'reference') || {}
  network_data = { transaction_id: gateway_reference['network_transaction_id'] }
  link_id = gateway_reference['network_transaction_link_id']
  network_data[:transaction_link_id] = link_id if link_id # Mastercard only

  { network_data: network_data, reference: { id: payment['id'].to_s } }
end

# ---------------------------------------------------------------------------
# 1. CIT – the customer authorizes the first charge and the card is stored.
# ---------------------------------------------------------------------------
cit_request = {
  transaction_amount: 100.0,
  token: '<CARD_TOKEN>',
  installments: 1,
  payment_method_id: 'master',
  description: 'Monthly plan – first charge',
  payer: { type: 'customer', id: customer_id },
  point_of_interaction: {
    type: 'CREDENTIAL_ON_FILE',
    sub_type: 'recurring',
    # Optional: sellers that must report the province/state for tax purposes can add
    # location: { state_id: 'AR-B', source: 'collector' }
    # (source: 'collector', 'payer', 'store' or 'shipment'). Omit it otherwise.
    transaction_data: {
      first_transaction: true,
      storage: 'store',
      transaction_initiator: 'customer',
      subscription_id: subscription_id,
      subscription_sequence: { number: 1, total: 12 },
      invoice_period: { period: 1, type: 'monthly' },
      billing_date: '2026-01-10'
    }
  }
}

cit_result = sdk.payment.create(cit_request, request_options: expand_gateway_reference)
cit_payment = cit_result[:response]
puts "CIT status: #{cit_result[:status]} – payment id: #{cit_payment['id']}"

identifiers = stored_credential_identifiers(cit_payment)
puts "Identifiers to resend: #{identifiers}"

# ---------------------------------------------------------------------------
# 2. Recurring MIT – next installment of the subscription.
# ---------------------------------------------------------------------------
recurring_mit_request = {
  transaction_amount: 100.0,
  token: '<CARD_TOKEN>',
  installments: 1,
  payment_method_id: 'master',
  description: 'Monthly plan – charge 2/12',
  payer: { type: 'customer', id: customer_id },
  point_of_interaction: {
    type: 'CREDENTIAL_ON_FILE',
    sub_type: 'recurring',
    transaction_data: {
      first_transaction: false,
      storage: 'stored',
      transaction_initiator: 'merchant',
      network_data: identifiers[:network_data],
      reference: identifiers[:reference],
      subscription_id: subscription_id,
      subscription_sequence: { number: 2, total: 12 },
      invoice_period: { period: 1, type: 'monthly' },
      billing_date: '2026-02-10'
    }
  }
}

recurring_result = sdk.payment.create(recurring_mit_request, request_options: expand_gateway_reference)
puts "Recurring MIT status: #{recurring_result[:status]} – payment id: #{recurring_result[:response]['id']}"

# ---------------------------------------------------------------------------
# 3. Unscheduled MIT – merchant charge with no pre-agreed amount or date
#    (e.g. a usage top-up). No subscription fields are sent.
# ---------------------------------------------------------------------------
unscheduled_mit_request = {
  transaction_amount: 35.5,
  token: '<CARD_TOKEN>',
  installments: 1,
  payment_method_id: 'master',
  description: 'Usage top-up',
  payer: { type: 'customer', id: customer_id },
  point_of_interaction: {
    type: 'CREDENTIAL_ON_FILE',
    sub_type: 'unscheduled',
    transaction_data: {
      first_transaction: false,
      storage: 'stored',
      transaction_initiator: 'merchant',
      network_data: identifiers[:network_data],
      reference: identifiers[:reference]
    }
  }
}

unscheduled_result = sdk.payment.create(unscheduled_mit_request, request_options: expand_gateway_reference)
puts "Unscheduled MIT status: #{unscheduled_result[:status]} – payment id: #{unscheduled_result[:response]['id']}"
