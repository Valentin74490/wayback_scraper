class AddHeadingsStructureToScrapedPages < ActiveRecord::Migration[8.0]
  def change
    add_column :scraped_pages, :headings_structure, :jsonb
  end
end
