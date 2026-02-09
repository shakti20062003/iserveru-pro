defmodule Isupayx.Repo.Migrations.CreateMerchants do
  use Ecto.Migration

  def change do
    create table(:merchants) do
      add :name, :string, null: false
      add :email, :string, null: false
      add :api_key, :string, null: false
      add :kyc_status, :string, null: false, default: "pending"
      add :status, :string, null: false, default: "inactive"
      add :webhook_url, :string

      timestamps()
    end

    create unique_index(:merchants, [:api_key])
    create index(:merchants, [:status])
    create index(:merchants, [:kyc_status])
  end
end


