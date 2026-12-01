# frozen_string_literal: true

# Heroku's build runs assets:precompile, so a production build also migrates
# the database and dumps its schema cache into the slug. Booting from the
# dump spares the first requests after a restart a query per table, and
# migrating first keeps it in step with the schema the slug runs against.
Rake::Task["assets:precompile"].enhance do
  next unless Rails.configuration.x.build.migrate

  Rake::Task["db:migrate"].invoke
  Rake::Task["db:schema:cache:dump"].invoke
end
