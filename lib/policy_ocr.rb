require "marcel"

# PolicyOcr module for parsing 9-digit policy numbers from ASCII art
#
# This module provides functionality to parse policy numbers represented as
# 3-line ASCII art (27 characters wide, 9 digits × 3 characters each).
module PolicyOcr
  # Raised when a file cannot be parsed
  # Reasons include: file does not exist, not a regular file, or not plain text.
  class InvalidFileError < StandardError; end

  # Maps ASCII art patterns to digit characters
  # Each key is an array of 3 strings (top, middle, bottom lines).
  # Each string is 3 characters representing one line of a 7-segment display.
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
  # @return [Array<String>, Array<(String, String)>] Array of policy number strings, or [number, status] tuples if status: true
  # @raise [InvalidFileError] If file doesn't exist, isn't a regular file, or isn't plain text
  def self.parse(file_path, correction: false, status: false)
    Parser.new(correction:, status:).parse(file_path)
  end

  # Parser class for extracting policy numbers from ASCII art
  #
  # Handles parsing, validation, and error correction of 9-digit policy numbers
  # represented as 3-line ASCII art with blank line separators between entries.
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
    # @return [Array<String>, Array<(String, String)>] Policy numbers as strings, or [number, status] tuples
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

    # Parse ASCII art text into policy numbers
    #
    # @param [String] text The ASCII art text to parse
    # @return [Array<String>, Array<(String, String)>] Parsed policy numbers with optional status/correction
    def parse_text(text)
      lines = text.lines.map(&:chomp)
      entries = []
      i = 0

      while i + 2 < lines.length
        ascii = lines[i..i + 2].map { |l| l.ljust(27) }
        patterns = []
        9.times do |n|
          pattern = [
            ascii[0][n * 3, 3],
            ascii[1][n * 3, 3],
            ascii[2][n * 3, 3]
          ]
          patterns << pattern
        end

        policy_number = convert_to_policy_number(patterns)
        policy_number = with_correction(patterns) if correction
        policy_number = with_status(patterns) if status && !correction

        entries << policy_number

        i += 4
      end

      entries
    end

    private

    attr_reader :correction, :status, :current_policy_number

    # Convert an array of digit patterns to a policy number string.
    #
    # @param [Array<Array>] patterns Array of 9 digit patterns (each pattern is 3 strings)
    # @return [String] The resulting policy number string
    def convert_to_policy_number(patterns)
      @current_policy_number = patterns.map { |p| DIGIT_PATTERNS[p] || "?" }.join
    end

    # Add status to a policy number (ERR for bad checksum, ILL for unreadable digits)
    #
    # @param [Array<Array>] patterns Array of 9 digit patterns (each pattern is 3 strings)
    # @return [Array<(String, String)>] [policy_number, status] where status is nil, "ERR", or "ILL"
    # @private
    def with_status(patterns)
      if current_policy_number.include?("?")
        [ current_policy_number, "ILL" ]
      elsif !checksum(current_policy_number)
        [ current_policy_number, "ERR" ]
      else
        [ current_policy_number, nil ]
      end
    end

    # Attempt single-stroke error correction on a policy number
    #
    # @param [Array<Array>] patterns Array of 9 digit patterns (each pattern is 3 strings)
    # @return [Array<(String, String)>] [corrected_number, status] where status is nil, "AMB", or "ILL"
    # @private
    def with_correction(patterns)
      if valid?(current_policy_number)
        return [ current_policy_number, nil ]
      end

      candidates = candidate_numbers(patterns)
      if candidates.size == 1
        [ candidates.first, nil ]
      elsif candidates.size > 1
        [ current_policy_number, "AMB" ]
      else
        # no valid candidates, even original
        with_status(patterns)
      end
    end

    # Check if a policy number is valid (correct checksum, no unreadable digits)
    #
    # @param [String] policy_number The 9-digit policy number to validate
    # @return [Boolean] true if valid, false if invalid checksum
    # @private
    def valid?(policy_number)
      return false unless policy_number.is_a?(String) && policy_number.length == 9
      return false if policy_number.include?("?")

      checksum(policy_number)
    end

    # Calculate the checksum for a policy number
    #
    # Uses the formula: (d9×1 + d8×2 + ... + d1×9) mod 11
    # Returns 0 for a valid policy number.
    #
    # @param [String] policy_number The 9-digit policy number (must contain only digits)
    # @return [Boolean] true if valid, false if invalid checksum
    # @private
    def checksum(policy_number)
      return false unless policy_number.is_a?(String) && policy_number.match?(/^\d{9}$/)

      digits = policy_number.chars.map(&:to_i).reverse
      sum = digits.each_with_index.sum { |d, i| d * (i + 1) }
      sum % 11 == 0 # modulo
    end

    # Find all valid policy numbers by changing one digit by one stroke
    #
    # @param [Array<Array>] patterns Array of 9 digit patterns (each pattern is 3 strings)
    # @return [Array<String>] Array of valid policy number strings
    # @private
    def candidate_numbers(patterns)
      valid = Set.new

      # Generate all possible single-stroke mutations for each position, including the original.
      mutations = patterns.map { |pos| single_stroke_digits(pos) }

      # Combine all possible mutations for each position to generate all possible policy numbers.
      mutations[0].product(*mutations[1..-1]).each do |combo|
        candidate = combo.join
        valid << candidate if valid?(candidate)
      end

      valid.to_a
    end

    # Find all valid digits that can be created by changing one stroke in a pattern
    #
    # Tries changing each of the 9 positions (3 rows × 3 cols) to " ", "|", or "_".
    # Returns digits that match a known DIGIT_PATTERNS entry or '?'.
    #
    # @param [Array<String>] pattern Array of 3 strings (top, middle, bottom lines)
    # @return [Array<String>] Array of digit characters that can be formed
    # @private
    def single_stroke_digits(pattern)
      candidates = Set.new

      3.times do |row|
        3.times do |col|
          [ " ", "|", "_" ].each do |c|
            mutated = pattern.dup
            mutated[row] = mutated[row].dup
            mutated[row][col] = c
            digit = DIGIT_PATTERNS[mutated] || "?"
            candidates << digit if digit
          end
        end
      end

      candidates.to_a
    end
  end
end
