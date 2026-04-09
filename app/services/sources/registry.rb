module Sources
  module Registry
    @adapters = []

    def self.register(adapter_class)
      @adapters << adapter_class unless @adapters.include?(adapter_class)
    end

    def self.all
      @adapters.map(&:new)
    end

    def self.reset!
      @adapters = []
    end
  end
end
