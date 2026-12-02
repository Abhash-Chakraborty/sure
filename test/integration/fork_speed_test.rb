require "test_helper"

class ForkSpeedTest < ActionDispatch::IntegrationTest
  test "fingerprinted assets may be kept for a year" do
    status, headers, = asset_caching(200).call("PATH_INFO" => "/assets/application-1a2b3c4d.js")

    assert_equal 200, status
    assert_equal "public, max-age=31536000, immutable", headers["cache-control"]
  end

  test "pages and missing assets keep their own cache rules" do
    _, page_headers, = asset_caching(200, "cache-control" => "private").call("PATH_INFO" => "/accounts")
    _, missing_headers, = asset_caching(404).call("PATH_INFO" => "/assets/gone-1a2b3c4d.js")

    assert_equal "private", page_headers["cache-control"]
    assert_nil missing_headers["cache-control"]
  end

  test "asset caching sits right under the compressor" do
    stack = Rails.application.middleware.map(&:klass)

    assert_equal stack.index(Rack::Deflater) + 1, stack.index(ForkAssetCaching)
  end

  private
    def asset_caching(status, headers = {})
      ForkAssetCaching.new(->(_env) { [ status, headers.dup, [] ] })
    end
end
