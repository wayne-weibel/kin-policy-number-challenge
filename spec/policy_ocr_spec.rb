require "tempfile"
require_relative '../lib/policy_ocr'

describe PolicyOcr do
  it 'loads the sample.txt' do
    expect(fixture('sample').lines.count).to eq(87)
  end

  describe '.parse' do
    let(:fixture_path) { fixture('sample') }

    it 'parses the sample.txt fixture correctly' do
      result = PolicyOcr.parse(fixture_path)
      expect(result).to eq([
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
      ])
    end

    it 'raises InvalidFileError for non-existent file' do
      expect { PolicyOcr.parse_file("/nonexistent/path.txt") }.to raise_error(
        PolicyOcr::InvalidFileError, /file does not exist/
      )
    end

    it 'raises InvalidFileError for directory' do
      dir = __dir__
      expect { PolicyOcr.parse_file(dir) }.to raise_error(
        PolicyOcr::InvalidFileError, /not a regular file/
      )
    end

    it 'raises InvalidFileError for non-text files' do
      binary_file = Tempfile.new([ "test", ".text" ])
      binary_file.binmode
      binary_file.write("\x00\x01\x02\x03\x04\x05")
      binary_file.close

      expect { PolicyOcr.parse_file(binary_file.path) }.to raise_error(
        PolicyOcr::InvalidFileError, /file is not plain text/
      )
    ensure
      binary_file&.unlink
    end
  end

  describe '.parse_lines' do
    let(:parser) { PolicyOcr::Parser.new }
    it 'parses all zeros' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "| || || || || || || || || |\n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "000000000" ])
    end

    it 'parses all ones' do
      input = "                           \n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "111111111" ])
    end

    it 'parses all twos' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "222222222" ])
    end

    it 'parses all threes' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "333333333" ])
    end

    it 'parses all fours' do
      input = "                           \n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "444444444" ])
    end

    it 'parses all fives' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "555555555" ])
    end

    it 'parses all sixes' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "666666666" ])
    end

    it 'parses all sevens' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "777777777" ])
    end

    it 'parses all eights' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "888888888" ])
    end

    it 'parses all nines' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "999999999" ])
    end

    it 'parses mixed digits 123456789' do
      input = "    _  _     _  _  _  _  _ \n" \
              "  | _| _||_||_ |_   ||_||_|\n" \
              "  ||_  _|  | _||_|  ||_| _|\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "123456789" ])
    end

    it 'replaces unrecognized patterns with ?' do
      ones_top = "   " * 9
      ones_mid = "  |" * 9
      input = " X #{ones_top[3..]}\n" \
              " Y #{ones_mid[3..]}\n" \
              "   #{ones_mid[3..]}\n" \
              "                           \n"
      result = parser.send(:parse_lines, input)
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
      result = parser.send(:parse_lines, input)
      expect(result).to eq([ "000000000", "111111111" ])
    end

    context 'with status' do
      let(:parser) { PolicyOcr::Parser.new(status: true) }
      it 'returns nil status for valid numbers' do
        input = " _  _  _  _  _  _  _  _  _ \n" \
                "| || || || || || || || || |\n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                "                           \n"
        result = parser.send(:parse_lines, input)
        expect(result).to eq([ [ "000000000", nil ] ])
      end

      it 'returns ERR for numbers with bad checksum' do
        input = "                           \n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "  |  |  |  |  |  |  |  |  |\n" \
                "                           \n"
        result = parser.send(:parse_lines, input)
        expect(result).to eq([ [ "111111111", "ERR" ] ])
      end

      it 'returns ILL for numbers with unrecognized digits' do
        ones_top = "   " * 9
        ones_mid = "  |" * 9
        input = " X #{ones_top[3..]}\n" \
                " Y #{ones_mid[3..]}\n" \
                "   #{ones_mid[3..]}\n" \
                "                           \n"
        result = parser.send(:parse_lines, input)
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

        result = parser.send(:parse_lines, input)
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
        result = parser.send(:parse_lines, input)
        expect(result).to eq([ [ "123456789", nil ] ])
      end

      it 'corrects numbers with a single candidate' do
        ones = "                           \n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "                           \n"
        result = parser.send(:parse_lines, ones)
        expect(result).to eq([ [ "711111111", nil ] ])
      end

      it 'marks numbers with multiple candidates as AMB' do
        nines = " _  _  _  _  _  _  _  _  _ \n" \
                "|_||_||_||_||_||_||_||_||_|\n" \
                " _| _| _| _| _| _| _| _| _|\n" \
                "                           \n"
        result = parser.send(:parse_lines, nines)
        expect(result).to eq([ [ "999999999", "AMB" ] ])
      end

      it 'marks numbers with no valid candidates as ILL' do
        blank = "                           \n" \
                "                           \n" \
                "                           \n" \
                "                           \n"
        result = parser.send(:parse_lines, blank)
        expect(result).to eq([ [ "?????????", "ILL" ] ])
      end

      it 'handles mixed valid, corrected, AMB, and ILL entries' do
        valid = "    _  _     _  _  _  _  _ \n" \
                "  | _| _||_||_ |_   ||_||_|\n" \
                "  ||_  _|  | _||_|  ||_| _|\n" \
                "                           \n"
        correctable = "                           \n" \
                      "  |  |  |  |  |  |  |  |  |\n" \
                      "  |  |  |  |  |  |  |  |  |\n" \
                      "                           \n"
        ambiguous = " _  _  _  _  _  _  _  _  _ \n" \
                    "|_||_||_||_||_||_||_||_||_|\n" \
                    " _| _| _| _| _| _| _| _| _|\n" \
                    "                           \n"
        ill = "                           \n" \
              "                           \n" \
              "                           \n" \
              "                           \n"
        input = valid + correctable + ambiguous + ill

        result = parser.send(:parse_lines, input)
        expect(result).to eq([
          [ "123456789", nil ],
          [ "711111111", nil ],
          [ "999999999", "AMB" ],
          [ "?????????", "ILL" ]
        ])
      end
    end
  end

  describe '.checksum' do
    let(:parser) { PolicyOcr::Parser.new }
    it 'returns 0 for 000000000' do
      expect(parser.send(:checksum, "000000000")).to eq(0)
    end

    it 'returns 0 for 123456789' do
      expect(parser.send(:checksum, "123456789")).to eq(0)
    end

    it 'returns 1 for 111111111' do
      expect(parser.send(:checksum, "111111111")).to eq(1)
    end

    it 'returns nil for numbers with ?' do
      expect(parser.send(:checksum, "123?56789")).to be_nil
    end

    it 'returns nil for wrong length' do
      expect(parser.send(:checksum, "12345")).to be_nil
      expect(parser.send(:checksum, "")).to be_nil
    end

    it 'returns nil for non-digit characters' do
      expect(parser.send(:checksum, "abc123456")).to be_nil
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

    it 'returns nil for numbers with ?' do
      expect(parser.send(:valid?, "123?56789")).to be_nil
    end

    it 'returns nil for wrong length' do
      expect(parser.send(:valid?, "12345")).to be_nil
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

    it 'returns empty for patterns with no single-stroke valid digit' do
      pattern = [ "   ", "   ", "   " ]
      result = parser.send(:single_stroke_digits, pattern)
      expect(result).to eq([])
    end
  end

  describe '.candidate_numbers' do
    let(:parser) { PolicyOcr::Parser.new }
    it 'finds a single candidate when only one fix works' do
      ones_pattern = [ "   ", "  |", "  |" ]
      number = "111111111"
      digit_patterns = Array.new(9) { ones_pattern }
      candidates = parser.send(:candidate_numbers, number, digit_patterns)
      expect(candidates.size).to eq(1)
      expect(candidates).to include("711111111")
    end

    it 'finds multiple candidates for 999999999' do
      nines_pattern = [ " _ ", "|_|", " _|" ]
      number = "999999999"
      digit_patterns = Array.new(9) { nines_pattern }
      candidates = parser.send(:candidate_numbers, number, digit_patterns)
      expect(candidates.size).to be > 1
    end

    it 'finds no candidates for a pattern with no valid mutations' do
      blank = [ "   ", "   ", "   " ]
      number = "?????????"
      digit_patterns = Array.new(9) { blank }
      candidates = parser.send(:candidate_numbers, number, digit_patterns)
      expect(candidates).to eq([])
    end
  end
end
