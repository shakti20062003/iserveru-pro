defmodule Isupayx.Validation.Pipeline do
  @moduledoc """
  Orchestrates the five-layer validation pipeline:

  1. Schema (HTTP 400, `SCHEMA_` errors)
  2. Entity (HTTP 403, `ENTITY_` errors)
  3. Business Rules (HTTP 422, `RULE_` errors)
  4. Compliance (HTTP 201 with flags, `COMPLIANCE_`-style flags – never blocks)
  5. Risk (HTTP 429, `RISK_` errors)

  This module stops at the first failing layer (except compliance).
  """

  alias Isupayx.Validation.{
    SchemaValidator,
    EntityValidator,
    BusinessRulesValidator,
    ComplianceValidator,
    RiskValidator
  }

  @type layer ::
          :schema
          | :entity
          | :business_rules
          | :risk

  @type error :: map()

  @doc """
  Runs the full validation pipeline.

  ## Parameters

    * `params`  - request body map (from controller)
    * `headers` - map containing at least `"api_key"` and `"idempotency_key"`

  ## Returns

    * `{:ok, context}` - all layers passed
    * `{:error, layer, error}` - first failing layer
  """
  @spec run(map(), map()) :: {:ok, map()} | {:error, layer(), error()}
  def run(params, headers) do
    with {:ok, ctx1} <- SchemaValidator.validate(params, headers),
         {:ok, ctx2} <- EntityValidator.validate(ctx1),
         {:ok, ctx3} <- BusinessRulesValidator.validate(ctx2),
         {:ok, ctx4} <- ComplianceValidator.validate(ctx3),
         {:ok, ctx5} <- RiskValidator.validate(ctx4) do
      {:ok, ctx5}
    else
      {:error, :schema, error} ->
        {:error, :schema, error}

      {:error, :entity, error} ->
        {:error, :entity, error}

      {:error, :business_rules, error} ->
        {:error, :business_rules, error}

      {:error, :risk, error} ->
        {:error, :risk, error}
    end
  end
end


