# frozen_string_literal: true

require "bibtex"
require "latex/decode"

module Jekyll
  class PublicationGenerator < Generator
    SOURCE = "_bibliography/papers.bib"
    WEBSITE_FIELDS = %i[slug status acceptance_rate url_label pdf arxiv].freeze
    CATEGORIES = {
      article: "manuscripts",
      book: "books",
      inproceedings: "conferences",
      conference: "conferences",
    }.freeze

    def generate(site)
      bibliography = BibTeX.open(site.in_source_dir(SOURCE), parse_months: false)
      if bibliography.errors?
        raise Errors::FatalException, "Could not parse #{SOURCE}: #{bibliography.errors.join(", ")}"
      end

      bibliography.replace.join.parse_names
      entries = bibliography.entries.values.sort_by { |entry| [entry[:year].to_s.to_i, entry.key] }
      collection = site.collections.fetch("publications")
      slugs = entries.map { |entry| publication_slug(entry) }
      if slugs.include?("publications") || slugs.uniq != slugs
        raise Errors::FatalException, "Publication slugs must be unique and cannot be 'publications'."
      end
      downloads = entries.zip(slugs).map do |entry, slug|
        add_publication(site, collection, entry, slug)
        citation = entry.dup
        WEBSITE_FIELDS.each { |field| citation.delete(field) }
        content = citation.to_s
        add_bibtex_file(site, "#{slug}.bib", content)
        content
      end
      add_bibtex_file(site, "publications.bib", downloads.reverse.join("\n"))
    end

    private

    def publication_slug(entry)
      slug = bib_value(entry[:slug])
      slug ||= entry.key.downcase.gsub(/[^a-z0-9]+/, "-").sub(/\A-/, "").sub(/-\z/, "")
      unless slug.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
        raise Errors::FatalException, "Invalid publication slug for #{entry.key} in #{SOURCE}: #{slug.inspect}"
      end
      slug
    end

    def add_publication(site, collection, entry, slug)
      path = File.join(collection.directory, "#{slug}.md")
      publication = Document.new(path, site: site, collection: collection)
      names = entry[:author] || entry[:editor]
      authors = names.is_a?(BibTeX::Names) ? names.map { |name| LaTeX.decode(name.display_order) } : []
      highlighted_authors = authors.map do |author|
        author == site.config["publication_author"] ? "**#{author}**" : author
      end
      title = display_text(entry[:title]) || entry.key
      venue = display_text(entry[:journal] || entry[:booktitle] || entry[:publisher] || entry[:howpublished])
      year = bib_value(entry[:year])
      status = display_text(entry[:status])
      note = display_text(entry[:note])
      status ||= note if ["accepted", "under review"].include?(note&.downcase)
      publication.merge_data!(
        {
          "title" => title,
          "category" => CATEGORIES.fetch(entry.type, "other"),
          "permalink" => "/publication/#{slug}/",
          "authors" => author_list(highlighted_authors),
          "venue" => venue,
          "publication_year" => year,
          "publication_status" => status,
          "acceptance_rate" => display_text(entry[:acceptance_rate]),
          "paperurl" => bib_value(entry[:pdf]),
        },
        source: SOURCE
      )
      publication.content = ""
      collection.docs << publication
    end

    def bib_value(field)
      value = field.to_s.strip
      value unless value.empty?
    end

    def display_text(field)
      value = bib_value(field)
      LaTeX.decode(value) if value
    end

    def author_list(authors)
      case authors.length
      when 0 then nil
      when 1 then authors.first
      when 2 then authors.join(" and ")
      else "#{authors[0...-1].join(", ")}, and #{authors.last}"
      end
    end

    def add_bibtex_file(site, name, content)
      page = PageWithoutAFile.new(site, site.source, "files", name)
      page.data["layout"] = nil
      page.data["render_with_liquid"] = false
      page.content = content
      site.pages << page
    end
  end
end
