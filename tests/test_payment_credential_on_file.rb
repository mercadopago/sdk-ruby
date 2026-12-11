# typed: true
# frozen_string_literal: true

require_relative 'base_client_test'
require 'json'

##
# Characterization tests for CREDENTIAL_ON_FILE payments. The SDK does not
# model these fields; it must forward the request Hash, the expansion header
# and the expanded response unchanged. These tests pin that passthrough.
class TestPaymentCredentialOnFile < BaseClientTest
  RESPONSE_BODY = {
    'id' => 123_456_789,
    'status' => 'approved',
    'point_of_interaction' => {
      'type' => 'CREDENTIAL_ON_FILE',
      'location' => { 'state_id' => 'AR-B', 'source' => 'collector' }
    },
    'expanded' => {
      'gateway' => {
        'reference' => {
          'network_transaction_id' => 'MCC123456789',
          'network_transaction_link_id' => 'LINK-0001'
        }
      }
    }
  }.freeze

  class RecordingHttpClient < Mercadopago::HttpClient
    attr_reader :calls

    def initialize
      @calls = []
      super
    end

    private

    def execute(method, url, headers:, params: nil, body: nil, timeout: nil)
      @calls << { method: method, url: url, headers: headers, params: params, body: body, timeout: timeout }
      Struct.new(:status, :body).new(201, JSON.generate(RESPONSE_BODY))
    end
  end

  def setup
    @http = RecordingHttpClient.new
    @sdk = Mercadopago::SDK.new('TEST_TOKEN', http_client: @http)
    @expand_options = Mercadopago::RequestOptions.new(
      custom_headers: { 'X-Expand-Response-Nodes' => 'gateway.reference' }
    )
  end

  def recurring_mit_request
    {
      transaction_amount: 100.0,
      token: 'CARD_TOKEN',
      installments: 1,
      payment_method_id: 'master',
      payer: { type: 'customer', id: 'CUSTOMER_ID' },
      point_of_interaction: {
        type: 'CREDENTIAL_ON_FILE',
        sub_type: 'recurring',
        transaction_data: {
          first_transaction: false,
          storage: 'stored',
          transaction_initiator: 'merchant',
          network_data: { transaction_id: 'MCC123456789', transaction_link_id: 'LINK-0001' },
          reference: { id: '123456789' },
          subscription_id: 'SUB-1',
          subscription_sequence: { number: 2, total: 12 },
          invoice_period: { period: 1, type: 'monthly' },
          billing_date: '2026-02-10'
        }
      }
    }
  end

  def test_request_body_is_forwarded_unchanged
    request = recurring_mit_request

    @sdk.payment.create(request, request_options: @expand_options)

    assert_equal 1, @http.calls.length
    call = @http.calls.fetch(0)
    assert_equal :post, call[:method]
    assert_equal 'https://api.mercadopago.com/v1/payments/', call[:url]

    body = JSON.parse(call[:body])
    assert_equal JSON.parse(JSON.generate(request)), body

    point_of_interaction = body.fetch('point_of_interaction')
    assert_equal 'CREDENTIAL_ON_FILE', point_of_interaction['type']
    assert_equal 'recurring', point_of_interaction['sub_type']

    transaction_data = point_of_interaction.fetch('transaction_data')
    refute_includes transaction_data, 'type'
    refute_includes transaction_data, 'sub_type'
    assert_same false, transaction_data['first_transaction']
    assert_equal({ 'transaction_id' => 'MCC123456789', 'transaction_link_id' => 'LINK-0001' },
                 transaction_data['network_data'])
    assert_equal({ 'id' => '123456789' }, transaction_data['reference'])
  end

  def test_expansion_header_is_forwarded
    @sdk.payment.create(recurring_mit_request, request_options: @expand_options)

    headers = @http.calls.fetch(0)[:headers]
    assert_equal 'gateway.reference', headers['X-Expand-Response-Nodes']
    assert_equal 'Bearer TEST_TOKEN', headers[:Authorization]
  end

  def test_expanded_gateway_reference_is_returned_unchanged
    result = @sdk.payment.create(recurring_mit_request, request_options: @expand_options)

    assert_equal 201, result[:status]
    assert_equal RESPONSE_BODY, result[:response]
    reference = result[:response].dig('expanded', 'gateway', 'reference')
    assert_equal 'MCC123456789', reference['network_transaction_id']
    assert_equal 'LINK-0001', reference['network_transaction_link_id']
  end

  def test_optional_location_is_forwarded_and_returned_unchanged
    request = recurring_mit_request
    request[:point_of_interaction][:location] = { state_id: 'AR-B', source: 'collector' }

    result = @sdk.payment.create(request, request_options: @expand_options)

    body = JSON.parse(@http.calls.fetch(0)[:body])
    assert_equal({ 'state_id' => 'AR-B', 'source' => 'collector' }, body['point_of_interaction']['location'])
    assert_equal 'AR-B', result[:response].dig('point_of_interaction', 'location', 'state_id')
    assert_equal 'collector', result[:response].dig('point_of_interaction', 'location', 'source')
  end
end
