require_relative "../../lib/policy_ocr"

namespace :policy_ocr do
  desc "Parse policy numbers from an ASCII art file. Usage: bin/rails policy_ocr:parse[path/to/file.txt]"
  task :parse, [ :file_path ] => :environment do |_t, args|
    unless args[:file_path]
      abort "Usage: bin/rails policy_ocr:parse[path/to/file.txt]"
    end

    PolicyOcr.parse_file(args[:file_path]).each do |policy_number|
      puts policy_number
    end
  rescue PolicyOcr::InvalidFileError => e
    abort "Error: #{e.message}"
  end
end
