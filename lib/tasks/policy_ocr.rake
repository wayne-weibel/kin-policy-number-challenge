require_relative "../../lib/policy_ocr"

namespace :policy_ocr do
  desc "Parse policy numbers. Usage: bin/rails policy_ocr:parse[path,to_status,corrected,output_path]"
  task :parse, [ :file_path, :status_mode, :correct_mode, :output_path ] do |_t, args|
    unless args[:file_path]
      abort "Usage: bin/rails policy_ocr:parse[path/to/file.txt,to_status,corrected,output_path]"
    end

    output_path = args[:output_path]

    results = if args[:correct_mode] == "corrected"
      PolicyOcr.parse_file_with_correction(args[:file_path]).map do |policy_number, status|
        status ? "#{policy_number} #{status}" : policy_number
      end
    elsif args[:status_mode] == "with_status"
      PolicyOcr.parse_file_with_status(args[:file_path]).map do |policy_number, status|
        status ? "#{policy_number} #{status}" : policy_number
      end
    else
      PolicyOcr.parse_file(args[:file_path])
    end

    output_text = results.is_a?(Array) && results.first.is_a?(Array) ? results.map { |n, s| s ? "#{n} #{s}" : n } : results
    output_text = output_text.join("\n") + "\n"

    if output_path == "tmp"
      Dir.mkdir("tmp") unless Dir.exist?("tmp")
      file = File.new(File.join("tmp", "policy_ocr_#{Time.now.to_i}.txt"), "w")
      file.write(output_text)
      file.close
      $stderr.puts "Results written to #{file.path}"
    elsif output_path && !output_path.empty?
      File.write(output_path, output_text)
      $stderr.puts "Results written to #{output_path}"
    end

    print output_text
  rescue PolicyOcr::InvalidFileError => e
    abort "Error: #{e.message}"
  end
end
