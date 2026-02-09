alias Isupayx.Repo
alias Isupayx.Accounts.Merchant
alias Isupayx.PaymentMethods.{PaymentMethod, MerchantPaymentMethod}

# -- Payment Methods ----------------------------------------------------------

upi =
  Repo.insert!(%PaymentMethod{
    code: "upi",
    name: "UPI",
    enabled: true
  })

credit_card =
  Repo.insert!(%PaymentMethod{
    code: "credit_card",
    name: "Credit Card",
    enabled: true
  })

debit_card =
  Repo.insert!(%PaymentMethod{
    code: "debit_card",
    name: "Debit Card",
    enabled: true
  })

net_banking =
  Repo.insert!(%PaymentMethod{
    code: "net_banking",
    name: "Net Banking",
    enabled: true
  })

# -- Merchants ----------------------------------------------------------------

active_merchant =
  Repo.insert!(%Merchant{
    name: "Active Merchant",
    email: "active@example.com",
    api_key: "test_api_key_123",
    kyc_status: "approved",
    status: "active"
  })

inactive_merchant =
  Repo.insert!(%Merchant{
    name: "Inactive Merchant",
    email: "inactive@example.com",
    api_key: "inactive_api_key_456",
    kyc_status: "approved",
    status: "inactive"
  })

pending_kyc_merchant =
  Repo.insert!(%Merchant{
    name: "Pending KYC Merchant",
    email: "pending@example.com",
    api_key: "pending_api_key_789",
    kyc_status: "pending",
    status: "active"
  })

# -- Merchant Payment Method Configurations -----------------------------------

defmodule Seeds.Helpers do
  alias Isupayx.Repo
  alias Isupayx.PaymentMethods.MerchantPaymentMethod

  def link(merchant, payment_method, overrides \\ %{}) do
    defaults = %{
      enabled: true,
      min_amount: Decimal.new("1.00"),
      max_amount: Decimal.new("200000.00"),
      daily_limit: Decimal.new("1000000.00"),
      transaction_fee_percentage: Decimal.new("1.5")
    }

    attrs = Map.merge(defaults, overrides)

    Repo.insert!(%MerchantPaymentMethod{
      merchant_id: merchant.id,
      payment_method_id: payment_method.id,
      enabled: attrs.enabled,
      min_amount: attrs.min_amount,
      max_amount: attrs.max_amount,
      daily_limit: attrs.daily_limit,
      transaction_fee_percentage: attrs.transaction_fee_percentage
    })
  end
end

alias Seeds.Helpers

# Active merchant: all methods enabled
Helpers.link(active_merchant, upi)
Helpers.link(active_merchant, credit_card)
Helpers.link(active_merchant, debit_card)
Helpers.link(active_merchant, net_banking)

# Inactive merchant: methods configured but merchant itself inactive
Helpers.link(inactive_merchant, upi)
Helpers.link(inactive_merchant, credit_card)

# Pending KYC merchant: limited configuration
Helpers.link(pending_kyc_merchant, upi)

IO.puts("Seed data inserted successfully.")


