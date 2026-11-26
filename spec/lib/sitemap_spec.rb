require 'rails_helper'

describe 'config/sitemap.rb' do
  let(:dir) { Dir.mktmpdir }
  let(:board) { FactoryBot.create(:board) }

  around do |example|
    public_path = SitemapGenerator::Sitemap.public_path
    SitemapGenerator::Sitemap.public_path = dir
    example.run
  ensure
    SitemapGenerator::Sitemap.public_path = public_path
    FileUtils.remove_entry(dir)
  end

  def xml
    Zlib::GzipReader.open(File.join(dir, 'sitemap.xml.gz'), &:read)
  end

  it 'lists the board and its topics with when they were last bumped' do
    first = FactoryBot.create(:topic, board: board)
    first.update_column(:bumped_at, Time.utc(2026, 1, 1, 12))
    second = FactoryBot.create(:topic, board: board)
    second.update_column(:bumped_at, Time.utc(2026, 1, 2, 12))

    SitemapGenerator.verbose = false
    load Rails.root.join('config/sitemap.rb')

    expect(xml).to include("/topics/#{first.id}</loc><lastmod>2026-01-01T12:00:00+00:00</lastmod><changefreq>daily")
    expect(xml).to include("/topics/#{second.id}</loc><lastmod>2026-01-02T12:00:00+00:00</lastmod><changefreq>daily")
    expect(xml).to include("<lastmod>2026-01-02T12:00:00+00:00</lastmod><changefreq>always")
    expect(xml.scan('<url>').size).to eq(3)
  end
end
