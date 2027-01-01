#!/usr/bin/env ruby
# encoding: utf-8
# frozen_string_literal: true

# Offline structural validator for prop-firm-beginner-skill.
# Uses ONLY Ruby standard library (zero external gems, zero network calls).
# Reads ONLY tracked repository files (never user home or local personal configs).

require "find"
require "open3"
require "optparse"
require "pathname"
require "psych"
require "set"
require "uri"
require "yaml"

module SkillValidator
  ALLOWED_FRONTMATTER_KEYS = %w[name description version].freeze
  ALLOWED_FAQ_INDEX_TOP_KEYS = %w[version topics].freeze
  REQUIRED_FAQ_TOPIC_KEYS = %w[id slug file pfd_key title_zh].freeze
  ALLOWED_FAQ_FRONTMATTER_KEYS = %w[id slug pfd_key title_zh].freeze

  CORE_PFD_MAP_KEYS = %w[
    home
    calculators
    journal
    payout_tracker
    firm_status
    rule_changes
    promos_api
  ].freeze
  REQUIRED_PFD_MAP_ENTRY_KEYS = %w[url note].freeze

  TEMPLATE_FIRM_PATH = "firms/_template.yaml"
  TEMPLATE_FIRM_ID = "example_firm"
  ALLOWED_PRODUCT_LINES = %w[futures cfd forex perps].freeze
  REQUIRED_FIRM_KEYS = %w[id display_name product_lines urls notes].freeze
  ALLOWED_FIRM_KEYS = %w[
    id
    display_name
    product_lines
    urls
    pricing_url_pending
    homepage_check
    notes
  ].freeze
  REQUIRED_FIRM_URL_KEYS = %w[homepage help tos pricing].freeze
  ALLOWED_FIRM_URL_KEYS = %w[homepage help tos pricing].freeze
  ALLOWED_HOMEPAGE_CHECK = %w[ok failed blocked].freeze

  AFFILIATES_EXAMPLE_PATH = "affiliates.example.yaml"
  REQUIRED_AFFILIATE_ENTRY_KEYS = %w[link code disclosure].freeze

  FORBIDDEN_TRACKED_FILES = Set.new(%w[affiliates.yaml .env]).freeze

  Result = Struct.new(:errors, :stats, keyword_init: true) do
    def ok?
      errors.empty?
    end
  end

  class DiskRepo
    attr_reader :root, :files

    def initialize(root)
      @root = File.realpath(root)
      @files = discover_tracked_files
    end

    def include?(rel_path)
      @files.include?(rel_path)
    end

    def read(rel_path)
      raise "Attempted to read untracked path: #{rel_path}" unless include?(rel_path)

      abs = safe_abs_path(rel_path)
      content = File.read(abs, encoding: "UTF-8")
      raise "#{rel_path}: invalid UTF-8 byte sequence" unless content.valid_encoding?

      content
    end

    def to_memory_hash
      @files.each_with_object({}) do |rel, hash|
        abs = safe_abs_path(rel)
        next unless File.file?(abs)

        hash[rel] = File.read(abs, encoding: "UTF-8")
      end
    end

    private

    def safe_abs_path(rel_path)
      raise "Absolute path forbidden: #{rel_path}" if Pathname.new(rel_path).absolute?

      joined = File.expand_path(rel_path, @root)
      real = File.exist?(joined) ? File.realpath(joined) : joined
      prefix = @root.end_with?(File::SEPARATOR) ? @root : "#{@root}#{File::SEPARATOR}"
      unless real == @root || real.start_with?(prefix)
        raise "Path escapes repository root: #{rel_path}"
      end

      real
    end

    def discover_tracked_files
      git_dir = File.join(@root, ".git")
      if File.exist?(git_dir)
        stdout, stderr, status = Open3.capture3("git", "-C", @root, "ls-files", "-z")
        raise "git ls-files failed: #{stderr}" unless status.success?

        list = stdout.split("\0").map { |p| p.force_encoding("UTF-8") }
        return list.sort
      end

      # Fallback when run on an exported archive without .git:
      # explicitly skip VCS, caches, and personal local override files.
      found = []
      Pathname.new(@root).find do |path|
        next if path.to_s == @root

        rel = path.relative_path_from(Pathname.new(@root)).to_s
        base = path.basename.to_s
        if path.directory?
          Find.prune if %w[.git node_modules dist __pycache__ .cache].include?(base)
          next
        end

        next if base == ".DS_Store" || base.end_with?(".secret")
        next if base == "affiliates.yaml"
        next if base == ".env" || (base.start_with?(".env.") && base != ".env.example")

        found << rel
      end
      found.sort
    end
  end

  class MemoryRepo
    attr_reader :files

    def initialize(files_hash)
      @store = {}
      files_hash.each do |k, v|
        key = k.to_s.dup.force_encoding("UTF-8")
        val = v.to_s.dup.force_encoding("UTF-8")
        @store[key] = val
      end
      @files = @store.keys.sort
    end

    def include?(rel_path)
      @store.key?(rel_path)
    end

    def read(rel_path)
      raise "Missing path in MemoryRepo: #{rel_path}" unless @store.key?(rel_path)

      content = @store[rel_path]
      raise "#{rel_path}: invalid UTF-8 byte sequence" unless content.valid_encoding?

      content
    end
  end

  class Validator
    def initialize(repo)
      @repo = repo
      @errors = []
      @yaml_cache = {}
      @stats = {
        yaml_files: 0,
        md_files: 0,
        faq_topics: 0,
        active_firms: 0,
        template_firms_excluded: 0,
        product_line_counts: ALLOWED_PRODUCT_LINES.each_with_object({}) { |pl, h| h[pl] = 0 },
        pfd_configured_urls: 0,
        pfd_null_slots: 0,
        relative_links_checked: 0
      }
    end

    def run
      check_no_forbidden_tracked_files
      validate_all_yaml_files
      validate_skill_frontmatter
      faq_pfd_keys = validate_faqs
      validate_pfd_map(faq_pfd_keys)
      active_firm_ids = validate_firms
      validate_affiliates_example(active_firm_ids)
      validate_markdown_links

      Result.new(errors: @errors, stats: @stats)
    end

    private

    def error(msg)
      @errors << msg
    end

    def check_no_forbidden_tracked_files
      @repo.files.each do |path|
        base = File.basename(path)
        if FORBIDDEN_TRACKED_FILES.include?(path) ||
           FORBIDDEN_TRACKED_FILES.include?(base) ||
           base.end_with?(".secret") ||
           (base.start_with?(".env.") && base != ".env.example")
          error("#{path}: personal/secret config file must never be tracked in repository")
        end
      end
    end

    def parse_yaml_strict(content, label)
      ast = Psych.parse_stream(content, filename: label)
      unless ast.is_a?(Psych::Nodes::Stream) && ast.children.size == 1
        error("#{label}: expected exactly 1 YAML document, found #{ast&.children&.size || 0}")
        return [false, nil]
      end

      class_loader = Psych::ClassLoader::Restricted.new([], [])
      scanner = Psych::ScalarScanner.new(class_loader)
      visitor = Psych::Visitors::ToRuby.new(scanner, class_loader)

      dup_or_alias_failed = false
      walk_yaml_ast(ast, visitor, label) do |ast_err|
        error(ast_err)
        dup_or_alias_failed = true
      end

      data = YAML.safe_load(
        content,
        permitted_classes: [],
        permitted_symbols: [],
        aliases: false,
        filename: label
      )

      [!dup_or_alias_failed, data]
    rescue Psych::SyntaxError => e
      error("#{label}: YAML syntax error: #{e.message}")
      [false, nil]
    rescue Psych::DisallowedClass, Psych::BadAlias => e
      error("#{label}: unsafe YAML construct: #{e.message}")
      [false, nil]
    end

    def walk_yaml_ast(node, visitor, label, &on_error)
      case node
      when Psych::Nodes::Alias
        on_error.call("#{label}:#{node.start_line + 1}: YAML aliases are disallowed")
      when Psych::Nodes::Mapping
        seen = {}
        (node.children || []).each_slice(2) do |key_node, val_node|
          line = key_node.start_line + 1
          key_val =
            begin
              visitor.accept(key_node)
            rescue StandardError
              key_node.respond_to?(:value) ? key_node.value : key_node.inspect
            end
          if seen.key?(key_val)
            on_error.call(
              "#{label}:#{line}: duplicate YAML key #{key_val.inspect} (first seen at line #{seen[key_val]})"
            )
          else
            seen[key_val] = line
          end
          walk_yaml_ast(key_node, visitor, label, &on_error)
          walk_yaml_ast(val_node, visitor, label, &on_error) if val_node
        end
      when Psych::Nodes::Sequence, Psych::Nodes::Document, Psych::Nodes::Stream
        (node.children || []).each { |child| walk_yaml_ast(child, visitor, label, &on_error) }
      end
    end

    def validate_all_yaml_files
      yaml_paths = @repo.files.select { |p| p.end_with?(".yaml", ".yml") }
      @stats[:yaml_files] = yaml_paths.size

      yaml_paths.each do |rel_path|
        content = safe_read(rel_path)
        next unless content

        ok, data = parse_yaml_strict(content, rel_path)
        @yaml_cache[rel_path] = data if ok
      end
    end

    def extract_frontmatter(content)
      return nil unless content.match?(/\A---\r?\n/)

      match = content.match(/\A---\r?\n(.*?)\r?\n---(?:\r?\n|\z)/m)
      return nil unless match

      [match[1], match.post_match]
    end

    def validate_skill_frontmatter
      unless @repo.include?("SKILL.md")
        error("SKILL.md: required file missing")
        return
      end

      content = safe_read("SKILL.md")
      return unless content

      fm_pair = extract_frontmatter(content)
      unless fm_pair
        error("SKILL.md: missing or malformed YAML frontmatter (expected --- fences)")
        return
      end

      ok, fm = parse_yaml_strict(fm_pair[0], "SKILL.md (frontmatter)")
      return unless ok

      unless fm.is_a?(Hash)
        error("SKILL.md (frontmatter): expected a YAML mapping")
        return
      end

      check_keys(fm, required: ALLOWED_FRONTMATTER_KEYS, allowed: ALLOWED_FRONTMATTER_KEYS, context: "SKILL.md (frontmatter)")

      if fm.key?("name")
        unless fm["name"].is_a?(String) && fm["name"].match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
          error("SKILL.md (frontmatter): name must be a non-empty kebab-case string")
        end
      end

      if fm.key?("description")
        unless fm["description"].is_a?(String) && !fm["description"].strip.empty?
          error("SKILL.md (frontmatter): description must be a non-empty string")
        end
      end

      if fm.key?("version")
        unless fm["version"].is_a?(String) && fm["version"].match?(/\A\d+\.\d+\.\d+\z/)
          error("SKILL.md (frontmatter): version must be a semver string (e.g. 0.2.0)")
        end
      end
    end

    def validate_faqs
      index_path = "faq/index.yaml"
      unless @repo.include?(index_path)
        error("#{index_path}: required file missing")
        return Set.new
      end

      return Set.new unless @yaml_cache.key?(index_path)

      data = @yaml_cache[index_path]

      unless data.is_a?(Hash)
        error("#{index_path}: root must be a YAML mapping")
        return Set.new
      end

      check_keys(data, required: ALLOWED_FAQ_INDEX_TOP_KEYS, allowed: ALLOWED_FAQ_INDEX_TOP_KEYS, context: index_path)

      unless data["version"].is_a?(Integer) && data["version"] >= 0
        error("#{index_path}: version must be a non-negative integer")
      end

      topics = data["topics"]
      unless topics.is_a?(Array) && !topics.empty?
        error("#{index_path}: topics must be a non-empty list")
        return Set.new
      end

      if topics.size < 23
        error("#{index_path}: expected at least 23 sequential FAQ topics (01..23), found #{topics.size}")
      end

      seen_ids = Set.new
      seen_slugs = Set.new
      seen_files = Set.new
      seen_pfd_keys = Set.new
      indexed_rel_paths = Set.new

      topics.each_with_index do |topic, idx|
        ctx = "#{index_path} topics[#{idx}]"
        unless topic.is_a?(Hash)
          error("#{ctx}: entry must be a mapping")
          next
        end

        check_keys(topic, required: REQUIRED_FAQ_TOPIC_KEYS, allowed: REQUIRED_FAQ_TOPIC_KEYS, context: ctx)

        id = topic["id"]
        slug = topic["slug"]
        file = topic["file"]
        pfd_key = topic["pfd_key"]
        title_zh = topic["title_zh"]

        expected_id = format("%02d", idx + 1)
        if !id.is_a?(String) || !id.match?(/\A\d{2}\z/)
          error("#{ctx}: id must be a 2-digit string (e.g. #{expected_id.inspect}), got #{id.inspect}")
        else
          if seen_ids.include?(id)
            error("#{ctx}: duplicate FAQ id #{id.inspect}")
          end
          seen_ids.add(id)
          if id != expected_id
            error("#{ctx}: expected sequential FAQ id #{expected_id.inspect}, got #{id.inspect}")
          end
        end

        if !slug.is_a?(String) || !slug.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
          error("#{ctx}: slug must be a kebab-case string, got #{slug.inspect}")
        else
          error("#{ctx}: duplicate FAQ slug #{slug.inspect}") if seen_slugs.include?(slug)
          seen_slugs.add(slug)
        end

        if !pfd_key.is_a?(String) || !pfd_key.match?(/\A[a-z0-9]+(?:_[a-z0-9]+)*\z/)
          error("#{ctx}: pfd_key must be a snake_case string, got #{pfd_key.inspect}")
        else
          error("#{ctx}: duplicate FAQ pfd_key #{pfd_key.inspect}") if seen_pfd_keys.include?(pfd_key)
          seen_pfd_keys.add(pfd_key)
          if slug.is_a?(String) && slug.tr("-", "_") != pfd_key
            error("#{ctx}: pfd_key #{pfd_key.inspect} does not match slug #{slug.inspect}")
          end
        end

        unless title_zh.is_a?(String) && !title_zh.strip.empty?
          error("#{ctx}: title_zh must be a non-empty string")
        end

        if !file.is_a?(String) || file.empty?
          error("#{ctx}: file must be a non-empty string")
          next
        end

        error("#{ctx}: duplicate FAQ file #{file.inspect}") if seen_files.include?(file)
        seen_files.add(file)

        if id.is_a?(String) && slug.is_a?(String)
          expected_file = "#{id}-#{slug}.md"
          if file != expected_file
            error("#{ctx}: file #{file.inspect} must match #{expected_file.inspect}")
          end
        end

        rel_faq_path = "faq/#{file}"
        indexed_rel_paths.add(rel_faq_path)

        unless @repo.include?(rel_faq_path)
          error("#{ctx}: referenced file #{rel_faq_path} does not exist as a tracked file")
          next
        end

        validate_single_faq_file(rel_faq_path, topic)
      end

      tracked_faq_mds = @repo.files.select { |p| p.start_with?("faq/") && p.end_with?(".md") }
      (tracked_faq_mds - indexed_rel_paths.to_a).each do |orphan|
        error("#{orphan}: FAQ markdown file is not listed in #{index_path}")
      end

      @stats[:faq_topics] = topics.size
      seen_pfd_keys
    end

    def validate_single_faq_file(rel_path, topic)
      content = safe_read(rel_path)
      return unless content

      body = content
      if content.match?(/\A---\r?\n/)
        fm_pair = extract_frontmatter(content)
        if fm_pair.nil?
          error("#{rel_path}: malformed YAML frontmatter")
          return
        end

        ok, fm = parse_yaml_strict(fm_pair[0], "#{rel_path} (frontmatter)")
        if ok
          unless fm.is_a?(Hash)
            error("#{rel_path} (frontmatter): expected a YAML mapping")
          else
            check_keys(fm, required: [], allowed: ALLOWED_FAQ_FRONTMATTER_KEYS, context: "#{rel_path} (frontmatter)")
            ALLOWED_FAQ_FRONTMATTER_KEYS.each do |k|
              if fm.key?(k) && fm[k] != topic[k]
                error("#{rel_path} (frontmatter): #{k}=#{fm[k].inspect} does not match faq/index.yaml #{topic[k].inspect}")
              end
            end
          end
        end
        body = fm_pair[1]
      end

      h1 = body.lines.find { |line| line.start_with?("# ") }
      if h1.nil? || h1.sub(/\A# /, "").strip.empty?
        error("#{rel_path}: missing non-empty H1 heading")
      end

      routing_keys = body.scan(/詳見 PFD:\s*`([^`]+)`/).flatten
      if routing_keys.empty?
        error("#{rel_path}: missing PFD routing line (expected `詳見 PFD: \`#{topic['pfd_key']}\``)")
      elsif routing_keys.size > 1
        error("#{rel_path}: expected exactly 1 PFD routing key, found #{routing_keys.inspect}")
      elsif routing_keys.first != topic["pfd_key"]
        error("#{rel_path}: PFD routing key #{routing_keys.first.inspect} does not match index pfd_key #{topic['pfd_key'].inspect}")
      end

      unless body.include?("resources/pfd-map.yaml")
        error("#{rel_path}: routing footer must reference resources/pfd-map.yaml")
      end
    end

    def validate_pfd_map(faq_pfd_keys)
      map_path = "resources/pfd-map.yaml"
      unless @repo.include?(map_path)
        error("#{map_path}: required file missing")
        return
      end

      return unless @yaml_cache.key?(map_path)

      data = @yaml_cache[map_path]

      unless data.is_a?(Hash) && !data.empty?
        error("#{map_path}: root must be a non-empty YAML mapping")
        return
      end

      allowed_keys = Set.new(CORE_PFD_MAP_KEYS) | faq_pfd_keys

      data.each do |key, entry|
        ctx = "#{map_path} [#{key}]"
        unless key.is_a?(String) && key.match?(/\A[a-z0-9]+(?:_[a-z0-9]+)*\z/)
          error("#{ctx}: key must be a snake_case string")
          next
        end

        unless allowed_keys.include?(key)
          error("#{ctx}: unknown key not in core resources or faq/index.yaml pfd_keys")
        end

        unless entry.is_a?(Hash)
          error("#{ctx}: entry must be a mapping with url and note")
          next
        end

        check_keys(entry, required: REQUIRED_PFD_MAP_ENTRY_KEYS, allowed: REQUIRED_PFD_MAP_ENTRY_KEYS, context: ctx)

        url = entry["url"]
        if url.nil?
          if CORE_PFD_MAP_KEYS.include?(key)
            error("#{ctx}: core resource key should have a valid https:// URL, got null")
          else
            @stats[:pfd_null_slots] += 1
          end
        elsif valid_https_url?(url)
          @stats[:pfd_configured_urls] += 1
        else
          error("#{ctx}: url must be null or a valid https:// URL, got #{url.inspect}")
        end

        note = entry["note"]
        unless note.is_a?(String) && !note.strip.empty?
          error("#{ctx}: note must be a non-empty string")
        end
      end

      CORE_PFD_MAP_KEYS.each do |core_key|
        unless data.key?(core_key)
          error("#{map_path}: missing required core resource key #{core_key.inspect}")
        end
      end

      faq_pfd_keys.each do |pfd_key|
        unless data.key?(pfd_key)
          error("#{map_path}: missing FAQ pfd_key #{pfd_key.inspect} referenced by faq/index.yaml")
        end
      end
    end

    def validate_firms
      firm_paths = @repo.files.select { |p| p.start_with?("firms/") && p.end_with?(".yaml", ".yml") }
      if firm_paths.empty?
        error("firms/: no firm YAML files found")
        return Set.new
      end

      firm_paths.each do |rel_path|
        if rel_path.end_with?(".yml")
          error("#{rel_path}: firm stubs must use .yaml extension")
        end
      end

      unless firm_paths.include?(TEMPLATE_FIRM_PATH)
        error("#{TEMPLATE_FIRM_PATH}: template file missing")
      end

      active_ids = Set.new

      firm_paths.each do |rel_path|
        is_template = (rel_path == TEMPLATE_FIRM_PATH)
        next unless @yaml_cache.key?(rel_path)

        data = @yaml_cache[rel_path]

        unless data.is_a?(Hash)
          error("#{rel_path}: root must be a YAML mapping")
          next
        end

        check_keys(data, required: REQUIRED_FIRM_KEYS, allowed: ALLOWED_FIRM_KEYS, context: rel_path)

        id = data["id"]
        if !id.is_a?(String) || !id.match?(/\A[a-z0-9]+(?:_[a-z0-9]+)*\z/)
          error("#{rel_path}: id must be a snake_case/lowercase string, got #{id.inspect}")
        elsif is_template
          if id != TEMPLATE_FIRM_ID
            error("#{rel_path}: template firm id must be #{TEMPLATE_FIRM_ID.inspect}, got #{id.inspect}")
          end
          @stats[:template_firms_excluded] += 1
        else
          if id == TEMPLATE_FIRM_ID || id.start_with?("_")
            error("#{rel_path}: active firm cannot use reserved template id #{id.inspect}")
          end
          expected_id = File.basename(rel_path, ".yaml")
          if id != expected_id
            error("#{rel_path}: firm id #{id.inspect} must match filename stem #{expected_id.inspect}")
          end
          if active_ids.include?(id)
            error("#{rel_path}: duplicate firm id #{id.inspect}")
          end
          active_ids.add(id)
          @stats[:active_firms] += 1
        end

        unless data["display_name"].is_a?(String) && !data["display_name"].strip.empty?
          error("#{rel_path}: display_name must be a non-empty string")
        end

        lines = data["product_lines"]
        if !lines.is_a?(Array) || lines.empty?
          error("#{rel_path}: product_lines must be a non-empty list")
        else
          seen_lines = Set.new
          lines.each do |pl|
            unless pl.is_a?(String) && ALLOWED_PRODUCT_LINES.include?(pl)
              error("#{rel_path}: invalid product_line #{pl.inspect} (allowed: #{ALLOWED_PRODUCT_LINES.join(', ')})")
              next
            end
            if seen_lines.include?(pl)
              error("#{rel_path}: duplicate product_line #{pl.inspect}")
            end
            seen_lines.add(pl)
            @stats[:product_line_counts][pl] += 1 unless is_template
          end
        end

        urls = data["urls"]
        if !urls.is_a?(Hash)
          error("#{rel_path}: urls must be a mapping")
        else
          check_keys(urls, required: REQUIRED_FIRM_URL_KEYS, allowed: ALLOWED_FIRM_URL_KEYS, context: "#{rel_path} urls")
          urls.each do |uk, uv|
            next unless ALLOWED_FIRM_URL_KEYS.include?(uk)

            unless valid_https_url?(uv)
              error("#{rel_path}: urls.#{uk} must be a valid https:// URL, got #{uv.inspect}")
            end
          end
        end

        if data.key?("pricing_url_pending") && ![true, false].include?(data["pricing_url_pending"])
          error("#{rel_path}: pricing_url_pending must be a boolean")
        end

        if data.key?("homepage_check") && !ALLOWED_HOMEPAGE_CHECK.include?(data["homepage_check"])
          error("#{rel_path}: homepage_check must be one of #{ALLOWED_HOMEPAGE_CHECK.join(', ')}")
        end

        unless data["notes"].is_a?(String) && !data["notes"].strip.empty?
          error("#{rel_path}: notes must be a non-empty string")
        end
      end

      active_ids
    end

    def validate_affiliates_example(active_firm_ids)
      unless @repo.include?(AFFILIATES_EXAMPLE_PATH)
        error("#{AFFILIATES_EXAMPLE_PATH}: required example file missing")
        return
      end

      return unless @yaml_cache.key?(AFFILIATES_EXAMPLE_PATH)

      data = @yaml_cache[AFFILIATES_EXAMPLE_PATH]

      unless data.is_a?(Hash)
        error("#{AFFILIATES_EXAMPLE_PATH}: root must be a YAML mapping")
        return
      end

      check_keys(data, required: %w[firms], allowed: %w[firms], context: AFFILIATES_EXAMPLE_PATH)

      firms = data["firms"]
      unless firms.is_a?(Hash) && !firms.empty?
        error("#{AFFILIATES_EXAMPLE_PATH}: firms must be a non-empty mapping")
        return
      end

      firms.each do |firm_id, entry|
        ctx = "#{AFFILIATES_EXAMPLE_PATH} firms.#{firm_id}"
        unless active_firm_ids.include?(firm_id)
          error("#{ctx}: unknown or non-active firm id #{firm_id.inspect}")
        end

        unless entry.is_a?(Hash)
          error("#{ctx}: entry must be a mapping")
          next
        end

        check_keys(entry, required: REQUIRED_AFFILIATE_ENTRY_KEYS, allowed: REQUIRED_AFFILIATE_ENTRY_KEYS, context: ctx)

        unless entry["link"] == ""
          error("#{ctx}: link must remain empty string \"\" in example file (never commit live tracking links)")
        end

        unless entry["code"] == ""
          error("#{ctx}: code must remain empty string \"\" in example file (never commit real codes)")
        end

        unless entry["disclosure"].is_a?(String) && !entry["disclosure"].strip.empty?
          error("#{ctx}: disclosure must be a non-empty string")
        end
      end

      (active_firm_ids.to_a - firms.keys).each do |missing_id|
        error("#{AFFILIATES_EXAMPLE_PATH}: missing active firm entry #{missing_id.inspect}")
      end
    end

    def validate_markdown_links
      md_paths = @repo.files.select { |p| p.end_with?(".md") }
      @stats[:md_files] = md_paths.size

      md_paths.each do |rel_path|
        content = safe_read(rel_path)
        next unless content

        in_fence = false
        fence_char = nil
        base_dir = File.dirname(rel_path)

        content.each_line.with_index(1) do |line, lineno|
          stripped = line.lstrip
          if stripped.start_with?("```", "~~~")
            marker = stripped[0, 3]
            if !in_fence
              in_fence = true
              fence_char = marker
            elsif marker == fence_char
              in_fence = false
              fence_char = nil
            end
            next
          end
          next if in_fence

          # Remove inline code spans so example markdown syntax inside backticks is ignored.
          cleaned = line.gsub(/`[^`]*`/, "")
          targets = []
          cleaned.scan(/!?\[[^\]]*\]\(([^)]+)\)/) { |m| targets << m[0] }
          if (ref_match = cleaned.match(/\A\s*\[[^\]]+\]:\s*(\S+)/))
            targets << ref_match[1]
          end

          targets.each do |raw_match|
            raw_target = raw_match.strip
            next if raw_target.empty?

            target = parse_link_target(raw_target)
            next if target.empty?
            next if target.match?(%r{\A(?:https?:|mailto:)}i)
            next if target.start_with?("#")

            if target.start_with?("file:", "/")
              error("#{rel_path}:#{lineno}: non-relative or external-scheme local link #{target.inspect}")
              next
            end

            path_only = target.split("#", 2).first.split("?", 2).first
            next if path_only.nil? || path_only.empty?

            resolved =
              if base_dir == "."
                Pathname.new(path_only).cleanpath.to_s
              else
                Pathname.new(base_dir).join(path_only).cleanpath.to_s
              end

            if resolved == ".." || resolved.start_with?("../")
              error("#{rel_path}:#{lineno}: relative link escapes repository root: #{target.inspect}")
              next
            end

            @stats[:relative_links_checked] += 1
            unless @repo.include?(resolved)
              error("#{rel_path}:#{lineno}: broken relative link #{target.inspect} (resolved to #{resolved.inspect}, not a tracked file)")
            end
          end
        end
      end
    end

    def parse_link_target(raw)
      if raw.start_with?("<")
        closing = raw.index(">")
        return raw[1...closing].strip if closing
      end
      raw.split(/\s+/, 2).first.to_s.strip
    end

    def check_keys(hash, required:, allowed:, context:)
      required.each do |rk|
        error("#{context}: missing required key #{rk.inspect}") unless hash.key?(rk)
      end
      hash.each_key do |k|
        error("#{context}: unknown key #{k.inspect}") unless allowed.include?(k)
      end
    end

    def valid_https_url?(val)
      return false unless val.is_a?(String) && !val.empty?
      return false if val.match?(/\s/)

      uri = URI.parse(val)
      uri.is_a?(URI::HTTPS) && uri.host.is_a?(String) && uri.host.include?(".")
    rescue URI::InvalidURIError
      false
    end

    def safe_read(rel_path)
      @repo.read(rel_path)
    rescue StandardError => e
      error(e.message)
      nil
    end
  end

  class SelfTest
    def initialize(base_files)
      @base_files = base_files
    end

    def run
      failures = []
      passed = 0

      run_case = lambda do |name, expect_ok:, expected_pattern: nil, &mutate|
        files = @base_files.transform_values(&:dup)
        mutate.call(files) if mutate
        result = Validator.new(MemoryRepo.new(files)).run

        if expect_ok
          if result.ok?
            passed += 1
            puts "  [PASS] #{name} (accepted)"
          else
            failures << "#{name}: expected PASS, got errors: #{result.errors.join(' | ')}"
            puts "  [FAIL] #{name}: #{result.errors.join(' | ')}"
          end
        else
          if result.ok?
            failures << "#{name}: expected FAIL, but validation passed"
            puts "  [FAIL] #{name}: unexpectedly passed"
          elsif expected_pattern && !result.errors.any? { |e| e.match?(expected_pattern) }
            failures << "#{name}: failed, but errors did not match #{expected_pattern.inspect}: #{result.errors.join(' | ')}"
            puts "  [FAIL] #{name}: unexpected error text: #{result.errors.join(' | ')}"
          else
            passed += 1
            matched = expected_pattern ? result.errors.find { |e| e.match?(expected_pattern) } : result.errors.first
            puts "  [PASS] #{name} (rejected: #{matched})"
          end
        end
      end

      puts "Running offline in-memory self-tests..."

      # Positive baseline
      run_case.call("baseline_valid_repo", expect_ok: true)

      # Positive: non-null https URL in an FAQ slot is allowed
      run_case.call("pfd_map_populated_faq_url_allowed", expect_ok: true) do |f|
        f["resources/pfd-map.yaml"] = f["resources/pfd-map.yaml"].sub(
          /what_is_prop_firm:\r?\n  url: null/,
          "what_is_prop_firm:\n  url: https://propfirmsdrama.com/what-is-prop-firm/"
        )
      end

      # Negative 1: missing FAQ number (gap 11 -> 13 in 01..23)
      run_case.call("missing_faq_number", expect_ok: false, expected_pattern: /expected sequential FAQ id "12", got "13"/) do |f|
        f.delete("faq/12-news-overnight-weekend.md")
        f["faq/index.yaml"] = f["faq/index.yaml"].sub(
          /  - id: "12"\r?\n(?:    .+\n)+/,
          ""
        )
      end

      # Negative 2: missing referenced FAQ file
      run_case.call("missing_faq_file", expect_ok: false, expected_pattern: /does not exist as a tracked file/) do |f|
        f.delete("faq/16-risk-shutdown-signals.md")
      end

      # Negative 3: duplicate YAML key in YAML file (Psych AST)
      run_case.call("duplicate_yaml_key_pfd_map", expect_ok: false, expected_pattern: /duplicate YAML key/) do |f|
        f["resources/pfd-map.yaml"] += "\nhome:\n  url: https://propfirmsdrama.com/\n  note: duplicate\n"
      end

      # Negative 4: duplicate YAML key in SKILL.md frontmatter (Psych AST)
      run_case.call("duplicate_yaml_key_frontmatter", expect_ok: false, expected_pattern: /duplicate YAML key/) do |f|
        f["SKILL.md"] = f["SKILL.md"].sub(/^version: .+$/) { |line| "#{line}\n#{line}" }
      end

      # Negative 5: duplicate FAQ ID
      run_case.call("duplicate_faq_id", expect_ok: false, expected_pattern: /duplicate FAQ id/) do |f|
        f["faq/index.yaml"] = f["faq/index.yaml"].sub('  - id: "02"', '  - id: "01"')
      end

      # Negative 6: duplicate FAQ slug
      run_case.call("duplicate_faq_slug", expect_ok: false, expected_pattern: /duplicate FAQ slug/) do |f|
        f["faq/index.yaml"] = f["faq/index.yaml"].sub("slug: challenge-vs-instant", "slug: what-is-prop-firm")
      end

      # Negative 7: duplicate firm ID
      run_case.call("duplicate_firm_id", expect_ok: false, expected_pattern: /duplicate firm id/) do |f|
        f["firms/apex_dup.yaml"] = f["firms/apex.yaml"].dup
      end

      # Negative 8: broken relative markdown link in SKILL.md
      run_case.call("broken_relative_link_skill", expect_ok: false, expected_pattern: /broken relative link/) do |f|
        f["SKILL.md"] += "\nSee [missing ref](./references/does-not-exist.md).\n"
      end

      # Negative 9: broken relative markdown link in FAQ file
      run_case.call("broken_relative_link_faq", expect_ok: false, expected_pattern: /broken relative link/) do |f|
        f["faq/01-what-is-prop-firm.md"] += "\n[broken](../nope.md)\n"
      end

      # Negative 10: unknown key / locked rule number in firms/*.yaml
      run_case.call("unknown_key_firm_schema", expect_ok: false, expected_pattern: /unknown key "max_drawdown"/) do |f|
        f["firms/apex.yaml"] += "max_drawdown: 2000\n"
      end

      # Negative 11: unknown key in SKILL.md frontmatter
      run_case.call("unknown_key_frontmatter", expect_ok: false, expected_pattern: /unknown key "extra_key"/) do |f|
        f["SKILL.md"] = f["SKILL.md"].sub(/^version: .+$/) { |line| "#{line}\nextra_key: nope" }
      end

      # Negative 12: unknown key in resources/pfd-map.yaml
      run_case.call("unknown_key_pfd_map", expect_ok: false, expected_pattern: /unknown key not in core/) do |f|
        f["resources/pfd-map.yaml"] += "\nbogus_topic:\n  url: null\n  note: should fail\n"
      end

      # Negative 13: invalid product_lines enum
      run_case.call("invalid_product_line_enum", expect_ok: false, expected_pattern: /invalid product_line/) do |f|
        f["firms/apex.yaml"] = f["firms/apex.yaml"].sub("- futures", "- futures_hybrid")
      end

      # Negative 14: non-HTTPS URL in resources/pfd-map.yaml
      run_case.call("invalid_pfd_map_url", expect_ok: false, expected_pattern: /valid https:\/\/ URL/) do |f|
        f["resources/pfd-map.yaml"] = f["resources/pfd-map.yaml"].sub(
          "https://propfirmsdrama.com/",
          "http://propfirmsdrama.com/"
        )
      end

      # Negative 15: FAQ body routing pfd_key mismatch
      run_case.call("faq_routing_pfd_key_mismatch", expect_ok: false, expected_pattern: /does not match index pfd_key/) do |f|
        f["faq/01-what-is-prop-firm.md"] = f["faq/01-what-is-prop-firm.md"].sub(
          "`what_is_prop_firm`",
          "`wrong_key`"
        )
      end

      # Negative 16: FAQ optional frontmatter pfd_key mismatch
      run_case.call("faq_frontmatter_mismatch", expect_ok: false, expected_pattern: /does not match faq\/index.yaml/) do |f|
        f["faq/01-what-is-prop-firm.md"] = "---\nid: \"01\"\npfd_key: wrong_key\n---\n" + f["faq/01-what-is-prop-firm.md"]
      end

      # Negative 17: non-empty affiliate code committed to affiliates.example.yaml
      run_case.call("affiliate_example_non_empty_code", expect_ok: false, expected_pattern: /must remain empty string/) do |f|
        f["affiliates.example.yaml"] = f["affiliates.example.yaml"].sub('code: ""', 'code: "SECRET10"')
      end

      # Negative 18: personal affiliates.yaml accidentally tracked
      run_case.call("tracked_personal_affiliates_yaml", expect_ok: false, expected_pattern: /never be tracked/) do |f|
        f["affiliates.yaml"] = "firms: {}\n"
      end

      # Negative 19: nested secret/personal file accidentally tracked
      run_case.call("tracked_nested_secret_file", expect_ok: false, expected_pattern: /never be tracked/) do |f|
        f["firms/.env"] = "SECRET=1\n"
      end

      # Negative 20: explicit null YAML document must fail schema validation (not silently skip)
      run_case.call("null_yaml_document_fails_schema", expect_ok: false, expected_pattern: /non-empty YAML mapping/) do |f|
        f["resources/pfd-map.yaml"] = "---\nnull\n"
      end

      # Positive 3: CRLF line endings in SKILL.md frontmatter validate cleanly (Windows core.autocrlf=true)
      run_case.call("crlf_skill_frontmatter_valid", expect_ok: true) do |f|
        f["SKILL.md"] = f["SKILL.md"].gsub(/\r?\n/, "\r\n")
      end

      run_case.call("yaml_alias_rejected", expect_ok: false, expected_pattern: /YAML aliases are disallowed/) do |f|
        f["alias.yaml"] = "first: &value 1\nsecond: *value\n"
      end

      run_case.call("crlf_faq_frontmatter_mismatch", expect_ok: false, expected_pattern: /id=.*does not match faq\/index.yaml/) do |f|
        path = "faq/01-what-is-prop-firm.md"
        f[path] = "---\r\nid: \"02\"\r\n---\r\n" + f[path]
      end

      run_case.call("faq_title_mismatch", expect_ok: false, expected_pattern: /title_zh=.*does not match faq\/index.yaml/) do |f|
        path = "faq/01-what-is-prop-firm.md"
        f[path] = "---\ntitle_zh: wrong title\n---\n" + f[path]
      end

      puts "Self-test summary: #{passed} passed, #{failures.size} failed"
      failures
    end
  end
end

if $PROGRAM_NAME == __FILE__
  options = {
    self_test: false,
    root: File.expand_path("..", __dir__)
  }

  OptionParser.new do |opts|
    opts.banner = "Usage: ruby scripts/validate.rb [--self-test] [--root PATH]"
    opts.on("--self-test", "Run offline in-memory negative and positive fixture tests") do
      options[:self_test] = true
    end
    opts.on("--root PATH", "Repository root to validate (defaults to repo containing scripts/)") do |p|
      options[:root] = p
    end
  end.parse!

  disk_repo = SkillValidator::DiskRepo.new(options[:root])

  if options[:self_test]
    failures = SkillValidator::SelfTest.new(disk_repo.to_memory_hash).run
    unless failures.empty?
      warn "\nSelf-test FAILED:"
      failures.each { |msg| warn "  - #{msg}" }
      exit 1
    end
    exit 0
  end

  result = SkillValidator::Validator.new(disk_repo).run
  s = result.stats
  pl = s[:product_line_counts]

  puts "Validation baseline:"
  puts "  - YAML files checked (Psych AST + safe_load): #{s[:yaml_files]}"
  puts "  - Markdown files checked: #{s[:md_files]} (relative links checked: #{s[:relative_links_checked]})"
  puts "  - FAQ topics: #{s[:faq_topics]}"
  puts "  - Active firms: #{s[:active_firms]} (template excluded: #{s[:template_firms_excluded]}; product_lines: futures=#{pl['futures']}, cfd=#{pl['cfd']}, forex=#{pl['forex']}, perps=#{pl['perps']})"
  puts "  - PFD map slots: #{s[:pfd_configured_urls]} configured URLs, #{s[:pfd_null_slots]} intentional null topic slots"

  if result.ok?
    puts "OK: all offline structural validations passed."
    exit 0
  else
    warn "FAIL: #{result.errors.size} validation error(s):"
    result.errors.each { |err| warn "  - #{err}" }
    exit 1
  end
end
