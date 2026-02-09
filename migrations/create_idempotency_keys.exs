defmodule Isupayx.Repo.Migrations.CreateIdempotencyKeys do
  use Ecto.Migration

  def change do
    create table(:idempotency_keys) do
      add :key, :string, null: false
      add :merchant_id, references(:merchants, on_delete: :delete_all), null: false

      add :request_hash, :string, null: false
      add :response_body, :text
      add :status_code, :integer

      add :transaction_id, references(:transactions, on_delete: :nilify_all)

      add :locked_at, :utc_datetime_usec
      add :last_used_at, :utc_datetime_usec

      timestamps()
    end

    create unique_index(:idempotency_keys, [:merchant_id, :key],
             name: :idempotency_keys_merchant_key_unique_index
           )

    create index(:idempotency_keys, [:transaction_id])
    create index(:idempotency_keys, [:inserted_at])
  end
end


