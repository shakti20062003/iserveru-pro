defmodule Isupayx.Transactions.IdempotencyKey do
  @moduledoc """
  Stores idempotency keys and associated responses to prevent duplicate processing.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias Isupayx.Accounts.Merchant
  alias Isupayx.Transactions.Transaction

  schema "idempotency_keys" do
    field :key, :string
    field :request_hash, :string
    field :response_body, :string
    field :status_code, :integer

    field :locked_at, :utc_datetime_usec
    field :last_used_at, :utc_datetime_usec

    belongs_to :merchant, Merchant
    belongs_to :transaction, Transaction

    timestamps()
  end

  @doc """
  Changeset for creating/updating idempotency keys.
  """
  def changeset(idempotency_key, attrs) do
    idempotency_key
    |> cast(attrs, [
      :key,
      :merchant_id,
      :request_hash,
      :response_body,
      :status_code,
      :transaction_id,
      :locked_at,
      :last_used_at
    ])
    |> validate_required([:key, :merchant_id, :request_hash])
    |> unique_constraint([:merchant_id, :key],
      name: :idempotency_keys_merchant_key_unique_index
    )
  end
end


