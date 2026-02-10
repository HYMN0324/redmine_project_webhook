# frozen_string_literal: true

require_dependency 'project'
# notifier는 init.rb에서 이미 로드됨 (경로 require)
# 여기서는 추가 require/require_dependency 하지 않음

module RedmineProjectWebhook
  module Patches
    module ProjectPatch
      def self.apply!
        return if Project.included_modules.include?(InstanceMethods)

        Project.class_eval do
          include InstanceMethods

          after_create_commit :project_webhook_created
          after_update_commit :project_webhook_updated
        end
      end

      module InstanceMethods
        private

        def project_webhook_created
          RedmineProjectWebhook::Notifier.post_fanout!(
            event: 'project.created',
            project: self,
            actor: safe_current_user
          )
        end

        def project_webhook_updated
          changes =
            if respond_to?(:saved_changes)
              saved_changes.transform_values { |v| { from: v[0], to: v[1] } }
            end

          RedmineProjectWebhook::Notifier.post_fanout!(
            event: 'project.updated',
            project: self,
            actor: safe_current_user,
            changes: changes
          )
        end

        def safe_current_user
          User.current
        rescue
          nil
        end
      end
    end
  end
end

RedmineProjectWebhook::Patches::ProjectPatch.apply!
