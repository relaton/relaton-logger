module Relaton::Logger
  module Config
    def configure
      yield configuration if block_given?
    end

    # This Ractor's configuration (Relaton::Logger::Context): every Ractor
    # starts from its own default unless it configured one — the configuration
    # holds an IO, which no Ractor can share (relaton/relaton-logger#4).
    #
    # @return [Relaton::Logger::Configuration]
    def configuration
      Context.fetch(:configuration) { self::Configuration.new }
    end

    # Drop this Ractor's configuration; the next access builds it again
    # (the spec seam).
    #
    # @return [void]
    def reset_configuration!
      Context.reset(:configuration)
    end
  end

  class Configuration
    # @return [Array<Relaton::Logger::Log>] List of loggers
    attr_reader :logger_pool

    def initialize
      @logger_pool ||= Pool.new
      @logger_pool[:default] = Log.new($stderr, levels: %i[info warn error fatal])
    end

    #
    # Replace the current list of loggers with the given list of loggers.
    #
    # @param [Array<Relaton::Logger::Log>] loggers list of loggers
    #
    # @return [void]
    #
    def logger_pool=(loggers)
      @logger_pool.loggers = loggers
    end
  end

  extend Config
end
