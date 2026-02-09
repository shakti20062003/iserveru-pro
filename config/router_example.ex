defmodule IsupayxWeb.RouterExample do
  @moduledoc """
  Example router configuration for the iSupayx API.

  Use this as a reference for your real `lib/isupayx_web/router.ex`.
  """

  use IsupayxWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
    plug IsupayxWeb.Plugs.ApiKeyAuth
    plug IsupayxWeb.Plugs.IdempotencyCheck
  end

  scope "/api/v1", IsupayxWeb do
    pipe_through :api

    post "/transactions", TransactionController, :create
  end
end


