require 'rails_helper'

describe BoardConfigSerializer do
  describe '.load' do
    it 'returns hash if raw is blank' do
      described_class.load(nil).should == {}
      described_class.load('').should == {}
    end

    it 'loads YAML document' do
      yaml = <<-END.strip_heredoc
        ---
        pagination:
          per_page: 2
      END

      described_class.load(yaml).should == {'pagination' => {'per_page' => 2} }
    end

    it 'accepts aliases and symbols' do
      yaml = <<-END.strip_heredoc
        ---
        base: &base
          per_page: 2
        pagination:
          <<: *base
        mode: :compact
      END

      described_class.load(yaml).should == {
        'base' => {'per_page' => 2}, 'pagination' => {'per_page' => 2}, 'mode' => :compact
      }
    end

    it 'refuses to build arbitrary Ruby objects from the stored text' do
      yaml = "--- !ruby/object:OpenStruct\ntable: {}\n"

      expect { described_class.load(yaml) }.to raise_error(Psych::DisallowedClass)
    end
  end

  describe '.dump' do
    it 'returns hash if raw is blank' do
      described_class.load(nil).should == {}
      described_class.load('').should == {}
    end

    it 'loads YAML document' do
      yaml = <<-END.strip_heredoc
        ---
        pagination:
          per_page: 2
      END

      described_class.load(yaml).should == {'pagination' => {'per_page' => 2} }
    end
  end

  describe '.dump' do
    it 'defaults to empty hash if given blank value' do
      described_class.dump(nil).should == "--- {}\n"
    end

    it 'accepts a string, and pretend it is YAML text' do
      described_class.dump("--- {}\n").should == "--- {}\n"
    end

    it 'dumps hash into YAML' do
      described_class.dump({'a' => 1}).should == "---\na: 1\n"
    end

    it 'dumps an indifferent-access hash as a plain hash, which loads back' do
      dumped = described_class.dump({'a' => {'b' => 1}}.with_indifferent_access)

      dumped.should == "---\na:\n  b: 1\n"
      described_class.load(dumped).should == {'a' => {'b' => 1}}
    end
  end
end
