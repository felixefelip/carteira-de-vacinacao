module AtendimentosHelper
  def classe_do_status_do_atendimento(atendimento)
    case atendimento.status
    when 'realizado' then 'badge-success'
    when 'planejado', 'cancelado' then 'badge-neutral'
    else 'badge-warning'
    end
  end

  def rotulo_do_status_do_atendimento(status)
    t(status, scope: 'activerecord.attributes.atendimento.statuses')
  end

  def rotulo_do_tipo_de_atendimento(tipo)
    t(tipo, scope: 'activerecord.attributes.atendimento.tipos')
  end

  def opcoes_de_status_do_atendimento
    Atendimento.statuses.keys.map { |status| [rotulo_do_status_do_atendimento(status), status] }
  end

  def opcoes_de_tipo_de_atendimento
    Atendimento.tipos.keys.map { |tipo| [rotulo_do_tipo_de_atendimento(tipo), tipo] }
  end
end
