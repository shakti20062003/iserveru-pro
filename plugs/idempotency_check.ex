defmodule IsupayxWeb.Plugs.IdempotencyCheck do
  @moduledoc """
  Extracts the `Idempotency-Key` header and stores it on the connection assigns.

  The actual idempotency behavior is implemented in `Isupayx.Transactions.Processor`
  using the `IdempotencyKey` table. This plug simply ensures the key is available
  to the controller without re-parsing headers.
  """

  import Plug.Conn

  @behaviour Plug

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    key =
      conn
      |> get_req_header("idempotency-key")
      |> List.first()

    assign(conn, :idempotency_key, key)
  end
end


