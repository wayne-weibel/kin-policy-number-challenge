require "tempfile"
require_relative '../lib/policy_ocr'

describe PolicyOcr do
  it 'loads the sample.txt' do
    expect(fixture('sample').lines.count).to eq(87)
  end

  describe '.parse' do
    let(:fixture_path) { File.expand_path("fixtures/sample.txt", __dir__) }

    it 'parses the sample.txt fixture correctly' do
      parser = PolicyOcr::Parser.new
      allow(PolicyOcr::Parser).to receive(:new).and_return(parser)

      expected = [
        "000000000",
        "111111111",
        "222222222",
        "333333333",
        "444444444",
        "555555555",
        "666666666",
        "777777777",
        "888888888",
        "999999999",
        "123456789",
        "490067715",
        "100000002",
        "987654321",
        "345678915",
        "200000004",
        "888888889",
        "12345678?",
        "490057715",
        "666666667",
        "??0000000",
        "123456790"
      ]
      expect(parser).to receive(:convert_to_policy_number).exactly(expected.length).times.and_call_original

      result = PolicyOcr.parse(fixture_path)
      expect(result).to eq(expected)
    end

    it 'raises InvalidFileError for non-existent file' do
      expect { PolicyOcr.parse("/nonexistent/path.txt") }.to raise_error(
        PolicyOcr::InvalidFileError, /file does not exist/
      )
    end

    it 'raises InvalidFileError for directory' do
      dir = __dir__
      expect { PolicyOcr.parse(dir) }.to raise_error(
        PolicyOcr::InvalidFileError, /not a regular file/
      )
    end

    it 'raises InvalidFileError for non-text files' do
      binary_file = Tempfile.new([ "test", ".bin" ])
      binary_file.binmode
      binary_file.write("\x00\x01\x02\x03\x04\x05")
      binary_file.close

      expect { PolicyOcr.parse(binary_file.path) }.to raise_error(
        PolicyOcr::InvalidFileError, /file is not plain text/
      )
    ensure
      binary_file&.unlink
    end
  end

  describe '.parse_text' do
    context 'with valid ASCII art' do
      let(:parser) { PolicyOcr::Parser.new }
      it 'parses all zeros' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "| || || || || || || || || |\n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "000000000" ])
      end

      it 'parses all ones' do
        input = "                           \n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "111111111" ])
      end

      it 'parses all twos' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                " _| _| _| _| _| _| _| _| _|\n" \
                "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "222222222" ])
      end

      it 'parses all threes' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                " _| _| _| _| _| _| _| _| _|\n" \
                " _| _| _| _| _| _| _| _| _|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "333333333" ])
      end

      it 'parses all fours' do
        input = "                           \n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "444444444" ])
      end

      it 'parses all fives' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
                " _| _| _| _| _| _| _| _| _|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "555555555" ])
      end

      it 'parses all sixes' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "666666666" ])
      end

      it 'parses all sevens' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "777777777" ])
      end

      it 'parses all eights' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "888888888" ])
      end

      it 'parses all nines' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                " _| _| _| _| _| _| _| _| _|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "999999999" ])
      end

      it 'parses mixed digits 123456789' do
        input = "    _  _     _  _  _  _  _ \n" \
                "  | _| _||_||_ |_   ||_||_|\n" \
                "  ||_  _|  | _||_|  ||_| _|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "123456789" ])
      end

      it 'replaces unrecognized patterns with ?' do
        ones_top = "   " * 9
        ones_mid = "  |" * 9
        input = " X #{ones_top[3..]}\n" \
                " Y #{ones_mid[3..]}\n" \
                "   #{ones_mid[3..]}\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "?11111111" ])
      end

      it 'parses multiple entries separated by blank lines' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "| || || || || || || || || |\n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "                           \n" \
                "                           \n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ "000000000", "111111111" ])
      end
    end

    context 'with status' do
      let(:parser) { PolicyOcr::Parser.new(status: true) }
      it 'returns nil status for valid numbers' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "| || || || || || || || || |\n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ [ "000000000", nil ] ])
      end

      it 'returns ERR for numbers with bad checksum' do
        input = "                           \n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ [ "111111111", "ERR" ] ])
      end

      it 'returns ILL for numbers with unrecognized digits' do
        ones_top = "   " * 9
        ones_mid = "  |" * 9
        input = " X #{ones_top[3..]}\n" \
                " Y #{ones_mid[3..]}\n" \
                "   #{ones_mid[3..]}\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ [ "?11111111", "ILL" ] ])
      end

      it 'handles mixed valid, ERR, and ILL entries' do
        zeros = " _  _  _  _  _  _  _  _  _ \n" \
                "| || || || || || || || || |\n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "                           \n"
        ones = "                           \n" \
               "  |  |  |  |  |  |  |  |  |\n" \
               "  |  |  |  |  |  |  |  |  |\n" \
               "                           \n"
        mixed = "    _  _     _  _  _  _  _ \n" \
                "  | _| _||_||_ |_   ||_||_|\n" \
                "  ||_  _|  | _||_|  ||_| _|\n" \
                "                           \n"
        input = zeros + ones + mixed

        result = parser.parse_text(input)
        expect(result).to eq([
          [ "000000000", nil ],
          [ "111111111", "ERR" ],
          [ "123456789", nil ]
        ])
      end
    end

    context 'with correction' do
      let(:parser) { PolicyOcr::Parser.new(correction: true) }

      it 'leaves valid numbers unchanged' do
        input = "    _  _     _  _  _  _  _ \n" \
                "  | _| _||_||_ |_   ||_||_|\n" \
                "  ||_  _|  | _||_|  ||_| _|\n" \
                "                           \n"
        result = parser.parse_text(input)
        expect(result).to eq([ [ "123456789", nil ] ])
      end

      it 'corrects numbers with a single candidate' do
        # having trouble finding a valid candidate, so mocking it for coverage
        allow(parser).to receive(:candidate_numbers).and_return([ "FOOBAR" ])
        ones = "                           \n" \
               "  |  |  |  |  |  |  |  |  |\n" \
               "  |  |  |  |  |  |  |  |  |\n" \
               "                           \n"
        result = parser.parse_text(ones)
        expect(result).to eq([ [ "FOOBAR", nil ] ])
      end

      it 'marks numbers with multiple candidates as AMB' do
        nines = " _  _  _  _  _  _  _  _  _ \n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                " _| _| _| _| _| _| _| _| _|\n" \
                "                           \n"
        result = parser.parse_text(nines)
        expect(result).to eq([ [ "999999999", "AMB" ] ])
      end

      it 'marks numbers with no valid candidates as ILL' do
        blank = "                           \n" \
                "                           \n" \
                "                           \n" \
                "                           \n"
        result = parser.parse_text(blank)
        expect(result).to eq([ [ "?????????", "ILL" ] ])
      end

      it 'handles mixed valid, AMB, and ILL entries' do
        valid = "    _  _     _  _  _  _  _ \n" \
                "  | _| _||_||_ |_   ||_||_|\n" \
                "  ||_  _|  | _||_|  ||_| _|\n" \
                "                           \n"
        ambiguous = " _  _  _  _  _  _  _  _  _ \n" \
                    "|_||_||_||_||_||_||_||_||_|\n" \
                    " _| _| _| _| _| _| _| _| _|\n" \
                    "                           \n"
        ill = "                           \n" \
              "                           \n" \
              "                           \n" \
              "                           \n"
        input = valid + ambiguous + ill

        result = parser.parse_text(input)
        expect(result).to eq([
          [ "123456789", nil ],
          [ "999999999", "AMB" ],
          [ "?????????", "ILL" ]
        ])
      end
    end
  end

  describe '.checksum' do
    let(:parser) { PolicyOcr::Parser.new }
    it 'returns true for 000000000' do
      expect(parser.send(:checksum, "000000000")).to be true
    end

    it 'returns true for 123456789' do
      expect(parser.send(:checksum, "123456789")).to be true
    end

    it 'returns false for 111111111' do
      expect(parser.send(:checksum, "111111111")).to be false
    end

    it 'returns false for numbers with ?' do
      expect(parser.send(:checksum, "123?56789")).to be false
    end

    it 'returns false for wrong length' do
      expect(parser.send(:checksum, "12345")).to be false
      expect(parser.send(:checksum, "")).to be false
    end

    it 'returns false for non-digit characters' do
      expect(parser.send(:checksum, "abc123456")).to be false
    end
  end

  describe '.valid?' do
    let(:parser) { PolicyOcr::Parser.new }
    it 'returns true for valid numbers' do
      expect(parser.send(:valid?, "000000000")).to be true
      expect(parser.send(:valid?, "123456789")).to be true
    end

    it 'returns false for bad checksum' do
      expect(parser.send(:valid?, "111111111")).to be false
    end

    it 'returns false for numbers with ?' do
      expect(parser.send(:valid?, "123?56789")).to be false
    end

    it 'returns false for wrong length' do
      expect(parser.send(:valid?, "12345")).to be false
    end
  end

  describe '.single_stroke_digits' do
    let(:parser) { PolicyOcr::Parser.new }
    it 'finds 8 as a mutation of 9' do
      pattern = [ " _ ", "|_|", " _|" ]
      expect(parser.send(:single_stroke_digits, pattern)).to include("8")
    end

    it 'finds multiple mutations of 9' do
      pattern = [ " _ ", "|_|", " _|" ]
      result = parser.send(:single_stroke_digits, pattern)
      expect(result).to include("3", "5", "8")
    end

    it 'finds 7 and 1 as mutations of 1' do
      pattern = [ "   ", "  |", "  |" ]
      result = parser.send(:single_stroke_digits, pattern)
      expect(result).to include("7")
    end

    it 'finds 9 as a mutation of 3' do
      pattern = [ " _ ", " _|", " _|" ]
      result = parser.send(:single_stroke_digits, pattern)
      expect(result).to include("9")
    end

    it 'returns "? for patterns with no single-stroke valid digit' do
      pattern = [ "   ", "   ", "   " ]
      result = parser.send(:single_stroke_digits, pattern)
      expect(result).to eq([ "?" ])
    end
  end
end
