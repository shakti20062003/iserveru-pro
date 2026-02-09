defmodule Isupayx.Validation.BusinessRulesValidator do
  @moduledoc """
  Layer 3: Business rules validation.

  Responsibilities:
  - Ensure payment method exists.
  - Ensure payment method is enabled globally and for the merchant.
  - Enforce per-transaction min/max limits.
  - Enforce per-day aggregate limits for the merchant & method.
  - Validate supported currency at the business level.
  """

  import Ecto.Query, only: [from: 2, sum: 1]

  alias Isupayx.Repo
  alias Isupayx.Accounts.Merchant
  alias Isupayx.PaymentMethods.{PaymentMethod, MerchantPaymentMethod}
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

  @spec validate(map()) :: {:ok, map()} | {:error, :business_rules, error()}
  def validate(%{request: request, merchant: %Merchant{} = merchant} = context) do
    with {:ok, payment_method} <- fetch_payment_method(request.payment_method),
         {:ok, mpm} <- fetch_merchant_payment_method(merchant, payment_method),
         :ok <- ensure_enabled(payment_method, mpm),
         :ok <- validate_amount_limits(request.amount, mpm),
         :ok <- validate_daily_limit(merchant, payment_method, mpm),
         :ok <- validate_currency(request.currency) do
      {:ok,
       context
       |> Map.put(:payment_method, payment_method)
       |> Map.put(:merchant_payment_method, mpm)}
    else
      {:error, error} ->
        {:error, :business_rules, error}
    end
  end

  def validate(_context) do
    {:error,
     :business_rules,
     build_error("RULE_INVALID_CONTEXT", "Business rules context missing merchant or request", [
       %{
         field: "context",
         rule: "structure",
         message: "must include :merchant and :request"
       }
     ])}
  end

  # -- helpers ---------------------------------------------------------------

  defp fetch_payment_method(code) do
    case Repo.get_by(PaymentMethod, code: code) do
      nil ->
        {:error,
         build_error("RULE_UNKNOWN_PAYMENT_METHOD", "Unsupported payment method", [
           %{
             field: "payment_method",
             rule: "exists",
             message: "must reference a known payment method"
           }
         ])}

      pm ->
        {:ok, pm}
    end
  end

  defp fetch_merchant_payment_method(%Merchant{id: merchant_id}, %PaymentMethod{id: pm_id}) do
    case Repo.get_by(MerchantPaymentMethod,
           merchant_id: merchant_id,
           payment_method_id: pm_id
         ) do
      nil ->
        {:error,
         build_error(
           "RULE_PAYMENT_METHOD_NOT_CONFIGURED",
           "Payment method is not configured for this merchant",
           [
             %{
               field: "merchant_payment_method",
               rule: "exists",
               message: "merchant must have configuration for this payment method"
             }
           ]
         )}

      mpm ->
        {:ok, mpm}
    end
  end

  defp ensure_enabled(%PaymentMethod{enabled: true}, %MerchantPaymentMethod{enabled: true}), do: :ok

  defp ensure_enabled(%PaymentMethod{enabled: false}, _mpm) do
    {:error,
     build_error("RULE_PAYMENT_METHOD_DISABLED", "Payment method is globally disabled", [
       %{
         field: "payment_method.enabled",
         rule: "equals",
         message: "must be true"
       }
     ])}
  end

  defp ensure_enabled(_pm, %MerchantPaymentMethod{enabled: false}) do
    {:error,
     build_error(
       "RULE_PAYMENT_METHOD_DISABLED_FOR_MERCHANT",
       "Payment method is disabled for this merchant",
       [
         %{
           field: "merchant_payment_method.enabled",
           rule: "equals",
           message: "must be true"
         }
       ]
     )}
  end

  defp validate_amount_limits(amount, %MerchantPaymentMethod{
         min_amount: min,
         max_amount: max
       }) do
    cond do
      Decimal.cmp(amount, min) == :lt ->
        {:error,
         build_error(
           "RULE_AMOUNT_BELOW_MIN",
           "Amount is below the minimum allowed for this payment method",
           [
             %{
               field: "amount",
               rule: "greater_than_or_equal_to",
               message: "must be >= #{Decimal.to_string(min)}"
             }
           ]
         )}

      Decimal.cmp(amount, max) == :gt ->
        {:error,
         build_error(
           "RULE_AMOUNT_ABOVE_MAX",
           "Amount is above the maximum allowed for this payment method",
           [
             %{
               field: "amount",
               rule: "less_than_or_equal_to",
               message: "must be <= #{Decimal.to_string(max)}"
             }
           ]
         )}

      true ->
        :ok
    end
  end

  defp validate_daily_limit(
         %Merchant{id: merchant_id},
         %PaymentMethod{id: pm_id},
         %MerchantPaymentMethod{daily_limit: daily_limit}
       ) do
    {:ok, today_start} = NaiveDateTime.new(Date.utc_today(), ~T[00:00:00])
    {:ok, today_end} = NaiveDateTime.new(Date.utc_today(), ~T[23:59:59])

    sum_today =
      from(t in Transaction,
        where:
          t.merchant_id == ^merchant_id and t.payment_method_id == ^pm_id and
            t.inserted_at >= ^today_start and t.inserted_at <= ^today_end,
        select: sum(t.amount)
      )
      |> Repo.one()

    total_today = sum_today || Decimal.new("0")

    case Decimal.cmp(total_today, daily_limit) do
      :gt ->
        {:error,
         build_error(
           "RULE_DAILY_LIMIT_EXCEEDED",
           "Daily transaction limit exceeded for this payment method",
           [
             %{
               field: "amount",
               rule: "daily_limit",
               message:
                 "total daily volume #{Decimal.to_string(total_today)} exceeds limit #{Decimal.to_string(daily_limit)}"
             }
           ]
         )}

      _ ->
        :ok
    end
  end

  defp validate_currency("INR"), do: :ok

  defp validate_currency(currency) do
    {:error,
     build_error("RULE_UNSUPPORTED_CURRENCY", "Unsupported currency", [
       %{
         field: "currency",
         rule: "inclusion",
         message: "must be 'INR', got '#{currency}'"
       }
     ])}
  end

  defp build_error(code, message, details) do
    %{
      code: code,
      message: message,
      layer: "business_rules",
      details: details
    }
  end
end


