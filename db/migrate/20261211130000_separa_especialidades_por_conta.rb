class SeparaEspecialidadesPorConta < ActiveRecord::Migration[8.1]
  LISTA = 'packs/atendimento_clinico/config/especialidades_padrao.yml'.freeze
  ATENDIMENTOS = %i[agendamentos consultas documentos].freeze

  def up
    add_column :especialidades, :padrao, :boolean, default: false, null: false
    remove_index :especialidades, :nome
    criar_user_especialidades

    cadastrar_padrao
    separar_personalizadas

    add_index :especialidades, :nome, unique: true, where: 'padrao', name: :index_especialidades_on_nome_quando_padrao
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def criar_user_especialidades
    create_table :user_especialidades do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :especialidade, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.timestamps
    end
  end

  def cadastrar_padrao
    YAML.load_file(Rails.root.join(LISTA)).each do |nome|
      nome = connection.quote(nome)
      existente = select_value("SELECT id FROM especialidades WHERE LOWER(BTRIM(nome)) = LOWER(#{nome}) ORDER BY id")

      if existente
        execute "UPDATE especialidades SET padrao = TRUE, nome = #{nome} WHERE id = #{existente}"
      else
        execute <<~SQL.squish
          INSERT INTO especialidades (nome, padrao, created_at, updated_at)
          VALUES (#{nome}, TRUE, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
        SQL
      end
    end
  end

  def separar_personalizadas
    contas = contas_por_especialidade

    select_values('SELECT id FROM especialidades WHERE NOT padrao ORDER BY id').each do |especialidade_id|
      dona, *demais = contas.fetch(especialidade_id) { [select_value('SELECT MIN(id) FROM users')].compact }
      next execute("DELETE FROM especialidades WHERE id = #{especialidade_id}") if dona.nil?

      vincular(especialidade_id, dona)
      demais.each { |user_id| copiar_para_conta(especialidade_id, user_id) }
    end
  end

  def contas_por_especialidade
    usos = ATENDIMENTOS.map do |tabela|
      "SELECT especialidade_id, pessoas.user_id FROM #{tabela} INNER JOIN pessoas ON pessoas.id = #{tabela}.pessoa_id"
    end
    usos << 'SELECT especialidade_id, user_id FROM profissionais'

    select_rows("SELECT * FROM (#{usos.join(' UNION ')}) usos WHERE especialidade_id IS NOT NULL ORDER BY 1, 2")
      .group_by(&:first).transform_values { |linhas| linhas.map(&:last) }
  end

  def vincular(especialidade_id, user_id)
    execute <<~SQL.squish
      INSERT INTO user_especialidades (user_id, especialidade_id, created_at, updated_at)
      VALUES (#{user_id}, #{especialidade_id}, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
    SQL
  end

  def copiar_para_conta(especialidade_id, user_id)
    copia_id = select_value(<<~SQL.squish)
      INSERT INTO especialidades (nome, created_at, updated_at)
      SELECT nome, created_at, updated_at FROM especialidades WHERE id = #{especialidade_id}
      RETURNING id
    SQL
    vincular(copia_id, user_id)

    execute <<~SQL.squish
      UPDATE profissionais SET especialidade_id = #{copia_id}
      WHERE especialidade_id = #{especialidade_id} AND user_id = #{user_id}
    SQL
    ATENDIMENTOS.each do |tabela|
      execute <<~SQL.squish
        UPDATE #{tabela} SET especialidade_id = #{copia_id}
        WHERE especialidade_id = #{especialidade_id}
          AND pessoa_id IN (SELECT id FROM pessoas WHERE user_id = #{user_id})
      SQL
    end
  end
end
