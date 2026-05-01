require "marcel"

module PolicyOcr
  class InvalidFileError < StandardError; end

  DIGIT_PATTERNS = {
    [ " _ ",
      "| |",
      "|_|" ] => "0",
    [ "   ",
      "  |",
      "  |" ] => "1",
    [ " _ ",
      " _|",
      "|_ " ] => "2",
    [ " _ ",
      " _|",
      " _|" ] => "3",
    [ "   ",
      "|_|",
      "  |" ] => "4",
    [ " _ ",
      "|_ ",
      " _|" ] => "5",
    [ " _ ",
      "|_ ",
      "|_|" ] => "6",
    [ " _ ",
      "  |",
      "  |" ] => "7",
    [ " _ ",
      "|_|",
      "|_|" ] => "8",
    [ " _ ",
      "|_|",
      " _|" ] => "9"
  }.freeze

  def self.parse(file_path, correction: false, status: false)
    Parser.new(correction:, status:).parse(file_path)
  end

  class Parser
    def initialize(correction: false, status: false)
      @correction = correction
      @status = status
    end

    def parse(file_path)
      raise InvalidFileError, "file does not exist" unless File.exist?(file_path)
      raise InvalidFileError, "not a regular file" unless File.file?(file_path)

      raw = File.binread(file_path)
      mime_type = Marcel::MimeType.for(raw, name: File.basename(file_path))
      raise InvalidFileError, "file is not plain text (detected: #{mime_type})" unless mime_type == "text/plain"

      content = raw.force_encoding("UTF-8")
      parse_text(content)
    end

    private

    attr_reader :correction, :status

    def parse_text(text)
      lines = text.lines.map(&:chomp)
      entries = []
      i = 0

      while i + 2 < lines.length
        ascii = lines[i..i + 2].map { |l| l.ljust(27) }
        policy_number = ""
        digit_patterns = []
        9.times do |idx|
          pattern = [
            ascii[0][idx * 3, 3],
            ascii[1][idx * 3, 3],
            ascii[2][idx * 3, 3]
          ]
          digit_patterns << pattern
          policy_number += DIGIT_PATTERNS[pattern] || "?"
        end

        policy_number = with_correction(policy_number, digit_patterns) if correction
        policy_number = with_status(policy_number) if status && !correction

        entries << policy_number

        i += 4
      end

      entries
    end

    def with_status(policy_number)
      if policy_number.include?("?")
        [ policy_number, "ILL" ]
      elsif checksum(policy_number).to_i != 0
        [ policy_number, "ERR" ]
      else
        [ policy_number, nil ]
      end
    end

    def with_correction(policy_number, digit_patterns)
      if valid?(policy_number)
        [ policy_number, nil ]
      else
        candidates = candidate_numbers(policy_number, digit_patterns)
        if candidates.size == 1
          [ candidates[0], nil ]
        elsif candidates.size > 1
          [ policy_number, "AMB" ]
        else
          with_status(policy_number)
        end
      end
    end

    def valid?(policy_number)
      return nil unless policy_number.is_a?(String) && policy_number.length == 9
      return nil if policy_number.include?("?")
      return nil if checksum(policy_number).nil?

      checksum(policy_number) == 0
    end

    def checksum(policy_number)
      return nil unless policy_number.is_a?(String) && policy_number.match?(/^\d{9}$/)

      digits = policy_number.chars.map(&:to_i).reverse
      weighted_sum = digits.each_with_index.sum { |d, i| d * (i + 1) }
      weighted_sum % 11
    end

    def candidate_numbers(policy_number, digit_patterns)
      valid = Set.new

      9.times do |pos|
        mutations = single_stroke_digits(digit_patterns[pos])
        mutations.each do |candidate_digit|
          trial = policy_number.dup
          trial[pos] = candidate_digit
          next if trial.include?("?")
          valid << trial if valid?(trial)
        end
      end

      valid.to_a
    end

    def single_stroke_digits(pattern)
      candidates = Set.new

      3.times do |row|
        3.times do |col|
          original = pattern[row][col]
          [ " ", "|", "_" ].each do |c|
            next if c == original
            mutated = pattern.dup
            mutated[row] = mutated[row].dup
            mutated[row][col] = c
            digit = DIGIT_PATTERNS[mutated]
            candidates << digit if digit
          end
        end
      end

      candidates.to_a
    end
  end
end
