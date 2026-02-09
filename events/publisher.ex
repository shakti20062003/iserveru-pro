defmodule Isupayx.Events.Publisher do
  @moduledoc """
  Simple wrapper around `Phoenix.PubSub` for broadcasting transaction events.

  In your Phoenix application, ensure you have:

      {Phoenix.PubSub, name: Isupayx.PubSub}

  in your supervision tree (see `config/application_example.ex`).
  """

  alias Phoenix.PubSub
  alias Isupayx.Transactions.Transaction

  @doc """
  Publishes a transaction event on the `transactions` topic.

  Subscribers can listen on:

      "transactions:" <> merchant_id
  """
  @spec publish(Transaction.t(), String.t(), map()) :: :ok
  def publish(%Transaction{merchant_id: merchant_id} = transaction, event_type, payload \\ %{}) do
    message = {:transaction_event, event_type, transaction, payload}
    topic = "transactions:#{merchant_id}"

    PubSub.broadcast(Isupayx.PubSub, topic, message)
  end
end


