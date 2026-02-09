defmodule IsupayxWeb.TransactionController do
  @moduledoc """
  Handles `POST /api/v1/transactions` requests.

  Delegates core logic to `Isupayx.Transactions.Processor` and returns
  standardized JSON responses.
  """

  use IsupayxWeb, :controller

  alias Isupayx.Transactions.Processor

  @doc """
  Creates a new transaction.

  Expects:
    * Header `X-Api-Key`
    * Header `Idempotency-Key`
    * JSON body with the fields described in the specification.
  """
  def create(conn, params) do
    api_key = conn.assigns[:api_key]

    idempotency_key =
      conn.assigns[:idempotency_key] ||
        (conn |> get_req_header("idempotency-key") |> List.first())

    case Processor.process(params, api_key, idempotency_key) do
      {:ok, status, body} ->
        conn
        |> put_status(status)
        |> json(body)

      {:error, status, body} ->
        conn
        |> put_status(status)
        |> json(body)
    end
  end
end


