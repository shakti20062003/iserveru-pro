defmodule Isupayx.ApplicationExample do
  @moduledoc """
  Example `Application` module showing how to add `Phoenix.PubSub` to your
  supervision tree.

  Use this as a reference for your real `lib/isupayx/application.ex`.
  """

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      # Your Repo
      Isupayx.Repo,
      # PubSub for event system
      {Phoenix.PubSub, name: Isupayx.PubSub},
      # Optional webhook subscriber
      {Isupayx.Events.WebhookSubscriber, []}
    ]

    opts = [strategy: :one_for_one, name: Isupayx.Supervisor]
    Supervisor.start_link(children, opts)
  end
end


