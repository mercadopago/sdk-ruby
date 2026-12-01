# typed: true
# frozen_string_literal: true

require_relative 'base_client_test'
require 'json'

class TestOrderStatusSimulation < BaseClientTest
  class RecordingHttpClient < Mercadopago::HttpClient
    attr_reader :calls

    def initialize
      @calls = []
      super
    end

    private

    def execute(method, url, headers:, params: nil, body: nil, timeout: nil)
      @calls << { method: method, url: url, headers: headers, params: params, body: body, timeout: timeout }
      return Struct.new(:status, :body).new(204, '') if url.end_with?('/events')
      return Struct.new(:status, :body).new(201, '{"id":"ORD-123","status":"opened"}') if url.end_with?('/v1/orders')

      if url.end_with?('/events') || url.end_with?('/v1/orders')
        return Faraday::Response.new.tap do |response|
          response.status = url.end_with?('/events') ? 204 : 201
          response.body = url.end_with?('/events') ? '' : '{"id":"ORD-123","status":"opened"}'
        end
      end
      Faraday::Response.new.tap do |response|
        response.status = @calls.length == 1 ? 204 : 201
        response.body = @calls.length == 1 ? '' : '{"id":"ORD-123","status":"opened"}'
      end
    end
  end

  def setup
    @http = RecordingHttpClient.new
    @sdk = Mercadopago::SDK.new('TEST_TOKEN', http_client: @http)
  end

  def test_simulate_status_posts_complete_event_and_parses_empty_204
    event_data = {
      status: 'processed', status_detail: 'accredited', payment_method_id: 'visa',
      payment_method_type: 'credit_card', installments: 1
    }
    options = Mercadopago::RequestOptions.new(
      custom_headers: { 'X-Test-Request' => 'simulation' }, connection_timeout: 12.0
    )

    result = @sdk.order.simulate_status('order/with space%2F', event_data, request_options: options)

    assert_equal({ status: 204, response: nil }, result)
    assert_equal 1, @http.calls.length
    call = @http.calls.fetch(0)
    assert_equal :post, call[:method]
    assert_equal 'https://api.mercadopago.com/v1/orders/order%2Fwith%20space%252F/events', call[:url]
    assert_nil call[:params]
    assert_equal JSON.parse(JSON.generate(event_data)), JSON.parse(call[:body])
    assert_equal 'application/json', call[:headers][:'Content-Type']
    assert_equal 'simulation', call[:headers]['X-Test-Request']
    assert_equal 'Bearer TEST_TOKEN', call[:headers][:'Authorization']
    assert_equal 12.0, call[:timeout]
  end

  def test_ordinary_post_still_parses_nonempty_json
    result = @sdk.order.create({ type: 'online' })

    assert_equal({ status: 201, response: { 'id' => 'ORD-123', 'status' => 'opened' } }, result)
    assert_equal 1, @http.calls.length
    call = @http.calls.fetch(0)
    assert_equal :post, call[:method]
    assert_equal 'https://api.mercadopago.com/v1/orders', call[:url]
    assert_equal({ 'type' => 'online' }, JSON.parse(call[:body]))
  end
end
