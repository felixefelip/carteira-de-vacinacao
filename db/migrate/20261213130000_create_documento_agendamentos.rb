class CreateDocumentoAgendamentos < ActiveRecord::Migration[8.1]
  def up
    create_table :documento_agendamentos do |t|
      t.references :documento, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :agendamento, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :documento_agendamentos, %i[documento_id agendamento_id], unique: true
    copiar_vinculos_existentes
    remove_reference :documentos, :agendamento, foreign_key: { on_delete: :nullify }, index: true
  end

  def down
    add_reference :documentos, :agendamento, foreign_key: { on_delete: :nullify }

    execute <<~SQL.squish
      UPDATE documentos SET agendamento_id = (
        SELECT MIN(agendamento_id) FROM documento_agendamentos WHERE documento_id = documentos.id
      )
    SQL

    drop_table :documento_agendamentos
  end

  private

  def copiar_vinculos_existentes
    execute <<~SQL.squish
      INSERT INTO documento_agendamentos (documento_id, agendamento_id, created_at, updated_at)
      SELECT id, agendamento_id, NOW(), NOW() FROM documentos WHERE agendamento_id IS NOT NULL
    SQL
  end
end
