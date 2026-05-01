require_relative "../../lib/policy_ocr"

namespace :policy_ocr do
  desc "Parse policy numbers from an ASCII art file. Usage: bin/rails policy_ocr:parse[path/to/file.txt,with_status,output_path]"
  task :parse, [:file_path, :status_mode, :output_path] => :environment do |_t, args|
    unless args[:file_path]
      abort "Usage: bin/rails policy_ocr:parse[path/to/file.txt,with_status,output_path]"
    end

    output_path = args[:output_path]

    results = if args[:status_mode] == "with_status"
      PolicyOcr.parse_file_with_status(args[:file_path]).map do |policy_number, status|
        status ? "#{policy_number} #{status}" : policy_number
      end
    else
      PolicyOcr.parse_file(args[:file_path])
    end

    if output_path == "tmp"
      Dir.mkdir("tmp") unless Dir.exist?("tmp")
      file = File.new(File.join("tmp", "policy_ocr_#{Time.now.to_i}.txt"), "w")
      file.puts(results)
      file.close
      $stderr.puts "Results written to #{file.path}"
    elsif output_path && !output_path.empty?
      File.write(output_path, results.join("\n") + "\n")
      $stderr.puts "Results written to #{output_path}"
    end

    results.each { |line| puts line }
  rescue PolicyOcr::InvalidFileError => e
    abort "Error: #{e.message}"
  end
end
