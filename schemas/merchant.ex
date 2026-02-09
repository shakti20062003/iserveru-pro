defmodule Isupayx.Accounts.Merchant do
  @moduledoc """
  Merchant entity with API key, KYC status, and webhook configuration.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias Isupayx.PaymentMethods.MerchantPaymentMethod
  alias Isupayx.PaymentMethods.PaymentMethod
  alias Isupayx.Transactions.Transaction

  schema "merchants" do
    field :name, :string
    field :email, :string
    field :api_key, :string
    field :kyc_status, :string, default: "pending"
    field :status, :string, default: "inactive"
    field :webhook_url, :string

    has_many :merchant_payment_methods, MerchantPaymentMethod
    has_many :payment_methods, through: [:merchant_payment_methods, :payment_method]
    has_many :transactions, Transaction

    timestamps()
  end

  @doc """
  Basic changeset for creating/updating merchants.
  """
  def changeset(merchant, attrs) do
    merchant
    |> cast(attrs, [:name, :email, :api_key, :kyc_status, :status, :webhook_url])
    |> validate_required([:name, :email, :api_key, :kyc_status, :status])
    |> validate_format(:email, ~r/@/)
    |> validate_inclusion(:kyc_status, ["pending", "approved", "rejected"])
    |> validate_inclusion(:status, ["inactive", "active", "suspended"])
    |> unique_constraint(:api_key)
  end
end


