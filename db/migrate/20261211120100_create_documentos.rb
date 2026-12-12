class CreateDocumentos < ActiveRecord::Migration[8.1]
  def change
    create_table :documentos do |t|
      t.string :tipo, null: false
      t.date :emitido_em
      t.text :observacoes
      adicionar_vinculos(t)
      adicionar_cadastros_clinicos(t)
      t.timestamps
    end

    add_index :documentos, %i[pessoa_id emitido_em]

    create_table :documento_paginas do |t|
      t.references :documento, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.integer :posicao, null: false
      t.timestamps
    end

    add_index :documento_paginas, %i[documento_id posicao]
    add_reference :prescricoes, :documento, foreign_key: { on_delete: :nullify }
  end

  private

  def adicionar_vinculos(table)
    table.references :pessoa, null: false, index: false, foreign_key: { on_delete: :cascade }
    table.references :consulta, foreign_key: { on_delete: :nullify }
    table.references :agendamento, foreign_key: { on_delete: :nullify }
  end

  def adicionar_cadastros_clinicos(table)
    table.references :profissional, foreign_key: true
    table.references :especialidade, foreign_key: true
    table.references :estabelecimento, foreign_key: true
  end
end
