require "minitest/autorun"
require "date"
require "fileutils"
require "open3"
require "tmpdir"
require "yaml"

# Runs the real `cap` command. `server :local` makes SSHKit execute and upload on
# this machine, so no SSH server is needed.
class TestFigaroYml < Minitest::Test
  BASIC = <<-YML
production:
  secret: "prod"
staging:
  secret: "staging"
  YML

  def setup
    @dir = File.realpath(Dir.mktmpdir)
    @remote = "#{@dir}/deploy/shared/config/application.yml"
    write "app/README", "app"
    git "app"
    write "project/Capfile", <<-RUBY
require "capistrano/setup"
require "capistrano/deploy"
require "capistrano/scm/git"
install_plugin Capistrano::SCM::Git
require "capistrano/figaro_yml"
    RUBY
    write "project/config/deploy.rb", <<-RUBY
set :application, "app"
set :repo_url, "#{@dir}/app"
set :branch, "main"
set :deploy_to, "#{@dir}/deploy"
set :tmp_dir, "#{@dir}"
    RUBY
    write "project/config/deploy/production.rb", "server :local, roles: %w[app web db]\n"
  end

  def teardown
    FileUtils.remove_entry @dir
  end

  def test_check_passes_when_stage_is_present
    config BASIC
    assert_cap "figaro_yml:check"
  end

  def test_check_passes_with_only_shared_keys
    config %(shared: "all"\n)
    assert_cap "figaro_yml:check"
  end

  def test_check_fails_when_file_is_missing
    refute_cap "figaro_yml:check", "file does not exists"
  end

  def test_check_fails_when_file_is_tracked_by_git
    config BASIC
    git "project"
    refute_cap "figaro_yml:check", "from git"
  end

  def test_setup_without_stage_keeps_the_remote_file
    write "deploy/shared/config/application.yml", "existing"
    config %(staging:\n  secret: "staging"\n)
    refute_cap "setup", "'production' config not present"
    assert_equal "existing", File.read(@remote)
  end

  def test_setup_with_an_empty_stage_keeps_the_remote_file
    ["production:\n", "production: {}\n"].each do |content|
      write "deploy/shared/config/application.yml", "existing"
      config content
      refute_cap "setup", "'production' config not present"
      assert_equal "existing", File.read(@remote)
    end
  end

  def test_setup_with_an_empty_stage_written_as_another_rails_env_keeps_the_remote_file
    write "project/config/deploy/production.rb", <<-RUBY
server :local, roles: %w[app web db]
set :rails_env, :live
set :figaro_yml_env, "production"
    RUBY
    write "deploy/shared/config/application.yml", "existing"
    config "production:\n"
    refute_cap "setup", "'production' config not present"
    assert_equal "existing", File.read(@remote)
  end

  def test_setup_uploads_null_shared_keys
    assert_uploaded({ "shared" => nil }, "shared:\n")
    assert_uploaded({ "shared" => nil, "production" => nil }, "shared:\nproduction:\n")
    assert_uploaded({ "shared" => nil, "production" => {} }, "shared:\nproduction: {}\n")
  end

  def test_setup_uploads_shared_keys_with_an_empty_stage
    assert_uploaded({ "shared" => "all", "production" => nil }, %(shared: "all"\nproduction:\n))
  end

  def test_setup_uploads_only_the_stage
    assert_uploaded({ "production" => { "secret" => "prod" } }, BASIC)
  end

  def test_setup_uploads_shared_keys
    assert_uploaded({ "shared" => "all", "production" => { "secret" => "prod" } }, %(shared: "all"\n) + BASIC)
  end

  def test_setup_evaluates_erb
    assert_uploaded({ "production" => { "sum" => 3 } }, "production:\n  sum: <%= 1 + 2 %>\n")
  end

  def test_setup_accepts_yaml_aliases
    assert_uploaded({ "production" => { "common" => "x", "secret" => "prod" } }, <<-YML)
default: &default
  common: "x"
production:
  <<: *default
  secret: "prod"
    YML
  end

  def test_setup_accepts_dates
    assert_uploaded({ "production" => { "since" => Date.new(2020, 1, 2) } }, "production:\n  since: 2020-01-02\n")
  end

  def test_deploy_links_the_uploaded_file
    config BASIC
    assert_cap "setup"
    assert_cap "deploy"
    assert_equal @remote, File.readlink("#{@dir}/deploy/current/config/application.yml")
  end

  private

  def write(path, content)
    path = "#{@dir}/#{path}"
    FileUtils.mkdir_p File.dirname(path)
    File.write path, content
  end

  def config(content)
    write "project/config/application.yml", content
  end

  def git(path)
    Dir.chdir("#{@dir}/#{path}") do
      [%w[init -q], %w[checkout -q -b main], %w[add .],
       %w[-c user.name=test -c user.email=test@example.invalid commit -q -m init]].each do |args|
        out, status = Open3.capture2e("git", *args)
        assert status.success?, out
      end
    end
  end

  def cap(task)
    Open3.capture2e("cap", "production", task, chdir: "#{@dir}/project")
  end

  def assert_cap(task)
    out, status = cap(task)
    assert status.success?, out
  end

  def refute_cap(task, message)
    out, status = cap(task)
    assert_equal 1, status.exitstatus, out
    assert_includes out, message
  end

  def assert_uploaded(expected, content)
    config content
    assert_cap "setup"
    yaml = File.read(@remote)
    assert_equal expected, YAML.respond_to?(:unsafe_load) ? YAML.unsafe_load(yaml) : YAML.load(yaml)
  end
end
