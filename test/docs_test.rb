# frozen_string_literal: true

require "test_helper"
require "yaml"

# La documentación es parte del producto: la leen personas y agentes de código.
# Estos tests evitan que los ejemplos y los enlaces se desactualicen.
class DocsTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  FILES = Dir[File.join(ROOT, "{README,AGENTS,CONTRIBUTING}.md"), File.join(ROOT, "docs/*.md")]
  SITE = YAML.load_file(File.join(ROOT, "site/site.yml"))
  GEM = Object.const_get(SITE["module"])
  CLIENTS = SITE["clients"].transform_values { |name| Object.const_get(name) }

  def ruby_blocks
    FILES.flat_map do |file|
      File.read(file, encoding: "UTF-8").scan(/^( *)```ruby\n(.*?)^\1```/m).map do |_, code|
        [File.basename(file), code]
      end
    end
  end

  def test_ruby_examples_have_valid_syntax
    refute_empty ruby_blocks
    ruby_blocks.each do |file, code|
      RubyVM::InstructionSequence.compile(code)
    rescue SyntaxError => e
      flunk "#{file}: #{e.message}\n#{code}"
    end
  end

  def test_client_methods_in_examples_exist
    calls = ruby_blocks.flat_map do |file, code|
      code.scan(/#{GEM}\.(#{CLIENTS.keys.join('|')})\.(\w+)/).map { |client, name| [file, client, name] }
    end
    refute_empty calls
    calls.each do |file, client, name|
      assert_includes CLIENTS.fetch(client).public_instance_methods, name.to_sym, "#{file}: #{client}.#{name}"
    end
  end

  def test_configuration_options_in_examples_exist
    ruby_blocks.each do |file, code|
      next unless code.include?("#{GEM}.configure ")

      code.scan(/^\s*config\.(\w+)\s*=/).flatten.each do |name|
        assert_respond_to GEM.configuration, "#{name}=", file
      end
    end
  end

  def test_internal_links_exist
    FILES.each do |file|
      File.read(file, encoding: "UTF-8").scan(/\]\((?!https?:|#|mailto:)([^)#\s]+)/).flatten.each do |link|
        assert_path_exists File.expand_path(link, File.dirname(file)), "#{File.basename(file)}: #{link}"
      end
    end
  end

  def test_contributors_are_in_the_readme
    readme = File.read(File.join(ROOT, "README.md"), encoding: "UTF-8")
    SITE["contributors"].each { |login| assert_includes readme, "https://github.com/#{login}.png" }
  end

  def test_agent_prompt_is_the_same_in_docs_and_site
    assert_includes File.read(File.join(ROOT, "docs/agentes.md"), encoding: "UTF-8"), "```text\n#{SITE['prompt']}```"
  end

  def test_every_page_is_in_the_navigation
    pages = Dir[File.join(ROOT, "docs/*.md")].map { |file| File.basename(file, ".md") }
    assert_equal pages.sort, SITE["nav"].flat_map { |group| group["pages"] }.sort
  end
end
