require "marcel"

# PolicyOcr module for parsing 9-digit policy numbers from ASCII art
#
# This module provides functionality to parse policy numbers represented as
# 3-line ASCII art (27 characters wide, 9 digits × 3 characters each).
# Supports checksum validation and single-stroke error correction.
#
# @example Parse a file
#   PolicyOcr.parse("path/to/file.txt")
#   # => ["000000000", "111111111"]
#
# @example Parse with status flags
#   PolicyOcr.parse("path/to/file.txt", status: true)
#   # => [["000000000", nil], ["111111111", "ERR"]]
module PolicyOcr
  # Raised when a file cannot be parsed
  #
  # Reasons include: file does not exist, not a regular file, or not plain text.
  #
  # @example
  #   begin
  #     PolicyOcr.parse("/nonexistent/file.txt")
  #   rescue PolicyOcr::InvalidFileError => e
  #     puts e.message #=> "file does not exist"
  #   end
  class InvalidFileError < StandardError; end

  # Maps ASCII art patterns to digit characters
  #
  # Each key is an array of 3 strings (top, middle, bottom lines).
  # Each string is 3 characters representing one line of a 7-segment display.
  #
  # @return [Hash] mapping [String, String, String] => String
  #
  # @example Pattern for digit "0"
  #   DIGIT_PATTERNS[[ " _ ", "| |", "|_|" ]] #=> "0"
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

  # Parse a policy number file with optional correction and status flags
  #
  # @param [String] file_path Path to the text file containing ASCII art policy numbers
  # @param [Boolean] correction Whether to attempt single-stroke error correction (default: false)
  # @param [Boolean] status Whether to include status (ERR/ILL) in output (default: false)
  # @return [Array<String>, Array<Array>>] Array of policy number strings, or [number, status] tuples if status: true
  # @raise [InvalidFileError] If file doesn't exist, isn't a regular file, or isn't plain text
  #
  # @example Basic parsing
  #   PolicyOcr.parse("sample.txt")
  #     # => ["000000000", "111111111"]
  #
  # @example With status
  #   PolicyOcr.parse("sample.txt", status: true)
  #     # => [["000000000", nil], ["111111111", "ERR"]]
  #
  # @example With correction
  #   PolicyOcr.parse("sample.txt", correction: true)
  #     # => [["000000000", nil], ["711111111", nil], ["999999999", "AMB"]]
  def self.parse(file_path, correction: false, status: false)
    Parser.new(correction:, status:).parse(file_path)
  end

  # Parser class for extracting policy numbers from ASCII art
  #
  # Handles parsing, validation, and error correction of 9-digit policy numbers
  # represented as 3-line ASCII art with blank line separators between entries.
  #
  # @example Create a parser
  #   parser = PolicyOcr::Parser.new
  #
  # @example Parse a file
  #   parser = PolicyOcr::Parser.new
  #   parser.parse("path/to/file.txt")
  class Parser
    # Initialize a new Parser instance
    #
    # @param [Boolean] correction Whether to apply error correction (default: false)
    # @param [Boolean] status Whether to include status in output (default: false)
    def initialize(correction: false, status: false)
      @correction = correction
      @status = status
    end

    # Parse a file containing ASCII art policy numbers
    #
    # Validates that the file exists, is a regular file, and has MIME type "text/plain".
    # Then extracts and parses the ASCII art content.
    #
    # @param [String] file_path Path to the text file
    # @return [Array<String>, Array<Array>>] Policy numbers as strings, or [number, status] tuples
    # @raise [InvalidFileError] If file is invalid or not plain text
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

    # Parse ASCII art text into policy numbers
    #
    # Processes 3-line ASCII art entries separated by blank lines.
    # Each digit occupies a 3×3 character grid (27 chars wide for 9 digits).
    #
    # @param [String] text The ASCII art text to parse
    # @return [Array<String>, Array<Array>>] Parsed policy numbers with optional status/correction
    # @private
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

    # Add status to a policy number (ERR for bad checksum, ILL for unreadable digits)
    #
    # @param [String] policy_number The 9-digit policy number (may contain "?")
    # @return [Array<String, String>>] [policy_number, status] where status is nil, "ERR", or "ILL"
    # @private
    def with_status(policy_number)
      if policy_number.include?("?")
        [ policy_number, "ILL" ]
      elsif checksum(policy_number).to_i != 0
        [ policy_number, "ERR" ]
      else
        [ policy_number, nil ]
      end
    end

    # Attempt single-stroke error correction on a policy number
    #
    # If the number is valid (checksum = 0), returns it unchanged.
    # Otherwise, tries changing each digit by one stroke and checks for valid corrections.
    #
    # @param [String] policy_number The 9-digit policy number
    # @param [Array<Array>] digit_patterns Array of 9 digit patterns (each pattern is 3 strings)
    # @return [Array<String, String>] [corrected_number, status] where status is nil, "AMB", or "ILL"
    # @private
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

    # Check if a policy number is valid (correct checksum, no unreadable digits)
    #
    # @param [String] policy_number The 9-digit policy number to validate
    # @return [Boolean, nil] true if valid, false if invalid checksum, nil if unreadable or wrong length
    # @private
    def valid?(policy_number)
      return nil unless policy_number.is_a?(String) && policy_number.length == 9
      return nil if policy_number.include?("?")
      return nil if checksum(policy_number).nil?

      checksum(policy_number) == 0
    end

    # Calculate the checksum for a policy number
    #
    # Uses the formula: (d1×1 + d2×2 + ... + d9×9) mod 11
    # Returns 0 for a valid policy number.
    #
    # @param [String] policy_number The 9-digit policy number (must contain only digits)
    # @return [Integer, nil] Checksum value (0-10), or nil if invalid input
    # @private
    def checksum(policy_number)
      return nil unless policy_number.is_a?(String) && policy_number.match?(/^\d{9}$/)

      digits = policy_number.chars.map(&:to_i).reverse
      weighted_sum = digits.each_with_index.sum { |d, i| d * (i + 1) }
      weighted_sum % 11
    end

    # Find all valid policy numbers by changing one digit by one stroke
    #
    # @param [String] policy_number The original policy number
    # @param [Array<Array>] digit_patterns Array of 9 digit patterns (each pattern is 3 strings)
    # @return [Array<String>] Array of valid policy number strings
    # @private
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

    # Find all valid digits that can be created by changing one stroke in a pattern
    #
    # Tries changing each of the 9 positions (3 rows × 3 cols) to " ", "|", or "_".
    # Returns digits that match a known DIGIT_PATTERNS entry.
    #
    # @param [Array<String>] pattern Array of 3 strings (top, middle, bottom lines)
    # @return [Array<String>] Array of digit characters that can be formed
    # @private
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
