# frozen_string_literal: true

# Genera la web estática en _site/ a partir de docs/*.md y site/site.yml.
#   bundle exec ruby site/build.rb
#
# docs/ es la única fuente: de ahí salen las páginas HTML, sus copias en Markdown,
# llms.txt y llms-full.txt. No edites _site/ a mano.
require "cgi"
require "erb"
require "fileutils"
require "kramdown"
require "kramdown-parser-gfm"
require "rouge"
require "yaml"
require_relative "llms_text"
require_relative "nanduti"

Encoding.default_external = Encoding::UTF_8

# Lee docs/ y site.yml, y escribe la web completa.
class SiteBuilder
  include LlmsText

  ROOT = File.expand_path("..", __dir__)
  Page = Struct.new(:slug, :title, :description, :markdown, keyword_init: true)

  attr_reader :site, :pages

  def initialize(out: File.join(ROOT, "_site"))
    @out = out
    @site = YAML.load_file(File.join(__dir__, "site.yml"))
    @pages = site["nav"].flat_map { |group| group["pages"] }.map { |slug| load_page(slug) }
  end

  def build
    FileUtils.rm_rf(@out)
    write("index.html", render("home", root: ""))
    pages.each { |page| build_page(page) }
    write("llms.txt", llms_txt)
    write("llms-full.txt", llms_full_txt)
    build_assets
  end

  private

  def build_page(page)
    write("docs/#{page.slug}.html", render("doc", root: "../", page: page))
    write("docs/#{page.slug}.md", "# #{page.title}\n\n#{page.markdown}")
  end

  def build_assets
    write("style.css", "#{palette}\n#{File.read(File.join(__dir__, 'style.css'))}")
    write("site.js", File.read(File.join(__dir__, "site.js")))
    write("favicon.svg", Nanduti.new(**lace_options, size: 64, stroke: 2.4).favicon(site["colors"]["field"]))
    write(".nojekyll", "")
  end

  def load_page(slug)
    raw = File.read(File.join(ROOT, "docs", "#{slug}.md"))
    _, front, body = raw.split(/^---\s*$\n/, 3)
    meta = YAML.safe_load(front)
    Page.new(slug: slug, title: meta["title"], description: meta["description"], markdown: body.strip)
  end

  def render(template, root:, page: nil)
    content = erb(template, root: root, page: page)
    erb("layout", root: root, page: page, content: content)
  end

  def erb(name, **locals)
    template = ERB.new(File.read(File.join(__dir__, "#{name}.erb")), trim_mode: "-")
    template.filename = "site/#{name}.erb"
    template.result_with_hash(builder: self, site: site, pages: pages, **locals)
  end

  public

  # Markdown a HTML. Los enlaces a otros .md de docs/ pasan a .html; los que salen de docs/, a GitHub.
  def markdown(text)
    html = Kramdown::Document.new(text, input: "GFM", hard_wrap: false, syntax_highlighter: nil).to_html
    html = html.gsub(%r{<pre><code class="language-(\w+)">(.*?)</code></pre>}m) do
      code_block(CGI.unescapeHTML(Regexp.last_match(2)), Regexp.last_match(1))
    end
    html = html.gsub(%r{href="\.\./([^"]+)"}) { %(href="#{site['repo']}/blob/main/#{Regexp.last_match(1)}") }
    html = html.gsub(/href="([\w-]+)\.md(#[^"]*)?"/) { %(href="#{Regexp.last_match(1)}.html#{Regexp.last_match(2)}") }
    html.gsub("<table>", '<div class="scroll"><table>').gsub("</table>", "</table></div>")
  end

  def code_block(code, language)
    lexer = Rouge::Lexer.find(language) || Rouge::Lexers::PlainText
    highlighted = Rouge::Formatters::HTML.new.format(lexer.lex(code.chomp))
    "<div class=\"code\"><button type=\"button\" class=\"copy\">Copiar</button>" \
      "<pre tabindex=\"0\"><code>#{highlighted}</code></pre></div>"
  end

  def toc(page)
    markdown(page.markdown).scan(%r{<h2 id="([^"]+)">(.*?)</h2>}m)
  end

  def neighbors(page)
    index = pages.index(page)
    [index.positive? ? pages[index - 1] : nil, pages[index + 1]]
  end

  def page(slug)
    pages.find { |candidate| candidate.slug == slug } || raise(KeyError, "No existe docs/#{slug}.md")
  end

  def lace
    Nanduti.new(**lace_options).svg
  end

  private

  def lace_options
    site["lace"].transform_keys(&:to_sym)
  end

  def palette
    ":root{#{site['colors'].map { |name, value| "--#{name}:#{value}" }.join(';')}}"
  end

  def write(path, content)
    target = File.join(@out, path)
    FileUtils.mkdir_p(File.dirname(target))
    File.write(target, content)
  end
end

if $PROGRAM_NAME == __FILE__
  SiteBuilder.new.build
  puts "Web generada en _site/"
end
