defmodule IsupayxWeb.Plugs.ApiKeyAuth do
  @moduledoc """
  Extracts the `X-Api-Key` header and stores it on the connection assigns.

  This plug does **not** perform database validation – that is handled by the
  Entity validation layer. Its responsibility is just to surface the header in
  a consistent place for downstream code.
  """

  import Plug.Conn

  @behaviour Plug

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    api_key =
      conn
      |> get_req_header("x-api-key")
      |> List.first()

    assign(conn, :api_key, api_key)
  end
end


