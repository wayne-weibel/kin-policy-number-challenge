# PolicyOCR

A Ruby library and Rails tool for parsing 9-digit policy numbers from ASCII art representations using standard seven-segment display patterns, with optional checksum validation.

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

Write results to a file (in addition to stdout). Omit the path to use a random file in `tmp/`:

```bash
bin/parse path/to/file.txt --status --output results.txt
bin/parse path/to/file.txt --status --output
```

### Rails rake task

```bash
bin/rails "policy_ocr:parse[path/to/file.txt]"
```

With status and optional output file:

```bash
bin/rails "policy_ocr:parse[path/to/file.txt,with_status,output.txt]"
bin/rails "policy_ocr:parse[path/to/file.txt,with_status,tmp]"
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

PolicyOcr.parse_file_with_status("path/to/file.txt")

# Validate individual numbers
PolicyOcr.valid?("000000000")   # => true
PolicyOcr.valid?("111111111")   # => false
PolicyOcr.valid?("12345678?")   # => nil (unrecognizable)
PolicyOcr.checksum("000000000") # => 0
```

## Checksum Validation

A valid policy number has a checksum of 0, calculated as:

```
policy number:  3  4  5  8  8  2  8  6  5
position names: d9 d8 d7 d6 d5 d4 d3 d2 d1

checksum: (d1*1 + d2*2 + d3*3 + ... + d9*9) mod 11 = 0
```

When using `parse_with_status`, output is marked:
- No status — valid checksum
- `ERR` — number was read but checksum is invalid
- `ILL` — one or more digits were unrecognizable

## Input Format

Each policy number entry is 4 lines: 3 lines of ASCII art followed by a blank separator line. Each digit occupies a 3×3 character grid, and each line is 27 characters wide (9 digits × 3 characters).

Unrecognized digit patterns are replaced with `?`.

## Running Tests

```bash
bundle exec rspec
```
