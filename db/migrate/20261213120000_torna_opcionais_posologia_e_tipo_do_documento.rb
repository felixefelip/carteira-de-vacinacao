class TornaOpcionaisPosologiaETipoDoDocumento < ActiveRecord::Migration[8.1]
  def change
    change_column_null :prescricoes, :posologia, true
    change_column_null :documentos, :tipo, true
  end
end
