# frozen_string_literal: true

desc "Run Herb linter on HTML+ERB templates"
task :herb_lint do # rubocop:disable Rails/RakeEnvironment
  success = system("bundle exec herb lint")

  abort unless success
end
