class CreateScrapedPages < ActiveRecord::Migration[8.0]
  def change
    create_table :scraped_pages do |t|
      t.string :original_url
      t.string :wayback_url
      t.string :meta_title
      t.text :meta_description
      t.text :content
      t.integer :status
      t.text :error_message

      t.timestamps
    end
  end
end
