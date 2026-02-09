defmodule Isupayx.Repo.Migrations.CreateTransactionEvents do
  use Ecto.Migration

  def change do
    create table(:transaction_events) do
      add :transaction_id, references(:transactions, on_delete: :delete_all), null: false
      add :event_type, :string, null: false
      add :payload, :map, null: false, default: %{}

      timestamps(updated_at: false)
    end

    create index(:transaction_events, [:transaction_id])
    create index(:transaction_events, [:event_type])
  end
end


