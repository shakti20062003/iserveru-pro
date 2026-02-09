defmodule Isupayx.Validation.RiskValidator do
  @moduledoc """
  Layer 5: Risk assessment.

  Responsibilities:
  - Velocity checks (e.g. > 10 transactions in 5 minutes).
  - Other behavioral checks can be added here.
  """

  import Ecto.Query, only: [from: 2]

  alias Isupayx.Repo
  alias Isupayx.Accounts.Merchant
  alias Isupayx.Transactions.Transaction

  @type error_detail :: %{
          field: String.t(),
          rule: String.t(),
          message: String.t()
        }

  @type error :: %{
          code: String.t(),
          message: String.t(),
          layer: String.t(),
          details: [error_detail()]
        }

  @spec validate(map()) :: {:ok, map()} | {:error, :risk, error()}
  def validate(%{merchant: %Merchant{id: merchant_id}} = context) do
    with :ok <- velocity_check(merchant_id) do
      {:ok, context}
    else
      {:error, error} ->
        {:error, :risk, error}
    end
  end

  def validate(_context) do
    {:error,
     :risk,
     build_error("RISK_INVALID_CONTEXT", "Risk context missing merchant", [
       %{field: "merchant", rule: "required", message: "is required"}
     ])}
  end

  defp velocity_check(merchant_id) do
    five_minutes_ago =
      DateTime.utc_now()
      |> DateTime.to_naive()
      |> NaiveDateTime.add(-5 * 60, :second)

    count =
      from(t in Transaction,
        where: t.merchant_id == ^merchant_id and t.inserted_at >= ^five_minutes_ago,
        select: count(t.id)
      )
      |> Repo.one()

    if count > 10 do
      {:error,
       build_error(
         "RISK_VELOCITY_EXCEEDED",
         "Too many transactions in a short period",
         [
           %{
             field: "merchant_id",
             rule: "velocity",
             message: "more than 10 transactions in 5 minutes"
           }
         ]
       )}
    else
      :ok
    end
  end

  defp build_error(code, message, details) do
    %{
      code: code,
      message: message,
      layer: "risk",
      details: details
    }
  end
end


