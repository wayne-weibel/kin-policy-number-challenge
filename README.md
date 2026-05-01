# PolicyOCR

A Ruby library and Rails tool for parsing 9-digit policy numbers from ASCII art representations using standard seven-segment display patterns.

## Requirements

- Ruby 3.3+
- Bundler

## Installation

```bash
bundle install
```

## Usage

### Shell script

The quickest way to parse a file:

```bash
bin/parse path/to/file.txt
```

### Rails rake task

```bash
bin/rails "policy_ocr:parse[path/to/file.txt]"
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
```

## Input Format

Each policy number entry is 4 lines: 3 lines of ASCII art followed by a blank separator line. Each digit occupies a 3×3 character grid, and each line is 27 characters wide (9 digits × 3 characters).

Unrecognized digit patterns are replaced with `?`.

## Running Tests

```bash
bundle exec rspec
```
