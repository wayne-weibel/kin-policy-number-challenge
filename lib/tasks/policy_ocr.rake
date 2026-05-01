require_relative "../../lib/policy_ocr"

namespace :policy_ocr do
  desc "Parse policy numbers from an ASCII art file. Usage: bin/rails policy_ocr:parse[path/to/file.txt,with_status]"
  task :parse, [:file_path, :status_mode] => :environment do |_t, args|
    unless args[:file_path]
      abort "Usage: bin/rails policy_ocr:parse[path/to/file.txt,with_status]"
    end

    if args[:status_mode] == "with_status"
      PolicyOcr.parse_file_with_status(args[:file_path]).each do |policy_number, status|
        puts status ? "#{policy_number} #{status}" : policy_number
      end
    else
      PolicyOcr.parse_file(args[:file_path]).each do |policy_number|
        puts policy_number
      end
    end
  rescue PolicyOcr::InvalidFileError => e
    abort "Error: #{e.message}"
  end
end
