class RevisaoDeLeitura
  class Item
    include ActiveModel::Model
    include ActiveModel::Attributes

    attribute :incluir, :boolean, default: true
    attribute :medicamento_id, :string
    attribute :medicamento_nome, :string
    attribute :principio_ativo, :string
    attribute :apresentacao, :string
    attribute :posologia, :string
    attribute :via_administracao, :string
    attribute :inicio_em, :date
    attribute :termino_em, :date
    attribute :orientacoes, :string

    validates :posologia, :inicio_em, presence: true, if: :incluir
    validates :medicamento_nome, presence: true, if: -> { incluir && medicamento_id == NOVO }
    validates :medicamento_id, presence: true, if: :incluir
    validate :termino_nao_pode_anteceder_inicio, if: :incluir

    private

    def termino_nao_pode_anteceder_inicio
      return if inicio_em.blank? || termino_em.blank? || termino_em >= inicio_em

      errors.add(:termino_em, 'não pode ser anterior ao início do tratamento')
    end
  end
end
