defmodule Isupayx.Repo.Migrations.CreateTransactions do
  use Ecto.Migration

  def change do
    create table(:transactions) do
      add :merchant_id, references(:merchants, on_delete: :restrict), null: false
      add :payment_method_id, references(:payment_methods, on_delete: :restrict), null: false

      add :amount, :decimal, precision: 18, scale: 2, null: false
      add :currency, :string, null: false
      add :reference_id, :string, null: false

      add :status, :string, null: false, default: "pending"

      add :customer_email, :string, null: false
      add :customer_phone, :string, null: false

      add :compliance_flags, :string, null: false, default: ""

      timestamps()
    end

    create index(:transactions, [:merchant_id])
    create index(:transactions, [:payment_method_id])
    create index(:transactions, [:status])
    create index(:transactions, [:inserted_at])
    create unique_index(:transactions, [:merchant_id, :reference_id])
  end
end


