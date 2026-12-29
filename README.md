# Capistrano::FigaroYml

Capistrano tasks for handling figaro `application.yml` when deploying Rails 4+ apps.

### Install

Add this to `Gemfile`:

    group :development do
      gem 'capistrano', '~> 3.20'
      gem 'capistrano-figaro-yml', '~> 1.0.7'
    end

And then:

    $ bundle install

### Supported versions

| capistrano-figaro-yml | Ruby |
|---|---|
| 1.0.7 | 2.7 to 4.1 |
| 1.0.5 | up to 3.1 (YAML aliases and dates: up to 3.0) |

1.0.6 was never published to RubyGems.

Works with Capistrano 3.3 and later. Older Capistrano releases do not deploy on
newer Rubies: Ruby 4.1 needs Capistrano 3.19 or later.

### Setup and usage

- make sure your local `config/application.yml` is not git tracked. It **should be on
  the disk**, but gitignored.

- populate production figaro settings in local `config/application.yml`:

        production:
          secret_key_base: "d6ced..."

- add to `Capfile`, after `capistrano/deploy`:

        require 'capistrano/deploy'
        require 'capistrano/figaro_yml'

  In the other order Capistrano stops with
  `Don't know how to build task 'deploy:started'`.

- create figaro `application.yml` file on the remote server by executing this task:

        $ bundle exec cap production setup

You can now proceed with other deployment tasks.

#### What if a new config is added to figaro file?

- add it to local `config/application.yml`:

        production:
          secret_key_base: "d6ced..."
          foobar: "some_other_secret"

- if you're working in a team where other people have the deploy rights, compare
  you local `application.yml` with the one on the server. This is to ensure you
  didn't miss an update.
- copy to the server:

        $ bundle exec cap production setup

- notify your colleagues that have the deploy rights that the remote
  `application.yml` has been updated so they can change their copy.


### How it works

When you execute `$ bundle exec cap production setup`:

- figaro settings from your local `application.yml` are copied to the server.<br/>
- only "stage" secrets are copied: if you are deploying to `production`,
  only production secrets are copied there
- on the server secrets file is located  in `#{shared_path}/config/application.yml`

On deployment:

- secrets file is automatically symlinked to `#{current_path}/config/application.yml`

### Configuration

None.

### More Capistrano automation?

Check out [capistrano-plugins](https://github.com/capistrano-plugins) github org.

### License

[MIT](LICENSE.md)
