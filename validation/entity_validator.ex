defmodule Isupayx.Validation.EntityValidator do
  @moduledoc """
  Layer 2: Entity validation.

  Responsibilities:
  - Resolve merchant from API key.
  - Ensure merchant is active and KYC-approved.

  It expects the context produced by `SchemaValidator` and enriches it with
  the `:merchant` struct.
  """

  import Ecto.Query, only: [from: 2]

  alias Isupayx.Repo
  alias Isupayx.Accounts.Merchant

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

  @spec validate(map()) :: {:ok, map()} | {:error, :entity, error()}
  def validate(%{headers: %{api_key: api_key}} = context) do
    with {:ok, merchant} <- fetch_merchant(api_key),
         :ok <- validate_merchant_status(merchant),
         :ok <- validate_kyc_status(merchant) do
      {:ok, Map.put(context, :merchant, merchant)}
    else
      {:error, error} ->
        {:error, :entity, error}
    end
  end

  def validate(_context) do
    {:error,
     {:entity,
      build_error("ENTITY_MISSING_API_KEY", "API key context not found", [
        %{field: "headers.api_key", rule: "required", message: "is required"}
      ])}}
  end

  defp fetch_merchant(nil),
    do:
      {:error,
       build_error("ENTITY_INVALID_API_KEY", "API key is missing", [
         %{field: "headers.api_key", rule: "required", message: "is required"}
       ])}

  defp fetch_merchant(api_key) do
    merchant =
      from(m in Merchant, where: m.api_key == ^api_key)
      |> Repo.one()

    case merchant do
      nil ->
        {:error,
         build_error("ENTITY_INVALID_API_KEY", "Merchant not found for provided API key", [
           %{field: "headers.api_key", rule: "exists", message: "must reference a merchant"}
         ])}

      merchant ->
        {:ok, merchant}
    end
  end

  defp validate_merchant_status(%Merchant{status: "active"}), do: :ok

  defp validate_merchant_status(%Merchant{status: status}) do
    {:error,
     build_error("ENTITY_MERCHANT_INACTIVE", "Merchant is not active", [
       %{
         field: "merchant.status",
         rule: "equals",
         message: "must be 'active', got '#{status}'"
       }
     ])}
  end

  defp validate_kyc_status(%Merchant{kyc_status: "approved"}), do: :ok

  defp validate_kyc_status(%Merchant{kyc_status: status}) do
    {:error,
     build_error("ENTITY_KYC_NOT_APPROVED", "Merchant KYC is not approved", [
       %{
         field: "merchant.kyc_status",
         rule: "equals",
         message: "must be 'approved', got '#{status}'"
       }
     ])}
  end

  defp build_error(code, message, details) do
    %{
      code: code,
      message: message,
      layer: "entity",
      details: details
    }
  end
end


