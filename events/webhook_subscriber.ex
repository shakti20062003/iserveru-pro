defmodule Isupayx.Events.WebhookSubscriber do
  @moduledoc """
  Example webhook subscriber that listens for transaction events and
  performs HTTP callbacks to merchant webhooks.

  This is intentionally minimal and can be extended or replaced in a real app.
  """

  use GenServer

  alias Phoenix.PubSub
  alias Isupayx.Transactions.Transaction

  @type state :: %{subscription_ref: reference() | nil}

  # -- public API -------------------------------------------------------------

  @doc """
  Starts the subscriber.

  Add to your supervision tree as:

      {Isupayx.Events.WebhookSubscriber, []}
  """
  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, %{}, opts)
  end

  # -- GenServer callbacks ----------------------------------------------------

  @impl true
  def init(state) do
    :ok = PubSub.subscribe(Isupayx.PubSub, "transactions:*")
    {:ok, Map.put(state, :subscription_ref, make_ref())}
  end

  @impl true
  def handle_info({:transaction_event, event_type, %Transaction{} = transaction, payload}, state) do
    _ = deliver_webhook(event_type, transaction, payload)
    {:noreply, state}
  end

  def handle_info(_msg, state), do: {:noreply, state}

  # -- internal ---------------------------------------------------------------

  defp deliver_webhook(_event_type, _transaction, _payload) do
    # Placeholder: in a real implementation you would:
    #  - Look up merchant webhook URL
    #  - POST JSON payload using your HTTP client of choice
    :ok
  end
end


