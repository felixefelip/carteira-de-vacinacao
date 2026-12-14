require 'rails_helper'

RSpec.describe Estabelecimento, type: :model do
  describe 'associations' do
    it { should belong_to(:user).required }
    it { should have_many(:atendimentos).dependent(:restrict_with_exception) }
  end

  describe 'validations' do
    subject { FactoryBot.build(:estabelecimento) }

    it { should validate_presence_of(:nome) }
    it { should validate_uniqueness_of(:nome).scoped_to(:user_id) }
  end
end
