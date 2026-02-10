# frozen_string_literal: true

require 'redmine'

Redmine::Plugin.register :redmine_project_webhook do
  name 'Redmine Project Webhook'
  author 'YOUHOST'
  description 'Send webhooks on project create/update'
  version '0.1.1'
  requires_redmine version_or_higher: '6.0.0'
end

Rails.configuration.to_prepare do
  plugin_root = File.dirname(__FILE__)
  require File.join(plugin_root, 'lib', 'redmine_project_webhook', 'notifier')
  require File.join(plugin_root, 'lib', 'redmine_project_webhook', 'patches', 'project_patch')
end
