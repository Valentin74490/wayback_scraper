class PagesController < ApplicationController
  require "zip"

  def index
    @pages = ScrapedPage.order(created_at: :desc)
    @pending_count = ScrapedPage.pending.count
    @processing_count = ScrapedPage.processing.count
  end

  def create
    urls = parse_urls(params[:urls])

    if urls.empty?
      redirect_to root_path, alert: "Please enter at least one valid URL"
      return
    end

    urls.each do |url|
      page = ScrapedPage.create!(original_url: url, status: :pending)
      ScrapePageJob.perform_later(page.id)
    end

    redirect_to root_path, notice: "#{urls.count} URL(s) queued for scraping"
  end

  def show
    @page = ScrapedPage.find(params[:id])
  end

  def download
    @page = ScrapedPage.find(params[:id])

    send_data @page.to_txt,
              filename: @page.filename,
              type: "text/plain",
              disposition: "attachment"
  end

  def download_all
    pages = ScrapedPage.successful

    if pages.empty?
      redirect_to root_path, alert: "No successful pages to download"
      return
    end

    zip_data = generate_zip(pages)

    send_data zip_data,
              filename: "wayback_scrape_#{Time.current.strftime('%Y%m%d_%H%M%S')}.zip",
              type: "application/zip",
              disposition: "attachment"
  end

  def destroy
    @page = ScrapedPage.find(params[:id])
    @page.destroy
    redirect_to root_path, notice: "Page deleted"
  end

  def clear_all
    ScrapedPage.destroy_all
    redirect_to root_path, notice: "All pages cleared"
  end

  private

  def parse_urls(urls_text)
    return [] if urls_text.blank?

    urls_text.split(/[\n,]/).map(&:strip).reject(&:blank?).uniq
  end

  def generate_zip(pages)
    Zip::OutputStream.write_buffer do |zip|
      pages.each do |page|
        zip.put_next_entry(page.filename)
        zip.write(page.to_txt)
      end
    end.string
  end
end
