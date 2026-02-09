defmodule Isupayx.Transactions.Processor do
  @moduledoc """
  Orchestrates the full transaction lifecycle:

  1. Runs the five-layer validation pipeline.
  2. Applies idempotency semantics using the IdempotencyKey table.
  3. Creates the transaction and initial event.
  4. Publishes a PubSub event.
  5. Returns a standardized success or error response map.

  This module is framework-agnostic. Controllers can call `process/3` and use the
  returned status code and body directly.
  """

  alias Isupayx.Repo

  alias Isupayx.Validation.Pipeline
  alias Isupayx.Transactions.{Transaction, TransactionEvent, IdempotencyKey}
  alias Isupayx.Events.Publisher

  @type response_body :: map()

  @doc """
  Processes a transaction request.

  ## Parameters

    * `params` - request body (map)
    * `api_key` - merchant API key (from `X-Api-Key` header)
    * `idempotency_key` - idempotency key (from `Idempotency-Key` header)

  ## Returns

    * `{:ok, status_code, body}` on success (new or idempotent replay)
    * `{:error, status_code, body}` on validation or processing error
  """
  @spec process(map(), String.t(), String.t()) ::
          {:ok, non_neg_integer(), response_body()}
          | {:error, non_neg_integer(), response_body()}
  def process(params, api_key, idempotency_key) do
    headers = %{"api_key" => api_key, "idempotency_key" => idempotency_key}

    Repo.transaction(fn ->
      with {:ok, ctx} <- Pipeline.run(params, headers),
           {:ok, status, body} <- handle_idempotency_and_persist(ctx, params, headers) do
        {:ok, status, body}
      else
        {:error, layer, error} ->
          status = status_for_layer(layer)

          body = %{
            success: false,
            error: error,
            metadata: metadata()
          }

          {:error, status, body}

        {:error, status, body} ->
          {:error, status, body}
      end
    end)
    |> unwrap_transaction()
  end

  # -- core persistence & idempotency ----------------------------------------

  defp handle_idempotency_and_persist(
         %{merchant: merchant} = ctx,
         params,
         %{"idempotency_key" => idempotency_key}
       ) do
    request_hash = request_hash(params)

    case Repo.get_by(IdempotencyKey, merchant_id: merchant.id, key: idempotency_key) do
      %IdempotencyKey{} = existing ->
        handle_existing_idempotency(existing, request_hash)

      nil ->
        create_new_transaction_with_idempotency(ctx, params, idempotency_key, request_hash)
    end
  end

  defp handle_existing_idempotency(
         %IdempotencyKey{
           request_hash: existing_hash,
           response_body: response_body,
           status_code: status_code
         },
         request_hash
       )
       when existing_hash == request_hash and not is_nil(response_body) and
              not is_nil(status_code) do
    body =
      case Jason.decode(response_body) do
        {:ok, decoded} -> decoded
        _ -> %{"raw" => response_body}
      end

    {:ok, status_code, body}
  end

  defp handle_existing_idempotency(%IdempotencyKey{request_hash: existing_hash}, request_hash)
       when existing_hash != request_hash do
    error = %{
      code: "SCHEMA_IDEMPOTENCY_MISMATCH",
      message: "Idempotency key has already been used with different parameters",
      layer: "schema",
      details: [
        %{
          field: "Idempotency-Key",
          rule: "immutability",
          message: "cannot be reused with different request payload"
        }
      ]
    }

    body = %{
      success: false,
      error: error,
      metadata: metadata()
    }

    {:error, 400, body}
  end

  defp handle_existing_idempotency(_key, _request_hash) do
    # Existing key with same hash but no stored response yet - treat as conflict.
    error = %{
      code: "RISK_IDEMPOTENCY_IN_PROGRESS",
      message: "Another request with the same idempotency key is in progress",
      layer: "risk",
      details: [
        %{
          field: "Idempotency-Key",
          rule: "concurrency",
          message: "duplicate in-flight request detected"
        }
      ]
    }

    body = %{
      success: false,
      error: error,
      metadata: metadata()
    }

    {:error, 429, body}
  end

  defp create_new_transaction_with_idempotency(
         %{merchant: merchant} = ctx,
         params,
         idempotency_key,
         request_hash
       ) do
    idempotency_changeset =
      IdempotencyKey.changeset(%IdempotencyKey{}, %{
        key: idempotency_key,
        merchant_id: merchant.id,
        request_hash: request_hash,
        locked_at: DateTime.utc_now()
      })

    case Repo.insert(idempotency_changeset) do
      {:ok, idempotency_record} ->
        create_transaction_and_event(ctx, idempotency_record)

      {:error, changeset} ->
        # Unique constraint race; re-fetch and delegate to existing handler.
        case changeset.errors do
          [key: _] ->
            existing =
              Repo.get_by(IdempotencyKey,
                merchant_id: merchant.id,
                key: idempotency_key
              )

            handle_existing_idempotency(existing, request_hash)

          _ ->
            {:error, 500, internal_error_body("IDEMPOTENCY_INSERT_FAILED")}
        end
    end
  end

  defp create_transaction_and_event(
         %{
           merchant: merchant,
           payment_method: payment_method,
           request: request,
           compliance_flags: flags
         } = ctx,
         %IdempotencyKey{} = idempotency_record
       ) do
    compliance_string =
      flags
      |> List.wrap()
      |> Enum.uniq()
      |> Enum.join(",")

    tx_changeset =
      Transaction.changeset(%Transaction{}, %{
        merchant_id: merchant.id,
        payment_method_id: payment_method.id,
        amount: request.amount,
        currency: request.currency,
        reference_id: request.reference_id,
        status: "processing",
        customer_email: request.customer.email,
        customer_phone: request.customer.phone,
        compliance_flags: compliance_string
      })

    case Repo.insert(tx_changeset) do
      {:ok, transaction} ->
        # Record initial event
        event_changeset =
          TransactionEvent.changeset(%TransactionEvent{}, %{
            transaction_id: transaction.id,
            event_type: "transaction_created",
            payload: %{
              amount: request.amount,
              currency: request.currency,
              merchant_id: merchant.id,
              payment_method_id: payment_method.id
            }
          })

        {:ok, _event} = Repo.insert(event_changeset)

        # Publish async event via PubSub
        Publisher.publish(transaction, "transaction_created", %{
          merchant_id: merchant.id,
          payment_method_code: payment_method.code
        })

        response_body = build_success_response(transaction, ctx)

        # Persist response on idempotency record
        _ =
          idempotency_record
          |> IdempotencyKey.changeset(%{
            response_body: Jason.encode!(response_body),
            status_code: 201,
            last_used_at: DateTime.utc_now(),
            transaction_id: transaction.id
          })
          |> Repo.update()

        {:ok, 201, response_body}

      {:error, _changeset} ->
        {:error, 500, internal_error_body("TRANSACTION_CREATE_FAILED")}
    end
  end

  # -- helpers ----------------------------------------------------------------

  defp status_for_layer(:schema), do: 400
  defp status_for_layer(:entity), do: 403
  defp status_for_layer(:business_rules), do: 422
  defp status_for_layer(:risk), do: 429
  defp status_for_layer(_), do: 400

  defp metadata do
    %{
      request_id: Ecto.UUID.generate(),
      timestamp:
        DateTime.utc_now()
        |> DateTime.truncate(:second)
        |> DateTime.to_iso8601()
    }
  end

  defp internal_error_body(code) do
    %{
      success: false,
      error: %{
        code: code,
        message: "Internal server error",
        layer: "internal",
        details: []
      },
      metadata: metadata()
    }
  end

  defp unwrap_transaction({:ok, {:ok, status, body}}), do: {:ok, status, body}
  defp unwrap_transaction({:ok, {:error, status, body}}), do: {:error, status, body}

  defp unwrap_transaction({:error, _reason}) do
    {:error, 500, internal_error_body("DB_TRANSACTION_FAILED")}
  end

  defp request_hash(params) do
    params
    |> Jason.encode!()
    |> then(&:crypto.hash(:sha256, &1))
    |> Base.encode16(case: :lower)
  end
end


