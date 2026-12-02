# This Sure is served straight from Puma, with no web server in front of it to
# tell browsers which files they can keep. Without this, a phone asks for each
# of the 200 script files again on later visits. Upstream compresses responses
# itself now (Rack::Deflater in config/application.rb).

# Lets browsers keep fingerprinted assets for a year. Their file names change
# whenever their contents do, so a kept copy is never out of date.
class ForkAssetCaching
  CACHE_CONTROL = "public, max-age=31536000, immutable".freeze

  def initialize(app)
    @app = app
  end

  def call(env)
    status, headers, body = @app.call(env)
    headers["cache-control"] = CACHE_CONTROL if status == 200 && env["PATH_INFO"].to_s.start_with?("/assets/")
    [ status, headers, body ]
  end
end

# Right under the compressor, or under Rack::Sendfile in development, where
# upstream leaves compression off. Either way it sits above the static file
# server, so it sees the asset responses.
Rails.application.config.middleware.insert_after(
  Rails.env.development? ? Rack::Sendfile : Rack::Deflater, ForkAssetCaching
)
