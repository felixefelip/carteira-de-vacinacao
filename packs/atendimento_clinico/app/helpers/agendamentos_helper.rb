module AgendamentosHelper
  def classe_do_status_do_agendamento(agendamento)
    case agendamento.status
    when 'realizado' then 'badge-success'
    when 'planejado', 'cancelado' then 'badge-neutral'
    else 'badge-warning'
    end
  end
end
