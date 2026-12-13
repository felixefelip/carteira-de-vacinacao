class LeitorDeDocumentos
  module Esquema
    TEXTO = { anyOf: [{ type: 'string' }, { type: 'null' }] }.freeze
    DATA = { anyOf: [{ type: 'string', format: 'date' }, { type: 'null' }] }.freeze

    PROFISSIONAL = {
      type: 'object',
      additionalProperties: false,
      required: %w[nome registro especialidade],
      properties: { nome: TEXTO, registro: TEXTO, especialidade: TEXTO },
    }.freeze

    MEDICAMENTO = {
      type: 'object',
      additionalProperties: false,
      required: %w[nome principio_ativo apresentacao posologia via_administracao duracao_em_dias uso_continuo
                   orientacoes],
      properties: {
        nome: TEXTO,
        principio_ativo: TEXTO,
        apresentacao: TEXTO,
        posologia: TEXTO,
        via_administracao: TEXTO,
        duracao_em_dias: { anyOf: [{ type: 'integer' }, { type: 'null' }] },
        uso_continuo: { type: 'boolean' },
        orientacoes: TEXTO,
      },
    }.freeze

    AGENDAMENTO = {
      type: 'object',
      additionalProperties: false,
      required: %w[motivo data horario profissional_nome especialidade estabelecimento],
      properties: {
        motivo: TEXTO, data: DATA, horario: TEXTO, profissional_nome: TEXTO, especialidade: TEXTO,
        estabelecimento: TEXTO
      },
    }.freeze

    DOCUMENTO = {
      type: 'object',
      additionalProperties: false,
      required: %w[tipo_identificado paciente_nome data profissional estabelecimento observacoes medicamentos
                   agendamentos campos_incertos],
      properties: {
        tipo_identificado: { type: 'string', enum: Documento.tipos.keys },
        paciente_nome: TEXTO,
        data: DATA,
        profissional: PROFISSIONAL,
        estabelecimento: TEXTO,
        observacoes: TEXTO,
        medicamentos: { type: 'array', items: MEDICAMENTO },
        agendamentos: { type: 'array', items: AGENDAMENTO },
        campos_incertos: { type: 'array', items: { type: 'string' } },
      },
    }.freeze
  end
end
