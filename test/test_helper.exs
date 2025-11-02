for file <- Path.wildcard("#{__DIR__}/support/harness/**/*.exs") do
  Code.require_file(file)
end

ExUnit.start()
