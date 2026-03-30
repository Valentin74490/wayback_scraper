class ScrapedPage < ApplicationRecord
  enum :status, { pending: 0, processing: 1, success: 2, failed: 3 }

  validates :original_url, presence: true

  scope :completed, -> { where(status: [ :success, :failed ]) }
  scope :successful, -> { where(status: :success) }

  def filename
    safe_url = original_url.gsub(%r{https?://}, "").gsub(/[^a-zA-Z0-9]/, "_")
    "#{safe_url[0..50]}.txt"
  end

  def to_txt
    <<~TXT
      URL: #{original_url}
      Wayback URL: #{wayback_url}
      Title: #{meta_title}
      Description: #{meta_description}

      --- Structure Hn ---
      #{headings_to_txt}

      --- Content ---
      #{content}
    TXT
  end

  def headings_to_txt
    return "No headings found" if headings_structure.blank?

    headings_structure.map do |h|
      indent = "  " * (h["level"] - 1)
      "#{indent}#{h['tag']}: #{h['text']}"
    end.join("\n")
  end
end
