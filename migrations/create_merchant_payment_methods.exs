defmodule Isupayx.Repo.Migrations.CreateMerchantPaymentMethods do
  use Ecto.Migration

  def change do
    create table(:merchant_payment_methods) do
      add :merchant_id, references(:merchants, on_delete: :delete_all), null: false
      add :payment_method_id, references(:payment_methods, on_delete: :delete_all), null: false

      add :enabled, :boolean, null: false, default: false
      add :min_amount, :decimal, precision: 18, scale: 2, null: false, default: 0
      add :max_amount, :decimal, precision: 18, scale: 2, null: false, default: 200_000
      add :daily_limit, :decimal, precision: 18, scale: 2, null: false, default: 1_000_000
      add :transaction_fee_percentage, :decimal, precision: 5, scale: 2, null: false, default: 0

      timestamps()
    end

    create unique_index(:merchant_payment_methods, [:merchant_id, :payment_method_id],
             name: :merchant_payment_methods_merchant_payment_unique_index
           )

    create index(:merchant_payment_methods, [:merchant_id])
    create index(:merchant_payment_methods, [:payment_method_id])
  end
end


