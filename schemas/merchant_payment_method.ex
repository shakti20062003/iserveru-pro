defmodule Isupayx.PaymentMethods.MerchantPaymentMethod do
  @moduledoc """
  Join table between merchants and payment methods with per-merchant limits.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias Isupayx.Accounts.Merchant
  alias Isupayx.PaymentMethods.PaymentMethod

  schema "merchant_payment_methods" do
    belongs_to :merchant, Merchant
    belongs_to :payment_method, PaymentMethod

    field :enabled, :boolean, default: false
    field :min_amount, :decimal
    field :max_amount, :decimal
    field :daily_limit, :decimal
    field :transaction_fee_percentage, :decimal

    timestamps()
  end

  @doc """
  Changeset enforcing per-merchant configuration rules.
  """
  def changeset(merchant_payment_method, attrs) do
    merchant_payment_method
    |> cast(attrs, [
      :merchant_id,
      :payment_method_id,
      :enabled,
      :min_amount,
      :max_amount,
      :daily_limit,
      :transaction_fee_percentage
    ])
    |> validate_required([
      :merchant_id,
      :payment_method_id,
      :min_amount,
      :max_amount,
      :daily_limit,
      :transaction_fee_percentage
    ])
    |> validate_number(:min_amount, greater_than_or_equal_to: 0)
    |> validate_number(:max_amount, greater_than: 0)
    |> validate_number(:daily_limit, greater_than: 0)
    |> validate_number(:transaction_fee_percentage,
      greater_than_or_equal_to: 0,
      less_than_or_equal_to: 100
    )
    |> check_constraint(:max_amount,
      name: :merchant_payment_methods_max_gt_min,
      message: "must be greater than min_amount"
    )
    |> unique_constraint([:merchant_id, :payment_method_id],
      name: :merchant_payment_methods_merchant_payment_unique_index
    )
  end
end


