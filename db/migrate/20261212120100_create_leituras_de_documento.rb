class CreateLeiturasDeDocumento < ActiveRecord::Migration[8.1]
  def change
    create_table :leituras_de_documento do |t|
      t.references :documento, null: false, foreign_key: { on_delete: :cascade }
      t.string :status, null: false, default: 'pendente'
      t.jsonb :dados
      t.string :modelo
      t.jsonb :uso
      t.text :erro
      t.datetime :aplicada_em
      t.timestamps
    end

    add_column :users, :leitura_por_ia_autorizada_em, :datetime
    add_column :profissionais, :registro, :string
  end
end
