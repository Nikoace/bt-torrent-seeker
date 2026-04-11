# Source adapters are registered here.
# Zeitwerk autoloads app/services/**/*.rb — no explicit require needed.
# to_prepare re-runs after every code reload in development (unlike after_initialize).
Rails.application.config.to_prepare do
  Sources::Registry.reset!
  Sources::Registry.register(Sources::Dmhy)
  Sources::Registry.register(Sources::Nyaa)
end
