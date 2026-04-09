# Source adapters are registered here.
# Zeitwerk autoloads app/services/**/*.rb — no explicit require needed.
Rails.application.config.after_initialize do
  Sources::Registry.register(Sources::Dmhy)
  Sources::Registry.register(Sources::Nyaa)
end
