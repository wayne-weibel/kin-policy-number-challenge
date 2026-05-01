# PolicyOCR

A Ruby library and Rails tool for parsing 9-digit policy numbers from ASCII art representations using standard seven-segment display patterns, with optional checksum validation and error correction.

## Requirements

- Ruby 3.3+
- Bundler

## Installation

```bash
bundle install
```

## Usage

### Shell script

Parse a file and display policy numbers:

```bash
bin/parse path/to/file.txt
```

Include checksum validation status (`ERR` for bad checksum, `ILL` for unrecognizable digits):

```bash
bin/parse path/to/file.txt --status
```

Attempt error correction on ERR/ILL entries by trying single-stroke mutations:

```bash
bin/parse path/to/file.txt --correct
```

Write results to a file (in addition to stdout). Omit the path to use a file in `tmp/`:

```bash
bin/parse path/to/file.txt --correct --output results.txt
bin/parse path/to/file.txt --correct --output
```

### Rails rake task

```bash
bin/rails "policy_ocr:parse[path/to/file.txt]"
```

With status, correction, and optional output file:

```bash
bin/rails "policy_ocr:parse[path/to/file.txt,with_status]"
bin/rails "policy_ocr:parse[path/to/file.txt,,corrected]"
bin/rails "policy_ocr:parse[path/to/file.txt,,corrected,output.txt]"
bin/rails "policy_ocr:parse[path/to/file.txt,,corrected,tmp]"
```

### Ruby library

```ruby
require "policy_ocr"

# Parse text directly
PolicyOcr.parse(ascii_art_text)
# => ["000000000", "111111111"]

# Parse a file (validates MIME type is plain text)
PolicyOcr.parse_file("path/to/file.txt")
# => ["000000000", "111111111"]

# Parse with checksum validation
PolicyOcr.parse_with_status(ascii_art_text)
# => [["000000000", nil], ["111111111", "ERR"], ["12345678?", "ILL"]]

# Parse with error correction (attempts single-stroke fixes)
PolicyOcr.parse_with_correction(ascii_art_text)
# => [["000000000", nil], ["711111111", nil], ["12345678?", "ILL"], ["999999999", "AMB"]]

PolicyOcr.parse_file_with_correction("path/to/file.txt")

# Validate individual numbers
PolicyOcr.valid?("000000000")   # => true
PolicyOcr.valid?("111111111")   # => false
PolicyOcr.valid?("12345678?")   # => nil (unrecognizable)
PolicyOcr.checksum("000000000") # => 0
```

## Checksum Validation

A valid policy number has a checksum of 0, calculated as:

```text
policy number:  3  4  5  8  8  2  8  6  5
position names: d9 d8 d7 d6 d5 d4 d3 d2 d1

checksum: (d1*1 + d2*2 + d3*3 + ... + d9*9) mod 11 = 0
```

## Output Statuses

When using `parse_with_status`, output is marked:

- No status — valid checksum
- `ERR` — number was read but checksum is invalid
- `ILL` — one or more digits were unrecognizable

When using `parse_with_correction`, output is marked:

- No status — valid checksum (possibly corrected)
- `AMB` — multiple valid corrections possible, cannot safely determine
- `ILL` — no valid correction found

## Error Correction

When a number comes back as ERR or ILL, it may be due to the scanner missing a single pipe or underscore. The correction logic tries adding or removing exactly one stroke from each digit position and checks if any resulting number has a valid checksum:

- Exactly one candidate — uses the corrected number
- Multiple candidates — marks as `AMB` (ambiguous)
- No candidates — marks as `ILL`

## Sample File

The project includes `spec/fixtures/sample.txt` with 22 test policy number entries covering:

- Valid policy numbers (correct checksum)
- Invalid checksums (`ERR` status)
- Unreadable digits (`ILL` status)
- Ambiguous corrections (`AMB` status)

## Input Format

Each policy number entry is 4 lines: 3 lines of ASCII art followed by a blank separator line. Each digit occupies a 3×3 character grid, and each line is 27 characters wide (9 digits × 3 characters).

Unrecognized digit patterns are replaced with `?`.

## Running Tests

```bash
bundle exec rspec
```
