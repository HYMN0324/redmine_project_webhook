# frozen_string_literal: true

require 'net/http'
require 'uri'
require 'json'

module RedmineProjectWebhook
  class Notifier
    URLS_FILE = ENV.fetch('PROJECT_WEBHOOK_URLS_FILE', '/data/redmine-6.0.6/webhook_list.txt')
    AUTH_TOKEN = ENV['PROJECT_WEBHOOK_TOKEN']

    def self.post_fanout!(event:, project:, actor: nil, changes: nil)
      urls = load_urls_from_file
      if urls.empty?
        Rails.logger.info("[project_webhook] no urls configured in #{URLS_FILE}")
        return []
      end

      payload = build_payload(event: event, project: project, actor: actor, changes: changes)

      urls.map do |url|
        post_one(url: url, event: event, payload: payload, project: project)
      end
    end

    def self.load_urls_from_file
      return [] unless File.file?(URLS_FILE)

      raw = File.read(URLS_FILE, encoding: 'UTF-8')
      tokens = raw
        .lines
        .map { |line| line.sub(/#.*/, '') }
        .join("\n")
        .split(/[,\n]/)
        .map(&:strip)
        .reject(&:empty?)
        .uniq

      tokens.select { |u| u.start_with?('http://', 'https://') }
    rescue => e
      Rails.logger.error("[project_webhook] failed to read urls file=#{URLS_FILE}: #{e.class}: #{e.message}")
      []
    end

    def self.build_payload(event:, project:, actor:, changes:)
      {
        event: event,
        timestamp: Time.now.iso8601,
        project: {
          id: project.id,
          identifier: project.identifier,
          name: project.name,
          description: project.description,
          homepage: project.homepage,
          status: project.status,
          is_public: project.is_public,
          parent_id: project.parent_id,
          created_on: project.created_on&.iso8601,
          updated_on: project.updated_on&.iso8601
        },
        actor: actor ? { id: actor.id, login: actor.login, name: actor.name } : nil,
        changes: changes
      }
    end

    def self.post_one(url:, event:, payload:, project:)
      uri = URI.parse(url)

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == 'https')
      http.open_timeout = Integer(ENV.fetch('PROJECT_WEBHOOK_OPEN_TIMEOUT', '3'))
      http.read_timeout  = Integer(ENV.fetch('PROJECT_WEBHOOK_READ_TIMEOUT', '8'))

      req = Net::HTTP::Post.new(uri.request_uri)
      req['Content-Type'] = 'application/json'
      req['User-Agent'] = 'redmine-project-webhook/0.1.0'
      req['X-Event'] = event
      req['X-Redmine-Project-Id'] = project.id.to_s
      req['X-Redmine-Project-Identifier'] = project.identifier.to_s
      req['Authorization'] = "Bearer #{AUTH_TOKEN}" if AUTH_TOKEN && !AUTH_TOKEN.empty?
      req.body = JSON.generate(payload)

      res = http.request(req)
      unless res.is_a?(Net::HTTPSuccess)
        Rails.logger.warn("[project_webhook] non-2xx url=#{url} code=#{res.code} body=#{res.body.to_s[0, 200]}")
      end

      { url: url, code: res.code, ok: res.is_a?(Net::HTTPSuccess) }
    rescue => e
      Rails.logger.error("[project_webhook] post failed url=#{url} err=#{e.class}: #{e.message}")
      { url: url, code: nil, ok: false, error: "#{e.class}: #{e.message}" }
    end

    private_class_method :load_urls_from_file, :build_payload, :post_one
  end
end
