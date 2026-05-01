require "marcel"

module PolicyOcr
  class InvalidFileError < StandardError; end

  DIGIT_PATTERNS = {
    [ " _ ", "| |", "|_|" ] => "0",
    [ "   ", "  |", "  |" ] => "1",
    [ " _ ", " _|", "|_ " ] => "2",
    [ " _ ", " _|", " _|" ] => "3",
    [ "   ", "|_|", "  |" ] => "4",
    [ " _ ", "|_ ", " _|" ] => "5",
    [ " _ ", "|_ ", "|_|" ] => "6",
    [ " _ ", "  |", "  |" ] => "7",
    [ " _ ", "|_|", "|_|" ] => "8",
    [ " _ ", "|_|", " _|" ] => "9"
  }.freeze

  def self.parse(text)
    lines = text.lines.map(&:chomp)
    entries = []
    i = 0

    while i + 3 < lines.length
      art_lines = lines[i..i + 2].map { |l| l.ljust(27) }
      policy_number = ""
      9.times do |digit_idx|
        pattern = [
          art_lines[0][digit_idx * 3, 3],
          art_lines[1][digit_idx * 3, 3],
          art_lines[2][digit_idx * 3, 3]
        ]
        policy_number += DIGIT_PATTERNS[pattern] || "?"
      end
      entries << policy_number
      i += 4
    end

    entries
  end

  def self.parse_file(path)
    raise InvalidFileError, "file does not exist" unless File.exist?(path)
    raise InvalidFileError, "not a regular file" unless File.file?(path)

    raw = File.binread(path)
    mime_type = Marcel::MimeType.for(raw, name: File.basename(path))
    raise InvalidFileError, "file is not plain text (detected: #{mime_type})" unless mime_type == "text/plain"

    content = raw.force_encoding("UTF-8")
    parse(content)
  end
end
