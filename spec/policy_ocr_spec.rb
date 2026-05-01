require "tempfile"
require_relative '../lib/policy_ocr'

describe PolicyOcr do
  it "loads" do
    expect(PolicyOcr).to be_a Module
  end

  it 'loads the sample.txt' do
    expect(fixture('sample').lines.count).to eq(44)
  end

  describe '.parse' do
    it 'parses all zeros' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "| || || || || || || || || |\n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "000000000" ])
    end

    it 'parses all ones' do
      input = "                           \n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "111111111" ])
    end

    it 'parses all twos' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "222222222" ])
    end

    it 'parses all threes' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "333333333" ])
    end

    it 'parses all fours' do
      input = "                           \n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "444444444" ])
    end

    it 'parses all fives' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "555555555" ])
    end

    it 'parses all sixes' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "|_ |_ |_ |_ |_ |_ |_ |_ |_ \n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "666666666" ])
    end

    it 'parses all sevens' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "  |  |  |  |  |  |  |  |  |\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "777777777" ])
    end

    it 'parses all eights' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "888888888" ])
    end

    it 'parses all nines' do
      input = " _  _  _  _  _  _  _  _  _ \n" \
              "|_||_||_||_||_||_||_||_||_|\n" \
              " _| _| _| _| _| _| _| _| _|\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "999999999" ])
    end

    it 'parses mixed digits 123456789' do
      input = "    _  _     _  _  _  _  _ \n" \
              "  | _| _||_||_ |_   ||_||_|\n" \
              "  ||_  _|  | _||_|  ||_| _|\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "123456789" ])
    end

    it 'parses the sample.txt fixture correctly' do
      result = PolicyOcr.parse(fixture('sample'))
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
        "123456789"
      ])
    end

    it 'replaces unrecognized patterns with ?' do
      ones_top = "   " * 9
      ones_mid = "  |" * 9
      input = " X #{ones_top[3..]}\n" \
              " Y #{ones_mid[3..]}\n" \
              "   #{ones_mid[3..]}\n" \
              "                           \n"
      result = PolicyOcr.parse(input)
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
      result = PolicyOcr.parse(input)
      expect(result).to eq([ "000000000", "111111111" ])
    end
  end

  describe '.parse_file' do
    let(:fixture_path) { File.expand_path("fixtures/sample.txt", __dir__) }

    it 'parses a valid plain text file' do
      result = PolicyOcr.parse_file(fixture_path)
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
        "123456789"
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

    it 'raises InvalidFileError for binary file' do
      binary_file = Tempfile.new([ "test", ".bin" ])
      binary_file.binmode
      binary_file.write("\x00\x01\x02\x03\x04\x05")
      binary_file.close

      expect { PolicyOcr.parse_file(binary_file.path) }.to raise_error(
        PolicyOcr::InvalidFileError, /file is not plain text/
      )
    ensure
      binary_file&.unlink
    end

    it 'raises InvalidFileError for PDF file' do
      pdf_file = Tempfile.new([ "test", ".pdf" ])
      pdf_file.binmode
      pdf_file.write("%PDF-1.4\nsome pdf content")
      pdf_file.close

      expect { PolicyOcr.parse_file(pdf_file.path) }.to raise_error(
        PolicyOcr::InvalidFileError, /file is not plain text/
      )
    ensure
      pdf_file&.unlink
    end
  end
end
