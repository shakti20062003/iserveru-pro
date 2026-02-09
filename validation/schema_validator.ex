defmodule Isupayx.Validation.SchemaValidator do
  @moduledoc """
  Layer 1: Schema validation.

  - Validates required fields and basic types.
  - Validates formats (email, phone, currency).
  - Enforces simple constraints (amount > 0).
  - Does **not** hit the database.

  On success, returns a normalized request map.
  On failure, returns `{:error, :schema, error_map}`.
  """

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

  @spec validate(map(), map()) :: {:ok, map()} | {:error, :schema, error()}
  def validate(params, headers \\ %{}) do
    with :ok <- validate_required_headers(headers),
         :ok <- validate_required_body_fields(params),
         :ok <- validate_types(params),
         :ok <- validate_formats(params),
         :ok <- validate_constraints(params) do
      {:ok, normalize(params, headers)}
    else
      {:error, error} ->
        {:error, :schema, error}
    end
  end

  # -- header checks ---------------------------------------------------------

  defp validate_required_headers(%{"api_key" => nil} = _headers),
    do: missing_header("X-Api-Key")

  defp validate_required_headers(%{"api_key" => ""} = _headers),
    do: missing_header("X-Api-Key")

  defp validate_required_headers(%{"idempotency_key" => nil} = _headers),
    do: missing_header("Idempotency-Key")

  defp validate_required_headers(%{"idempotency_key" => ""} = _headers),
    do: missing_header("Idempotency-Key")

  defp validate_required_headers(_headers), do: :ok

  defp missing_header(header_name) do
    {:error,
     build_error("SCHEMA_MISSING_HEADER", "Required header #{header_name} is missing", [
       %{field: header_name, rule: "required", message: "is required"}
     ])}
  end

  # -- body field checks -----------------------------------------------------

  defp validate_required_body_fields(params) do
    required = [
      "amount",
      "currency",
      "payment_method",
      "reference_id",
      "customer",
      "customer.email",
      "customer.phone"
    ]

    missing =
      Enum.filter(required, fn path ->
        case get_in_path(params, path) do
          nil -> true
          "" -> true
          _ -> false
        end
      end)

    case missing do
      [] ->
        :ok

      fields ->
        details =
          Enum.map(fields, fn field ->
            %{field: field, rule: "required", message: "is required"}
          end)

        {:error,
         build_error(
           "SCHEMA_MISSING_FIELD",
           "One or more required fields are missing",
           details
         )}
    end
  end

  defp validate_types(params) do
    amount = params["amount"]

    cond do
      is_number(amount) ->
        :ok

      is_binary(amount) ->
        case Decimal.parse(amount) do
          {:ok, _} ->
            :ok

          :error ->
            {:error,
             build_error("SCHEMA_INVALID_TYPE", "Invalid type for amount", [
               %{field: "amount", rule: "number", message: "must be a number"}
             ])}
        end

      true ->
        {:error,
         build_error("SCHEMA_INVALID_TYPE", "Invalid type for amount", [
           %{field: "amount", rule: "number", message: "must be a number"}
         ])}
    end
  end

  defp validate_formats(params) do
    email = get_in_path(params, "customer.email")
    phone = get_in_path(params, "customer.phone")
    currency = params["currency"]

    cond do
      not String.match?(to_string(email), ~r/@/) ->
        {:error,
         build_error("SCHEMA_INVALID_FORMAT", "Invalid email format", [
           %{field: "customer.email", rule: "format", message: "must contain @ sign"}
         ])}

      not String.match?(to_string(phone), ~r/^\+?\d{7,15}$/) ->
        {:error,
         build_error("SCHEMA_INVALID_FORMAT", "Invalid phone format", [
           %{
             field: "customer.phone",
             rule: "format",
             message: "must be E.164-like (+ and 7-15 digits)"
           }
         ])}

      not is_binary(currency) or String.length(currency) != 3 ->
        {:error,
         build_error("SCHEMA_INVALID_FORMAT", "Invalid currency code", [
           %{field: "currency", rule: "length", message: "must be a 3-letter code"}
         ])}

      true ->
        :ok
    end
  end

  defp validate_constraints(params) do
    amount =
      case params["amount"] do
        n when is_number(n) -> Decimal.from_float(n * 1.0)
        <<_::binary>> = s -> elem(Decimal.parse(s), 0)
      end

    if Decimal.cmp(amount, Decimal.new("0")) == :gt do
      :ok
    else
      {:error,
       build_error("SCHEMA_CONSTRAINT_VIOLATION", "Amount must be greater than zero", [
         %{field: "amount", rule: "greater_than", message: "must be > 0"}
       ])}
    end
  rescue
    _ ->
      {:error,
       build_error("SCHEMA_INVALID_TYPE", "Invalid amount value", [
         %{field: "amount", rule: "number", message: "must be a valid number"}
       ])}
  end

  # -- helpers ---------------------------------------------------------------

  defp normalize(params, headers) do
    amount =
      case params["amount"] do
        n when is_number(n) -> Decimal.from_float(n * 1.0)
        <<_::binary>> = s -> elem(Decimal.parse(s), 0)
      end

    %{
      request: %{
        amount: amount,
        currency: String.upcase(params["currency"]),
        payment_method: params["payment_method"],
        reference_id: params["reference_id"],
        customer: %{
          email: get_in_path(params, "customer.email"),
          phone: get_in_path(params, "customer.phone")
        }
      },
      headers: %{
        api_key: Map.get(headers, "api_key"),
        idempotency_key: Map.get(headers, "idempotency_key")
      }
    }
  end

  defp get_in_path(map, path) do
    keys =
      path
      |> String.split(".")
      |> Enum.map(&to_string/1)

    do_get_in(map, keys)
  end

  defp do_get_in(nil, _keys), do: nil
  defp do_get_in(value, []), do: value

  defp do_get_in(map, [key | rest]) when is_map(map) do
    do_get_in(Map.get(map, key), rest)
  end

  defp do_get_in(_other, _keys), do: nil

  defp build_error(code, message, details) do
    %{
      code: code,
      message: message,
      layer: "schema",
      details: details
    }
  end
end


