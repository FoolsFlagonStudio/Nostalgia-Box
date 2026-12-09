RSpec.describe NostalgiaBox do
    it 'is defined as a module' do
        expect(defined?(NostalgiaBox)).to eq('constant')
        expect(NostalgiaBox).to be_a(Module)
    end
end