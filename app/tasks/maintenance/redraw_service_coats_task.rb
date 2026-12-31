# frozen_string_literal: true

module Maintenance
  # Draws every coat again, e.g. after the service coat generator changed
  class RedrawServiceCoatsTask < MaintenanceTasks::Task
    # One bad coat should not stop the rest, but this many in a row means the
    # generator itself is failing
    MAX_FAILURES_IN_A_ROW = 3

    attribute :include_honorably_discharged, :boolean, default: false

    def collection
      members = User.where(id: User.active.select(:id))
      return members unless include_honorably_discharged

      members.or(User.where(id: User.honorably_discharged.select(:id)))
    end

    def process(user)
      GenerateServiceCoatJob.perform_now(user)
      @failures_in_a_row = 0
    rescue GenerateServiceCoatJob::ServiceCoatGenerationError => error
      @failures_in_a_row = @failures_in_a_row.to_i + 1
      raise if @failures_in_a_row >= MAX_FAILURES_IN_A_ROW

      Rails.error.report(error, handled: true, context: {member_id: user.id})
    end
  end
end
