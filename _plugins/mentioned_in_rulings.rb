# frozen_string_literal: true

module GoatRulings
  class MentionedInRulingsGenerator < Jekyll::Generator
    safe false
    priority :low

    QUOTED_PATTERN = /["“]([^"”]{1,80})["”]/.freeze

    def generate(site)
      collection = site.collections["rulings"]
      return unless collection

      docs = collection.docs
      converter = site.find_converter_instance(Jekyll::Converters::Markdown)

      strict_map = {}
      fuzzy_map = {}
      docs_by_slug = {}

      docs.each do |doc|
        title = doc.data["title"]
        next if title.nil? || title.to_s.strip.empty?

        slug = doc.basename_without_ext
        docs_by_slug[slug] = doc

        strict_key = normalize_strict(title.to_s)
        fuzzy_key = normalize_fuzzy(title.to_s)
        strict_map[strict_key] = slug unless strict_key.empty?
        fuzzy_map[fuzzy_key] ||= slug unless fuzzy_key.empty?
      end

      parsed_items = {}
      own_ruling_norms = {}

      docs.each do |doc|
        slug = doc.basename_without_ext
        items = parse_rulings(doc.content.to_s)
        parsed_items[slug] = items
        own_ruling_norms[slug] = items.each_with_object({}) do |item, set|
          set[normalize_for_dedup(item)] = true
        end
      end

      # mentions_by_target[target_slug][source_slug] = [bullet_md, ...]
      mentions_by_target = Hash.new { |h, k| h[k] = Hash.new { |h2, k2| h2[k2] = [] } }

      docs.each do |src_doc|
        src_slug = src_doc.basename_without_ext
        parsed_items[src_slug].each do |item|
          matched_targets = {}

          item.scan(QUOTED_PATTERN) do |match|
            quote = match[0]
            tgt_slug = resolve_target_slug(quote, strict_map, fuzzy_map)
            next if tgt_slug.nil? || tgt_slug == src_slug

            matched_targets[tgt_slug] = true
          end

          next if matched_targets.empty?

          item_norm = normalize_for_dedup(item)
          matched_targets.each_key do |tgt_slug|
            next if own_ruling_norms[tgt_slug][item_norm]

            mentions_by_target[tgt_slug][src_slug] << item
          end
        end
      end

      mentions_by_target.each do |tgt_slug, groups_by_source|
        tgt_doc = docs_by_slug[tgt_slug]
        next unless tgt_doc

        sorted_sources = groups_by_source.keys.sort_by do |src_slug|
          docs_by_slug[src_slug].data["title"].to_s.downcase
        end

        tgt_doc.data["mentioned_in"] = sorted_sources.map do |src_slug|
          src_doc = docs_by_slug[src_slug]
          bullets_md = groups_by_source[src_slug]
            .map { |b| b.sub(/\A-\s+/, "*   ") }
            .join("\n")

          {
            "title" => src_doc.data["title"].to_s,
            "filename" => File.basename(src_doc.url),
            "rulings_html" => converter.convert(bullets_md)
          }
        end
      end
    end

    private

    def parse_rulings(markdown)
      cleaned = markdown.gsub(/<!--.*?-->/m, "")
      items = []
      current = nil

      cleaned.each_line do |raw_line|
        line = raw_line.chomp
        stripped = line.strip

        next if stripped.start_with?("#### ")

        if !stripped.empty? && line !~ /\A[\s\t]/ && stripped !~ /\A[\*\-]\s+/ && stripped.end_with?(":")
          items << current if current
          current = nil
          next
        end

        if line =~ /\A[\*\-]\s+/
          items << current if current
          current = line
        elsif current
          current = "#{current}\n#{line}" unless stripped.empty?
        end
      end

      items << current if current
      items
    end

    def resolve_target_slug(quote, strict_map, fuzzy_map)
      strict = normalize_strict(quote)
      return strict_map[strict] if strict_map.key?(strict)

      poss = normalize_possessive(strict)
      return strict_map[poss] if poss != strict && strict_map.key?(poss)

      fuzzy = normalize_fuzzy(strict)
      return fuzzy_map[fuzzy] if fuzzy_map.key?(fuzzy)

      if poss != strict
        poss_fuzzy = normalize_fuzzy(poss)
        return fuzzy_map[poss_fuzzy] if fuzzy_map.key?(poss_fuzzy)
      end

      nil
    end

    def normalize_strict(str)
      str
        .tr("’‘“”–—", "''\"\"--")
        .sub(/[.,;:?!]+\z/, "")
        .strip
        .downcase
    end

    def normalize_possessive(strict_str)
      return strict_str[0...-2] if strict_str.end_with?("'s")
      return strict_str[0...-1] if strict_str.end_with?("s'")

      strict_str
    end

    def normalize_fuzzy(str)
      normalize_strict(str)
        .gsub(/[^a-z0-9\s]/, " ")
        .gsub(/\s+/, " ")
        .strip
    end

    def normalize_for_dedup(item)
      item
        .tr("’‘“”–—", "''\"\"--")
        .sub(/\A[\*\-]\s+/, "")
        .gsub(/\s+/, " ")
        .strip
        .downcase
    end
  end
end
