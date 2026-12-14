class UnificaConsultasEAgendamentosEmAtendimentos < ActiveRecord::Migration[8.1]
  COLUNAS_COMUNS = %w[pessoa_id especialidade_id profissional_id estabelecimento_id motivo inicio_em status
                      duracao_minutos observacoes valor pago_em created_at updated_at].freeze

  def up
    transformar_consultas_em_atendimentos
    trazer_dados_dos_agendamentos
    vincular_documentos_aos_atendimentos

    rename_column :prescricoes, :consulta_id, :atendimento_id
    remove_reference :documentos, :consulta, foreign_key: { on_delete: :nullify }, index: true
    remove_reference :atendimentos, :agendamento, foreign_key: true, index: { unique: true }
    drop_table :documento_agendamentos
    drop_table :agendamentos
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def transformar_consultas_em_atendimentos
    rename_table :consultas, :atendimentos
    rename_column :atendimentos, :realizada_em, :inicio_em

    change_table :atendimentos, bulk: true do |t|
      t.string :tipo
      t.string :status, null: false, default: 'realizado'
      t.integer :duracao_minutos
      t.text :observacoes
      t.decimal :valor, precision: 10, scale: 2
      t.date :pago_em
    end
    change_column_default :atendimentos, :status, from: 'realizado', to: 'agendado'
    execute "UPDATE atendimentos SET tipo = 'consulta'"
  end

  def trazer_dados_dos_agendamentos
    execute <<~SQL.squish
      UPDATE atendimentos SET duracao_minutos = agendamentos.duracao_minutos,
        observacoes = agendamentos.observacoes, valor = agendamentos.valor, pago_em = agendamentos.pago_em
      FROM agendamentos WHERE atendimentos.agendamento_id = agendamentos.id
    SQL

    execute <<~SQL.squish
      INSERT INTO atendimentos (#{COLUNAS_COMUNS.join(', ')}, agendamento_id)
      SELECT #{COLUNAS_COMUNS.join(', ')}, id FROM agendamentos
      WHERE NOT EXISTS (SELECT 1 FROM atendimentos WHERE atendimentos.agendamento_id = agendamentos.id)
    SQL
  end

  def vincular_documentos_aos_atendimentos
    create_table :documento_atendimentos do |t|
      t.references :documento, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.references :atendimento, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :documento_atendimentos, %i[documento_id atendimento_id], unique: true,
                                              name: 'index_documento_atendimentos_unicos'

    execute <<~SQL.squish
      INSERT INTO documento_atendimentos (documento_id, atendimento_id, created_at, updated_at)
      SELECT documento_agendamentos.documento_id, atendimentos.id, NOW(), NOW()
      FROM documento_agendamentos JOIN atendimentos ON atendimentos.agendamento_id = documento_agendamentos.agendamento_id
      UNION
      SELECT id, consulta_id, NOW(), NOW() FROM documentos WHERE consulta_id IS NOT NULL
      ON CONFLICT (documento_id, atendimento_id) DO NOTHING
    SQL
  end
end
