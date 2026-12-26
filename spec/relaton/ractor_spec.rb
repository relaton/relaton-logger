# frozen_string_literal: true

# relaton/relaton-logger#4: the logger configuration used to be a class
# instance variable, which a non-main Ractor cannot read — the configuration
# holds a Pool of Logs holding an IO. It is per Ractor now
# (Relaton::Logger::Context), each built on first use.

# Ruby's Windows Ractor support is experimental and its scheduler hangs on
# the parallel path; gate these specs to non-Windows (relaton's own gate).
WINDOWS_RACTOR = /mingw|mswin|windows/.match?(Gem::Platform.local.os) || false

RSpec.describe "Ractor safety",
               if: RUBY_ENGINE == "ruby" && defined?(Ractor) && !WINDOWS_RACTOR do
  # Ruby 4.0 renamed Ractor#take to Ractor#value.
  def ractor_result(ractor)
    ractor.respond_to?(:value) ? ractor.value : ractor.take
  end

  before { Relaton::Logger.reset_configuration! }
  after { Relaton::Logger.reset_configuration! }

  it "reads the configuration in a non-main Ractor" do
    ractor = Ractor.new { Relaton::Logger.configuration.logger_pool.size }

    expect(ractor_result(ractor)).to eq 1
  end

  it "gives each Ractor its own configuration" do
    Relaton::Logger.configure { |conf| conf.logger_pool[:default] = :main_only }

    ractor = Ractor.new do
      Relaton::Logger.configure { |conf| conf.logger_pool[:worker] = :worker_only }
      Relaton::Logger.configuration.logger_pool.loggers.keys.sort
    end

    expect(ractor_result(ractor)).to eq %i[default worker]
    expect(Relaton::Logger.configuration.logger_pool.loggers)
      .to eq default: :main_only
  end

  it "logs from a non-main Ractor to its own pool" do
    ractor = Ractor.new { Relaton::Logger.configuration.logger_pool.class.name }

    expect(ractor_result(ractor)).to eq "Relaton::Logger::Pool"
  end
end
