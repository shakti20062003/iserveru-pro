defmodule Isupayx.Transactions.TransactionEvent do
  @moduledoc """
  Immutable event record for transaction state changes and notifications.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias Isupayx.Transactions.Transaction

  schema "transaction_events" do
    belongs_to :transaction, Transaction
    field :event_type, :string
    field :payload, :map, default: %{}

    timestamps(updated_at: false)
  end

  @doc """
  Changeset for recording transaction events.
  """
  def changeset(event, attrs) do
    event
    |> cast(attrs, [:transaction_id, :event_type, :payload])
    |> validate_required([:transaction_id, :event_type])
  end
end


