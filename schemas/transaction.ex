defmodule Isupayx.Transactions.Transaction do
  @moduledoc """
  Payment transaction with basic customer and status information.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias Isupayx.Accounts.Merchant
  alias Isupayx.PaymentMethods.PaymentMethod
  alias Isupayx.Transactions.TransactionEvent

  schema "transactions" do
    belongs_to :merchant, Merchant
    belongs_to :payment_method, PaymentMethod

    field :amount, :decimal
    field :currency, :string
    field :reference_id, :string
    field :status, :string, default: "pending"

    field :customer_email, :string
    field :customer_phone, :string

    # Stored as a comma-separated string in the DB for SQLite simplicity.
    field :compliance_flags, :string, default: ""

    has_many :events, TransactionEvent

    timestamps()
  end

  @doc """
  Changeset for creating/updating transactions.
  """
  def changeset(transaction, attrs) do
    transaction
    |> cast(attrs, [
      :merchant_id,
      :payment_method_id,
      :amount,
      :currency,
      :reference_id,
      :status,
      :customer_email,
      :customer_phone,
      :compliance_flags
    ])
    |> validate_required([
      :merchant_id,
      :payment_method_id,
      :amount,
      :currency,
      :reference_id,
      :status,
      :customer_email,
      :customer_phone
    ])
    |> validate_number(:amount, greater_than: 0)
    |> validate_length(:currency, is: 3)
    |> validate_format(:customer_email, ~r/@/)
    |> validate_format(:customer_phone, ~r/^\+?\d{7,15}$/)
    |> validate_inclusion(:status, [
      "pending",
      "processing",
      "authorized",
      "settled",
      "failed",
      "flagged_for_review"
    ])
    |> unique_constraint([:merchant_id, :reference_id])
  end
end


