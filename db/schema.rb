# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_11_130000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "agendamentos", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.integer "duracao_minutos"
    t.bigint "especialidade_id"
    t.bigint "estabelecimento_id"
    t.datetime "inicio_em", null: false
    t.string "motivo", null: false
    t.text "observacoes"
    t.date "pago_em"
    t.bigint "pessoa_id", null: false
    t.bigint "profissional_id"
    t.string "status", default: "agendado", null: false
    t.datetime "updated_at", null: false
    t.decimal "valor", precision: 10, scale: 2
    t.index ["especialidade_id"], name: "index_agendamentos_on_especialidade_id"
    t.index ["estabelecimento_id"], name: "index_agendamentos_on_estabelecimento_id"
    t.index ["pessoa_id", "inicio_em"], name: "index_agendamentos_on_pessoa_id_and_inicio_em"
    t.index ["pessoa_id"], name: "index_agendamentos_on_pessoa_id"
    t.index ["profissional_id"], name: "index_agendamentos_on_profissional_id"
  end

  create_table "cadernetas", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "pessoa_id", null: false
    t.datetime "updated_at", null: false
    t.index ["pessoa_id"], name: "index_cadernetas_on_pessoa_id"
  end

  create_table "consultas", force: :cascade do |t|
    t.bigint "agendamento_id"
    t.datetime "created_at", null: false
    t.bigint "especialidade_id"
    t.bigint "estabelecimento_id"
    t.string "motivo", null: false
    t.text "orientacoes"
    t.bigint "pessoa_id", null: false
    t.bigint "profissional_id"
    t.datetime "realizada_em", null: false
    t.text "resumo"
    t.datetime "updated_at", null: false
    t.index ["agendamento_id"], name: "index_consultas_on_agendamento_id", unique: true
    t.index ["especialidade_id"], name: "index_consultas_on_especialidade_id"
    t.index ["estabelecimento_id"], name: "index_consultas_on_estabelecimento_id"
    t.index ["pessoa_id", "realizada_em"], name: "index_consultas_on_pessoa_id_and_realizada_em"
    t.index ["profissional_id"], name: "index_consultas_on_profissional_id"
  end

  create_table "documento_paginas", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "documento_id", null: false
    t.integer "posicao", null: false
    t.datetime "updated_at", null: false
    t.index ["documento_id", "posicao"], name: "index_documento_paginas_on_documento_id_and_posicao"
  end

  create_table "documentos", force: :cascade do |t|
    t.bigint "agendamento_id"
    t.bigint "consulta_id"
    t.datetime "created_at", null: false
    t.date "emitido_em"
    t.bigint "especialidade_id"
    t.bigint "estabelecimento_id"
    t.text "observacoes"
    t.bigint "pessoa_id", null: false
    t.bigint "profissional_id"
    t.string "tipo", null: false
    t.datetime "updated_at", null: false
    t.index ["agendamento_id"], name: "index_documentos_on_agendamento_id"
    t.index ["consulta_id"], name: "index_documentos_on_consulta_id"
    t.index ["especialidade_id"], name: "index_documentos_on_especialidade_id"
    t.index ["estabelecimento_id"], name: "index_documentos_on_estabelecimento_id"
    t.index ["pessoa_id", "emitido_em"], name: "index_documentos_on_pessoa_id_and_emitido_em"
    t.index ["profissional_id"], name: "index_documentos_on_profissional_id"
  end

  create_table "dose_do_calendarios", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.float "idade_recomendada"
    t.datetime "updated_at", null: false
    t.bigint "vacina_id"
    t.index ["vacina_id"], name: "index_dose_do_calendarios_on_vacina_id"
  end

  create_table "doses", force: :cascade do |t|
    t.bigint "caderneta_id", null: false
    t.datetime "created_at", null: false
    t.date "data_vacinacao"
    t.bigint "fabricante_vacina_id", null: false
    t.string "local_codigo"
    t.string "lote_numero"
    t.string "tipo"
    t.datetime "updated_at", null: false
    t.string "vacinador_codigo"
    t.index ["caderneta_id"], name: "index_doses_on_caderneta_id"
    t.index ["fabricante_vacina_id"], name: "index_doses_on_fabricante_vacina_id"
  end

  create_table "especialidades", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "nome", null: false
    t.boolean "padrao", default: false, null: false
    t.datetime "updated_at", null: false
    t.index ["nome"], name: "index_especialidades_on_nome_quando_padrao", unique: true, where: "padrao"
  end

  create_table "estabelecimentos", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "nome", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "nome"], name: "index_estabelecimentos_on_user_id_and_nome", unique: true
  end

  create_table "fabricante_vacinas", force: :cascade do |t|
    t.bigint "caderneta_id"
    t.datetime "created_at", null: false
    t.string "descricao"
    t.datetime "updated_at", null: false
    t.bigint "vacina_id", null: false
    t.index ["caderneta_id"], name: "index_fabricante_vacinas_on_caderneta_id"
    t.index ["vacina_id"], name: "index_fabricante_vacinas_on_vacina_id"
  end

  create_table "fiscal_nota_fiscal_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.decimal "icms_aliquota"
    t.decimal "icms_valor"
    t.decimal "icms_valor_base_de_calculo"
    t.decimal "quantidade"
    t.datetime "updated_at", null: false
    t.decimal "valor_unitario"
  end

  create_table "medicamentos", force: :cascade do |t|
    t.string "apresentacao"
    t.datetime "created_at", null: false
    t.string "nome", null: false
    t.string "principio_ativo"
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "nome"], name: "index_medicamentos_on_user_id_and_nome"
  end

  create_table "pessoas", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "data_nascimento", null: false
    t.string "email"
    t.string "nome", null: false
    t.boolean "titular", default: false, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["email"], name: "index_pessoas_on_email", unique: true, where: "(email IS NOT NULL)"
    t.index ["user_id"], name: "index_pessoas_on_user_id"
    t.index ["user_id"], name: "index_pessoas_on_user_id_quando_titular", unique: true, where: "titular"
  end

  create_table "prescricoes", force: :cascade do |t|
    t.bigint "consulta_id", null: false
    t.datetime "created_at", null: false
    t.bigint "documento_id"
    t.date "inicio_em", null: false
    t.bigint "medicamento_id", null: false
    t.text "orientacoes"
    t.string "posologia", null: false
    t.date "termino_em"
    t.datetime "updated_at", null: false
    t.string "via_administracao"
    t.index ["consulta_id", "inicio_em"], name: "index_prescricoes_on_consulta_id_and_inicio_em"
    t.index ["consulta_id"], name: "index_prescricoes_on_consulta_id"
    t.index ["documento_id"], name: "index_prescricoes_on_documento_id"
    t.index ["medicamento_id"], name: "index_prescricoes_on_medicamento_id"
  end

  create_table "profissionais", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "especialidade_id"
    t.string "nome", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["especialidade_id"], name: "index_profissionais_on_especialidade_id"
    t.index ["user_id", "nome", "especialidade_id"], name: "index_profissionais_on_user_id_and_nome_and_especialidade_id", unique: true, nulls_not_distinct: true
  end

  create_table "recomendacao_vacinas", force: :cascade do |t|
    t.bigint "caderneta_id", null: false
    t.datetime "created_at", null: false
    t.integer "status_vacinal"
    t.datetime "updated_at", null: false
    t.bigint "vacina_id"
    t.index ["caderneta_id"], name: "index_recomendacao_vacinas_on_caderneta_id"
    t.index ["vacina_id"], name: "index_recomendacao_vacinas_on_vacina_id"
  end

  create_table "user_especialidades", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "especialidade_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["especialidade_id"], name: "index_user_especialidades_on_especialidade_id", unique: true
    t.index ["user_id"], name: "index_user_especialidades_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.datetime "remember_created_at", precision: nil
    t.datetime "reset_password_sent_at", precision: nil
    t.string "reset_password_token"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "vacinas", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "descricao"
    t.integer "dias_de_intervalo", default: 0, null: false
    t.integer "ordem_no_calendario"
    t.datetime "updated_at", null: false
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "agendamentos", "especialidades"
  add_foreign_key "agendamentos", "estabelecimentos"
  add_foreign_key "agendamentos", "pessoas", on_delete: :cascade
  add_foreign_key "agendamentos", "profissionais"
  add_foreign_key "cadernetas", "pessoas"
  add_foreign_key "consultas", "agendamentos"
  add_foreign_key "consultas", "especialidades"
  add_foreign_key "consultas", "estabelecimentos"
  add_foreign_key "consultas", "pessoas", on_delete: :cascade
  add_foreign_key "consultas", "profissionais"
  add_foreign_key "documento_paginas", "documentos", on_delete: :cascade
  add_foreign_key "documentos", "agendamentos", on_delete: :nullify
  add_foreign_key "documentos", "consultas", on_delete: :nullify
  add_foreign_key "documentos", "especialidades"
  add_foreign_key "documentos", "estabelecimentos"
  add_foreign_key "documentos", "pessoas", on_delete: :cascade
  add_foreign_key "documentos", "profissionais"
  add_foreign_key "dose_do_calendarios", "vacinas"
  add_foreign_key "doses", "fabricante_vacinas"
  add_foreign_key "estabelecimentos", "users", on_delete: :cascade
  add_foreign_key "fabricante_vacinas", "vacinas"
  add_foreign_key "medicamentos", "users", on_delete: :cascade
  add_foreign_key "pessoas", "users"
  add_foreign_key "prescricoes", "consultas", on_delete: :cascade
  add_foreign_key "prescricoes", "documentos", on_delete: :nullify
  add_foreign_key "prescricoes", "medicamentos"
  add_foreign_key "profissionais", "especialidades"
  add_foreign_key "profissionais", "users", on_delete: :cascade
  add_foreign_key "recomendacao_vacinas", "vacinas"
  add_foreign_key "user_especialidades", "especialidades", on_delete: :cascade
  add_foreign_key "user_especialidades", "users", on_delete: :cascade
end
