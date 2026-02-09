defmodule Isupayx.PaymentMethods.PaymentMethod do
  @moduledoc """
  Global payment method definition (e.g. UPI, credit_card, net_banking).
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias Isupayx.PaymentMethods.MerchantPaymentMethod
  alias Isupayx.Accounts.Merchant

  schema "payment_methods" do
    field :code, :string
    field :name, :string
    field :enabled, :boolean, default: true

    has_many :merchant_payment_methods, MerchantPaymentMethod
    has_many :merchants, through: [:merchant_payment_methods, :merchant]

    timestamps()
  end

  @doc """
  Changeset for payment methods.
  """
  def changeset(payment_method, attrs) do
    payment_method
    |> cast(attrs, [:code, :name, :enabled])
    |> validate_required([:code, :name])
    |> validate_length(:code, min: 2, max: 50)
    |> unique_constraint(:code)
  end
end


