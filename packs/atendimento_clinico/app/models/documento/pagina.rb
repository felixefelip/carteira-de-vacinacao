# == Schema Information
#
# Table name: documento_paginas
#
#  id           :bigint           not null, primary key
#  posicao      :integer          not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  documento_id :bigint           not null
#
class Documento
  class Pagina < ApplicationRecord
    TIPOS_ACEITOS = %w[application/pdf image/png image/jpeg image/webp].freeze
    TAMANHO_MAXIMO = 10.megabytes

    belongs_to :documento, inverse_of: :paginas
    has_one_attached :arquivo

    validates :arquivo, presence: true
    validates :posicao, numericality: { only_integer: true, greater_than: 0 }
    validate :arquivo_precisa_ser_aceito, if: -> { arquivo.attached? }

    private

    def arquivo_precisa_ser_aceito
      unless TIPOS_ACEITOS.include?(arquivo.content_type)
        errors.add(:arquivo, "#{arquivo.filename} precisa ser PDF, PNG, JPEG ou WEBP")
      end

      return unless arquivo.byte_size > TAMANHO_MAXIMO

      errors.add(:arquivo, "#{arquivo.filename} precisa ter no máximo #{TAMANHO_MAXIMO / 1.megabyte} MB")
    end
  end
end
