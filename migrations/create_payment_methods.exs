defmodule Isupayx.Repo.Migrations.CreatePaymentMethods do
  use Ecto.Migration

  def change do
    create table(:payment_methods) do
      add :code, :string, null: false
      add :name, :string, null: false
      add :enabled, :boolean, null: false, default: true

      timestamps()
    end

    create unique_index(:payment_methods, [:code])
    create index(:payment_methods, [:enabled])
  end
end


