class RevisaoDeLeitura
  class AgendamentoLido
    include ActiveModel::Model
    include ActiveModel::Attributes

    STATUS = %w[agendado planejado realizado].freeze

    attribute :incluir, :boolean, default: true
    attribute :vinculado_id, :string
    attribute :motivo, :string
    attribute :data, :date
    attribute :horario, :string
    attribute :status, :string, default: 'agendado'
    attribute :tipo, :string
    attribute :profissional_id, :string
    attribute :especialidade_id, :string
    attribute :estabelecimento_id, :string
    attribute :profissional_lido, :string
    attribute :estabelecimento_lido, :string

    validates :vinculado_id, presence: true, if: :incluir
    validates :motivo, :data, presence: true, if: :novo?
    validates :status, inclusion: { in: STATUS }, if: :novo?
    validates :tipo, inclusion: { in: Atendimento.tipos.keys }, allow_blank: true
    validates :horario, format: { with: /\A\d{2}:\d{2}/ }, allow_blank: true

    def novo? = incluir && vinculado_id == NOVO

    def inicio_em
      hora, minuto = horario.to_s.split(':').map(&:to_i)
      data.in_time_zone.change(hour: hora || 0, min: minuto || 0)
    end
  end
end
