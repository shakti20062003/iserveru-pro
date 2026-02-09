defmodule Isupayx.Validation.ComplianceValidator do
  @moduledoc """
  Layer 4: Compliance checks.

  Important:
  - Compliance does **not** block the transaction.
  - It only flags transactions for later review.

  Example flags:
  - \"LARGE_TRANSACTION\" when amount > ₹200,000.
  """

  @type flag :: String.t()

  @spec validate(map()) :: {:ok, map()}
  def validate(%{request: %{amount: amount}} = context) do
    flags = compliance_flags(amount)

    updated =
      context
      |> Map.update(:compliance_flags, flags, fn existing ->
        (existing || []) ++ flags
      end)

    {:ok, updated}
  end

  defp compliance_flags(amount) do
    large_threshold = Decimal.new("200000.00")

    if Decimal.cmp(amount, large_threshold) == :gt do
      ["LARGE_TRANSACTION"]
    else
      []
    end
  end
end


