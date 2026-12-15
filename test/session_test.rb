# frozen_string_literal: true

require "test_helper"

class SessionTest < Minitest::Test
  def session(payment = {}, ref = "PED-1-1")
    Dinelco::Session.new("clientReferenceId" => ref, "sessionStatus" => "SUCCESS",
                         "payment" => { "status" => "APPROVED", "operationNumber" => 77, "amount" => 150_000,
                                        "currency" => "PYG" }.merge(payment))
  end

  def test_paid_requires_matching_amount_currency_and_reference
    assert session.paid?(amount: 150_000, reference: "PED-1-1")
    refute session.paid?(amount: 140_000)
    refute session("currency" => "USD").paid?(amount: 150_000)
    refute session.paid?(amount: 150_000, reference: "OTRO")
    refute session("operationNumber" => nil).paid?(amount: 150_000)
  end

  def test_statuses
    assert_predicate session("status" => "REJECTED"), :rejected?
    assert_predicate session("status" => "VOIDED"), :voided?
    assert_predicate Dinelco::Session.new("sessionStatus" => "REQUIRES_PAYMENT"), :pending?
  end
end
