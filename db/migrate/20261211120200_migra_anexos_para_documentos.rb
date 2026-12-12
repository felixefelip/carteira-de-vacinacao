class MigraAnexosParaDocumentos < ActiveRecord::Migration[8.1]
  ORIGENS = { 'Agendamento' => :agendamento, 'Consulta' => :consulta }.freeze

  def up
    ORIGENS.each { |classe, vinculo| anexos_de(classe).each { |anexo| converter(anexo, vinculo) } }
  end

  def down
    ORIGENS.each { |classe, vinculo| devolver_anexos(classe, vinculo) }
    execute <<~SQL.squish
      DELETE FROM documentos
      WHERE NOT EXISTS (
        SELECT 1 FROM documento_paginas pagina
        INNER JOIN active_storage_attachments anexo
          ON anexo.record_id = pagina.id AND anexo.record_type = 'Documento::Pagina'
        WHERE pagina.documento_id = documentos.id
      )
    SQL
  end

  private

  def anexos_de(classe)
    select_rows(<<~SQL.squish)
      SELECT id, record_id FROM active_storage_attachments
      WHERE record_type = '#{classe}' AND name = 'anexos' ORDER BY id
    SQL
  end

  def converter((anexo_id, origem_id), vinculo)
    documento_id = select_value(<<~SQL.squish)
      INSERT INTO documentos (tipo, pessoa_id, #{vinculo}_id, profissional_id, especialidade_id,
                              estabelecimento_id, created_at, updated_at)
      SELECT 'outros', origem.pessoa_id, origem.id, origem.profissional_id, origem.especialidade_id,
             origem.estabelecimento_id, anexo.created_at, anexo.created_at
      FROM #{vinculo.to_s.pluralize} origem, active_storage_attachments anexo
      WHERE origem.id = #{origem_id} AND anexo.id = #{anexo_id}
      RETURNING id
    SQL

    vincular_pagina(anexo_id, documento_id) if documento_id
  end

  def vincular_pagina(anexo_id, documento_id)
    pagina_id = select_value(<<~SQL.squish)
      INSERT INTO documento_paginas (documento_id, posicao, created_at, updated_at)
      SELECT id, 1, created_at, updated_at FROM documentos WHERE id = #{documento_id}
      RETURNING id
    SQL

    execute <<~SQL.squish
      UPDATE active_storage_attachments
      SET record_type = 'Documento::Pagina', record_id = #{pagina_id}, name = 'arquivo'
      WHERE id = #{anexo_id}
    SQL
  end

  def devolver_anexos(classe, vinculo)
    execute <<~SQL.squish
      UPDATE active_storage_attachments anexo
      SET record_type = '#{classe}', record_id = documento.#{vinculo}_id, name = 'anexos'
      FROM documento_paginas pagina
      INNER JOIN documentos documento ON documento.id = pagina.documento_id
      WHERE anexo.record_type = 'Documento::Pagina' AND anexo.record_id = pagina.id
        AND documento.#{vinculo}_id IS NOT NULL
    SQL
  end
end
