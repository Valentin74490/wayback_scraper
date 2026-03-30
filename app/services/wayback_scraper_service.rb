class WaybackScraperService
  WAYBACK_API_URL = "http://archive.org/wayback/available".freeze
  REQUEST_DELAY = 1.5

  class ScrapingError < StandardError; end

  def initialize(scraped_page)
    @scraped_page = scraped_page
  end

  def call
    @scraped_page.processing!

    wayback_url = find_wayback_url
    raise ScrapingError, "No archive found for this URL" unless wayback_url

    @scraped_page.update!(wayback_url: wayback_url)

    sleep(REQUEST_DELAY)

    html_content = fetch_archived_page(wayback_url)
    extracted_data = extract_content(html_content)

    @scraped_page.update!(
      meta_title: extracted_data[:title],
      meta_description: extracted_data[:description],
      content: extracted_data[:content],
      headings_structure: extracted_data[:headings],
      status: :success
    )

    @scraped_page
  rescue StandardError => e
    @scraped_page.update!(
      status: :failed,
      error_message: e.message
    )
    raise
  end

  private

  def find_wayback_url
    response = HTTParty.get(WAYBACK_API_URL, query: { url: @scraped_page.original_url })

    return nil unless response.success?

    data = response.parsed_response
    snapshot = data.dig("archived_snapshots", "closest")

    return nil unless snapshot&.dig("available")

    snapshot["url"]
  end

  def fetch_archived_page(wayback_url)
    response = HTTParty.get(wayback_url, follow_redirects: true, timeout: 30)
    raise ScrapingError, "Failed to fetch archived page: #{response.code}" unless response.success?

    response.body
  end

  def extract_content(html)
    doc = Nokogiri::HTML(html)

    # Remove unwanted elements
    doc.css("script, style, nav, footer, header, aside, iframe, noscript, .nav, .footer, .header, .sidebar, .advertisement, .ad").remove

    # Extract meta title
    title = doc.at_css("title")&.text&.strip
    title ||= doc.at_css('meta[property="og:title"]')&.[]("content")&.strip

    # Extract meta description
    description = doc.at_css('meta[name="description"]')&.[]("content")&.strip
    description ||= doc.at_css('meta[property="og:description"]')&.[]("content")&.strip

    # Extract main content
    main_content = doc.at_css("main, article, .content, .main, #content, #main")
    main_content ||= doc.at_css("body")

    # Extract headings structure (H1-H6)
    headings = extract_headings(main_content)

    # Clean up text
    content = main_content&.text&.gsub(/\s+/, " ")&.strip || ""

    {
      title: title,
      description: description,
      content: content,
      headings: headings
    }
  end

  def extract_headings(element)
    return [] unless element

    headings = []
    element.css("h1, h2, h3, h4, h5, h6").each do |heading|
      text = heading.text&.gsub(/\s+/, " ")&.strip
      next if text.blank?

      headings << {
        level: heading.name[1].to_i,
        tag: heading.name.upcase,
        text: text
      }
    end
    headings
  end
end
