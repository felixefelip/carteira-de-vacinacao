class SeparaCadastrosClinicosPorConta < ActiveRecord::Migration[8.1]
  USOS = {
    profissionais: { profissional_id: %i[agendamentos consultas] },
    estabelecimentos: { estabelecimento_id: %i[agendamentos consultas] },
    medicamentos: { medicamento_id: %i[prescricoes] },
  }.freeze

  COLUNAS = {
    profissionais: %i[nome especialidade_id created_at updated_at],
    estabelecimentos: %i[nome created_at updated_at],
    medicamentos: %i[nome principio_ativo apresentacao created_at updated_at],
  }.freeze

  def up
    remove_index :profissionais, %i[nome especialidade_id]
    remove_index :estabelecimentos, :nome
    remove_index :medicamentos, :nome

    USOS.each { |tabela, usos| separar_por_conta(tabela, *usos.first) }

    add_index :profissionais, %i[user_id nome especialidade_id], unique: true, nulls_not_distinct: true
    add_index :estabelecimentos, %i[user_id nome], unique: true
    add_index :medicamentos, %i[user_id nome]
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end

  private

  def separar_por_conta(tabela, coluna, tabelas_de_uso)
    add_reference tabela, :user, index: false, foreign_key: { on_delete: :cascade }

    contas_por_cadastro(coluna, tabelas_de_uso).each do |cadastro_id, (dona, *demais)|
      execute "UPDATE #{tabela} SET user_id = #{dona} WHERE id = #{cadastro_id}"
      demais.each { |user_id| copiar_para_conta(tabela, coluna, tabelas_de_uso, cadastro_id:, user_id:) }
    end

    execute "UPDATE #{tabela} SET user_id = (SELECT MIN(id) FROM users) WHERE user_id IS NULL"
    execute "DELETE FROM #{tabela} WHERE user_id IS NULL"
    change_column_null tabela, :user_id, false
  end

  def contas_por_cadastro(coluna, tabelas_de_uso)
    usos = tabelas_de_uso.map { |uso| sql_de_uso(uso, coluna) }.join(' UNION ')

    select_rows("#{usos} ORDER BY 1, 2").group_by(&:first).transform_values { |linhas| linhas.map(&:last) }
  end

  def sql_de_uso(uso, coluna)
    <<~SQL.squish
      SELECT uso.#{coluna}, pessoas.user_id
      FROM #{uso} uso
      #{'INNER JOIN consultas ON consultas.id = uso.consulta_id' if uso == :prescricoes}
      INNER JOIN pessoas ON pessoas.id = #{uso == :prescricoes ? 'consultas' : 'uso'}.pessoa_id
      WHERE uso.#{coluna} IS NOT NULL
    SQL
  end

  def copiar_para_conta(tabela, coluna, tabelas_de_uso, cadastro_id:, user_id:)
    colunas = COLUNAS.fetch(tabela).join(', ')
    copia_id = select_value(<<~SQL.squish)
      INSERT INTO #{tabela} (#{colunas}, user_id)
      SELECT #{colunas}, #{user_id} FROM #{tabela} WHERE id = #{cadastro_id}
      RETURNING id
    SQL

    tabelas_de_uso.each do |uso|
      execute <<~SQL.squish
        UPDATE #{uso} SET #{coluna} = #{copia_id}
        WHERE #{coluna} = #{cadastro_id} AND #{condicao_da_conta(uso, user_id)}
      SQL
    end
  end

  def condicao_da_conta(uso, user_id)
    pessoas = "SELECT id FROM pessoas WHERE user_id = #{user_id}"
    return "pessoa_id IN (#{pessoas})" unless uso == :prescricoes

    "consulta_id IN (SELECT id FROM consultas WHERE pessoa_id IN (#{pessoas}))"
  end
end
