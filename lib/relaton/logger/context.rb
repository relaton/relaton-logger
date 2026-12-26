# frozen_string_literal: true

module Relaton::Logger
  # This gem's per-Ractor state.
  #
  # The logger configuration used to be a class instance variable
  # (`@configuration ||= ...`): a non-main Ractor cannot read it — the value
  # holds a Pool of Logs holding an IO — so a worker that read or configured
  # the logger raised `Ractor::IsolationError` (relaton/relaton-logger#4).
  # The configuration is not shareable (an IO never is), so each Ractor keeps
  # its own in its own local storage, built on first use.
  #
  # On a Ruby without Ractor (2.7, JRuby, TruffleRuby) the process has a
  # single store, the behaviour the gem had before.
  module Context
    # The slot this gem's state occupies in a Ractor's local storage.
    KEY = :relaton_logger_context

    class << self
      # @return [Hash] the current Ractor's slots
      def slots
        return @slots ||= {} unless ractor?

        ::Ractor.current[KEY] ||= {}
      end

      # @param name [Symbol] the slot to read
      # @return [Object] the slot's value, built by the block when empty
      def fetch(name)
        slots[name] ||= yield
      end

      # Drop a slot; the next access builds it again (the spec seam).
      #
      # @param name [Symbol] the slot to drop
      # @return [void]
      def reset(name)
        slots.delete(name)
      end

      private

      # Whether this Ruby provides the Ractor-local storage (`Ractor.current[]`).
      def ractor?
        defined?(::Ractor) && ::Ractor.respond_to?(:current)
      end
    end
  end
end
