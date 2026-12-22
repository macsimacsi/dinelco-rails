# frozen_string_literal: true

# Arma llms.txt (índice) y llms-full.txt (todo junto) según https://llmstxt.org.
module LlmsText
  private

  def llms_txt
    sections = site["nav"].map do |group|
      links = group["pages"].map do |slug|
        item = page(slug)
        "- [#{item.title}](#{site['url']}/docs/#{slug}.md): #{item.description}"
      end
      "## #{group['title']}\n\n#{links.join("\n")}"
    end
    [llms_header, *sections, llms_optional].join("\n\n") << "\n"
  end

  def llms_header
    "# #{site['name']}\n\n> #{site['summary']}\n\n#{site['llms_notes'].strip}"
  end

  def llms_optional
    <<~TEXT.strip
      ## Optional

      - [Toda la documentación en un archivo](#{site['url']}/llms-full.txt): las páginas de arriba, concatenadas
      - [AGENTS.md](#{site['raw']}/AGENTS.md): reglas para agentes que integran la gema o contribuyen
      - [Código fuente](#{site['repo']}): repositorio en GitHub
    TEXT
  end

  def llms_full_txt
    body = pages.map { |item| "# #{item.title}\n\nFuente: #{site['url']}/docs/#{item.slug}.md\n\n#{item.markdown}" }
    "#{[llms_header, *body].join("\n\n---\n\n")}\n"
  end
end
