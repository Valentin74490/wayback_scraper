class ScrapePageJob < ApplicationJob
  queue_as :default

  def perform(scraped_page_id)
    scraped_page = ScrapedPage.find(scraped_page_id)
    return unless scraped_page.pending?

    WaybackScraperService.new(scraped_page).call
  rescue StandardError => e
    Rails.logger.error "Scraping failed for page #{scraped_page_id}: #{e.message}"
  end
end
